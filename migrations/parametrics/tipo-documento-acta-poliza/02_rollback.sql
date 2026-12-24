SET client_encoding TO 'UTF8';
-- Reversión del tipo de documento «Acta de aprobación de póliza». Ver README.md antes de ejecutarlo.
BEGIN;

DO $$
DECLARE
    v_count INTEGER;
    v_param_id parametros.parametro.id%TYPE;
    v_param_semilla BOOLEAN;
BEGIN
    SELECT COUNT(*)
    INTO v_count
    FROM parametros.parametro p
    JOIN parametros.tipo_parametro t ON t.id = p.tipo_parametro_id
    JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
    WHERE a.codigo_abreviacion = 'GC_ARGO'
      AND t.codigo_abreviacion = 'DOCC'
      AND (p.codigo_abreviacion = 'ACTA_APROB_POL' OR p.nombre = 'Acta de aprobación de póliza');

    IF v_count > 1 THEN
        RAISE EXCEPTION 'Rollback cancelado: hay duplicados para el código ACTA_APROB_POL o su nombre.';
    END IF;

    IF v_count = 0 THEN
        RAISE NOTICE 'El parámetro ACTA_APROB_POL no existe. No hay registros que revertir.';
        RETURN;
    END IF;

    SELECT p.id, strpos(COALESCE(p.descripcion, ''), '[Semilla: issue #447]') > 0
    INTO v_param_id, v_param_semilla
    FROM parametros.parametro p
    JOIN parametros.tipo_parametro t ON t.id = p.tipo_parametro_id
    JOIN parametros.area_tipo a ON a.id = t.area_tipo_id
    WHERE a.codigo_abreviacion = 'GC_ARGO'
      AND t.codigo_abreviacion = 'DOCC'
      AND p.codigo_abreviacion = 'ACTA_APROB_POL'
      AND p.nombre = 'Acta de aprobación de póliza';

    IF v_param_id IS NULL THEN
        RAISE EXCEPTION 'Rollback cancelado: identidad incompatible para el código ACTA_APROB_POL.';
    END IF;

    IF v_param_semilla AND (
        EXISTS (SELECT 1 FROM parametros.parametro_periodo pp WHERE pp.parametro_id = v_param_id)
        OR EXISTS (SELECT 1 FROM parametros.parametro hijo WHERE hijo.parametro_padre_id = v_param_id)
    ) THEN
        RAISE EXCEPTION 'Rollback cancelado: el parámetro ACTA_APROB_POL tiene dependencias.';
    END IF;
END $$;

DELETE FROM parametros.parametro p
USING parametros.tipo_parametro t, parametros.area_tipo a
WHERE p.tipo_parametro_id = t.id
  AND t.area_tipo_id = a.id
  AND a.codigo_abreviacion = 'GC_ARGO'
  AND t.codigo_abreviacion = 'DOCC'
  AND p.codigo_abreviacion = 'ACTA_APROB_POL'
  AND p.nombre = 'Acta de aprobación de póliza'
  AND strpos(COALESCE(p.descripcion, ''), '[Semilla: issue #447]') > 0;

COMMIT;
