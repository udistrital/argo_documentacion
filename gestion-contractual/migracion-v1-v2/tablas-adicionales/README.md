# Tablas adicionales para la migración ARGO v1 → modelo v2 (#421)

Qué información de ARGO v1 no tiene lugar en el modelo v2 de gestión contractual y dónde se guarda para no perderla. **Propuesta: no ejecuta cambios en ninguna base de datos.** El DDL se validó solo en un contenedor local `postgres:14`.

**En cifras:** 17 tablas de ARGO v1 comparadas, 170 columnas: 119 con destino en v2 (37 directo, 56 con transformación, 26 vía Parámetros), 32 sin destino, 14 descartables y 5 por confirmar.

**Estado:** origen confirmado por el LT: ARGO v1, con el ambiente de pruebas de v1 como referencia de estructura (igual a producción); el modelo NestJS anterior queda descartado. El diseño de las tablas está completo; falta la validación del LT. Lo que sigue abierto son reglas de carga, no tablas, y pasa a la etapa de scripts de carga (sección 3).

**Cómo se ejecuta la migración:** no habrá copia de datos de producción. Se arma y se prueba en el ambiente de pruebas, y el equipo de infraestructura la ejecuta en producción. Se trabajará entre comienzos y mediados de enero de 2027, con el equipo del profe Jorge (calidad de datos).

**Resumen para el DBA** (una página: qué pasa con cada tabla de v1, las tablas de apoyo y lo que decide el DBA): [`resumen-para-dba.md`](resumen-para-dba.md) · [`resumen-para-dba.xlsx`](resumen-para-dba.xlsx).

## 1. Tablas de v1 que no pasan completas

El listado completo, con el destino propuesto de cada una y las tablas que sí pasan completas, está en **[`tablas-v1-sin-destino.md`](tablas-v1-sin-destino.md)**. En resumen:

| Tabla v1 | Columnas sin destino | Destino propuesto |
|---|---|---|
| `lugar_ejecucion` | 5 de 5 | `migracion_registro_legado` (ya no se usa en el formulario de registro) |
| `ordenadores` (desconectada en v1) | 6 de 11 | `migracion_registro_legado` |
| `ordenador_gasto` | 4 de 4 | `migracion_registro_legado` |
| `supervisor_contrato` (maestro v1) | 6 de 12 | `migracion_registro_legado` |
| `contrato_general` | 4 de 45 | `migracion_registro_legado` |
| `contrato_suscrito` | 2 de 7 | `migracion_registro_legado` |
| `amparo_contrato` | 1 de 6 | `migracion_registro_legado` |
| `convenio` | 11 descartables de 14 | Se descarta (por confirmar) |
| `especificacion_tecnica` | 4 de 7 | Módulo fuera de alcance |

**Novedades** (`adicion`, `reduccion`, `suspension`, `cesion`, `contrato_cancelado` y demás): son postcontractuales y quedan fuera del modelo v2 por ahora (LT, 02/12). En la migración sus filas van completas a `migracion_registro_legado`. Se validan después con el área funcional y con producción.

## 2. Tablas de apoyo a la migración

Van en el mismo esquema del modelo (`gestion_contractual`), con el prefijo `migracion_` para distinguirlas de las tablas de negocio. Guardan **solo** lo que no cabe en v2, no todo v1.

| Tabla | Para qué sirve | Ejemplo (ficticio) |
|---|---|---|
| `migracion_correspondencia` | Relaciona cada registro de v1 con su id en v2. **La mínima indispensable** | El contrato 123 de 2023 de v1 ahora es el id 45 en `contrato_general` |
| `migracion_registro_legado` | Guarda la fila de v1 que no cabe en v2, ligada al contrato v2 | El lugar de ejecución "Cra 7 # 40-53" del contrato 45 |
| `migracion_homologacion` | Traduce los códigos de v1 a los parámetros de v2 | El tipo de contrato 3 de v1 corresponde a un parámetro del tipo 112 (Contrato) en v2 |
| `migracion_lote` | Registra cada ejecución de la carga | "ensayo-01", fecha, usuario y estado |

Diagrama: [`evidencias/05-diagrama-tablas-adicionales.png`](evidencias/05-diagrama-tablas-adicionales.png).

Las columnas `*_legado` que v2 ya tiene (`usuario_legado`, `sede_legado`, `cargo_legado`, `ordenador_argo_id`…) se usan tal como están. No se agregan columnas nuevas a las tablas del modelo v2.

## 3. Para la etapa de scripts de carga

Estos puntos no cambian las tablas: definen cómo se cargan los datos. Se resuelven en la etapa de scripts de carga (enero de 2027), con el DBA y el equipo del profe Jorge. Detalle en `reglas-migracion.md` §6.

| Punto | Contexto | Quién |
|---|---|---|
| `numero_contrato` de v1 | ¿Va a `consecutivo_elaboracion` o a `numero_contrato` en v2? En v1 el número oficial parece ser `contrato_suscrito.numero_contrato_suscrito` | Analista |
| `ordenador_gasto` de v1 | Es texto: ¿guarda el nombre del ordenador, su documento o el id de otra tabla? De eso depende cómo se llena `ordenador_contrato` | Analista |
| `estado` (sí/no) de v1 | ¿Significa lo mismo que `activo`, o tiene otro significado de negocio? Si es otro, no se pasa directo a `activo` | Analista |
| Amparos de v1 sin tipo | En v2 el tipo es obligatorio. Dos caminos: no cargarlos y dejarlos en `migracion_registro_legado` (la póliza queda con menos amparos), o cargarlos con un tipo nuevo "Sin clasificar" en Parámetros (se vería en pantallas y en la minuta) | LT |
| Formato de lo que no cabe en v2 | JSON en `migracion_registro_legado` o tablas propias (`alternativa-tablas-tipadas.md`) | DBA |
| Permanencia y retención | Propuesta: dejar las tablas `migracion_*` con un plazo de retención, porque tienen datos personales de v1 | DBA |
| Usuario técnico | Propuesta: id de un usuario "migración" donde v2 exige `usuario_id`; el login de v1 queda en `migracion_registro_legado` | DBA |
| Permisos | Propuesta: la aplicación sin acceso a las tablas `migracion_*`; escritura solo para quien ejecuta la migración; lectura para auditoría | DBA |
| Estructura real de v1 | `pg_dump --schema-only` del ambiente de pruebas de v1 (solo estructura, sin datos) para fijar tipos y longitudes y ver dónde se cortarían datos o fallarían registros | Equipo de la migración |
| Órdenes de compra y necesidades | Confirmar con el LT si entran a la migración. Mientras tanto, sus datos se guardan completos en `migracion_registro_legado`, como las novedades | LT |

## Archivos

| Archivo | Contenido |
|---|---|
| `resumen-para-dba.md`, `resumen-para-dba.xlsx` | Resumen de una página para el DBA: destino de cada tabla de v1, tablas de apoyo y decisiones del DBA (el Excel trae una fila por tabla, con filtros) |
| `tablas-v1-sin-destino.md` | **Listado de las tablas de ARGO v1 que no pasan completas a v2**, con su destino propuesto, y las que sí pasan |
| `matriz-correspondencia.md` | Columna a columna, 17 tablas v1 → v2: tipos, regla y clase (DIRECTO, TRANSF, PARAM, SIN CORR, DESCARTABLE, POR CONFIRMAR) |
| `modelo-migracion.dbml` | Modelo en DBML (fuente para dbdiagram.io). Idéntico al DDL |
| `ddl/tablas-adicionales.sql` | DDL propuesto con `COMMENT ON`. Se ejecuta después de `gestion_contractual.sql`, en una sola transacción |
| `diccionario-datos.md` | Tabla, columna, tipo, nulo, default, restricción, descripción y origen en ARGO v1; columnas que cubre cada restricción única |
| `reglas-migracion.md` | Orden de carga, transformaciones, nulos, duplicados, huérfanos, trazabilidad, decisiones para el LT, recomendación de permisos y datos personales para el DBA, fuera de alcance |
| `alternativa-tablas-tipadas.md` | Alternativa sin implementar: tablas tipadas en lugar de JSON, si la información se debe consultar desde Argo v2 |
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
| `01-ddl-postgres14` | DDL v2 de develop (14 tablas) + 4 tablas `migracion_*` en el mismo esquema: sin errores en PostgreSQL 14.24. En una BD sin el modelo v2 el DDL se detiene con un mensaje claro y no crea nada |
| `02-lineamientos` | 15 de 15 controles OK sobre las tablas `migracion_*`; desviaciones declaradas listadas aparte |
| `03-dbml-vs-ddl` | 119 líneas de catálogo comparadas, 0 diferencias (normalizaciones documentadas en la evidencia) |
| `04-pruebas-restricciones` | 17 de 17 casos como se esperaba: duplicados rechazados y variaciones aceptadas en las 3 restricciones únicas de 3 columnas, más CHECK, FK y NOT NULL |
| `05-diagrama-tablas-adicionales` | Diagrama ER |

## Fuentes

| Fuente | Versión |
|---|---|
| Modelo v2 | `udistrital/gestion_contractual_crud`, develop `4bb8dd1`, `database/gestion_contractual.sql` (sin cambios desde `7a988cf`, 18/11/2026) |
| ARGO v1, columnas | Diagrama del LT en udistrital/argo_documentacion#356 (comentario 5875470579) |
| ARGO v1, tipos Go | `udistrital/administrativa_amazon_api@31529276` `models/*.go` (esquemas `argo`, `agora`, `administrativa`) |
| Antecedente | udistrital/argo_documentacion#396: scripts v3 (migran el modelo NestJS, no ARGO v1) y comparación de longitudes |

## Pendientes de la #421

1. Validación y aprobación de las tablas por el LT (PR #422).

Todo lo demás pasa a la etapa de scripts de carga (sección 3).
