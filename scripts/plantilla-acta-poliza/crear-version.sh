#!/usr/bin/env bash
# Crea en el serverless de plantillas (plantillas_crud) una VERSIÓN NUEVA de la
# plantilla del acta de aprobación de póliza (PAAP, GC-PR-013-FR-044 v02).
# Issue: udistrital/argo_documentacion#431
#
# Uso:
#   PLANTILLAS_CRUD_URL=<url del serverless> ./crear-version.sh [plantilla.json]
#   ./crear-version.sh <url del serverless> [plantilla.json]
#
# La URL no va en el repositorio. También se puede dejar en un .env junto al
# script (ver .env.example). Requiere bash, curl y python3.
set -euo pipefail

DIR=$(cd "$(dirname "$0")" && pwd)
[ -f "$DIR/.env" ] && [ -z "${PLANTILLAS_CRUD_URL:-}" ] && . "$DIR/.env"

if [ $# -ge 1 ] && [[ "$1" == http* ]]; then
  PLANTILLAS_CRUD_URL=$1
  shift
fi
JSON=${1:-$DIR/plantilla-paap-v2.json}

fallar() { echo "ERROR: $*" >&2; exit 1; }

[ -n "${PLANTILLAS_CRUD_URL:-}" ] || fallar "falta la URL del serverless de plantillas: defina PLANTILLAS_CRUD_URL o pásela como primer parámetro"
[[ "$PLANTILLAS_CRUD_URL" == http://* || "$PLANTILLAS_CRUD_URL" == https://* ]] || fallar "PLANTILLAS_CRUD_URL debe empezar por http:// o https://"
[ -f "$JSON" ] || fallar "no existe el archivo de la plantilla: $JSON"
command -v curl >/dev/null || fallar "falta curl"
command -v python3 >/dev/null || fallar "falta python3"

BASE=${PLANTILLAS_CRUD_URL%/}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# 1. Cuerpo del POST: el JSON de la plantilla con la fecha de creación de hoy
#    (el serverless calcula su valor por defecto una sola vez al arrancar).
python3 -I - "$JSON" "$TMP/cuerpo.json" <<'PY' || fallar "el archivo $JSON no es una plantilla válida"
import json, sys
from datetime import datetime, timedelta, timezone
cuerpo = json.load(open(sys.argv[1], encoding='utf-8'))
for campo in ('tipo_plantilla_id', 'sistema_id', 'codigo_abreviacion', 'contenido', 'grupo_id', 'version'):
    if cuerpo.get(campo) in (None, ''):
        sys.exit(f'falta el campo {campo}')
if '_id' in cuerpo:
    sys.exit('el cuerpo no debe traer _id: el serverless lo asigna')
if '{{ }}' in cuerpo['contenido'] or '__LOGO' in cuerpo['contenido']:
    sys.exit('el contenido tiene marcadores sin reemplazar')
cuerpo['fecha_creacion'] = datetime.now(timezone(timedelta(hours=-5))).isoformat(timespec='seconds')
json.dump(cuerpo, open(sys.argv[2], 'w', encoding='utf-8'), ensure_ascii=False)
print(f"Plantilla {cuerpo['codigo_abreviacion']} versión {cuerpo['version']} (grupo {cuerpo['grupo_id']}), {len(cuerpo['contenido'])} caracteres")
PY
GRUPO=$(python3 -I -c "import json,sys;print(json.load(open(sys.argv[1]))['grupo_id'])" "$TMP/cuerpo.json")
VERSION=$(python3 -I -c "import json,sys;print(json.load(open(sys.argv[1]))['version'])" "$TMP/cuerpo.json")

# 2. No crear la misma versión dos veces
CODIGO=$(curl -sS -m 60 -o "$TMP/existentes.json" -w '%{http_code}' \
  "$BASE/plantilla?query=grupo_id:$GRUPO,version:$VERSION&fields=_id,version,activo&limit=0") \
  || fallar "no se pudo consultar el serverless de plantillas (revise la URL y la conexión)"
[ "$CODIGO" = 200 ] || fallar "la consulta de versiones respondió HTTP $CODIGO: $(head -c 300 "$TMP/existentes.json")"
EXISTENTES=$(python3 -I -c "import json,sys;print(','.join(p['_id'] for p in (json.load(open(sys.argv[1])).get('Data') or [])))" "$TMP/existentes.json")
[ -z "$EXISTENTES" ] || fallar "ya existe la versión $VERSION del grupo $GRUPO (_id $EXISTENTES); no se crea otra. Use ese _id o suba la versión en $JSON"

# 3. Crear la versión nueva
CODIGO=$(curl -sS -m 60 -o "$TMP/respuesta.json" -w '%{http_code}' -X POST \
  -H 'Content-Type: application/json' --data-binary @"$TMP/cuerpo.json" "$BASE/plantilla") \
  || fallar "no se pudo enviar la plantilla al serverless (revise la URL y la conexión)"
ID=$(python3 -I - "$TMP/respuesta.json" "$CODIGO" <<'PY'
import json, sys
try:
    r = json.load(open(sys.argv[1], encoding='utf-8'))
except Exception:
    sys.exit(f'respuesta HTTP {sys.argv[2]} que no es JSON')
if sys.argv[2] != '201' or not r.get('Success') or not (r.get('Data') or {}).get('_id'):
    sys.exit(f"respuesta HTTP {sys.argv[2]}: {r.get('Message')}")
print(r['Data']['_id'])
PY
) || fallar "el serverless no creó la plantilla ($(head -c 300 "$TMP/respuesta.json"))"

# 4. Comprobar que quedó completa
CODIGO=$(curl -sS -m 60 -o "$TMP/creada.json" -w '%{http_code}' "$BASE/plantilla/$ID") || CODIGO=000
python3 -I - "$TMP/creada.json" "$TMP/cuerpo.json" "$CODIGO" <<'PY' || fallar "se creó la plantilla $ID, pero la verificación falló; revísela con un GET"
import json, sys
if sys.argv[3] != '200':
    sys.exit(f'GET respondió HTTP {sys.argv[3]}')
creada = json.load(open(sys.argv[1], encoding='utf-8'))['Data']
enviada = json.load(open(sys.argv[2], encoding='utf-8'))
for campo in ('contenido', 'grupo_id', 'version', 'codigo_abreviacion', 'tipo_plantilla_id', 'activo'):
    if creada.get(campo) != enviada.get(campo):
        sys.exit(f'el campo {campo} no coincide con lo enviado')
PY

echo "Versión $VERSION creada y verificada."
echo "PLANTILLA_ACTA_POLIZA_ID=$ID"
