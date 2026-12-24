SET client_encoding TO 'UTF8';
-- Tipo de documento «Acta de aprobación de póliza» en Documentos Contrato (DOCC), área GC_ARGO. Ver README.md.
BEGIN;

DO $$
BEGIN
    IF (
        SELECT COUNT(*)
        FROM parametros.tipo_parametro t
        JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
        WHERE a.codigo_abreviacion = 'GC_ARGO'
          AND t.codigo_abreviacion = 'DOCC'
          AND t.nombre = 'Documentos Contrato'
    ) <> 1 THEN
        RAISE EXCEPTION 'Se esperaba exactamente un tipo DOCC «Documentos Contrato» en el área GC_ARGO.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM parametros.parametro p
        JOIN parametros.tipo_parametro t ON t.id = p.tipo_parametro_id
        JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
        WHERE a.codigo_abreviacion = 'GC_ARGO'
          AND t.codigo_abreviacion = 'DOCC'
          AND (
              (p.codigo_abreviacion = 'ACTA_APROB_POL' AND p.nombre IS DISTINCT FROM 'Acta de aprobación de póliza')
              OR
              (p.nombre = 'Acta de aprobación de póliza' AND p.codigo_abreviacion IS DISTINCT FROM 'ACTA_APROB_POL')
          )
    ) THEN
        RAISE EXCEPTION 'Conflicto de identidad para el parámetro %, código % en el tipo DOCC.',
            'Acta de aprobación de póliza', 'ACTA_APROB_POL';
    END IF;
END $$;

INSERT INTO parametros.parametro
    (nombre, descripcion, codigo_abreviacion, activo, numero_orden,
     fecha_creacion, fecha_modificacion, tipo_parametro_id, parametro_padre_id)
SELECT 'Acta de aprobación de póliza',
       'Acta de aprobación de la póliza del contrato. [Semilla: issue #447]',
       'ACTA_APROB_POL',
       TRUE,
       COALESCE((SELECT MAX(p.numero_orden)
                 FROM parametros.parametro p
                 WHERE p.tipo_parametro_id = t.id), 0) + 1,
       CURRENT_TIMESTAMP,
       CURRENT_TIMESTAMP,
       t.id,
       NULL
FROM parametros.tipo_parametro t
JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
WHERE a.codigo_abreviacion = 'GC_ARGO'
  AND t.codigo_abreviacion = 'DOCC'
  AND t.nombre = 'Documentos Contrato'
  AND NOT EXISTS (
      SELECT 1 FROM parametros.parametro p
      WHERE p.tipo_parametro_id = t.id
        AND (p.codigo_abreviacion = 'ACTA_APROB_POL' OR p.nombre = 'Acta de aprobación de póliza')
  );

COMMIT;
