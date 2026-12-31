SET client_encoding TO 'UTF8';
-- Estados de la póliza (EST_POLIZA). Ejecutar una sola vez por ambiente: ver README.md.
BEGIN;

INSERT INTO parametros.tipo_parametro
    (nombre, descripcion, codigo_abreviacion, activo, numero_orden,
     fecha_creacion, fecha_modificacion, area_tipo_id)
VALUES
    ('Estados de la póliza',
     'Estados del acta de aprobación de la póliza del contrato. [Semilla: issue #447]',
     'EST_POLIZA', TRUE, 1, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 25);

-- currval: id que la secuencia acaba de asignar al tipo en esta misma sesión.
INSERT INTO parametros.parametro
    (nombre, descripcion, codigo_abreviacion, activo, numero_orden,
     fecha_creacion, fecha_modificacion, tipo_parametro_id, parametro_padre_id)
VALUES
    ('Por registrar acta',
     'Póliza registrada; falta cargar el acta firmada por el abogado. [Semilla: issue #447]',
     'POR_REGISTRAR_ACTA', TRUE, 1, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP,
     currval('parametros.tipo_parametro_id_seq'), NULL),
    ('Acta registrada',
     'Acta firmada por el abogado cargada. [Semilla: issue #447]',
     'ACTA_REGISTRADA', TRUE, 2, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP,
     currval('parametros.tipo_parametro_id_seq'), NULL),
    ('En revisión del jefe',
     'Acta enviada al jefe para su revisión. [Semilla: issue #447]',
     'EN_REVISION_JEFE', TRUE, 3, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP,
     currval('parametros.tipo_parametro_id_seq'), NULL),
    ('Aprobada por el jefe',
     'Acta aprobada y firmada por el jefe. [Semilla: issue #447]',
     'ACTA_APROBADA_JEFE', TRUE, 4, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP,
     currval('parametros.tipo_parametro_id_seq'), NULL),
    ('En revisión del supervisor',
     'Acta en revisión del supervisor del contrato. [Semilla: issue #447]',
     'EN_REVISION_SUPERV', TRUE, 5, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP,
     currval('parametros.tipo_parametro_id_seq'), NULL),
    ('Rechazada',
     'Acta rechazada con motivo; el abogado envía el acta corregida al jefe. [Semilla: issue #447]',
     'RECHAZADA', TRUE, 6, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP,
     currval('parametros.tipo_parametro_id_seq'), NULL);

COMMIT;
