# Tipologías de Orden de Servicio y Orden de Compra — Issue #450

## 1. Estado

Listos para revisión. No se han ejecutado en ningún ambiente: los ejecuta el líder técnico.

## 2. Propósito

Tipologías (tipo `TE` «Tipología Específica») para Orden de Servicio y Orden de Compra. El MF ofrece como tipologías los hijos del tipo de contrato elegido, y un parámetro tiene un solo padre: por eso cada tipología se copia como hija de cada tipo de Orden.

## 3. Valores

- **Origen:** tipologías activas del tipo `TE` cuyo padre es un tipo de contrato activo (tipo `CON`) del compromiso `CON` (tipo `COM`). El script las lee de la base al ejecutarse; no trae una lista fija.
- **Destino:** los tipos de Orden `ORS` y `OCOM`, hijos del compromiso `ORD`. Cada tipología del origen se copia una vez en cada uno.
- **Copia:** mismo nombre, código de abreviación y número de orden; cambia el padre. La descripción lleva la marca `[Semilla: issue #450]`.
- Todo se busca por código en el área `GC_ARGO`, no por id.
- **Identidad de cada copia:** tipo `TE` + padre + nombre. El código de abreviación y el número de orden no se usan porque pueden repetirse en el origen; se copian igual. Si un nombre se repite en el origen, el cargue se cancela y lo muestra.
- Las tipologías sin padre no están en el origen.

## 4. Scripts

| Archivo | Qué hace |
|---|---|
| `01_insert.sql` | Exige el área `GC_ARGO`, los tipos `COM`, `CON` y `TE`, y los tipos de Orden `ORS` y `OCOM` activos. Copia las tipologías de Contrato que no cuelguen ya del tipo de Orden con el mismo nombre (con o sin marca), sin fijar ids. Si un rollback las dejó inactivas, las reactiva en vez de duplicarlas. Se cancela si no hay origen, si un nombre se repite en el origen o si la descripción con la marca supera 100 caracteres. Una segunda ejecución no cambia nada |
| `02_rollback.sql` | Borrado lógico: pone `activo = FALSE` en las tipologías de `ORS` y `OCOM` con la marca. No usa `DELETE`. Se cancela si alguna tiene hijos o periodos activos. Conserva las que no tienen la marca. Una segunda ejecución avisa que no hay nada que revertir |
| `03_verification.sql` | Solo lectura; sirve antes y después del cargue. (1) Resumen por tipo de Orden: antes `SIN_TIPOLOGIAS` y después `OK`, con todas las del origen activas y con la marca. (2) Detalle de cada tipología en cada Orden: `OK`, `FALTA`, `INACTIVA` u `OK_SIN_MARCA`. (3) Tipologías de Orden que no están en Contrato. (4) Duplicados por nombre. (5) Códigos repetidos del origen |

Orden de despliegue:
1. Ejecutar `03_verification.sql`. La sección 1 debe decir `SIN_TIPOLOGIAS` en `ORS` y `OCOM`.
2. Ejecutar `01_insert.sql` y luego `03_verification.sql`. La sección 1 debe decir `OK`; las secciones 3 y 4, sin filas.
3. No hace falta desplegar código: el MF lee las tipologías de Parámetros por `gestion_contractual_mid`. Si el MID las tiene en caché, se ven cuando esta expire o al reiniciarlo.

Antes del rollback en un ambiente con Órdenes registradas, confirmar en la base de Gestión Contractual cuáles las usan. El borrado lógico no rompe esos contratos, pero sus tipologías dejan de ofrecerse:

```sql
SELECT id, tipologia_especifica_id FROM gestion_contractual.contrato_general
WHERE tipologia_especifica_id IN (/* copia_id de la verificación, sección 2 */);
```

## 5. Pruebas

En PostgreSQL 14 local con el DDL de `parametros_crud` (`database/scripts/20211220_191816_initial_from_sql.up.sql`), 2026-12-29, con una semilla igual a Parámetros de pruebas en el área `GC_ARGO` (33 tipologías en el origen) y un parámetro de otra área con el mismo nombre de una tipología, colgado de `ORS`.

| Caso | Resultado |
|---|---|
| Verificación previa | `SIN_TIPOLOGIAS` en `ORS` y `OCOM`, con 33 esperadas |
| Primer cargue | 66 filas activas con marca; verificación `OK` en las 66; 0 adicionales y 0 duplicados |
| Segundo cargue | Sin cambios: la tabla queda idéntica |
| Origen y parámetro de otra área | Sin cambios |
| Rollback | Las 66 quedan inactivas; 0 borradas |
| Segundo rollback | Avisa que no hay nada que revertir |
| Cargue después del rollback | Reactiva las 66; 0 filas nuevas |
| Rollback con un hijo activo | Se cancela sin cambios |
| Nombre repetido en el origen | El cargue se cancela y lo nombra |
| `OCOM` inactivo | El cargue se cancela |
| Ya existe una tipología igual sin marca en `ORS` | No se duplica; la verificación la marca `OK_SIN_MARCA` y el rollback la conserva |
| Descripción de más de 100 caracteres con la marca | El cargue se cancela y la nombra |
