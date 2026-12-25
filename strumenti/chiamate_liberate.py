#!/usr/bin/env python3
"""Chiamate a funzioni di script su oggetti che nel frattempo possono essere stati liberati.
In Godot 4.7.2 `x.funzione_di_script()` su un oggetto liberato chiude il processo (signal 11), anche nel gioco esportato; una
proprietà o una funzione del motore danno solo un errore. Le protezioni che valgono: is_instance_valid(x), `if x`, `x != null`, `x and`.
Uso: chiamate_liberate.py <cartella godot> [--tutto]
Cerca, dopo ogni await, le chiamate senza protezione fatta DOPO quell'await. Alto: chi sopravvive al cambio di livello (autoload, funzioni
statiche, RefCounted, figli degli autoload). Medio: i nodi del livello che chiamano qualcosa che un altro può liberare."""
import os, re, sys
G = sys.argv[1].rstrip("/"); TUTTO = "--tutto" in sys.argv
NATIVI = set(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "nativi_472.txt")).read().split())   # (nomi delle funzioni e dei segnali del motore, da --dump-extension-api)
file = []
for r, d, f in os.walk(G):
    d[:] = [x for x in d if x not in (".godot", "scartati", "proposte", "tests", "tools")]
    file += [os.path.join(r, x) for x in f if x.endswith(".gd")]
testo = {p: open(p, encoding="utf-8").read().split("\n") for p in file}
METODI, CLASSI = {}, set()
for p, l in testo.items():
    for x in l:
        m = re.match(r"\s*(?:static\s+)?func\s+(\w+)\s*\(", x)
        if m: METODI.setdefault(m.group(1), set()).add(p)
        m = re.match(r"\s*class_name\s+(\w+)", x) or re.match(r"\s*class\s+(\w+)", x) or re.match(r"\s*(?:static\s+)?const\s+(\w+)\s*(?::[^=]*)?:?=\s*preload", x)
        if m: CLASSI.add(m.group(1))
pg = open(os.path.join(G, "project.godot"), encoding="utf-8").read()
AUTO = dict(re.findall(r'(?m)^(\w+)="\*?res://([^"]+\.gd)"', pg))
CLASSI |= set(AUTO)
SCRIPT = {m for m in METODI if m not in NATIVI}
def blocchi(l):
    """(riga d'inizio, riga di fine, statica, nome) di ogni funzione a livello di file o di classe interna"""
    out, i = [], 0
    while i < len(l):
        m = re.match(r"(\s*)(static\s+)?func\s+(\w+)", l[i])
        if m:
            ind = len(m.group(1).expandtabs(4)); j = i + 1
            while j < len(l) and (not l[j].strip() or l[j].lstrip().startswith("#") or len(re.match(r"\s*", l[j]).group(0).expandtabs(4)) > ind): j += 1
            out.append((i, j, bool(m.group(2)), m.group(3))); i = j
        else: i += 1
    return out
trovati = []
for p, l in testo.items():
    rel = os.path.relpath(p, G); est = next((re.match(r"extends\s+(\S+)", x).group(1) for x in l if re.match(r"extends\s+\S+", x)), "RefCounted")
    vivo = rel in AUTO.values() or est in ("RefCounted", "Resource", "Object")
    for a, b, stat, nome in blocchi(l):
        ult = None
        for i in range(a + 1, b):
            r = re.sub(r"#.*", "", l[i]); s = re.sub(r'"(?:[^"\\]|\\.)*"', '""', r)
            if ult is not None:
                for m in re.finditer(r"(?<![\w.$%\])])([A-Za-z_]\w*)\.(\w+)\(", s):
                    x, f = m.group(1), m.group(2)
                    if f not in SCRIPT or x in CLASSI or x in ("self", "super", "owner") or x[0].isupper(): continue
                    # assegnato dopo l'ultimo await? allora è fresco
                    prima = "\n".join(re.sub(r"#.*", "", y) for y in l[ult:i]) + "\n" + s[:m.start()]
                    if re.search(r"(?:var\s+)?\b%s\b\s*(?::\s*\w+\s*)?:?=(?!=)" % x, prima) or re.search(r"for\s+%s\b" % x, prima): continue
                    if re.search(r"is_instance_valid\(\s*%s\s*\)|\bif\s+(?:not\s+)?%s\b|\b%s\s*(?:!=|==)\s*null|\b(?:and|or|not)\s+%s\b|\b%s\s+(?:and|or|else)\b|\bwhile\s+%s\b" % ((x,) * 6), prima): continue
                    trovati.append(("alto" if vivo or stat else "medio", rel, i + 1, nome, x, f, l[i].strip()[:110]))
            if re.search(r"\bawait\b", s): ult = i
trovati.sort()
for t in trovati:
    if t[0] == "alto" or TUTTO: print("%s  %s:%d  %s()  %s.%s  | %s" % t)
print(sum(t[0] == "alto" for t in trovati), "alti,", sum(t[0] == "medio" for t in trovati), "medi;", len(SCRIPT), "funzioni di script,", len(file), "file")
