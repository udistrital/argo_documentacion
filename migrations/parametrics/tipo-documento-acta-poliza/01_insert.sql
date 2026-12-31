SET client_encoding TO 'UTF8';
-- «Acta de aprobación de póliza» en el tipo 133 (DOCC). Ejecutar una sola vez por ambiente: ver README.md.
BEGIN;

INSERT INTO parametros.parametro
    (nombre, descripcion, codigo_abreviacion, activo, numero_orden,
     fecha_creacion, fecha_modificacion, tipo_parametro_id, parametro_padre_id)
VALUES
    ('Acta de aprobación de póliza',
     'Acta de aprobación de la póliza del contrato. [Semilla: issue #447]',
     'ACTA_APROB_POL', TRUE, 1, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 133, NULL);

COMMIT;
