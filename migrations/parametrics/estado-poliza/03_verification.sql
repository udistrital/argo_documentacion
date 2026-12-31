SET client_encoding TO 'UTF8';
-- Verificación de 01_insert.sql por código, tipo y la marca [Semilla: issue #447]. Solo lectura.
WITH tipo AS (
    SELECT id, codigo_abreviacion, nombre, numero_orden, activo
    FROM parametros.tipo_parametro
    WHERE codigo_abreviacion = 'EST_POLIZA'
      AND area_tipo_id = 25
      AND descripcion LIKE '%[Semilla: issue #447]%'
),
esperado (orden, variable, codigo) AS (
    VALUES
        (1, 'POLIZA_ESTADO_POR_REGISTRAR_ACTA_ID', 'POR_REGISTRAR_ACTA'),
        (2, 'POLIZA_ESTADO_ACTA_REGISTRADA_ID', 'ACTA_REGISTRADA'),
        (3, 'POLIZA_ESTADO_EN_REVISION_JEFE_ID', 'EN_REVISION_JEFE'),
        (4, 'POLIZA_ESTADO_ACTA_APROBADA_JEFE_ID', 'ACTA_APROBADA_JEFE'),
        (5, 'POLIZA_ESTADO_EN_REVISION_SUPERVISOR_ID', 'EN_REVISION_SUPERV'),
        (6, 'POLIZA_ESTADO_RECHAZADA_ID', 'RECHAZADA')
),
estado AS (
    SELECT p.id, p.codigo_abreviacion, p.nombre, p.numero_orden, p.activo
    FROM parametros.parametro p
    JOIN tipo t ON t.id = p.tipo_parametro_id
    WHERE p.descripcion LIKE '%[Semilla: issue #447]%'
)
SELECT
    e.orden,
    e.variable,
    s.id AS id_asignado,
    e.codigo,
    s.nombre,
    s.numero_orden,
    CASE
        WHEN s.id IS NULL THEN 'NO_EXISTE'
        WHEN COUNT(*) OVER (PARTITION BY e.orden) > 1
          OR (SELECT COUNT(*) FROM tipo) > 1 THEN 'DUPLICADO'
        WHEN s.numero_orden = e.orden AND s.activo THEN 'OK'
        ELSE 'DISTINTO'
    END AS resultado
FROM esperado e
LEFT JOIN estado s ON s.codigo_abreviacion = e.codigo
UNION ALL
SELECT
    0,
    'tipo_parametro EST_POLIZA (sin variable)',
    t.id,
    'EST_POLIZA',
    t.nombre,
    t.numero_orden,
    CASE
        WHEN t.id IS NULL THEN 'NO_EXISTE'
        WHEN (SELECT COUNT(*) FROM tipo) > 1 THEN 'DUPLICADO'
        WHEN t.activo THEN 'OK'
        ELSE 'DISTINTO'
    END
FROM (VALUES (1)) AS uno(x)
LEFT JOIN tipo t ON TRUE
ORDER BY 1, 3;
