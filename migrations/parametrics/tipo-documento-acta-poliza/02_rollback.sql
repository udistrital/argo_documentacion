SET client_encoding TO 'UTF8';
-- Reversión de 01_insert.sql por código, tipo y la marca [Semilla: issue #447]. Ver README.md antes de ejecutarlo.
BEGIN;

DO $$
DECLARE
    actas integer[];
BEGIN
    SELECT COALESCE(array_agg(id), '{}') INTO actas
    FROM parametros.parametro
    WHERE codigo_abreviacion = 'ACTA_APROB_POL'
      AND tipo_parametro_id = 133
      AND descripcion LIKE '%[Semilla: issue #447]%';

    -- Las llaves hacia parametro son ON DELETE SET NULL: se cancela si hay referencias.
    IF EXISTS (SELECT 1 FROM parametros.parametro_periodo WHERE parametro_id = ANY (actas))
       OR EXISTS (SELECT 1 FROM parametros.parametro WHERE parametro_padre_id = ANY (actas)) THEN
        RAISE EXCEPTION 'Rollback cancelado: hay registros que referencian el acta.';
    END IF;

    DELETE FROM parametros.parametro WHERE id = ANY (actas);
    RAISE NOTICE 'Borrados: % parámetro(s).', cardinality(actas);
END $$;

COMMIT;
