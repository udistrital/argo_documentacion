SET client_encoding TO 'UTF8';
-- Reversión de 01_insert.sql por su id. Ver README.md antes de ejecutarlo.
BEGIN;

-- Las llaves de parametro_periodo y parametro_padre_id son ON DELETE SET NULL: se cancela si hay referencias.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM parametros.parametro_periodo WHERE parametro_id = 8566)
       OR EXISTS (SELECT 1 FROM parametros.parametro WHERE parametro_padre_id = 8566) THEN
        RAISE EXCEPTION 'Rollback cancelado: hay registros que referencian el id 8566.';
    END IF;
END $$;

DELETE FROM parametros.parametro
WHERE id = 8566
  AND tipo_parametro_id = 133
  AND descripcion LIKE '%[Semilla: issue #447]%';

COMMIT;
