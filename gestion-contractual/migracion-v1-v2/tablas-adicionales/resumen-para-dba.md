# Resumen para el DBA: qué pasa con cada tabla de ARGO v1 (#421)

**Cifras:** De las 58 tablas de v1 del listado, 17 se compararon columna por columna (las 16 de contratación y `especificacion_tecnica`, que es del módulo de necesidades); las otras 41 son catálogos (11), tablas sin equivalente en v2 (6) y tablas de módulos que por ahora no entran: novedades (11), órdenes de compra (3) y necesidades (10).

Migración de ARGO v1 al modelo v2 de gestión contractual (esquema `gestion_contractual`). Es una propuesta: no ejecuta cambios en ninguna base de datos. Mismo contenido en [`resumen-para-dba.xlsx`](resumen-para-dba.xlsx); detalle columna a columna en [`matriz-correspondencia.md`](matriz-correspondencia.md).

## 1. Qué pasa con cada tabla de v1

Los grupos de varias tablas van en una fila; el Excel trae una fila por tabla.

| Grupo | Tabla de v1 | Qué guarda | Destino en v2 | ¿Pasa completa? |
|---|---|---|---|---|
| Pasa completa | `contrato_disponibilidad` | CDP del contrato | disponibilidad_presupuestal | Completa |
| Pasa completa | `registro_presupuestal_disponibilidad` | Registros presupuestales de cada CDP | registro_presupuestal | Completa |
| Pasa completa | `poliza` | Pólizas del contrato | poliza | Completa (por confirmar si «estado» equivale a «activo») |
| Pasa completa | `amparo_poliza` | Amparos de cada póliza | amparo_poliza | Completa (los amparos sin tipo dependen de una decisión del LT) |
| Pasa completa | `acta_inicio` | Acta de inicio del contrato | acta_inicio | Completa |
| Pasa completa | `contrato_arrendamiento` | Datos del contrato de arrendamiento | contrato_arrendamiento | Completa (un segundo arrendamiento del mismo contrato iría a migracion_registro_legado) |
| Pasa con ajustes | `contrato_general` | Datos generales del contrato | contrato_general (y de sus columnas salen ordenador_contrato, supervisor_contrato, convenio y especificacion_tecnica) | Casi completa: 4 de 45 columnas van a migracion_registro_legado, 2 se descartan y 1 está por confirmar |
| Pasa con ajustes | `contrato_suscrito` | Número oficial y fecha de suscripción | contrato_general (número y fecha de suscripción) | Algunas columnas: 2 de 7 columnas y las filas adicionales del mismo contrato van a migracion_registro_legado |
| Pasa con ajustes | `contrato_estado` | Historial de estados del contrato | estado_contrato | Completa, salvo el login del usuario, que iría a migracion_registro_legado si se acepta el usuario técnico |
| Pasa con ajustes | `supervisor_contrato` | Maestro de supervisores | supervisor_contrato (una fila por contrato) | Algunas columnas: 6 de 12 van a migracion_registro_legado (nombre original, tipo y fechas de supervisión) |
| Pasa con ajustes | `ordenadores` | Ordenadores del gasto (desconectada en v1: el contrato no tiene llave hacia ella) | ordenador_contrato (id y documento) | Algunas columnas: 6 de 11 van a migracion_registro_legado |
| Pasa con ajustes | `amparo_contrato` | Amparos exigidos antes de la póliza | amparo_poliza (sin póliza) | Casi completa: 1 de 6 columnas (vigencia, en texto) va a migracion_registro_legado |
| Pasa con ajustes | `convenio` | Catálogo de convenios de la fuente financiera | convenio (nombre y año del convenio del contrato) | Solo 3 de 14 columnas; las otras 11 se descartan (por confirmar) |
| No pasa a v2 | `lugar_ejecucion` | Dirección, sede, dependencia y ciudad del contrato | migracion_registro_legado | Toda la tabla (el modelo v2 retiró el lugar de ejecución) |
| No pasa a v2 | `ordenador_gasto` | Catálogo anterior de ordenadores | migracion_registro_legado | Toda la tabla |
| No pasa a v2 | `estado_contrato` | Catálogo de estados de v1 | Parámetros (sus valores se traducen con migracion_homologacion) | No se migra como tabla |
| Catálogo de v1 | `parametros`, `relacion_parametro`, `tipo_contrato`, `grupo_tipo_contrato`, `cargo_supervisor_temporal`, `rol_ordenador` | Catálogos de v1: parámetros, tipos de contrato, cargos de supervisor y roles de ordenador | Parámetros (sus valores se traducen con migracion_homologacion) | No se migra como tabla |
| Novedades | `adicion`, `reduccion`, `suspension`, `cesion`, `contrato_cancelado`, `cambio_supervisor`, `terminacion_anticipada`, `anulacion`, `modificacion_contractual`, `novedad_contractual`, `novedad_postcontractual` | Novedades del contrato: adiciones, reducciones, suspensiones, cesiones, cancelaciones y demás | migracion_registro_legado | Toda la tabla (las novedades quedan fuera del modelo v2 por ahora) |
| Órdenes de compra | `orden`, `item_contrato`, `servicio_contrato` | Órdenes de compra y servicios, con sus ítems | migracion_registro_legado (por confirmar con el LT si entran) | Toda la tabla, mientras se confirma |
| Necesidades | `solicitud_necesidad`, `rubro_solicitud_necesidad`, `fuente_financiacion_rubro_necesidad`, `actividad_solicitud_necesidad`, `actividad_economica_necesidad`, `supervisor_solicitud_necesidad`, `solicitud_disponibilidad`, `marco_legal_necesidad`, `marco_legal`, `requisito_minimo`, `especificacion_tecnica` | Etapa previa al contrato: solicitud, rubros, financiación, CDP solicitado, marco legal, requisitos e ítems técnicos | migracion_registro_legado (por confirmar con el LT si entran) | Toda la tabla, mientras se confirma |
| Otros sin tabla en v2 | `contrato_liquidado`, `contrato`, `contrato_cps`, `idexud_proyecto`, `idexud_entidad`, `estudio_documento_pre…` | Liquidaciones, datos IDEXUD, perfil CPS y otras tablas sin equivalente en v2 | Sin tabla en v2; si entran, migracion_registro_legado (por confirmar) | Por confirmar |
| Catálogo de otro sistema | `sedes_SIC`, `espaciosfisicos_SIC`, `dependencia_SIC`, `plantilla_minuta`, `parametro_minuta…` | Sedes, espacios físicos y dependencias (OIKOS) y plantillas de minuta | No se migra: es de OIKOS o de la minuta | No se migra |

## 2. Las 4 tablas de apoyo (en `gestion_contractual`, prefijo `migracion_`)

Guardan solo lo que no cabe en v2, no todo v1. Los ejemplos son inventados.

| Tabla | Para qué sirve | Ejemplo |
|---|---|---|
| `migracion_correspondencia` | Relaciona cada registro de v1 con su id en v2. Es la mínima indispensable | El contrato 123 de 2023 de v1 ahora es el id 45 en contrato_general |
| `migracion_registro_legado` | Guarda la fila de v1 que no cabe en v2, ligada al contrato v2 | El lugar de ejecución «Cra 7 # 40-53» del contrato 45 |
| `migracion_homologacion` | Traduce los códigos de v1 a los parámetros de v2 | El tipo de contrato 3 de v1 corresponde a un parámetro del tipo 112 (Contrato) en v2 |
| `migracion_lote` | Registra cada ejecución de la carga | «ensayo-01», fecha, usuario y si terminó bien o falló |

## 3. Lo que decide el DBA

| Tema | Pregunta | Propuesta |
|---|---|---|
| Formato de lo que no cabe en v2 | ¿JSON en migracion_registro_legado o tablas propias por cada tabla de v1? | JSON en migracion_registro_legado |
| Permanencia y retención | ¿Las tablas de apoyo se quedan después de la migración y por cuánto tiempo? Tienen datos personales de v1 | Dejarlas, con un plazo de retención definido |
| Usuario técnico | ¿Se puede usar un usuario «migración» donde v2 exige un id de usuario (historial de estados del contrato y de la póliza)? | Sí; el login original de v1 queda en migracion_registro_legado |
| Permisos | ¿Quién puede leer y escribir las tablas de apoyo? | La aplicación sin acceso; escribe solo quien ejecuta la migración; lectura para un rol de auditoría. Si un servicio necesita migracion_correspondencia, lectura solo a esa tabla |

Las tablas las valida el LT. La migración se arma y se prueba en el ambiente de pruebas (sin copia de datos de producción) y la ejecuta el equipo de infraestructura en producción.
