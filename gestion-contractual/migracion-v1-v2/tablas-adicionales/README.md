# Tablas adicionales para la migración ARGO v1 → modelo v2 (#421)

Diseño de las tablas que conservan la trazabilidad y la información de ARGO v1 que no tiene lugar en el modelo v2 de gestión contractual. **Propuesta: no ejecuta cambios en ninguna base de datos.** El DDL se validó solo en un contenedor local `postgres:14`.

**En cifras:** 17 tablas de ARGO v1 comparadas, 170 columnas: 119 con destino en v2 (37 directo, 56 con transformación, 26 vía Parámetros), 32 sin destino, 14 descartables y 5 por confirmar. Ver `tablas-v1-sin-destino.md`.

**Estado:** pendiente de validación funcional (analista) y técnica (LT y DBA). Los tipos de ARGO v1 son provisionales hasta tener el `pg_dump --schema-only`.

## Propuesta en una tabla

Esquema `migracion` (propuesto), en la misma BD que `gestion_contractual`.

| Tabla | Qué conserva | Origen | Destino |
|---|---|---|---|
| `lote_migracion` | Cada ejecución de la carga (ensayo o definitiva) | Scripts de carga | Auditoría y reversión por lote |
| `correspondencia` | Llave v1 ↔ `id` v2 de cada fila migrada | PK v1 (en contrato: `numero_contrato\|vigencia`) | Las 14 tablas v2 |
| `homologacion` | Valor v1 → id en Parámetros CRUD u OIKOS | `argo.parametros`, `estado_contrato`, `tipo_contrato`, textos de sede y dependencia… | 26 columnas `*_id` de v2 y los `*_legado_id` de sede y dependencia |
| `registro_legado` | Fila v1 completa (`jsonb`) de lo que no tiene destino, con motivo | `lugar_ejecucion`, maestros, filas adicionales, columnas sin destino, truncados, huérfanos | Consulta y auditoría |

### Trazabilidad: por qué una tabla de correspondencia

| Criterio | `correspondencia` (propuesta) | Columnas `*_legado` en las tablas v2 |
|---|---|---|
| Cambia el modelo v2 acordado | No | Sí: unas 13 tablas, modelos del CRUD, DBML, swagger y DDL ya entregado al DBA |
| PK compuesta de v1 y casos 1:N o N:1 | Sí | Solo con más columnas |
| Contratos nuevos | No les afecta | Columnas nulas para siempre |
| Consulta | Join al esquema `migracion` | Directa |

Las columnas `*_legado` que v2 ya tiene (`usuario_legado`, `sede_legado`, `cargo_legado`, `ordenador_argo_id`…) se usan tal como están.

## Archivos

| Archivo | Contenido |
|---|---|
| `modelo-migracion.dbml` | Modelo en DBML (fuente para dbdiagram.io). Idéntico al DDL |
| `ddl/tablas-adicionales.sql` | DDL propuesto con `COMMENT ON`. Las FK hacia `gestion_contractual` van en un bloque condicionado al final |
| `diccionario-datos.md` | Tabla, columna, tipo, nulo, default, restricción, descripción y origen en ARGO v1 |
| `tablas-v1-sin-destino.md` | **Listado de las tablas de ARGO v1 que no pasan completas a v2**, con su destino propuesto, y las que sí pasan |
| `matriz-correspondencia.md` | Columna a columna, 17 tablas v1 → v2: tipos, regla y clase (DIRECTO, TRANSF, PARAM, SIN CORR, DESCARTABLE, POR CONFIRMAR) |
| `reglas-migracion.md` | Orden de carga, transformaciones, nulos, duplicados, huérfanos, trazabilidad, decisiones para el LT, nota de datos personales para el DBA, fuera de alcance |
| `alternativa-tablas-tipadas.md` | Alternativa sin implementar: tablas tipadas en lugar de `jsonb` |
| `scripts/validar-local.sh` | Validación en Docker `postgres:14` (genera `evidencias/01`–`04`) |
| `scripts/lineamientos.sql`, `scripts/describe.sql`, `scripts/pruebas-restricciones.sql` | Chequeo de lineamientos, catálogo normalizado y pruebas de restricciones |
| `scripts/genera_diccionario.py`, `scripts/genera_diagrama.py` | Regeneran el diccionario y el diagrama desde el DDL |
| `evidencias/` | Salidas y pantallazos de la validación local y diagrama |

## Validación local

```bash
git -C <gestion_contractual_crud> show origin/develop:database/gestion_contractual.sql > /tmp/gc_v2.sql
scripts/validar-local.sh /tmp/gc_v2.sql <ruta>/node_modules/.bin/dbml2sql   # @dbml/cli 11.1.0
```

| Evidencia | Resultado |
|---|---|
| `01-ddl-postgres14` | DDL v2 de develop (14 tablas) + DDL de migración (4 tablas) cargan sin errores en PostgreSQL 14.24. Sin `gestion_contractual` en la BD, el bloque condicionado no crea las FK y deja un NOTICE |
| `02-lineamientos` | 15 de 15 controles OK; desviaciones declaradas listadas aparte |
| `03-dbml-vs-ddl` | 119 líneas de catálogo comparadas, 0 diferencias (normalizaciones documentadas en la evidencia) |
| `04-pruebas-restricciones` | 9 de 9 casos inválidos rechazados (CHECK, UNIQUE, FK y NOT NULL) |
| `05-diagrama-tablas-adicionales` | Diagrama ER |

## Fuentes

| Fuente | Versión |
|---|---|
| Modelo v2 | `udistrital/gestion_contractual_crud`, develop `4bb8dd1`, `database/gestion_contractual.sql` (sin cambios desde `7a988cf`, 18/11/2026) |
| ARGO v1, columnas | Diagrama del LT en udistrital/argo_documentacion#356 (comentario 5875470579) |
| ARGO v1, tipos Go | `udistrital/administrativa_amazon_api@31529276` `models/*.go` (esquemas `argo`, `agora`, `administrativa`) |
| Antecedente | udistrital/argo_documentacion#396: scripts v3 (migran el modelo NestJS, no ARGO v1) y comparación de longitudes |

## Pendientes

1. **Origen de la migración** (LT): ARGO v1 en producción o el modelo NestJS de la #396. En la #389 se indicó que no habría migración.
2. `pg_dump --schema-only` de las tablas de contratación de ARGO v1 y conteo de filas (DBA), para cerrar los tipos provisionales de la matriz.
3. Decisiones del LT: módulos que entran (novedades), `jsonb` o tablas tipadas, esquema y BD, tablas permanentes, usuario técnico para `usuario_id`, `amparo_id` nulo (opciones A/B).
4. Preguntas para el analista: `numero_contrato` v1 → `consecutivo_elaboracion` o `numero_contrato`; destino de `ordenador_gasto`; significado del `estado` booleano.
5. Validación funcional (analista) y técnica (LT y DBA).
