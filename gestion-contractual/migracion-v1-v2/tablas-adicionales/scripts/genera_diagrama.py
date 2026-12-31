"""Genera el diagrama ER (HTML autocontenido) de las tablas adicionales desde ddl/tablas-adicionales.sql.

Uso: python3 -I scripts/genera_diagrama.py <salida.html>
El PNG de evidencias/ se obtiene abriendo el HTML en Chrome headless y tomando la captura.
"""
import html
import pathlib
import re
import sys

BASE = pathlib.Path(__file__).resolve().parent.parent
DDL = (BASE / "ddl" / "tablas-adicionales.sql").read_text()

tablas = {}
for nombre, cuerpo in re.findall(r"CREATE TABLE (\w+) \((.*?)\n\);", DDL, flags=re.S):
    cols, pk, uq, fk = [], set(), set(), set()
    for fila in cuerpo.split("\n"):
        m = re.match(r"    (\w+) (\w+(?:\(\d+\))?)(.*?),?$", fila)
        if m and m.group(1) != "CONSTRAINT":
            cols.append((m.group(1), m.group(2).lower(), "NOT NULL" in m.group(3)))
    for c in re.findall(r"PRIMARY KEY \((\w+)\)", cuerpo):
        pk.add(c)
    for c in re.findall(r"FOREIGN KEY \((\w+)\)", cuerpo):
        fk.add(c)
    tablas[nombre] = dict(cols=cols, pk=pk, fk=fk, ck=re.findall(r"CONSTRAINT (ck_\w+)", cuerpo),
                          uq=re.findall(r"CONSTRAINT (uq_\w+)", cuerpo))

POS = {"migracion_lote": (60, 330), "migracion_correspondencia": (520, 60), "migracion_registro_legado": (520, 560),
       "migracion_homologacion": (1000, 330), "contrato_general": (1000, 60)}
REFS = [("migracion_correspondencia", "migracion_lote_id", "migracion_lote", False),
        ("migracion_registro_legado", "migracion_lote_id", "migracion_lote", False),
        ("migracion_correspondencia", "contrato_general_id", "contrato_general", True),
        ("migracion_registro_legado", "contrato_general_id", "contrato_general", True)]


def caja(nombre, esquema, cols, t=None, ref=False):
    x, y = POS[nombre]
    filas = []
    for c, tipo, nn in cols:
        marca = "PK" if t and c in t["pk"] else ("FK" if t and c in t["fk"] else "")
        filas.append(f'<tr id="{nombre}.{c}"><td class="k">{marca}</td><td class="c">{c}</td>'
                     f'<td class="t">{html.escape(tipo)}</td><td class="n">{"NN" if nn else ""}</td></tr>')
    extra = ""
    if t:
        extra = "".join(f'<div class="r">{r}</div>' for r in t["uq"] + t["ck"])
    clase = "box ref" if ref else "box"
    return (f'<div class="{clase}" id="{nombre}" style="left:{x}px;top:{y}px"><div class="h">{esquema}.<b>{nombre}</b></div>'
            f'<table>{"".join(filas)}</table>{extra}</div>')


cajas = [caja(n, "gestion_contractual", t["cols"], t) for n, t in tablas.items()]
cajas.append(caja("contrato_general", "gestion_contractual", [("id", "serial", True), ("…", "14 tablas del modelo v2", False)], ref=True))
refs_js = ",".join(f'["{a}.{c}","{b}",{str(cond).lower()}]' for a, c, b, cond in REFS)

pagina = f"""<!doctype html><html lang="es"><head><meta charset="utf-8"><title>Tablas de apoyo a la migración</title>
<style>
body{{margin:0;background:#fff;font-family:'DejaVu Sans',Arial,sans-serif;color:#1d2733}}
#lienzo{{position:relative;width:1440px;height:1010px}}
h1{{position:absolute;left:60px;top:10px;margin:0;font-size:20px}}
.sub{{position:absolute;left:60px;top:36px;font-size:12px;color:#5b6775}}
.box{{position:absolute;width:390px;border:1.5px solid #2c5d8f;border-radius:6px;background:#fff;box-shadow:0 1px 3px #0002;font-size:12px}}
.box.ref{{border-style:dashed;border-color:#7f8c8d;width:300px}}
.h{{background:#2c5d8f;color:#fff;padding:6px 8px;border-radius:4px 4px 0 0;font-size:13px}}
.ref .h{{background:#7f8c8d}}
table{{border-collapse:collapse;width:100%}} td{{padding:2px 6px;border-top:1px solid #e3e8ee;white-space:nowrap}}
.k{{width:22px;color:#b5651d;font-weight:bold;font-size:10px}} .t{{color:#5b6775}} .n{{color:#999;font-size:10px;text-align:right}}
.r{{padding:2px 8px;font-size:10px;color:#6b4e9b;border-top:1px dotted #ccc}}
svg{{position:absolute;left:0;top:0;pointer-events:none}}
.ley{{position:absolute;left:60px;top:930px;font-size:12px;color:#5b6775;line-height:1.6}}
</style></head><body><div id="lienzo">
<h1>ARGO · Tablas de apoyo a la migración ARGO v1 → v2 (#421)</h1>
<div class="sub">Propuesta · esquema gestion_contractual, prefijo migracion_ · solo para los registros de v1 que no caben en v2 · generado desde ddl/tablas-adicionales.sql</div>
{''.join(cajas)}
<svg id="s" width="1440" height="1010"></svg>
<div class="ley">PK llave primaria · FK llave foránea · NN not null · morado: restricciones UNIQUE y CHECK<br>
Línea continua: FK hacia el lote · línea discontinua: FK hacia el contrato del modelo v2 (caja gris, ya existe)<br>
Todas las tablas llevan activo, fecha_creacion y fecha_modificacion (lineamientos OAS)</div>
</div><script>
const refs=[{refs_js}], s=document.getElementById('s'), L=document.getElementById('lienzo').getBoundingClientRect();
for (const [fila,dest,cond] of refs) {{
  const a=document.getElementById(fila).getBoundingClientRect(), b=document.getElementById(dest).getBoundingClientRect();
  const y1=a.top+a.height/2-L.top; const der=b.left>a.right;
  const x1=(der?a.right:a.left)-L.left+(der?0:0); const x2=(der?b.left:b.right)-L.left; const y2=b.top+18-L.top+(cond?0:40);
  const mx=(x1+x2)/2;
  const p=document.createElementNS('http://www.w3.org/2000/svg','path');
  p.setAttribute('d',`M${{x1}},${{y1}} C${{mx}},${{y1}} ${{mx}},${{y2}} ${{x2}},${{y2}}`);
  p.setAttribute('fill','none'); p.setAttribute('stroke',cond?'#7f8c8d':'#2c5d8f'); p.setAttribute('stroke-width','1.6');
  if(cond) p.setAttribute('stroke-dasharray','6 4'); s.appendChild(p);
  const c=document.createElementNS('http://www.w3.org/2000/svg','circle'); c.setAttribute('cx',x2); c.setAttribute('cy',y2); c.setAttribute('r',3.5);
  c.setAttribute('fill',cond?'#7f8c8d':'#2c5d8f'); s.appendChild(c);
}}
</script></body></html>"""
pathlib.Path(sys.argv[1]).write_text(pagina)
print("diagrama:", sys.argv[1])
