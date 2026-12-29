SET client_encoding TO 'UTF8';
-- Verificación de las tipologías de Orden (tipo TE). Solo lectura; sirve antes y después del cargue.

-- 0. Origen (tipologías activas de Contrato) y destinos (ORS y OCOM)
CREATE TEMP VIEW v_tipologias_origen AS
SELECT p.id, p.nombre, p.codigo_abreviacion, p.numero_orden, p.tipo_parametro_id, p.parametro_padre_id
FROM parametros.parametro p
JOIN parametros.tipo_parametro tt ON tt.id = p.tipo_parametro_id AND tt.codigo_abreviacion = 'TE'
JOIN parametros.area_tipo a ON a.id = tt.area_tipo_id AND a.codigo_abreviacion = 'GC_ARGO'
JOIN parametros.parametro k ON k.id = p.parametro_padre_id AND k.activo
JOIN parametros.tipo_parametro tk ON tk.id = k.tipo_parametro_id AND tk.codigo_abreviacion = 'CON' AND tk.area_tipo_id = a.id
JOIN parametros.parametro c ON c.id = k.parametro_padre_id AND c.codigo_abreviacion = 'CON' AND c.activo
JOIN parametros.tipo_parametro tc ON tc.id = c.tipo_parametro_id AND tc.codigo_abreviacion = 'COM' AND tc.area_tipo_id = a.id
WHERE p.activo;

CREATE TEMP VIEW v_ordenes_destino AS
SELECT k.id, k.codigo_abreviacion, k.nombre
FROM parametros.parametro k
JOIN parametros.tipo_parametro tk ON tk.id = k.tipo_parametro_id AND tk.codigo_abreviacion = 'CON'
JOIN parametros.area_tipo a ON a.id = tk.area_tipo_id AND a.codigo_abreviacion = 'GC_ARGO'
JOIN parametros.parametro o ON o.id = k.parametro_padre_id AND o.codigo_abreviacion = 'ORD' AND o.activo
WHERE k.activo AND k.codigo_abreviacion IN ('ORS', 'OCOM');

CREATE TEMP VIEW v_tipo_te AS
SELECT t.id
FROM parametros.tipo_parametro t
JOIN parametros.area_tipo a ON a.id = t.area_tipo_id AND a.codigo_abreviacion = 'GC_ARGO'
WHERE t.codigo_abreviacion = 'TE';

-- 1. Resumen por tipo de Orden: SIN_TIPOLOGIAS, FALTAN u OK
SELECT d.codigo_abreviacion AS orden,
       d.id AS padre_id,
       (SELECT COUNT(*) FROM v_tipologias_origen) AS esperadas,
       COUNT(h.id) FILTER (WHERE h.activo) AS activas,
       COUNT(h.id) FILTER (WHERE h.activo AND strpos(COALESCE(h.descripcion, ''), '[Semilla: issue #450]') > 0) AS activas_con_marca,
       COUNT(h.id) FILTER (WHERE NOT h.activo) AS inactivas,
       CASE
           WHEN COUNT(h.id) FILTER (WHERE h.activo) = 0 THEN 'SIN_TIPOLOGIAS'
           WHEN (SELECT COUNT(*) FROM v_tipologias_origen o
                 WHERE NOT EXISTS (SELECT 1 FROM parametros.parametro x
                                   WHERE x.parametro_padre_id = d.id AND x.tipo_parametro_id = o.tipo_parametro_id
                                     AND x.nombre = o.nombre AND x.activo)) > 0 THEN 'FALTAN'
           ELSE 'OK'
       END AS resultado
FROM v_ordenes_destino d
LEFT JOIN parametros.parametro h
       ON h.parametro_padre_id = d.id
      AND h.tipo_parametro_id IN (SELECT id FROM v_tipo_te)
GROUP BY d.codigo_abreviacion, d.id
ORDER BY d.codigo_abreviacion DESC;

-- 2. Detalle: cada tipología de Contrato en cada tipo de Orden
SELECT d.codigo_abreviacion AS orden,
       o.nombre,
       o.id AS origen_id,
       h.id AS copia_id,
       h.activo,
       h.codigo_abreviacion,
       h.numero_orden,
       CASE
           WHEN h.id IS NULL THEN 'FALTA'
           WHEN NOT h.activo THEN 'INACTIVA'
           WHEN strpos(COALESCE(h.descripcion, ''), '[Semilla: issue #450]') = 0 THEN 'OK_SIN_MARCA'
           ELSE 'OK'
       END AS resultado
FROM v_ordenes_destino d
CROSS JOIN v_tipologias_origen o
LEFT JOIN parametros.parametro h
       ON h.parametro_padre_id = d.id
      AND h.tipo_parametro_id = o.tipo_parametro_id
      AND h.nombre = o.nombre
ORDER BY d.codigo_abreviacion DESC, o.numero_orden, o.id, h.id;

-- 3. Tipologías de Orden que no están entre las de Contrato
SELECT d.codigo_abreviacion AS orden, h.id, h.nombre, h.activo,
       strpos(COALESCE(h.descripcion, ''), '[Semilla: issue #450]') > 0 AS con_marca
FROM v_ordenes_destino d
JOIN parametros.parametro h ON h.parametro_padre_id = d.id AND h.tipo_parametro_id IN (SELECT id FROM v_tipo_te)
WHERE NOT EXISTS (SELECT 1 FROM v_tipologias_origen o WHERE o.nombre = h.nombre)
ORDER BY d.codigo_abreviacion DESC, h.id;

-- 4. Duplicados por nombre dentro de cada tipo de Orden
SELECT d.codigo_abreviacion AS orden, h.nombre, COUNT(*) AS cantidad
FROM v_ordenes_destino d
JOIN parametros.parametro h ON h.parametro_padre_id = d.id AND h.tipo_parametro_id IN (SELECT id FROM v_tipo_te)
GROUP BY d.codigo_abreviacion, h.nombre
HAVING COUNT(*) > 1
ORDER BY 1, 2;

-- 5. Códigos repetidos en el origen (informativo: el cargue no los usa para identificar)
SELECT 'CODIGO_ABREVIACION' AS criterio, o.codigo_abreviacion AS valor, string_agg(o.nombre, ' | ' ORDER BY o.id) AS tipologias
FROM v_tipologias_origen o
GROUP BY o.codigo_abreviacion
HAVING COUNT(*) > 1
UNION ALL
SELECT 'NUMERO_ORDEN', o.numero_orden::text, string_agg(o.nombre, ' | ' ORDER BY o.id)
FROM v_tipologias_origen o
GROUP BY o.numero_orden
HAVING COUNT(*) > 1
ORDER BY 1, 2;

DROP VIEW v_tipologias_origen;
DROP VIEW v_ordenes_destino;
DROP VIEW v_tipo_te;
