SET client_encoding TO 'UTF8';
-- Reversión de 01_insert.sql por sus ids. Ver README.md antes de ejecutarlo.
BEGIN;

-- Las llaves de parametro_periodo y parametro_padre_id son ON DELETE SET NULL: se cancela si hay referencias.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM parametros.parametro_periodo
               WHERE parametro_id BETWEEN 8559 AND 8565)
       OR EXISTS (SELECT 1 FROM parametros.parametro
                  WHERE parametro_padre_id BETWEEN 8559 AND 8565) THEN
        RAISE EXCEPTION 'Rollback cancelado: hay registros que referencian los ids 8559 a 8565.';
    END IF;
END $$;

DELETE FROM parametros.parametro
WHERE id IN (8559, 8560, 8561, 8562, 8563, 8564, 8565)
  AND tipo_parametro_id = 253
  AND descripcion LIKE '%[Semilla: issue #447]%';

DELETE FROM parametros.tipo_parametro
WHERE id = 253
  AND area_tipo_id = 25
  AND descripcion LIKE '%[Semilla: issue #447]%';

COMMIT;
