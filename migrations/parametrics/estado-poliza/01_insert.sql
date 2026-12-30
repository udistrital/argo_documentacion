SET client_encoding TO 'UTF8';
-- Estados de la póliza (EST_POLIZA). Ids y valores de pruebas: ver README.md antes de usarlo en otro ambiente.
BEGIN;

INSERT INTO parametros.tipo_parametro
    (id, nombre, descripcion, codigo_abreviacion, activo, numero_orden,
     fecha_creacion, fecha_modificacion, area_tipo_id)
VALUES
    (253, 'Estados de la póliza',
     'Estados del acta de aprobación de la póliza del contrato. [Semilla: issue #447]',
     'EST_POLIZA', TRUE, 1, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 25);

INSERT INTO parametros.parametro
    (id, nombre, descripcion, codigo_abreviacion, activo, numero_orden,
     fecha_creacion, fecha_modificacion, tipo_parametro_id, parametro_padre_id)
VALUES
    (8559, 'Por registrar acta',
     'Póliza registrada; falta cargar el acta firmada por el abogado. [Semilla: issue #447]',
     'POR_REGISTRAR_ACTA', TRUE, 1, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 253, NULL),
    (8560, 'Acta registrada',
     'Acta firmada por el abogado cargada. [Semilla: issue #447]',
     'ACTA_REGISTRADA', TRUE, 2, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 253, NULL),
    (8561, 'En revisión del jefe',
     'Acta enviada al jefe para su revisión. [Semilla: issue #447]',
     'EN_REVISION_JEFE', TRUE, 3, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 253, NULL),
    (8562, 'Aprobada por el jefe',
     'Acta aprobada y firmada por el jefe. [Semilla: issue #447]',
     'ACTA_APROBADA_JEFE', TRUE, 4, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 253, NULL),
    (8563, 'En revisión del supervisor',
     'Acta en revisión del supervisor del contrato. [Semilla: issue #447]',
     'EN_REVISION_SUPERV', TRUE, 5, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 253, NULL),
    (8564, 'Aprobada por el supervisor',
     'Acta aprobada por el supervisor del contrato. [Semilla: issue #447]',
     'ACTA_APROBADA_SUPERV', TRUE, 6, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 253, NULL),
    (8565, 'Rechazada',
     'Acta rechazada con motivo; el abogado envía el acta corregida al jefe. [Semilla: issue #447]',
     'RECHAZADA', TRUE, 7, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 253, NULL);

-- Las secuencias quedan en el último id escrito o más adelante; nunca bajan.
SELECT setval('parametros.tipo_parametro_id_seq',
              GREATEST(nextval('parametros.tipo_parametro_id_seq'), 253));
SELECT setval('parametros.parametro_id_seq',
              GREATEST(nextval('parametros.parametro_id_seq'), 8565));

COMMIT;
