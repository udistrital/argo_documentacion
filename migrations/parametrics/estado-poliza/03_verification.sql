SET client_encoding TO 'UTF8';
-- Verificación de los estados de la póliza (EST_POLIZA). Solo lectura.

-- 1. Área y tipo
SELECT
    a.id AS area_id,
    a.nombre AS area_nombre,
    a.codigo_abreviacion AS area_codigo,
    t.id AS tipo_parametro_id,
    t.nombre AS tipo_nombre,
    t.codigo_abreviacion AS tipo_codigo,
    t.activo AS tipo_activo,
    CASE
        WHEN t.id IS NULL THEN 'TIPO_NO_ENCONTRADO'
        WHEN t.codigo_abreviacion = 'EST_POLIZA' AND t.nombre = 'Estados de la póliza' THEN 'OK'
        ELSE 'TIPO_IDENTIDAD_DISTINTA'
    END AS resultado
FROM parametros.area_tipo a
LEFT JOIN parametros.tipo_parametro t
    ON t.area_tipo_id = a.id
   AND (t.codigo_abreviacion = 'EST_POLIZA' OR t.nombre = 'Estados de la póliza')
WHERE a.codigo_abreviacion = 'GC_ARGO'
ORDER BY a.id, t.id;

-- 2. Ids para las variables de gestion_contractual_mid
WITH tipos_candidatos AS (
    SELECT t.id, t.codigo_abreviacion, t.nombre
    FROM parametros.tipo_parametro t
    JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
    WHERE a.codigo_abreviacion = 'GC_ARGO'
      AND (t.codigo_abreviacion = 'EST_POLIZA' OR t.nombre = 'Estados de la póliza')
),
esperados(variable, codigo_esperado, nombre_esperado, orden_esperado) AS (
    VALUES
        ('POLIZA_ESTADO_POR_REGISTRAR_ACTA_ID', 'POR_REGISTRAR_ACTA', 'Por registrar acta', 1),
        ('POLIZA_ESTADO_ACTA_REGISTRADA_ID', 'ACTA_REGISTRADA', 'Acta registrada', 2),
        ('POLIZA_ESTADO_EN_REVISION_JEFE_ID', 'EN_REVISION_JEFE', 'En revisión del jefe', 3),
        ('POLIZA_ESTADO_ACTA_APROBADA_JEFE_ID', 'ACTA_APROBADA_JEFE', 'Aprobada por el jefe', 4),
        ('POLIZA_ESTADO_EN_REVISION_SUPERVISOR_ID', 'EN_REVISION_SUPERV', 'En revisión del supervisor', 5),
        ('POLIZA_ESTADO_ACTA_APROBADA_SUPERVISOR_ID', 'ACTA_APROBADA_SUPERV', 'Aprobada por el supervisor', 6),
        ('POLIZA_ESTADO_RECHAZADA_ID', 'RECHAZADA', 'Rechazada', 7)
)
SELECT
    e.variable,
    p.id AS parametro_id,
    e.codigo_esperado,
    p.codigo_abreviacion AS codigo_encontrado,
    p.nombre AS nombre_encontrado,
    p.numero_orden AS orden_encontrado,
    p.activo,
    COALESCE(p.coincidencias, 0) AS coincidencias,
    CASE
        WHEN NOT EXISTS (SELECT 1 FROM tipos_candidatos) THEN 'TIPO_NO_ENCONTRADO'
        WHEN NOT EXISTS (
            SELECT 1 FROM tipos_candidatos
            WHERE codigo_abreviacion = 'EST_POLIZA' AND nombre = 'Estados de la póliza'
        ) THEN 'TIPO_IDENTIDAD_DISTINTA'
        WHEN p.id IS NULL THEN 'PARAMETRO_NO_ENCONTRADO'
        WHEN p.coincidencias > 1 THEN 'COINCIDENCIA_MULTIPLE'
        WHEN p.codigo_abreviacion IS DISTINCT FROM e.codigo_esperado THEN 'CODIGO_DISTINTO'
        WHEN p.nombre IS DISTINCT FROM e.nombre_esperado THEN 'NOMBRE_DISTINTO'
        WHEN p.numero_orden IS DISTINCT FROM e.orden_esperado THEN 'ORDEN_DISTINTO'
        WHEN p.activo IS DISTINCT FROM TRUE THEN 'INACTIVO'
        ELSE 'OK'
    END AS resultado
FROM esperados e
LEFT JOIN LATERAL (
    SELECT p.id, p.codigo_abreviacion, p.nombre, p.numero_orden, p.activo,
           COUNT(*) OVER () AS coincidencias
    FROM parametros.parametro p
    JOIN tipos_candidatos t ON t.id = p.tipo_parametro_id
    WHERE p.codigo_abreviacion = e.codigo_esperado OR p.nombre = e.nombre_esperado
    ORDER BY p.id
) p ON TRUE
ORDER BY e.orden_esperado, p.id;

-- 3. Valores adicionales
SELECT p.id AS parametro_id, p.codigo_abreviacion, p.nombre, p.numero_orden, p.activo
FROM parametros.parametro p
JOIN parametros.tipo_parametro t ON t.id = p.tipo_parametro_id
JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
WHERE a.codigo_abreviacion = 'GC_ARGO'
  AND t.codigo_abreviacion = 'EST_POLIZA'
  AND t.nombre = 'Estados de la póliza'
  AND (p.codigo_abreviacion IS NULL OR p.codigo_abreviacion NOT IN (
      'POR_REGISTRAR_ACTA', 'ACTA_REGISTRADA', 'EN_REVISION_JEFE', 'ACTA_APROBADA_JEFE',
      'EN_REVISION_SUPERV', 'ACTA_APROBADA_SUPERV', 'RECHAZADA'))
ORDER BY p.numero_orden, p.id;

-- 4. Duplicados por código o nombre
SELECT 'CODIGO' AS criterio, p.codigo_abreviacion AS valor, COUNT(*) AS cantidad
FROM parametros.parametro p
JOIN parametros.tipo_parametro t ON t.id = p.tipo_parametro_id
JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
WHERE a.codigo_abreviacion = 'GC_ARGO' AND t.codigo_abreviacion = 'EST_POLIZA'
  AND p.codigo_abreviacion IS NOT NULL
GROUP BY p.codigo_abreviacion
HAVING COUNT(*) > 1
UNION ALL
SELECT 'NOMBRE', p.nombre, COUNT(*)
FROM parametros.parametro p
JOIN parametros.tipo_parametro t ON t.id = p.tipo_parametro_id
JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
WHERE a.codigo_abreviacion = 'GC_ARGO' AND t.codigo_abreviacion = 'EST_POLIZA'
GROUP BY p.nombre
HAVING COUNT(*) > 1
ORDER BY 1, 2;

-- 5. Procedencia
SELECT
    p.id AS parametro_id,
    p.codigo_abreviacion,
    p.nombre,
    CASE
        WHEN strpos(COALESCE(p.descripcion, ''), '[Semilla: issue #447]') > 0 THEN 'MARCA_ISSUE_447'
        ELSE 'SIN_MARCA_ISSUE_447'
    END AS procedencia
FROM parametros.parametro p
JOIN parametros.tipo_parametro t ON t.id = p.tipo_parametro_id
JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
WHERE a.codigo_abreviacion = 'GC_ARGO'
  AND t.codigo_abreviacion = 'EST_POLIZA'
ORDER BY p.numero_orden, p.id;
