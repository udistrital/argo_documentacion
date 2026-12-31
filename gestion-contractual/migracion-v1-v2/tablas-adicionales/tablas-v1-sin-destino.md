# Tablas de ARGO v1 que no pasan completas al modelo v2 (#421)

Origen confirmado por el LT: ARGO v1 → modelo v2 (`gestion_contractual`). La referencia de estructura es el ambiente de pruebas de ARGO v1, igual en estructura a producción. El modelo NestJS anterior queda descartado. Detalle columna a columna en [`matriz-correspondencia.md`](matriz-correspondencia.md).

**En cifras:** se compararon 17 tablas de v1 (170 columnas). 119 columnas tienen destino en v2: 37 pasan directo, 56 con una transformación y 26 a través de Parámetros. **32 no tienen destino**, 14 se descartan y 5 están por confirmar.

Lo que no tiene destino se guarda en `migracion_registro_legado`, ligado al contrato v2 por `migracion_correspondencia`. Solo se guardan ahí los registros o las columnas que no caben en v2, no todo v1.

## Tablas que no pasan completas

| Tabla v1 | Qué guarda | Módulo | Columnas sin destino | Destino propuesto | Motivo |
|---|---|---|---|---|---|
| `lugar_ejecucion` | Dirección, sede, dependencia y ciudad donde se ejecuta el contrato | Contratos | 5 de 5 (toda la tabla) | `migracion_registro_legado` | El modelo v2 retiró el lugar de ejecución y ya no se usa en el formulario de registro |
| `ordenadores` | Ordenadores del gasto: nombre, rol, ciudad, vigencia del cargo, documento y resolución | Contratos | 6 de 11 | `migracion_registro_legado` | En v1 está desconectada: el contrato guarda el ordenador sin llave hacia esta tabla. v2 solo guarda el id (`ordenador_argo_id`) y el documento |
| `ordenador_gasto` | Catálogo anterior de ordenadores: nombre, correo y estado | Contratos | 4 de 4 (toda la tabla) | `migracion_registro_legado` | Sin destino en v2. Solo aparece en el código de v1, no en el diagrama: el dump confirmará si existe |
| `supervisor_contrato` | Maestro de supervisores: nombre, documento, cargo, sede, tipo y fechas | Contratos | 6 de 12 | `migracion_registro_legado` | En v2 el supervisor se guarda por contrato y el nombre se consulta en Terceros. Se pierden el nombre original, el tipo y las fechas de supervisión |
| `contrato_general` | Datos generales del contrato | Contratos | 4 de 45 (+2 descartables, 1 por confirmar) | `migracion_registro_legado` | Sin destino: número de constancia, cláusulas en texto, número de solicitud de necesidad y la llave al lugar de ejecución |
| `contrato_suscrito` | Número oficial y fecha de suscripción del contrato | Contratos | 2 de 7 | `migracion_registro_legado` | v2 guarda un solo número y fecha por contrato: las filas adicionales, la fecha de registro y el usuario quedan en legado |
| `amparo_contrato` | Amparos que exige el contrato antes de la póliza | Pólizas | 1 de 6 | `migracion_registro_legado` | La columna `vigencia` es texto y no tiene destino |
| `contrato_estado` | Historial de estados del contrato | Contratos | 0 de 6 (1 por confirmar) | Pasa a `estado_contrato` | v2 exige un id de usuario y v1 guarda el login: el login quedaría en legado si se usa un usuario técnico |
| `estado_contrato` | Catálogo de estados de v1 | Contratos | 1 descartable de 3 | Se descarta | Sus valores se traducen a Parámetros con `migracion_homologacion` |
| `convenio` | Catálogo de convenios (estilo SiCapital) | Contratos | 11 descartables de 14 | Se descarta (por confirmar) | Solo pasan nombre y año del convenio del contrato; el resto es de la fuente financiera |
| `especificacion_tecnica` | Ítems técnicos de la necesidad | Necesidades | 4 de 7 (+3 por confirmar) | Módulo fuera de alcance | En v1 depende de la necesidad, no del contrato |

## Novedades: fuera del modelo v2, con destino `migracion_registro_legado`

Decisión del LT (02/12): las novedades son postcontractuales y quedan fuera del modelo v2 por ahora. Se validan después con el área funcional y con producción. En la migración, sus filas van completas a `migracion_registro_legado`, ligadas al contrato v2 cuando se pueda resolver. No están incluidas en las 170 columnas.

Como funcionaba en v1 (según Juan): las adiciones se registraban como contratos nuevos, las reducciones acortaban el plazo y las cancelaciones iban a `contrato_cancelado`.

| Tabla v1 | Qué guarda | Destino |
|---|---|---|
| `adicion` | Adiciones de valor o tiempo | `migracion_registro_legado` |
| `reduccion` | Reducciones del contrato | `migracion_registro_legado` |
| `suspension` | Suspensiones y reanudaciones | `migracion_registro_legado` |
| `cesion` | Cesiones del contrato a otro contratista | `migracion_registro_legado` |
| `contrato_cancelado` | Contratos cancelados, con fecha y motivo | `migracion_registro_legado` |
| `cambio_supervisor` | Cambios de supervisor | `migracion_registro_legado` |
| `terminacion_anticipada` | Terminaciones anticipadas | `migracion_registro_legado` |
| `anulacion` | Anulaciones | `migracion_registro_legado` |
| `modificacion_contractual` | Modificaciones (datos antes y después, en JSON) | `migracion_registro_legado` |
| `novedad_contractual` | Registro general de novedades del contrato | `migracion_registro_legado` |
| `novedad_postcontractual` | Novedades postcontractuales (plazo, valor, póliza) | `migracion_registro_legado` |

## Órdenes de compra, necesidades y otros

**Órdenes de compra y necesidades:** confirmar con el LT si entran a la migración. Mientras tanto, sus datos se guardan completos en `migracion_registro_legado`, como las novedades.

| Módulo | Tablas v1 | Motivo |
|---|---|---|
| Órdenes de compra y servicios | `orden`, `item_contrato`, `servicio_contrato` | Es otro módulo |
| Necesidades | `solicitud_necesidad`, `rubro_solicitud_necesidad`, `fuente_financiacion_rubro_necesidad`, `actividad_solicitud_necesidad`, `actividad_economica_necesidad`, `supervisor_solicitud_necesidad`, `solicitud_disponibilidad`, `marco_legal_necesidad`, `requisito_minimo` | Es la etapa previa al contrato; v2 no la modela |
| Otros sin destino | `contrato_liquidado`, `idexud_proyecto`, `idexud_entidad`, `contrato_cps`, `contrato`, `estudio_documento_pre…` | No tienen tabla equivalente en v2 |

## Tablas que sí pasan completas

| Tabla v1 | Tabla v2 | Observación |
|---|---|---|
| `contrato_disponibilidad` | `disponibilidad_presupuestal` | — |
| `registro_presupuestal_disponibilidad` | `registro_presupuestal` | — |
| `poliza` | `poliza` | Por confirmar si `estado` equivale a `activo` |
| `amparo_poliza` | `amparo_poliza` | Los amparos sin tipo dependen de una decisión del LT |
| `acta_inicio` | `acta_inicio` | — |
| `contrato_arrendamiento` | `contrato_arrendamiento` | Un segundo arrendamiento del mismo contrato iría a legado |

Las filas que no se pueden cargar por reglas de v2 (sin contrato, duplicadas, textos más largos que el destino) también van a `migracion_registro_legado`, con su motivo.
