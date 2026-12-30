SET client_encoding TO 'UTF8';
-- Verificación de 01_insert.sql por sus ids. Solo lectura.
SELECT
    e.variable,
    e.id,
    p.codigo_abreviacion,
    p.nombre,
    p.numero_orden,
    p.activo,
    CASE
        WHEN p.id IS NULL THEN 'NO_EXISTE'
        WHEN p.codigo_abreviacion = e.codigo
         AND p.tipo_parametro_id = 253
         AND p.descripcion LIKE '%[Semilla: issue #447]%' THEN 'OK'
        ELSE 'DISTINTO'
    END AS resultado
FROM (VALUES
    (1, 'POLIZA_ESTADO_POR_REGISTRAR_ACTA_ID', 8559, 'POR_REGISTRAR_ACTA'),
    (2, 'POLIZA_ESTADO_ACTA_REGISTRADA_ID', 8560, 'ACTA_REGISTRADA'),
    (3, 'POLIZA_ESTADO_EN_REVISION_JEFE_ID', 8561, 'EN_REVISION_JEFE'),
    (4, 'POLIZA_ESTADO_ACTA_APROBADA_JEFE_ID', 8562, 'ACTA_APROBADA_JEFE'),
    (5, 'POLIZA_ESTADO_EN_REVISION_SUPERVISOR_ID', 8563, 'EN_REVISION_SUPERV'),
    (6, 'POLIZA_ESTADO_ACTA_APROBADA_SUPERVISOR_ID', 8564, 'ACTA_APROBADA_SUPERV'),
    (7, 'POLIZA_ESTADO_RECHAZADA_ID', 8565, 'RECHAZADA')
) AS e(orden, variable, id, codigo)
LEFT JOIN parametros.parametro p ON p.id = e.id
UNION ALL
SELECT
    'tipo_parametro EST_POLIZA',
    253,
    t.codigo_abreviacion,
    t.nombre,
    t.numero_orden,
    t.activo,
    CASE
        WHEN t.id IS NULL THEN 'NO_EXISTE'
        WHEN t.codigo_abreviacion = 'EST_POLIZA'
         AND t.area_tipo_id = 25
         AND t.descripcion LIKE '%[Semilla: issue #447]%' THEN 'OK'
        ELSE 'DISTINTO'
    END
FROM (VALUES (253)) AS e(id)
LEFT JOIN parametros.tipo_parametro t ON t.id = e.id
ORDER BY 2;
