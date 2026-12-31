SET client_encoding TO 'UTF8';
-- Verificación de 01_insert.sql por código, tipo y la marca [Semilla: issue #447]. Solo lectura.
WITH acta AS (
    SELECT id, nombre, activo
    FROM parametros.parametro
    WHERE codigo_abreviacion = 'ACTA_APROB_POL'
      AND tipo_parametro_id = 133
      AND descripcion LIKE '%[Semilla: issue #447]%'
)
SELECT
    e.repositorio,
    e.variable,
    a.id AS id_asignado,
    a.nombre,
    CASE
        WHEN a.id IS NULL THEN 'NO_EXISTE'
        WHEN (SELECT COUNT(*) FROM acta) > 1 THEN 'DUPLICADO'
        WHEN a.activo THEN 'OK'
        ELSE 'DISTINTO'
    END AS resultado
FROM (VALUES
    ('gestion_contractual_mid', 'POLIZA_TIPO_DOCUMENTO_ACTA_ID'),
    ('gestion_contractual_mf', 'TIPO_DOCUMENTO_ID_PARAMETROS.ACTA_APROBACION_POLIZA')
) AS e(repositorio, variable)
LEFT JOIN acta a ON TRUE
ORDER BY 1, 3;
