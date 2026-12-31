-- Chequeo de los lineamientos OAS de modelo de datos sobre un esquema.
-- Uso: psql -X -v esq=gestion_contractual -v filtro='migracion_%' -f lineamientos.sql
-- filtro limita el chequeo a las tablas propuestas (las del modelo v2 ya existen y no se evalúan aquí).
-- Cada control devuelve OK o FALLA con el detalle de los objetos que no cumplen.
\pset format aligned
\pset border 2
\pset footer off

WITH t AS (
    SELECT c.oid, c.relname FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = :'esq' AND c.relkind = 'r' AND c.relname LIKE :'filtro'
), col AS (
    SELECT t.relname, a.attname, a.attnum, a.attnotnull, format_type(a.atttypid, a.atttypmod) AS tipo,
           a.atttypid::regtype::text AS tipo_base, a.atttypmod, pg_get_expr(d.adbin, d.adrelid) AS def,
           col_description(t.oid, a.attnum) AS com
    FROM t JOIN pg_attribute a ON a.attrelid = t.oid AND a.attnum > 0 AND NOT a.attisdropped
    LEFT JOIN pg_attrdef d ON d.adrelid = a.attrelid AND d.adnum = a.attnum
), con AS (
    SELECT t.relname, k.conname, k.contype, k.conkey, k.confrelid, k.confkey, k.conrelid
    FROM t JOIN pg_constraint k ON k.conrelid = t.oid
), idx AS (
    SELECT t.relname, i.relname AS idxname, x.indisprimary, x.indisunique,
           EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid) AS de_restriccion
    FROM t JOIN pg_index x ON x.indrelid = t.oid JOIN pg_class i ON i.oid = x.indexrelid
), controles AS (
    SELECT 1 AS n, 'Tablas en snake_case y singular' AS control,
           (SELECT string_agg(relname, ', ') FROM t WHERE relname !~ '^[a-z][a-z0-9_]*$' OR relname ~ 's$') AS falla
    UNION ALL SELECT 2, 'Columnas en snake_case',
           (SELECT string_agg(relname || '.' || attname, ', ') FROM col WHERE attname !~ '^[a-z][a-z0-9_]*$')
    UNION ALL SELECT 3, 'PK "id" serial (integer + secuencia), nombrada pk_<tabla>',
           (SELECT string_agg(t.relname, ', ') FROM t WHERE NOT EXISTS (
                SELECT 1 FROM con k JOIN col c ON c.relname = k.relname AND c.attnum = k.conkey[1]
                WHERE k.relname = t.relname AND k.contype = 'p' AND k.conname = 'pk_' || t.relname
                  AND array_length(k.conkey, 1) = 1 AND c.attname = 'id' AND c.tipo = 'integer'
                  AND c.def LIKE 'nextval(%'))
    UNION ALL SELECT 4, 'FK: columna <tabla_referenciada>_id y restricción fk_<origen>_<referenciada>',
           (SELECT string_agg(k.relname || '.' || k.conname, ', ') FROM con k
            JOIN col c ON c.relname = k.relname AND c.attnum = k.conkey[1]
            JOIN pg_class r ON r.oid = k.confrelid
            WHERE k.contype = 'f' AND (c.attname <> r.relname || '_id' OR k.conname <> 'fk_' || k.relname || '_' || r.relname))
    UNION ALL SELECT 5, 'activo boolean NOT NULL DEFAULT true',
           (SELECT string_agg(t.relname, ', ') FROM t WHERE NOT EXISTS (SELECT 1 FROM col WHERE col.relname = t.relname
                AND attname = 'activo' AND tipo = 'boolean' AND attnotnull AND def = 'true'))
    UNION ALL SELECT 6, 'fecha_creacion y fecha_modificacion timestamp',
           (SELECT string_agg(t.relname, ', ') FROM t WHERE
                (SELECT count(*) FROM col WHERE col.relname = t.relname
                  AND attname IN ('fecha_creacion', 'fecha_modificacion') AND tipo = 'timestamp without time zone') <> 2)
    UNION ALL SELECT 7, 'varchar siempre con longitud explícita',
           (SELECT string_agg(relname || '.' || attname, ', ') FROM col WHERE tipo_base = 'character varying' AND atttypmod < 0)
    UNION ALL SELECT 8, 'numeric solo (20,7) montos o (5,4) porcentajes',
           (SELECT string_agg(relname || '.' || attname || ' ' || tipo, ', ') FROM col
            WHERE tipo_base = 'numeric' AND tipo NOT IN ('numeric(20,7)', 'numeric(5,4)'))
    UNION ALL SELECT 9, 'UNIQUE nombradas uq_<columna principal>_<tabla>',
           (SELECT string_agg(conname, ', ') FROM con WHERE contype = 'u' AND conname !~ ('^uq_[a-z0-9_]+_' || relname || '$'))
    UNION ALL SELECT 10, 'CHECK nombradas ck_<columna>_<tabla>',
           (SELECT string_agg(conname, ', ') FROM con WHERE contype = 'c' AND conname !~ ('^ck_[a-z0-9_]+_' || relname || '$'))
    UNION ALL SELECT 11, 'Índices nombrados idx_<tabla>_<campo>',
           (SELECT string_agg(idxname, ', ') FROM idx WHERE NOT de_restriccion AND idxname !~ ('^idx_' || relname || '_[a-z0-9_]+$'))
    UNION ALL SELECT 12, 'Columnas FK con índice',
           (SELECT string_agg(k.relname || '.' || c.attname, ', ') FROM con k
            JOIN col c ON c.relname = k.relname AND c.attnum = k.conkey[1]
            WHERE k.contype = 'f' AND NOT EXISTS (SELECT 1 FROM pg_index x WHERE x.indrelid = k.conrelid AND x.indkey[0] = k.conkey[1]))
    UNION ALL SELECT 13, 'Nombres de restricciones e índices <= 63 caracteres',
           (SELECT string_agg(nombre, ', ') FROM (SELECT conname AS nombre FROM con UNION SELECT idxname FROM idx) z WHERE length(nombre) > 63)
    UNION ALL SELECT 14, 'COMMENT ON en todas las tablas',
           (SELECT string_agg(relname, ', ') FROM t WHERE obj_description(oid, 'pg_class') IS NULL)
    UNION ALL SELECT 15, 'COMMENT ON en todas las columnas',
           (SELECT string_agg(relname || '.' || attname, ', ') FROM col WHERE com IS NULL)
)
SELECT n AS "#", control AS "Lineamiento", CASE WHEN falla IS NULL THEN 'OK' ELSE 'FALLA' END AS "Resultado",
       coalesce(falla, '') AS "No cumplen"
FROM controles ORDER BY n;

\echo
\echo 'Desviaciones declaradas (informativo, documentadas en reglas-migracion.md):'
SELECT relname || '.' || attname AS "Columna", tipo AS "Tipo", 'tipo no listado en el lineamiento' AS "Motivo"
FROM (SELECT c.relname, a.attname, format_type(a.atttypid, a.atttypmod) AS tipo
      FROM pg_attribute a JOIN pg_class c ON c.oid = a.attrelid JOIN pg_namespace n ON n.oid = c.relnamespace
      WHERE n.nspname = :'esq' AND c.relname LIKE :'filtro' AND c.relkind = 'r' AND a.attnum > 0 AND a.atttypid = 'jsonb'::regtype) j
UNION ALL
SELECT c.relname || '.' || a.attname, format_type(a.atttypid, a.atttypmod), 'referencia sin FK física'
FROM pg_attribute a JOIN pg_class c ON c.oid = a.attrelid JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = :'esq' AND c.relname LIKE :'filtro' AND c.relkind = 'r' AND a.attname IN ('id_destino', 'tipo_parametro_id', 'valor_destino')
ORDER BY 1;

\echo
\echo 'Restricciones UNIQUE: columnas que cubre cada una (el nombre muestra solo la principal):'
SELECT c.relname AS "Tabla", k.conname AS "Restricción", pg_get_constraintdef(k.oid) AS "Columnas"
FROM pg_constraint k JOIN pg_class c ON c.oid = k.conrelid JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = :'esq' AND c.relname LIKE :'filtro' AND k.contype = 'u' ORDER BY 1, 2;
