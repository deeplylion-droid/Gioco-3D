#!/usr/bin/env python3
"""Ripara negli shader i conti indefiniti su una scheda vera (pow con base negativa), senza cambiare il risultato.

Uso: shader_ripara.py <cartella del progetto godot> [--scrivi]
- pow(X, 2.0) con X che può essere negativo: diventa ((X) * (X)), lo stesso numero
- gli altri casi sono elencati a mano in PUNTI: la base si ferma a zero (o il coseno a uno)
"""
import re, sys, os, subprocess
RAD = sys.argv[1]; SCRIVI = "--scrivi" in sys.argv
QUI = os.path.dirname(os.path.abspath(__file__))
sys.argv = ["x", RAD]
PUNTI = {
    "addons/acqua/shaders/wet_surface.gdshader": [("float ndv = max(dot(NORMAL, VIEW), 1e-4);", "float ndv = clamp(dot(NORMAL, VIEW), 1e-4, 1.0);")],
    "addons/superfici/superficie_vasca.gdshader": [("float ndv = max(dot(NORMAL, VIEW), 1e-4);", "float ndv = clamp(dot(NORMAL, VIEW), 1e-4, 1.0);")],
    "shaders/liquid_fill.gdshader": [("float taglio = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));", "float taglio = max(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0);")],
    "shaders/mare/riflesso_mare.gdshader": [("pow(1.0 - max(dot(n, v), 0.0), 5.0)", "pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0)")],
    "addons/grafica/cielo_tempesta.gdshader": [("pow(1.0 - giu, 6.0)", "pow(max(1.0 - giu, 0.0), 6.0)")],
    "addons/grafica/nave/fascio.gdshader": [("pow(1.0 - UV.y, 1.5)", "pow(max(1.0 - UV.y, 0.0), 1.5)")],
    "addons/grafica/goccia_chiara.gdshader": [("pow(coda, 0.7)", "pow(max(coda, 0.0), 0.7)")],
    "shaders/medusine.gdshader": [("float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));", "float ndv = min(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.0);"),
        ("float edge = 1.0 - abs(across * 2.0 - 1.0);", "float edge = max(1.0 - abs(across * 2.0 - 1.0), 0.0);"),
        ("pow(1.0 - t, 1.3)", "pow(max(1.0 - t, 0.0), 1.3)"), ("pow(1.0 - t, 0.8)", "pow(max(1.0 - t, 0.0), 0.8)")],
}
SALTA_NEG = ("r0 / 0.36", "nave_rumore(", "abs(q.x)", "r * (lungo", "1.0 - ndv")
righe = subprocess.run([sys.executable, os.path.join(QUI, "shader_rischi.py"), RAD], capture_output=True, text=True).stdout.split("\n")
cambi = {}
for r in righe:
    m = re.match(r"^(\S+?):(\d+)  pow\((.*), 2\.0\)  base negativa\?$", r)
    if m and not m.group(3).startswith(SALTA_NEG):
        cambi.setdefault(m.group(1), []).append((int(m.group(2)), m.group(3)))
n = 0
for f in sorted(set(cambi) | set(PUNTI)):
    p = os.path.join(RAD, f)
    if not os.path.exists(p):
        print("MANCA", f); continue
    t = open(p, encoding="utf-8").read(); prima = t
    L = t.split("\n")
    for riga, x in cambi.get(f, []):
        v = "pow(%s, 2.0)" % x
        if v not in L[riga - 1]:
            print("NON TROVATO", f, riga, v); continue
        L[riga - 1] = L[riga - 1].replace(v, "((%s) * (%s))" % (x, x), 1); n += 1
    t = "\n".join(L)
    for a, b in PUNTI.get(f, []):
        if a not in t:
            print("già a posto o diverso:", f, a[:60]); continue
        t = t.replace(a, b); n += 1
    if t != prima:
        print("~", f)
        if SCRIVI:
            # (file nuovo e poi scambio: le copie locali condividono i file con dei collegamenti fisici)
            open(p + ".nuovo", "w", encoding="utf-8").write(t); os.replace(p + ".nuovo", p)
print("CORREZIONI", n)
