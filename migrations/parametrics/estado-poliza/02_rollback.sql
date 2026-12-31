SET client_encoding TO 'UTF8';
-- Reversión de 01_insert.sql por código, tipo y la marca [Semilla: issue #447]. Ver README.md antes de ejecutarlo.
BEGIN;

DO $$
DECLARE
    tipos   integer[];
    estados integer[];
BEGIN
    SELECT COALESCE(array_agg(id), '{}') INTO tipos
    FROM parametros.tipo_parametro
    WHERE codigo_abreviacion = 'EST_POLIZA'
      AND area_tipo_id = 25
      AND descripcion LIKE '%[Semilla: issue #447]%';

    SELECT COALESCE(array_agg(id), '{}') INTO estados
    FROM parametros.parametro
    WHERE tipo_parametro_id = ANY (tipos)
      AND codigo_abreviacion IN ('POR_REGISTRAR_ACTA', 'ACTA_REGISTRADA', 'EN_REVISION_JEFE',
                                 'ACTA_APROBADA_JEFE', 'EN_REVISION_SUPERV', 'RECHAZADA')
      AND descripcion LIKE '%[Semilla: issue #447]%';

    -- Las llaves hacia parametro y tipo_parametro son ON DELETE SET NULL: se cancela si hay referencias.
    IF EXISTS (SELECT 1 FROM parametros.parametro
               WHERE tipo_parametro_id = ANY (tipos) AND NOT id = ANY (estados)) THEN
        RAISE EXCEPTION 'Rollback cancelado: el tipo EST_POLIZA tiene parámetros que no crea 01_insert.sql.';
    END IF;
    IF EXISTS (SELECT 1 FROM parametros.parametro_periodo WHERE parametro_id = ANY (estados))
       OR EXISTS (SELECT 1 FROM parametros.parametro WHERE parametro_padre_id = ANY (estados)) THEN
        RAISE EXCEPTION 'Rollback cancelado: hay registros que referencian los estados.';
    END IF;

    DELETE FROM parametros.parametro WHERE id = ANY (estados);
    DELETE FROM parametros.tipo_parametro WHERE id = ANY (tipos);
    RAISE NOTICE 'Borrados: % tipo(s) y % estado(s).', cardinality(tipos), cardinality(estados);
END $$;

COMMIT;
