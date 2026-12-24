SET client_encoding TO 'UTF8';
-- Verificación del tipo de documento «Acta de aprobación de póliza». Solo lectura.

-- 1. Id para las variables que lo usan
WITH tipo AS (
    SELECT t.id
    FROM parametros.tipo_parametro t
    JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
    WHERE a.codigo_abreviacion = 'GC_ARGO'
      AND t.codigo_abreviacion = 'DOCC'
      AND t.nombre = 'Documentos Contrato'
),
encontrado AS (
    SELECT p.id, p.codigo_abreviacion, p.nombre, p.activo, p.tipo_parametro_id,
           COUNT(*) OVER () AS coincidencias
    FROM parametros.parametro p
    JOIN tipo t ON t.id = p.tipo_parametro_id
    WHERE p.codigo_abreviacion = 'ACTA_APROB_POL' OR p.nombre = 'Acta de aprobación de póliza'
),
variables(repositorio, variable, orden) AS (
    VALUES
        ('gestion_contractual_mid', 'POLIZA_TIPO_DOCUMENTO_ACTA_ID', 1),
        ('gestion_contractual_mf', 'TIPO_DOCUMENTO_ID_PARAMETROS.ACTA_APROBACION_POLIZA (src/environments/environment.ts en producción, environment.development.ts en pruebas)', 2)
)
SELECT
    v.repositorio,
    v.variable,
    e.id AS parametro_id,
    e.tipo_parametro_id,
    e.codigo_abreviacion,
    e.nombre,
    e.activo,
    CASE
        WHEN NOT EXISTS (SELECT 1 FROM tipo) THEN 'TIPO_DOCC_NO_ENCONTRADO'
        WHEN e.id IS NULL THEN 'PARAMETRO_NO_ENCONTRADO'
        WHEN e.coincidencias > 1 THEN 'COINCIDENCIA_MULTIPLE'
        WHEN e.codigo_abreviacion IS DISTINCT FROM 'ACTA_APROB_POL' THEN 'CODIGO_DISTINTO'
        WHEN e.nombre IS DISTINCT FROM 'Acta de aprobación de póliza' THEN 'NOMBRE_DISTINTO'
        WHEN e.activo IS DISTINCT FROM TRUE THEN 'INACTIVO'
        ELSE 'OK'
    END AS resultado
FROM variables v
LEFT JOIN encontrado e ON TRUE
ORDER BY v.orden, e.id;

-- 2. Valores del tipo DOCC y procedencia
SELECT
    p.id AS parametro_id,
    p.codigo_abreviacion,
    p.nombre,
    p.numero_orden,
    p.activo,
    CASE
        WHEN strpos(COALESCE(p.descripcion, ''), '[Semilla: issue #447]') > 0 THEN 'MARCA_ISSUE_447'
        ELSE 'SIN_MARCA_ISSUE_447'
    END AS procedencia
FROM parametros.parametro p
JOIN parametros.tipo_parametro t ON t.id = p.tipo_parametro_id
JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
WHERE a.codigo_abreviacion = 'GC_ARGO'
  AND t.codigo_abreviacion = 'DOCC'
ORDER BY p.numero_orden, p.id;
