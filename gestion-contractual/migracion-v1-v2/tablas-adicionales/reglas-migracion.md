# Reglas de migración ARGO v1 → modelo v2 — tablas adicionales (#421)

> [!IMPORTANT]
> Documento de diseño. **No ejecuta cambios en ninguna base de datos.** Las reglas sirven para escribir y revisar los scripts de carga, que son trabajo aparte.
> Origen confirmado por el LT (02/12): ARGO v1. La referencia de estructura es el **ambiente de pruebas de ARGO v1**, igual en estructura a producción (esquemas `argo` y `administrativa`). El modelo NestJS anterior queda descartado.
> Las tablas `migracion_*` van en el esquema `gestion_contractual` y guardan solo los registros de v1 que no caben en v2; la relación con el contrato v2 queda en `migracion_correspondencia`. Las tablas las valida el LT. Lo que sigue abierto son reglas de carga (§6), no tablas.
> **Cómo se ejecuta:** no habrá copia de datos de producción. La migración se arma y se prueba en el ambiente de pruebas, y el equipo de infraestructura la ejecuta en producción. Se trabajará entre comienzos y mediados de enero de 2027, con el equipo del profe Jorge (calidad de datos).

## 1. Prerrequisitos

| # | Prerrequisito | Responsable |
|---|---|---|
| P1 | `pg_dump --schema-only` (solo estructura) de los esquemas `argo` y `administrativa` del ambiente de pruebas de ARGO v1. Es insumo de la etapa de scripts de carga: con él se reemplazan los tipos provisionales de la matriz y se ajustan los controles de longitud y nulos (§5) | Equipo de la migración |
| P2 | Esquema `gestion_contractual` creado con el DDL de develop y, en el mismo esquema, las tablas `migracion_*` creadas con `ddl/tablas-adicionales.sql` (en una sola transacción) | DBA |
| P3 | `migracion_homologacion` completa: ningún valor de v1 presente en los datos queda sin `valor_destino` | Analista |
| P4 | Ensayo completo en el ambiente de pruebas antes de pasar a producción (no hay copia de datos de producción) | Equipo de la migración y equipo del profe Jorge |
| P5 | Respaldo de la BD destino y ventana sin escrituras en ARGO v1 durante la ejecución en producción | Infraestructura y DBA |

## 2. Orden de carga

Cada paso registra en `migracion_correspondencia` la llave v1 y el `id` v2 creado. Los `id` de v2 los genera la secuencia: **no se conservan los id de v1**.

| Paso | Qué se carga | Desde (v1) | Depende de |
|---|---|---|---|
| 0 | `migracion_lote` con estado `EN_CURSO` | — | P1–P4 |
| 1 | Verificación previa, solo lectura (§5): duplicados, huérfanos, longitudes, precisión y homologación completa. Si algo bloquea, el lote pasa a `FALLIDO` | todas | 0 |
| 2 | `contrato_general` | `contrato_general` + `contrato_suscrito` (número oficial y fecha de suscripción) + Ágora (`num_documento`, `tipopersona`) | 1 |
| 3 | `ordenador_contrato`, `supervisor_contrato`, `convenio` y `especificacion_tecnica` (1 fila por contrato, desde columnas de `contrato_general`) | `contrato_general`, `ordenadores`, `supervisor_contrato`, `convenio` | 2 |
| 4 | `estado_contrato` (`actual = true` solo en la fila más reciente del contrato) | `contrato_estado` + catálogo `estado_contrato` | 2 |
| 5 | `contrato_arrendamiento` | `contrato_arrendamiento` | 2 |
| 6 | `disponibilidad_presupuestal` y después `registro_presupuestal` | `contrato_disponibilidad`, `registro_presupuestal_disponibilidad` | 2 |
| 7 | `poliza`, después `amparo_poliza` desde `amparo_poliza` v1 y por último desde `amparo_contrato` | `poliza`, `amparo_poliza`, `amparo_contrato` | 2 |
| 8 | `acta_inicio` | `acta_inicio` | 2 |
| 9 | `migracion_registro_legado` con todo lo que no tuvo destino (§4), incluidas las novedades y, mientras se confirma si entran, las órdenes de compra y las necesidades (§6.5) | `lugar_ejecucion`, maestros, filas adicionales, columnas sin destino; `adicion`, `reduccion`, `suspension`, `cesion`, `contrato_cancelado` y demás tablas de novedades | 2–8 |
| 10 | Verificación final (§7) y lote `FINALIZADO` | — | 9 |

## 3. Transformaciones transversales

| Tema | Regla |
|---|---|
| Llave del contrato | v1 usa PK compuesta (`numero_contrato`, `vigencia`). Se registra en `migracion_correspondencia.llave_origen` como `<numero_contrato>\|<vigencia>`, sin espacios ni ceros a la izquierda adicionales. Los hijos de v1 se resuelven con esa llave |
| Llaves simples | `llave_origen` = valor de la PK en texto (`id`, `id_poliza`, `consecutivo_contrato_suscrito`) |
| Parámetros | Toda columna v1 que apunte a `argo.parametros` u otro catálogo v1 se traduce con `migracion_homologacion` (`tabla_origen`, `valor_origen`, `columna_destino`) → `valor_destino`. Sin homologación, la carga se detiene |
| Sede y dependencia solicitante | Texto en v1, `integer` en v2 (`*_legado_id`, OIKOS). Se resuelven con `migracion_homologacion` (`tabla_origen = 'argo.contrato_general.sede_solicitante'` o `'…dependencia_solicitante'`, `valor_origen` = texto exacto de v1) |
| Montos | `numeric(20,7)`: admite 13 dígitos enteros. Un valor que no cabe bloquea la carga (paso 1) |
| Tasa de cambio | v1 `numeric(15,10)` (según #396) → v2 `numeric(20,7)`. Se redondea a 7 decimales; si el valor cambia, el original va a `migracion_registro_legado` (`PERDIDA_PRECISION`) |
| Textos con longitud | Si el texto v1 supera la longitud v2 (`observaciones` 1000, `usuario_legado` 15, `sede_legado` 50…), se guarda truncado en v2 y completo en `migracion_registro_legado` (`EXCEDE_LONGITUD`). Las columnas de identificación (`numero_poliza`, `consecutivo_elaboracion`, `cargo_legado`) **no** se truncan: bloquean |
| Fechas | `date` v1 → `timestamp` v2 a las 00:00 cuando el destino es `fecha_creacion` |
| `estado` booleano v1 | → `activo` con `coalesce(estado, true)`. **Por confirmar** con el analista que `estado` signifique vigencia del registro y no un estado de negocio |
| Usuario v1 (login) | → `usuario_legado` donde existe. Donde v2 exige `usuario_id integer NOT NULL` (`estado_contrato`, `estado_poliza`) se usa el id de un usuario técnico de migración (**pregunta para el LT**) y el login va a `migracion_registro_legado` |
| Proveedor | `contrato_general.contratista` (id en Ágora) → `proveedor_numero_documento` con `agora.informacion_proveedor.num_documento`; sin coincidencia → `migracion_registro_legado` (`HUERFANO`) y la columna queda nula |
| Fechas de auditoría | `fecha_creacion` = fecha de registro de v1 cuando existe; si no, la fecha de la carga. `fecha_modificacion` = `fecha_creacion` |

## 4. Qué va a `migracion_registro_legado`

| Motivo | Cuándo | Ejemplos |
|---|---|---|
| `SIN_CORRESPONDENCIA` | La tabla o la columna no tiene destino en v2 | `lugar_ejecucion`, `numero_constancia`, `clausulas_contractuales`, `numero_solicitud_necesidad` |
| `REGISTRO_ADICIONAL` | v1 tiene N filas donde v2 admite 1 | `contrato_suscrito` adicionales del mismo contrato (pasa la más reciente) |
| `PERDIDA_PRECISION` | El valor cambia al ajustar la escala o al pasar a entero | `valor_tasa_cambio`, `especificacion_tecnica.cantidad` con decimales |
| `EXCEDE_LONGITUD` | El texto se truncó en v2 | `observaciones` > 1000 |
| `HUERFANO` | La fila v1 no tiene padre o no se puede resolver | `contrato_estado` sin contrato, proveedor sin coincidencia en Ágora |
| `DUPLICADO` | v2 tiene una restricción única que v1 no tenía | 2.º `contrato_arrendamiento` del mismo contrato; amparo de `amparo_contrato` ya cargado desde una póliza |
| `CATALOGO_LEGADO` | Maestros de v1 que v2 referencia solo por id | `supervisor_contrato` v1, `ordenadores`, `ordenador_gasto` (el `ordenador_argo_id` quedaría sin respaldo si v1 se apaga) |

`datos_origen` guarda siempre la fila v1 completa (`row_to_json`), aunque solo se haya perdido una columna; `columnas` dice cuáles.

## 5. Nulos, duplicados y huérfanos (verificación previa, paso 1)

| Control | Acción |
|---|---|
| PK compuesta del contrato repetida tras normalizar el número | Bloquea; el analista decide cuál pasa |
| `unidad_ejecutora` o `vigencia` nulas en `contrato_general` | Bloquea (`NOT NULL` en v2) |
| `numero_contrato_suscrito` repetido en la misma vigencia | Bloquea (`uq_numero_contrato_vigencia_id_contrato_general`) |
| `(unidad_ejecutora, vigencia, numero_contrato)` repetido | Bloquea (`uq_consecutivo_elaboracion_contrato_general`) |
| Hijos sin contrato (`contrato_estado`, `contrato_disponibilidad`, `poliza`, `acta_inicio`…) | No bloquea: van a `migracion_registro_legado` (`HUERFANO`) |
| Valor v1 sin homologación | Bloquea |
| Monto con más de 13 dígitos enteros | Bloquea |
| Texto de identificación más largo que su destino | Bloquea |

## 6. Para la etapa de scripts de carga

Estos puntos no cambian las tablas: definen cómo se cargan los datos. No bloquean el diseño de la #421 y se resuelven en la etapa de scripts de carga (enero de 2027), con el DBA y el equipo del profe Jorge.

### 6.1 Preguntas al analista

| Pregunta | Contexto | Afecta |
|---|---|---|
| El `numero_contrato` de v1, ¿va a `consecutivo_elaboracion` o a `numero_contrato`? | En v1 el número oficial parece ser `contrato_suscrito.numero_contrato_suscrito`, no el de `contrato_general` | Paso 2 y matriz §1–§2 |
| ¿Qué guarda `contrato_general.ordenador_gasto`? | Es texto: puede ser el nombre, el documento o el id de otra tabla (`ordenadores` u `ordenador_gasto`) | Paso 3 y matriz §5 |
| El `estado` (sí/no) de las tablas de v1, ¿equivale a `activo`? | Si tiene otro significado de negocio (por ejemplo, aprobado o vigente), no se pasa directo a `activo` | §3 y matriz |

### 6.2 Amparos de v1 sin tipo (decide el LT)

`amparo_poliza.amparo_id` es `NOT NULL` en v2 y en v1 (`amparo_poliza.amparo`) admite nulos.

| Opción | Qué pasa | A favor | En contra |
|---|---|---|---|
| **A.** No cargar | La fila va a `migracion_registro_legado` (`HUERFANO`) y no aparece en v2 | No inventa información; v2 queda limpio | La póliza migrada queda con menos amparos de los que tenía en v1 |
| **B.** Homologar a "sin clasificar" | `migracion_homologacion` (`valor_origen = 'NULL'`, `columna_destino = 'amparo_poliza.amparo_id'`) → un parámetro "Sin clasificar" del tipo 118, que habría que crear en Parámetros CRUD | La póliza conserva todos sus amparos en v2 | Crea un parámetro que no es de negocio; las pantallas y la minuta lo mostrarían |

### 6.3 Lo que decide el DBA

Por decisión del LT (02/12), estos puntos los decide el DBA:

| Tema | Propuesta actual | Alternativa |
|---|---|---|
| Formato de lo que no cabe en v2 | JSON (`jsonb`) en `migracion_registro_legado` | Tablas propias tipadas (`alternativa-tablas-tipadas.md`) |
| Permanencia y retención | Dejar las tablas `migracion_*` después de la migración, con un plazo de retención definido (tienen datos personales de v1) | Borrarlas al terminar, tras la validación |
| Usuario técnico | Usar el id de un usuario "migración" en los `usuario_id NOT NULL` (`estado_contrato`, `estado_poliza`) y guardar el login de v1 en `migracion_registro_legado` | Otra regla que defina el DBA |
| Permisos | La aplicación sin acceso a las tablas `migracion_*`; escritura solo para el usuario que ejecuta la migración; lectura para un rol de auditoría (§9) | Lectura de `migracion_correspondencia` para un servicio que la necesite |


### 6.4 Estructura real de v1

`pg_dump --schema-only` de los esquemas `argo` y `administrativa` del ambiente de pruebas de ARGO v1 (solo estructura, sin datos; P1). Con los tipos y longitudes reales se reemplazan los tipos provisionales de la matriz y se ajustan los controles de §5: dónde se cortarían textos, dónde fallarían montos o nulos obligatorios.

### 6.5 Órdenes de compra y necesidades

**Órdenes de compra y necesidades:** confirmar con el LT si entran a la migración. Mientras tanto, sus datos se guardan completos en `migracion_registro_legado`, como las novedades.

## 7. Verificación final (paso 10)

- Por cada tabla v1 de la matriz: filas v1 = filas en `migracion_correspondencia` + filas en `migracion_registro_legado` (motivos `HUERFANO`, `DUPLICADO`, `REGISTRO_ADICIONAL`) + filas excluidas por regla documentada.
- Suma de `valor_contrato` v1 = suma de `valor_pesos` v2 por vigencia (salvo huérfanos y duplicados declarados).
- Ningún `contrato_general_id` en `migracion_correspondencia` o `migracion_registro_legado` sin contrato v2.
- Exactamente una fila `actual = true` por contrato en `estado_contrato`.

## 8. Trazabilidad: consultas tipo

```sql
-- id v2 de un contrato de v1
SELECT id_destino FROM migracion_correspondencia
WHERE tabla_origen = 'argo.contrato_general' AND llave_origen = '1234|2019' AND tabla_destino = 'contrato_general';

-- todo lo migrado y conservado de un contrato v2
SELECT 'migrado' AS tipo, tabla_origen, llave_origen, tabla_destino AS detalle FROM migracion_correspondencia WHERE contrato_general_id = :id
UNION ALL
SELECT 'conservado', tabla_origen, llave_origen, motivo FROM migracion_registro_legado WHERE contrato_general_id = :id;
```

## 9. Nota para el DBA: datos personales en `migracion_registro_legado`

> [!WARNING]
> `migracion_registro_legado` guarda **filas completas de ARGO v1 de forma permanente**, y varias tienen datos personales: nombre y documento de supervisores y ordenadores, usuarios de v1, documento del proveedor y direcciones.
> Antes de crear las tablas hay que validar:
> - **Retención:** cuánto tiempo se conserva y quién autoriza depurarlo (con borrado lógico, `activo = false`, o con el procedimiento que defina el DBA).
> - **Acceso (recomendación; la decisión final es del DBA):** las 4 tablas `migracion_*` quedan en el mismo esquema que las tablas de la aplicación, así que un `GRANT … ON ALL TABLES IN SCHEMA gestion_contractual` también les daría acceso al usuario de la aplicación. Se recomienda:
>   - que el usuario de la aplicación no tenga acceso a las 4 tablas `migracion_*` (por ejemplo, con `REVOKE ALL ON gestion_contractual.migracion_lote, gestion_contractual.migracion_correspondencia, gestion_contractual.migracion_homologacion, gestion_contractual.migracion_registro_legado FROM <usuario_app>` después del `GRANT` general);
>   - que las escriba solo el usuario que ejecuta la migración;
>   - que la lectura quede para un rol de auditoría.
>
>   Si algún servicio llega a necesitar leer `migracion_correspondencia` (por ejemplo, para buscar un contrato por su número de v1), se le da lectura solo a esa tabla.
> - **Marco aplicable:** política de tratamiento de datos personales de la Universidad (Ley 1581 de 2012).

## 10. Reversión

- En el ambiente de pruebas, la reversión es recrear la BD de ensayo; en producción, restaurar el respaldo (P5). No se hacen `DELETE` físicos.
- El lote se marca `REVERTIDO`. Una carga nueva crea un lote nuevo sobre una BD restaurada.

## 11. Desviaciones de los lineamientos OAS

| # | Desviación | Motivo |
|---|---|---|
| 1 | `migracion_registro_legado.datos_origen` es `jsonb` | Conserva la fila v1 completa sin inventar columnas ni depender de los tipos exactos de v1 |
| 2 | `migracion_lote.estado` y `migracion_registro_legado.motivo` son `varchar` + `CHECK`, no Parámetros CRUD | Tablas técnicas: la carga no debe depender de otro servicio |
| 3 | `migracion_correspondencia.id_destino`, `migracion_homologacion.tipo_parametro_id` y `valor_destino` sin FK física | Apuntan a varias tablas o a otros servicios (mismo criterio que `documento_contrato.entidad_id`) |
| 4 | `llave_origen` en texto | Serializa las PK compuestas de v1 |
| 5 | Restricciones únicas de 3 columnas nombradas solo por su columna principal (`uq_llave_origen_migracion_correspondencia`, `uq_valor_origen_migracion_homologacion`, `uq_llave_origen_migracion_registro_legado`) | Con todas las columnas el nombre pasaba de 63 caracteres y PostgreSQL lo recortaba. Mismo criterio que `uq_consecutivo_elaboracion_contrato_general` en v2. Las columnas que cubre cada una están en `diccionario-datos.md` |
| 6 | Prefijo `migracion_` en el mismo esquema `gestion_contractual` | Decisión del LT (daily del 01/12): las tablas de apoyo van en el esquema del modelo para relacionarse directo con el contrato; el prefijo las distingue de las tablas de negocio |

Fuera de las tablas nuevas: el modelo v2 ya usa `varchar` sin longitud en textos largos (`objeto`, `justificacion`, `descripcion`…) por decisión del LT en la #396. Esta propuesta no lo cambia.

## 12. Fuera de alcance

- Los scripts DML de carga y su ejecución (son trabajo aparte; esta issue solo define las reglas).
- Novedades en el modelo v2 (`adicion`, `reduccion`, `suspension`, `cesion`, `contrato_cancelado`, `cambio_supervisor`, `terminacion_anticipada`…): son postcontractuales y quedan fuera del modelo por ahora (LT, 02/12). En la migración sus filas sí se guardan en `migracion_registro_legado` (paso 9). Se validan después con el área funcional y con producción.
- Órdenes de compra y servicios, y necesidades (incluida `especificacion_tecnica` v1): por confirmar con el LT si entran (§6.5). Mientras tanto, sus datos se guardan completos en `migracion_registro_legado`.
- `contrato_liquidado`, `idexud_*`, `contrato_cps`, `contrato` y `estudio_documento_pre*`, hasta que se confirme si entran.
- `documento_contrato`: v1 no tiene una tabla equivalente para los documentos del contrato.
