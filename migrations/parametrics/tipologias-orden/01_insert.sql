SET client_encoding TO 'UTF8';
-- Tipologías de Orden de Servicio y Orden de Compra (tipo TE), copiadas de las de Contrato. Ver README.md.
BEGIN;

-- Tipos de Contrato (hijos del compromiso CON) y tipos de Orden destino (ORS y OCOM, hijos de ORD).
CREATE TEMP TABLE tipos_contrato ON COMMIT DROP AS
SELECT k.id
FROM parametros.parametro k
JOIN parametros.tipo_parametro tk ON tk.id = k.tipo_parametro_id AND tk.codigo_abreviacion = 'CON'
JOIN parametros.area_tipo a ON a.id = tk.area_tipo_id AND a.codigo_abreviacion = 'GC_ARGO'
JOIN parametros.parametro c ON c.id = k.parametro_padre_id AND c.codigo_abreviacion = 'CON' AND c.activo
JOIN parametros.tipo_parametro tc ON tc.id = c.tipo_parametro_id AND tc.codigo_abreviacion = 'COM' AND tc.area_tipo_id = a.id
WHERE k.activo;

CREATE TEMP TABLE ordenes_destino ON COMMIT DROP AS
SELECT k.id, k.codigo_abreviacion
FROM parametros.parametro k
JOIN parametros.tipo_parametro tk ON tk.id = k.tipo_parametro_id AND tk.codigo_abreviacion = 'CON'
JOIN parametros.area_tipo a ON a.id = tk.area_tipo_id AND a.codigo_abreviacion = 'GC_ARGO'
JOIN parametros.parametro o ON o.id = k.parametro_padre_id AND o.codigo_abreviacion = 'ORD' AND o.activo
JOIN parametros.tipo_parametro tc ON tc.id = o.tipo_parametro_id AND tc.codigo_abreviacion = 'COM' AND tc.area_tipo_id = a.id
WHERE k.activo AND k.codigo_abreviacion IN ('ORS', 'OCOM');

CREATE TEMP TABLE tipologias_origen ON COMMIT DROP AS
SELECT p.id, p.nombre, p.descripcion, p.codigo_abreviacion, p.numero_orden, p.tipo_parametro_id
FROM parametros.parametro p
JOIN parametros.tipo_parametro tt ON tt.id = p.tipo_parametro_id AND tt.codigo_abreviacion = 'TE'
JOIN parametros.area_tipo a ON a.id = tt.area_tipo_id AND a.codigo_abreviacion = 'GC_ARGO'
WHERE p.activo AND p.parametro_padre_id IN (SELECT id FROM tipos_contrato);

DO $$
DECLARE
    repetidos text;
    largas text;
BEGIN
    IF (SELECT COUNT(*) FROM parametros.area_tipo WHERE codigo_abreviacion = 'GC_ARGO') <> 1 THEN
        RAISE EXCEPTION 'Se esperaba exactamente un área con código GC_ARGO.';
    END IF;

    IF (SELECT COUNT(*) FROM parametros.tipo_parametro t
        JOIN parametros.area_tipo a ON a.id = t.area_tipo_id AND a.codigo_abreviacion = 'GC_ARGO'
        WHERE t.codigo_abreviacion IN ('COM', 'CON', 'TE')) <> 3 THEN
        RAISE EXCEPTION 'Se esperaba un tipo de parámetro por código COM, CON y TE en el área GC_ARGO.';
    END IF;

    IF (SELECT COUNT(*) FROM ordenes_destino WHERE codigo_abreviacion = 'ORS') <> 1
       OR (SELECT COUNT(*) FROM ordenes_destino WHERE codigo_abreviacion = 'OCOM') <> 1 THEN
        RAISE EXCEPTION 'Se esperaba un tipo de Orden activo con código ORS y uno con código OCOM.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM tipologias_origen) THEN
        RAISE EXCEPTION 'No hay tipologías activas de Contrato para copiar.';
    END IF;

    SELECT string_agg(DISTINCT o.nombre, ', ') INTO repetidos
    FROM tipologias_origen o
    WHERE (SELECT COUNT(*) FROM tipologias_origen x WHERE x.nombre = o.nombre) > 1;
    IF repetidos IS NOT NULL THEN
        RAISE EXCEPTION 'Nombres repetidos entre las tipologías de Contrato: %', repetidos;
    END IF;

    SELECT string_agg(o.nombre, ', ') INTO largas
    FROM tipologias_origen o
    WHERE length(COALESCE(o.descripcion, o.nombre) || ' [Semilla: issue #450]') > 100;
    IF largas IS NOT NULL THEN
        RAISE EXCEPTION 'La descripción con la marca supera 100 caracteres: %', largas;
    END IF;
END $$;

-- Reactiva las copias con marca que un rollback dejó inactivas.
UPDATE parametros.parametro h
SET activo = TRUE,
    fecha_modificacion = CURRENT_TIMESTAMP
FROM ordenes_destino d, tipologias_origen o
WHERE h.parametro_padre_id = d.id
  AND h.tipo_parametro_id = o.tipo_parametro_id
  AND h.nombre = o.nombre
  AND NOT h.activo
  AND strpos(COALESCE(h.descripcion, ''), '[Semilla: issue #450]') > 0;

-- Copia las que faltan; un nombre que ya cuelga del tipo de Orden, con o sin marca, no se repite.
INSERT INTO parametros.parametro
    (nombre, descripcion, codigo_abreviacion, activo, numero_orden,
     fecha_creacion, fecha_modificacion, tipo_parametro_id, parametro_padre_id)
SELECT o.nombre,
       COALESCE(o.descripcion, o.nombre) || ' [Semilla: issue #450]',
       o.codigo_abreviacion,
       TRUE,
       o.numero_orden,
       CURRENT_TIMESTAMP,
       CURRENT_TIMESTAMP,
       o.tipo_parametro_id,
       d.id
FROM ordenes_destino d
CROSS JOIN tipologias_origen o
WHERE NOT EXISTS (
    SELECT 1 FROM parametros.parametro h
    WHERE h.parametro_padre_id = d.id
      AND h.tipo_parametro_id = o.tipo_parametro_id
      AND h.nombre = o.nombre
)
ORDER BY d.codigo_abreviacion DESC, o.numero_orden, o.id;

COMMIT;
