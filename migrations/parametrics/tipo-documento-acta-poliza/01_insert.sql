SET client_encoding TO 'UTF8';
-- «Acta de aprobación de póliza» en el tipo 133 (DOCC). Id y valores de pruebas: ver README.md antes de usarlo en otro ambiente.
BEGIN;

INSERT INTO parametros.parametro
    (id, nombre, descripcion, codigo_abreviacion, activo, numero_orden,
     fecha_creacion, fecha_modificacion, tipo_parametro_id, parametro_padre_id)
VALUES
    (8566, 'Acta de aprobación de póliza',
     'Acta de aprobación de la póliza del contrato. [Semilla: issue #447]',
     'ACTA_APROB_POL', TRUE, 1, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 133, NULL);

-- La secuencia queda en el id escrito o más adelante; nunca baja.
SELECT setval('parametros.parametro_id_seq',
              GREATEST(nextval('parametros.parametro_id_seq'), 8566));

COMMIT;
