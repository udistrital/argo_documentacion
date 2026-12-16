#!/usr/bin/env bash
# Validación LOCAL del DDL propuesto (#421) en un contenedor postgres:14 descartable.
# No se conecta a ninguna base de datos real.
#
# Uso: scripts/validar-local.sh <ruta gestion_contractual.sql de develop> <ruta dbml2sql>
#   - gestion_contractual.sql: git show origin/develop:database/gestion_contractual.sql (gestion_contractual_crud)
#   - dbml2sql: binario de @dbml/cli 11.1.0 (soporta checks)
# Las salidas quedan en evidencias/.
set -euo pipefail

V2_DDL=${1:?ruta al DDL v2 de develop}
DBML2SQL=${2:?ruta a dbml2sql}
BASE=$(cd "$(dirname "$0")/.." && pwd)
EVI="$BASE/evidencias"
C="pg421-validacion-$$"
mkdir -p "$EVI"

docker run -d --rm --name "$C" -e POSTGRES_PASSWORD=solo-local postgres:14 >/dev/null
trap 'docker rm -f "$C" >/dev/null 2>&1 || true' EXIT
until docker exec "$C" pg_isready -U postgres -q; do sleep 1; done
sleep 2
psqlc() { docker exec -i "$C" psql -X -U postgres -v ON_ERROR_STOP=1 "$@"; }

for db in ddl dbml sin_modelo; do psqlc -q -c "CREATE DATABASE $db"; done
F="-v esq=gestion_contractual -v filtro=migracion_%"

# 01: DDL v2 de develop + DDL de las tablas migracion_* en el mismo esquema
{
  echo "# 01 · Carga del DDL v2 (gestion_contractual_crud develop) + DDL de las tablas migracion_* en postgres:14"
  echo "# Fecha: $(date '+%F %T %z')"
  psqlc -At -c "SELECT version()"
  echo; echo "## gestion_contractual.sql (develop)"
  psqlc -d ddl --single-transaction -f - < "$V2_DDL" 2>&1 | sort | uniq -c
  echo; echo "## ddl/tablas-adicionales.sql (--single-transaction)"
  psqlc -d ddl --single-transaction -f - < "$BASE/ddl/tablas-adicionales.sql" 2>&1 | sort | uniq -c
  echo; echo "## Objetos del esquema gestion_contractual"
  psqlc -d ddl -c "SELECT CASE WHEN c.relname LIKE 'migracion_%' THEN 'apoyo migracion_*' ELSE 'modelo v2' END AS grupo,
      count(*) AS tablas,
      sum((SELECT count(*) FROM pg_constraint k WHERE k.conrelid = c.oid AND k.contype = 'p')) AS pk,
      sum((SELECT count(*) FROM pg_constraint k WHERE k.conrelid = c.oid AND k.contype = 'f')) AS fk,
      sum((SELECT count(*) FROM pg_constraint k WHERE k.conrelid = c.oid AND k.contype = 'u')) AS uq,
      sum((SELECT count(*) FROM pg_constraint k WHERE k.conrelid = c.oid AND k.contype = 'c')) AS ck,
      sum((SELECT count(*) FROM pg_index x WHERE x.indrelid = c.oid)) AS indices
    FROM pg_class c WHERE c.relnamespace = 'gestion_contractual'::regnamespace AND c.relkind = 'r'
    GROUP BY 1 ORDER BY 1"
  echo "## FK de las tablas migracion_*"
  psqlc -d ddl -c "SELECT conname, conrelid::regclass AS tabla, confrelid::regclass AS referencia
    FROM pg_constraint WHERE contype = 'f' AND conrelid::regclass::text LIKE 'gestion_contractual.migracion_%' ORDER BY 1"
  echo "## Ejecución en una BD SIN el modelo v2 (debe fallar sin dejar nada a medias)"
  psqlc -d sin_modelo --single-transaction -f - < "$BASE/ddl/tablas-adicionales.sql" 2>&1 | grep -E "ERROR" || true
  psqlc -d sin_modelo -At -c "SELECT 'Tablas migracion_* creadas: ' || count(*) FROM pg_class WHERE relname LIKE 'migracion_%' AND relkind = 'r'"
} > "$EVI/01-ddl-postgres14.txt" 2>&1

# 02: lineamientos (solo tablas migracion_*)
{
  echo "# 02 · Lineamientos OAS sobre las tablas migracion_* (scripts/lineamientos.sql)"
  psqlc -q -d ddl $F -f - < "$BASE/scripts/lineamientos.sql"
} > "$EVI/02-lineamientos.txt" 2>&1

# 03: DBML = DDL
"$DBML2SQL" --postgres "$BASE/modelo-migracion.dbml" 2>/dev/null > "$EVI/.dbml2sql.sql"
# Se quita la tabla de referencia gestion_contractual.contrato_general (ya la crea el DDL v2).
python3 -I - "$EVI/.dbml2sql.sql" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p).read()
s = s.replace('CREATE SCHEMA "gestion_contractual";\n', '')
s = re.sub(r'CREATE TABLE "gestion_contractual"\."contrato_general" \(.*?\);\n', '', s, flags=re.S)
s = re.sub(r'COMMENT ON (TABLE|COLUMN) "gestion_contractual"\."contrato_general"[^;]*;\n', '', s)
open(p, 'w').write(s)
PY
psqlc -q -d dbml -f - < "$V2_DDL" >/dev/null 2>&1
psqlc -q -d dbml -f - < "$EVI/.dbml2sql.sql" > "$EVI/.dbml2sql.log" 2>&1
psqlc -q -d ddl $F -f - < "$BASE/scripts/describe.sql" > "$EVI/.describe-ddl.txt"
psqlc -q -d dbml $F -f - < "$BASE/scripts/describe.sql" > "$EVI/.describe-dbml.txt"
DEFERRABLES=$(grep -c ' DEFERRABLE$' "$EVI/.describe-dbml.txt" || true)
sed -i 's/ DEFERRABLE$//' "$EVI/.describe-dbml.txt"
{
  echo "# 03 · DDL (ddl/tablas-adicionales.sql) frente al SQL de dbml2sql (@dbml/cli 11.1.0) desde modelo-migracion.dbml"
  echo "# Ambos se cargaron en postgres:14 sobre el DDL v2 de develop y se compararon con scripts/describe.sql."
  echo "# Normalizaciones:"
  echo "#  1. Nombre de la PK: dbml2sql no permite nombrarla (crea <tabla>_pkey); el DDL usa pk_<tabla>."
  echo "#  2. UNIQUE: dbml2sql las crea como CREATE UNIQUE INDEX; se comparan como índice único (mismo nombre)."
  echo "#  3. DEFERRABLE: dbml2sql 11.1.0 agrega DEFERRABLE a todas las FK por defecto; no es parte del modelo."
  echo "#  4. Se quitó del SQL de dbml2sql la tabla de referencia gestion_contractual.contrato_general."
  echo
  echo "Errores al cargar el SQL de dbml2sql: $(grep -c ERROR "$EVI/.dbml2sql.log" || true)"
  echo "FK normalizadas por DEFERRABLE: $DEFERRABLES"
  printf 'Líneas comparadas: %s (' "$(wc -l < "$EVI/.describe-ddl.txt")"
  cut -d'|' -f1 "$EVI/.describe-ddl.txt" | sort | uniq -c | awk '{printf "%s %s, ", $2, $1}' | sed 's/, $//'
  echo ")"
  # Las UNIQUE del DDL son restricciones (contype u) que describe.sql no lista en CON: se comparan como índice.
  echo "Diferencias:"
  diff "$EVI/.describe-ddl.txt" "$EVI/.describe-dbml.txt" && echo "0"
} > "$EVI/03-dbml-vs-ddl.txt" 2>&1
rm -f "$EVI/.dbml2sql.sql" "$EVI/.dbml2sql.log" "$EVI/.describe-ddl.txt" "$EVI/.describe-dbml.txt"

# 04: restricciones con datos ficticios
{
  echo "# 04 · Restricciones de las tablas migracion_* con datos ficticios (scripts/pruebas-restricciones.sql)"
  psqlc -d ddl -f - < "$BASE/scripts/pruebas-restricciones.sql" || true
} > "$EVI/04-pruebas-restricciones.txt" 2>&1

echo "Evidencias en $EVI"; ls -1 "$EVI"
