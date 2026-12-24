# Tipo de documento «Acta de aprobación de póliza» — Issue #447

## 1. Estado

Listo para revisión. No se ha ejecutado en ningún ambiente: lo ejecuta el líder técnico.

## 2. Propósito

`gestion_contractual.documento_contrato.tipo_documento_id` guarda el id de Parámetros del tipo de documento, del tipo 133 «Documentos Contrato» (`DOCC`, área `GC_ARGO`), como la minuta con 6805. Ese tipo solo tiene «Documentos precontractuales» (6716) y «Minuta» (6805), así que el acta de aprobación de la póliza no tiene id. Este script lo crea.

No se confunde con el tipo de documento del gestor documental: `TIPO_DOCUMENTO_ID_GESTOR_DOCUMENTAL.POLIZAS` (176, «Pólizas») sirve para subir el PDF y se mantiene. En Parámetros, el 176 es «HECTOGRAMO»: hoy está como valor provisional en el MID y en el MF y se reemplaza por el id de este script.

## 3. Valor

| Código | Nombre | Tipo | Dónde va el id |
|---|---|---|---|
| `ACTA_APROB_POL` | Acta de aprobación de póliza | `DOCC` (133 en pruebas) | `gestion_contractual_mid`: `POLIZA_TIPO_DOCUMENTO_ACTA_ID`. `gestion_contractual_mf`: `TIPO_DOCUMENTO_ID_PARAMETROS.ACTA_APROBACION_POLIZA`, en `src/environments/environment.ts` (producción) o `src/environments/environment.development.ts` (pruebas) |

La descripción lleva la marca `[Semilla: issue #447]`. No hay otro parámetro con el código `ACTA_APROB_POL` ni con un nombre que contenga «acta de aprobación» (GET de solo lectura a Parámetros de pruebas, 2026-12-24).

## 4. Scripts

| Archivo | Qué hace |
|---|---|
| `01_insert.sql` | Exige el tipo `DOCC` «Documentos Contrato» en `GC_ARGO`. Crea el valor si no existe, sin fijar el id. Se cancela si hay un valor con el mismo nombre y otro código, o al revés. Una segunda ejecución no cambia nada. No modifica el tipo |
| `02_rollback.sql` | Elimina solo el valor con la marca `[Semilla: issue #447]`. Se cancela si hay duplicados, identidad distinta o dependencias en `parametros` |
| `03_verification.sql` | Solo lectura: **el id junto a la variable del MID y a la del MF**, y los valores del tipo con su procedencia |

Orden de despliegue:
1. Ejecutar `01_insert.sql` y luego `03_verification.sql`; las dos filas deben decir `OK`.
2. Copiar el `parametro_id` a `POLIZA_TIPO_DOCUMENTO_ACTA_ID` del MID de ese ambiente y al environment del MF de ese ambiente: `src/environments/environment.ts` en producción, `src/environments/environment.development.ts` en pruebas. El id puede ser distinto en cada ambiente.
3. Desplegar el MID y el MF.

Antes del rollback en un ambiente con actas, confirmar en la base de Gestión Contractual que ninguna fila lo usa:

```sql
SELECT COUNT(*) FROM gestion_contractual.documento_contrato
WHERE tipo_documento_id = /* id de la verificación */;
```

## 5. Pruebas

En la misma base local que `estado-poliza` (2026-12-24):

| Caso | Resultado |
|---|---|
| Primera y segunda ejecución | Crea 1 valor en el tipo 133; la segunda no cambia nada |
| Verificación | `OK` para la variable del MID y la del MF, con el mismo id; 6716 y 6805 sin marca |
| Rollback y segunda ejecución | Borra el valor; la segunda avisa que no hay nada que revertir |
| Cargue después del rollback | Vuelve a crear el valor, con `OK` |
| Rollback con `parametro_periodo` | Se cancela sin borrar nada |
| Valor con el mismo nombre y otro código | El cargue se cancela por conflicto de identidad |
| Sin el tipo `DOCC` en `GC_ARGO` | El cargue se cancela |
