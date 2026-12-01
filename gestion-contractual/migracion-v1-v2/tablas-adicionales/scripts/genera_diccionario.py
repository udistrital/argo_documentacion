"""Genera diccionario-datos.md desde ddl/tablas-adicionales.sql.

Uso: python3 -I scripts/genera_diccionario.py
Lee las columnas, restricciones y COMMENT ON del DDL; el origen en ARGO v1 de cada
columna está en ORIGEN_V1 (abajo). Si se cambia el DDL, se vuelve a ejecutar.
"""
import pathlib
import re

BASE = pathlib.Path(__file__).resolve().parent.parent
DDL = (BASE / "ddl" / "tablas-adicionales.sql").read_text()

AUDITORIA = "Generado por la carga"
ORIGEN_V1 = {
    "migracion_lote": {
        "nombre": "Lo asigna quien ejecuta la carga",
        "fuente": "Identificación del respaldo o dump de ARGO v1 usado",
        "usuario": "current_user de la sesión de carga",
    },
    "migracion_correspondencia": {
        "tabla_origen": "Nombre de la tabla v1 (argo.contrato_general, argo.contrato_suscrito, argo.contrato_estado, argo.contrato_disponibilidad, argo.registro_presupuestal_disponibilidad, argo.poliza, argo.amparo_poliza, argo.amparo_contrato, argo.acta_inicio, argo.contrato_arrendamiento)",
        "llave_origen": "PK v1: numero_contrato|vigencia en contrato_general; id, id_poliza o consecutivo_contrato_suscrito en las demás",
        "tabla_destino": "Tabla v2 donde quedó la fila",
        "id_destino": "id generado en v2",
        "contrato_general_id": "Contrato v2 resuelto con numero_contrato|vigencia de v1",
    },
    "migracion_homologacion": {
        "tabla_origen": "argo.parametros, argo.estado_contrato, argo.tipo_contrato, argo.cargo_supervisor_temporal, argo.ordenadores; columnas de texto o código de argo.contrato_general (sede_solicitante, dependencia_solicitante, unidad_ejecutora, vigencia)",
        "valor_origen": "id o valor en v1 (parametros.id_parametro, estado_contrato.id, texto de sede o dependencia…)",
        "descripcion_origen": "parametros.descripcion, estado_contrato.nombre_estado, tipo_contrato.tipo_contrato…",
        "columna_destino": "Columna *_id de v2 (26 hacia Parámetros CRUD; sede y dependencia solicitante legado hacia OIKOS)",
        "tipo_parametro_id": "Lo define el analista",
        "valor_destino": "Lo define el analista",
    },
    "migracion_registro_legado": {
        "tabla_origen": "Tabla v1 de la fila conservada (lugar_ejecucion, contrato_suscrito, supervisor_contrato, ordenadores, ordenador_gasto, contrato_general…)",
        "llave_origen": "PK v1 de la fila conservada",
        "contrato_general_id": "Contrato v2 relacionado (vía migracion_correspondencia)",
        "motivo": "Lo asigna la regla de carga (reglas-migracion.md §5)",
        "columnas": "Columnas v1 que no pasaron completas",
        "datos_origen": "row_to_json de la fila v1 completa",
    },
}

tablas = {}
for nombre, cuerpo in re.findall(r"CREATE TABLE (\w+) \((.*?)\n\);", DDL, flags=re.S):
    cols, cons, items = [], [], []
    for fila in cuerpo.strip("\n").split("\n"):
        if re.match(r"    \S", fila):
            items.append(fila)
        else:
            items[-1] += " " + fila
    for linea in items:
        linea = " ".join(linea.split()).rstrip(",")
        if linea.startswith("CONSTRAINT"):
            cons.append(linea)
            continue
        m = re.match(r"(\w+) (\w+(?:\(\d+(?:,\d+)?\))?)(.*)", linea)
        col, tipo, resto = m.groups()
        default = re.search(r"DEFAULT (\S+)", resto)
        cols.append({"col": col, "tipo": tipo.lower(), "nulo": "No" if "NOT NULL" in resto else "Sí",
                     "default": (default.group(1) if default.group(1).startswith("'") else default.group(1).lower()) if default else ""})
    tablas[nombre] = {"cols": cols, "cons": cons}

indices = re.findall(r"CREATE INDEX (\w+) ON (\w+)\(([^)]*)\)", DDL)
com_t = dict(re.findall(r"COMMENT ON TABLE (\w+) IS '((?:[^']|'')*)';", DDL))
com_c = {(t, c): v for t, c, v in re.findall(r"COMMENT ON COLUMN (\w+)\.(\w+) IS '((?:[^']|'')*)';", DDL)}


def restricciones(tabla, col):
    r = []
    for c in tablas[tabla]["cons"]:
        nombre = c.split()[1]
        cols = re.search(r"(?:PRIMARY KEY|UNIQUE|FOREIGN KEY) \(([^)]*)\)", c)
        if cols and col in [x.strip() for x in cols.group(1).split(",")]:
            r.append(nombre + (" (cond.)" if "[condicionada]" in c else ""))
        elif "CHECK" in c and re.search(rf"\b{col}\b", c.split("CHECK", 1)[1]):
            r.append(nombre)
    r += [i for i, t, cs in indices if t == tabla and col in [x.strip() for x in cs.split(",")]]
    return ", ".join(r)


out = ["# Diccionario de datos — tablas adicionales de migración (#421)", "",
       "Tablas de apoyo a la migración, en el esquema `gestion_contractual` con el prefijo `migracion_`. Generado con `scripts/genera_diccionario.py` desde `ddl/tablas-adicionales.sql`.", ""]
for t, d in tablas.items():
    out += [f"## `gestion_contractual.{t}`", "", com_t[t].replace("''", "'"), "",
            "| Columna | Tipo | Nulo | Default | Restricción | Descripción | Origen ARGO v1 |",
            "|---|---|---|---|---|---|---|"]
    for c in d["cols"]:
        origen = ORIGEN_V1[t].get(c["col"], AUDITORIA if c["col"] in ("id", "activo", "fecha_creacion", "fecha_modificacion", "fecha_inicio", "fecha_fin", "estado", "migracion_lote_id") else "—")
        desc = com_c[(t, c["col"])].replace("''", "'").replace("|", "\\|")
        out.append(f"| {c['col']} | {c['tipo']} | {c['nulo']} | {c['default']} | {restricciones(t, c['col'])} | {desc} | {origen.replace('|', chr(92) + '|')} |")
    out.append("")
out += ["## Restricciones únicas: columnas que cubre cada una", "",
        "El nombre de una restricción única muestra solo su columna principal (mismo criterio que `uq_consecutivo_elaboracion_contrato_general` en el modelo v2). Estas son las columnas que cubre de verdad:", "",
        "| Tabla | Restricción | Columnas que cubre |", "|---|---|---|"]
for t, d in tablas.items():
    for c in d["cons"]:
        m = re.match(r"CONSTRAINT (uq_\w+) UNIQUE \(([^)]*)\)", c)
        if m:
            out.append(f"| {t} | {m.group(1)} | {m.group(2)} |")
out.append("")
(BASE / "diccionario-datos.md").write_text("\n".join(out))
print("diccionario-datos.md:", sum(len(d["cols"]) for d in tablas.values()), "columnas en", len(tablas), "tablas")
