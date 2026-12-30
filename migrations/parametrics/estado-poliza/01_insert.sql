SET client_encoding TO 'UTF8';
-- Estados de la póliza (EST_POLIZA), área GC_ARGO. Ver README.md.
BEGIN;

DO $$
BEGIN
    IF (SELECT COUNT(*) FROM parametros.area_tipo a WHERE a.codigo_abreviacion = 'GC_ARGO') <> 1 THEN
        RAISE EXCEPTION 'Se esperaba exactamente un área con código GC_ARGO; revise parametros.area_tipo.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM parametros.tipo_parametro t
        JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
        WHERE a.codigo_abreviacion = 'GC_ARGO'
          AND (
              (t.codigo_abreviacion = 'EST_POLIZA' AND t.nombre IS DISTINCT FROM 'Estados de la póliza')
              OR
              (t.nombre = 'Estados de la póliza' AND t.codigo_abreviacion IS DISTINCT FROM 'EST_POLIZA')
          )
    ) THEN
        RAISE EXCEPTION 'Conflicto de identidad para el tipo %, código % en el área GC_ARGO.',
            'Estados de la póliza', 'EST_POLIZA';
    END IF;

    IF (
        SELECT COUNT(*)
        FROM parametros.tipo_parametro t
        JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
        WHERE a.codigo_abreviacion = 'GC_ARGO'
          AND (t.codigo_abreviacion = 'EST_POLIZA' OR t.nombre = 'Estados de la póliza')
    ) > 1 THEN
        RAISE EXCEPTION 'Hay varios tipos con el nombre % o código % en el área GC_ARGO.',
            'Estados de la póliza', 'EST_POLIZA';
    END IF;
END $$;

INSERT INTO parametros.tipo_parametro
    (nombre, descripcion, codigo_abreviacion, activo, numero_orden,
     fecha_creacion, fecha_modificacion, area_tipo_id)
SELECT 'Estados de la póliza',
       'Estados del acta de aprobación de la póliza del contrato. [Semilla: issue #447]',
       'EST_POLIZA',
       TRUE,
       COALESCE((SELECT MAX(t.numero_orden)
                 FROM parametros.tipo_parametro t
                 WHERE t.area_tipo_id = a.id), 0) + 1,
       CURRENT_TIMESTAMP,
       CURRENT_TIMESTAMP,
       a.id
FROM parametros.area_tipo a
WHERE a.codigo_abreviacion = 'GC_ARGO'
  AND NOT EXISTS (
      SELECT 1 FROM parametros.tipo_parametro t
      WHERE t.area_tipo_id = a.id
        AND (t.codigo_abreviacion = 'EST_POLIZA' OR t.nombre = 'Estados de la póliza')
  );

INSERT INTO parametros.parametro
    (nombre, descripcion, codigo_abreviacion, activo, numero_orden,
     fecha_creacion, fecha_modificacion, tipo_parametro_id, parametro_padre_id)
SELECT v.nombre,
       v.descripcion || ' [Semilla: issue #447]',
       v.codigo_abreviacion,
       TRUE,
       v.numero_orden,
       CURRENT_TIMESTAMP,
       CURRENT_TIMESTAMP,
       t.id,
       NULL
FROM (VALUES
    ('POR_REGISTRAR_ACTA', 'Por registrar acta', 'Póliza registrada; falta cargar el acta firmada por el abogado.', 1),
    ('ACTA_REGISTRADA', 'Acta registrada', 'Acta firmada por el abogado cargada.', 2),
    ('EN_REVISION_JEFE', 'En revisión del jefe', 'Acta enviada al jefe para su revisión.', 3),
    ('ACTA_APROBADA_JEFE', 'Aprobada por el jefe', 'Acta aprobada y firmada por el jefe.', 4),
    ('EN_REVISION_SUPERV', 'En revisión del supervisor', 'Acta en revisión del supervisor del contrato.', 5),
    ('ACTA_APROBADA_SUPERV', 'Aprobada por el supervisor', 'Acta aprobada por el supervisor del contrato.', 6),
    ('RECHAZADA', 'Rechazada', 'Acta rechazada con motivo; el abogado envía el acta corregida al jefe.', 7)
) AS v(codigo_abreviacion, nombre, descripcion, numero_orden)
JOIN parametros.area_tipo a ON a.codigo_abreviacion = 'GC_ARGO'
JOIN parametros.tipo_parametro t
  ON t.area_tipo_id = a.id
 AND t.codigo_abreviacion = 'EST_POLIZA'
WHERE NOT EXISTS (
    SELECT 1 FROM parametros.parametro p
    WHERE p.tipo_parametro_id = t.id
      AND (p.codigo_abreviacion = v.codigo_abreviacion OR p.nombre = v.nombre)
)
ORDER BY v.numero_orden;

COMMIT;
