SET client_encoding TO 'UTF8';
-- Verificación de 01_insert.sql por su id. Solo lectura.
SELECT
    e.repositorio,
    e.variable,
    e.id,
    p.codigo_abreviacion,
    p.nombre,
    p.tipo_parametro_id,
    p.activo,
    CASE
        WHEN p.id IS NULL THEN 'NO_EXISTE'
        WHEN p.codigo_abreviacion = 'ACTA_APROB_POL'
         AND p.tipo_parametro_id = 133
         AND p.descripcion LIKE '%[Semilla: issue #447]%' THEN 'OK'
        ELSE 'DISTINTO'
    END AS resultado
FROM (VALUES
    ('gestion_contractual_mid', 'POLIZA_TIPO_DOCUMENTO_ACTA_ID', 8566),
    ('gestion_contractual_mf', 'TIPO_DOCUMENTO_ID_PARAMETROS.ACTA_APROBACION_POLIZA', 8566)
) AS e(repositorio, variable, id)
LEFT JOIN parametros.parametro p ON p.id = e.id
ORDER BY 1;
