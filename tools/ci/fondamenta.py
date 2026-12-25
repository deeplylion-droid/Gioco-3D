#!/usr/bin/env python3
"""Le fondamenta comuni: due squadre che dichiarano la stessa cosa senza saperlo. Rosso se
- due script hanno lo stesso class_name (il gioco non compila più: è successo con Corpo il 24 dicembre);
- project.godot ha due volte la stessa voce (un autoload, una globale degli shader): Godot tiene l'ultima senza dirlo;
- due file di res://lingue/ traducono la stessa frase in modo diverso;
- un innesto sta in una zona che non esiste, o il suo nome non è <ordine>_<squadra>_<cosa>.tscn: nessuno lo monterebbe;
- una funzione anonima è collegata a un singleton del motore (Input, RenderingServer...): se non usa self appartiene allo
  script e non a un nodo, resta collegata oltre la chiusura degli script, e uscendo il motore si interrompe (codice 134,
  «corrupted size vs. prev_size»: Tasti, 25 dicembre). Ci va un metodo del nodo, che si stacca da solo.
Uso: python3 tools/ci/fondamenta.py godot"""
import collections
import csv
import glob
import os
import re
import sys

P = sys.argv[1]
male = []

SINGLETON = "Input|InputMap|RenderingServer|AudioServer|DisplayServer|PhysicsServer[23]D|NavigationServer[23]D|TranslationServer|" \
    "ProjectSettings|ThemeDB|XRServer|CameraServer|Engine|OS|Time"
ANONIMA = re.compile(rf"^[^#\n]*\b({SINGLETON})\.(?:\w+\.connect\(\s*|connect\([^,\n]+,\s*)func\b", re.M)

classi = collections.defaultdict(list)
for r, sotto, file in os.walk(P):
    sotto[:] = [d for d in sotto if d != ".godot"]
    for f in file:
        if f.endswith(".gd"):
            testo = open(os.path.join(r, f), encoding="utf-8").read()
            for a in ANONIMA.finditer(testo):
                male.append(f"{os.path.relpath(os.path.join(r, f), P)}:{testo.count(chr(10), 0, a.start()) + 1}: funzione anonima collegata a "
                            f"{a[1]}: ci va un metodo del nodo (se no il gioco può interrompersi uscendo, codice 134)")
            m = re.search(r"^class_name\s+(\w+)", testo, re.M)
            if m:
                classi[m[1]].append(os.path.relpath(os.path.join(r, f), P))
male += [f"class_name {c} in {len(f)} script: {', '.join(f)}" for c, f in classi.items() if len(f) > 1]

sezione, viste = "", set()
for riga in open(os.path.join(P, "project.godot"), encoding="utf-8"):
    if re.match(r"^\[\w+\]\s*$", riga):
        sezione = riga.strip()
        if sezione in viste:
            male.append(f"project.godot: la sezione {sezione} c'è due volte")
        viste.add(sezione)
    m = re.match(r"^([\w./]+)=", riga)
    if m:
        if (sezione, m[1]) in viste:
            male.append(f"project.godot {sezione}: {m[1]} c'è due volte")
        viste.add((sezione, m[1]))

frasi = {}
for f in sorted(glob.glob(os.path.join(P, "lingue/*.csv"))):
    for riga in csv.reader(open(f, encoding="utf-8")):
        if riga and riga[0] != "keys":
            if riga[0] in frasi and frasi[riga[0]][0] != riga[1:]:
                male.append(f"{os.path.basename(f)}: «{riga[0][:50]}» è tradotta in un altro modo in {frasi[riga[0]][1]}")
            frasi.setdefault(riga[0], (riga[1:], os.path.basename(f)))

zone = set(re.findall(r'&"(\w+)"', re.search(r"const ZONE:.*?\]\n", open(os.path.join(P, "scripts/zone/innesti.gd")).read(), re.S)[0]))
innesti = glob.glob(os.path.join(P, "innesti/*/*.tscn"))
for f in innesti:
    zona, nome = f.split(os.sep)[-2:]
    if zona not in zone:
        male.append(f"innesti/{zona}/{nome}: la zona {zona} non c'è in Innesti.ZONE")
    if not re.match(r"^\d\d_[a-z0-9]+(-[a-z0-9]+)*_\w+\.tscn$", nome):
        male.append(f"innesti/{zona}/{nome}: il nome deve essere <due cifre>_<squadra>_<cosa>.tscn")

for m in male:
    print(("::error::" if os.environ.get("GITHUB_ACTIONS") else "ROSSO ") + m)
print(f"fondamenta: {len(classi)} classi, {len(frasi)} frasi, {len(innesti)} innesti, {len(male)} doppioni o nomi sbagliati")
sys.exit(1 if male else 0)
