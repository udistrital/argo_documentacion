# Alternativa documentada (no implementada): tablas tipadas en lugar de `jsonb`

Aplica solo si el LT decide que la información sin correspondencia debe poder **consultarse desde v2** (pantallas, minuta o reportes) y no solo para auditoría. No hay DDL de esta alternativa.

## Qué cambia

- La información de las 14 filas `SIN CORR` de la matriz pasa de `migracion_registro_legado.datos_origen` (`jsonb`) a columnas tipadas.
- Para consultarla desde v2, estas tablas irían en el esquema `gestion_contractual` y necesitarían modelos y endpoints en `gestion_contractual_crud`. Eso amplía el modelo v2 acordado.
- `migracion_registro_legado` se mantiene para huérfanos, duplicados, truncados y redondeos.

## Tablas que harían falta

| Tabla tipada | Filas `SIN CORR` que cubre (matriz) | Columnas (tipos según el `pg_dump`) | Relación |
|---|---|---|---|
| `lugar_ejecucion_legado` | §1 `contrato_general.lugar_ejecucion`; §13 `lugar_ejecucion` (id, direccion, sede, dependencia, ciudad) | `direccion`, `sede`, `dependencia`, `ciudad_id` | N:1 con `contrato_general` |
| `contrato_general_legado` | §1 `numero_constancia`, `clausulas_contractuales`, `numero_solicitud_necesidad` | `numero_constancia`, `clausulas_contractuales`, `numero_solicitud_necesidad` | 1:1 con `contrato_general` (UNIQUE) |
| `contrato_suscrito_legado` | §2 `contrato_suscrito.fecha_registro`, `usuario` (y el histórico de filas adicionales) | `numero_contrato_suscrito`, `fecha_suscripcion`, `fecha_registro`, `usuario` | N:1 con `contrato_general` |
| `supervisor_legado` | §4 `supervisor_contrato` v1: `id`, `nombre`, `tipo`, `estado`, `fecha_inicio`, `fecha_fin` | `nombre`, `documento`, `tipo`, `estado_legado`, `fecha_inicio`, `fecha_fin` | Maestro; se enlaza con `supervisor_contrato` v2 por `migracion_correspondencia` |
| `ordenador_legado` | §5 `ordenadores` (`nombre_ordenador`, `rol_ordenador`, `id_ciudad`, `fecha_inicio`, `fecha_fin`, `estado`) y `ordenador_gasto` (`id_ordenador`, `nombre_ordenador`, `correo_ordenador`, `estado`) | `ordenador_sicapital_id`, `nombre`, `rol`, `ciudad_id`, `correo`, `fecha_inicio`, `fecha_fin`, `estado_legado` | Maestro; `ordenador_contrato.ordenador_argo_id` apunta a su id de v1 |
| `amparo_poliza_legado` | §10 `amparo_contrato.vigencia` (texto) | `vigencia_texto` | 1:1 con `amparo_poliza` |
| `especificacion_tecnica_legado` | §15 `puc`, `catalogo`, `unidad`, `iva` (solo si entra el módulo de necesidades) | `puc`, `catalogo_id`, `unidad`, `iva` | 1:1 con `especificacion_tecnica` |

Todas llevarían `id` serial, `activo`, `fecha_creacion` y `fecha_modificacion`, y las restricciones e índices del lineamiento.

## Comparación

| Criterio | `jsonb` en `migracion_registro_legado` (propuesta) | Tablas tipadas |
|---|---|---|
| Tablas nuevas | 1 genérica | 7 |
| Depende de los tipos exactos de v1 | No | Sí: requiere el `pg_dump` antes del DDL |
| Consultable desde v2 | Solo por SQL, para auditoría | Sí, con endpoints nuevos en el CRUD |
| Cambia el modelo v2 acordado | No | Sí, si van en `gestion_contractual` |
| Datos personales | Permanentes (nota para el DBA) | Igual, y además expuestos por la API |
