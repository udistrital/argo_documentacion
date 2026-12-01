# Tablas de ARGO v1 que no pasan completas al modelo v2 (#421)

Origen confirmado por el LT: ARGO v1 en producción → modelo v2 (`gestion_contractual`). Detalle columna a columna en [`matriz-correspondencia.md`](matriz-correspondencia.md).

**En cifras:** se compararon 17 tablas de v1 (170 columnas). 119 columnas tienen destino en v2: 37 pasan directo, 56 con una transformación y 26 a través de Parámetros. **32 no tienen destino**, 14 se descartan y 5 están por confirmar.

Lo que no tiene destino se guarda en `migracion_registro_legado`, ligado al contrato v2 por `migracion_correspondencia`. Solo se guardan ahí los registros o las columnas que no caben en v2, no todo v1.

## Tablas que no pasan completas

| Tabla v1 | Qué guarda | Módulo | Columnas sin destino | Destino propuesto | Motivo |
|---|---|---|---|---|---|
| `lugar_ejecucion` | Dirección, sede, dependencia y ciudad donde se ejecuta el contrato | Contratos | 5 de 5 (toda la tabla) | `migracion_registro_legado`, o tabla propia si se debe consultar desde Argo v2 | El modelo v2 retiró el lugar de ejecución |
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

## Módulos fuera de alcance (pendiente de confirmar con el LT)

Si no entran, sus datos no pasan a v2. Se pueden guardar completos en `migracion_registro_legado` para no perderlos. No están incluidos en las 170 columnas.

| Módulo | Tablas v1 | Motivo |
|---|---|---|
| Novedades | `adicion`, `reduccion`, `suspension`, `cesion`, `cambio_supervisor`, `terminacion_anticipada`, `anulacion`, `modificacion_contractual`, `novedad_contractual`, `novedad_postcontractual` | Hoy las gestiona el sistema de novedades; v2 no tiene tablas para ellas |
| Órdenes de compra y servicios | `orden`, `item_contrato`, `servicio_contrato` | Es otro módulo |
| Necesidades | `solicitud_necesidad`, `rubro_solicitud_necesidad`, `fuente_financiacion_rubro_necesidad`, `actividad_solicitud_necesidad`, `actividad_economica_necesidad`, `supervisor_solicitud_necesidad`, `solicitud_disponibilidad`, `marco_legal_necesidad`, `requisito_minimo` | Es la etapa previa al contrato; v2 no la modela |
| Otros sin destino | `contrato_cancelado`, `contrato_liquidado`, `idexud_proyecto`, `idexud_entidad`, `contrato_cps`, `contrato`, `estudio_documento_pre…` | No tienen tabla equivalente en v2 |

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
