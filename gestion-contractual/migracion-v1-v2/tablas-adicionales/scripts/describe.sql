-- Catálogo normalizado de un esquema, para comparar el DDL con el SQL que genera dbml2sql.
-- Uso: psql -X -v esq=gestion_contractual -v filtro='migracion_%' -f describe.sql
-- Normalizaciones: el nombre de la PK se reemplaza por PK (dbml2sql no permite nombrarla)
-- y las UNIQUE se comparan como índice único (dbml2sql las crea como CREATE UNIQUE INDEX).
\pset format unaligned
\pset tuples_only on

SELECT 'COL|' || c.relname || '|' || a.attname || '|' || format_type(a.atttypid, a.atttypmod)
       || '|' || CASE WHEN a.attnotnull THEN 'NOT NULL' ELSE 'NULL' END
       || '|' || coalesce(pg_get_expr(d.adbin, d.adrelid), '')
FROM pg_attribute a
JOIN pg_class c ON c.oid = a.attrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
LEFT JOIN pg_attrdef d ON d.adrelid = a.attrelid AND d.adnum = a.attnum
WHERE n.nspname = :'esq' AND c.relname LIKE :'filtro' AND c.relkind = 'r' AND a.attnum > 0 AND NOT a.attisdropped
UNION ALL
SELECT 'CON|' || c.relname || '|' || k.contype || '|'
       || CASE WHEN k.contype = 'p' THEN 'PK' ELSE k.conname END || '|' || pg_get_constraintdef(k.oid)
FROM pg_constraint k
JOIN pg_class c ON c.oid = k.conrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = :'esq' AND c.relname LIKE :'filtro' AND k.contype IN ('p', 'f', 'c')
UNION ALL
SELECT 'IDX|' || t.relname || '|' || CASE WHEN x.indisprimary THEN 'PK' ELSE i.relname END || '|'
       || CASE WHEN x.indisprimary THEN replace(pg_get_indexdef(i.oid), i.relname, 'PK') ELSE pg_get_indexdef(i.oid) END
FROM pg_index x
JOIN pg_class i ON i.oid = x.indexrelid
JOIN pg_class t ON t.oid = x.indrelid
JOIN pg_namespace n ON n.oid = t.relnamespace
WHERE n.nspname = :'esq' AND t.relname LIKE :'filtro'
UNION ALL
SELECT 'TCM|' || c.relname || '|' || coalesce(obj_description(c.oid, 'pg_class'), '<sin comentario>')
FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = :'esq' AND c.relname LIKE :'filtro' AND c.relkind = 'r'
UNION ALL
SELECT 'CCM|' || c.relname || '|' || a.attname || '|' || coalesce(col_description(c.oid, a.attnum), '<sin comentario>')
FROM pg_attribute a
JOIN pg_class c ON c.oid = a.attrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = :'esq' AND c.relname LIKE :'filtro' AND c.relkind = 'r' AND a.attnum > 0 AND NOT a.attisdropped
ORDER BY 1;
