#!/usr/bin/env python3
"""Cerca negli shader quello che su una scheda vera dà valori indefiniti (NaN, macchie nere).

Uso: shader_rischi.py <cartella del progetto godot>
- pow() con la base che può essere negativa
- smoothstep() coi due bordi numerici al contrario
- sqrt, log, inversesqrt di qualcosa che può essere negativo; normalize e divisioni vanno guardate a mano
"""
import re, sys, os

RAD = sys.argv[1]
SALTA = ("/.godot/", "/scartati/", "/proposte/")

def argomenti(t, i):
    """t[i] è '(' : torna la lista degli argomenti e la posizione dopo ')'."""
    d, out, s = 0, [], i + 1
    for j in range(i, len(t)):
        c = t[j]
        if c in "([":
            d += 1
        elif c in ")]":
            d -= 1
            if d == 0:
                out.append(t[s:j].strip())
                return out, j + 1
        elif c == "," and d == 1:
            out.append(t[s:j].strip()); s = j + 1
    return out, len(t)

SICURI = ("abs(", "clamp(", "max(", "smoothstep(", "fract(", "length(", "saturate(", "step(", "exp(", "distance(", "sqrt(", "dot(NORMAL, NORMAL")

def numero(x):
    try:
        return float(x)
    except ValueError:
        return None

def sicuro(b, righe_prima):
    b = b.strip()
    while b.startswith("(") and argomenti(b, 0)[1] == len(b):
        b = b[1:-1].strip()
    if b.startswith(SICURI):
        k = b.index("(")
        arg, fine = argomenti(b, k)
        if b.startswith("max(") and not any((numero(a) is not None and numero(a) >= 0) or re.match(r"vec\d\(\s*0", a) for a in arg):
            return False
        if b.startswith("clamp(") and (numero(arg[1]) is None or numero(arg[1]) < 0):
            if not re.match(r"vec\d\(\s*0", arg[1]):
                return False
        if fine == len(b):
            return True
        resto = b[fine:].strip()
        return bool(re.match(r"^[*/+]", resto)) and sicuro(resto[1:], righe_prima)
    m = re.match(r"^1\.0\s*-\s*(clamp|smoothstep|saturate|step|fract)\(", b)
    if m:
        return argomenti(b, b.index("(", m.end() - 1))[1] == len(b)
    n = numero(b)
    if n is not None:
        return n >= 0
    # una variabile: la si cerca indietro
    if re.fullmatch(r"[A-Za-z_][\w.]*", b):
        nome = b.split(".")[0]
        if nome in ("COLOR", "UV", "texture"):
            return True
        for r in reversed(righe_prima):
            m = re.search(r"\b(?:float|vec[234])?\s*\b" + re.escape(nome) + r"\s*=\s*([^;=][^;]*);", r)
            if m:
                return sicuro(m.group(1), righe_prima[:righe_prima.index(r)])
            m = re.search(r"uniform\s+\w+\s+" + re.escape(nome) + r"\b(.*)", r)
            if m:
                h = re.search(r"hint_range\(\s*(-?[\d.]+)", m.group(1))
                return (h is not None and float(h.group(1)) >= 0) or "source_color" in m.group(1) or "uniform" in r and "=" in m.group(1) and "-" not in m.group(1)
        return False
    if re.match(r"^texture(Lod|Grad)?\(", b) or re.match(r"^texelFetch\(", b):
        return True
    return False

tot = 0
for d, _, ff in os.walk(RAD):
    for f in ff:
        p = os.path.join(d, f)
        if not f.endswith((".gdshader", ".gdshaderinc", ".glsl")) or any(s in p for s in SALTA):
            continue
        testo = open(p, encoding="utf-8", errors="replace").read()
        pulito = re.sub(r"//[^\n]*", "", testo)
        pulito = re.sub(r"/\*.*?\*/", lambda m: "\n" * m.group(0).count("\n"), pulito, flags=re.S)
        righe = pulito.split("\n")
        for m in re.finditer(r"\b(pow|sqrt|log|log2|inversesqrt|smoothstep|acos|asin)\s*\(", pulito):
            arg, _ = argomenti(pulito, m.end() - 1)
            riga = pulito.count("\n", 0, m.start()) + 1
            guaio = ""
            if m.group(1) == "smoothstep":
                a, b = numero(arg[0]), numero(arg[1])
                if a is not None and b is not None and a >= b:
                    guaio = "bordi al contrario"
            elif m.group(1) in ("acos", "asin"):
                if not re.match(r"^\s*clamp\(", arg[0]):
                    guaio = "fuori da -1..1?"
            elif not sicuro(arg[0], righe[:riga]):
                guaio = "base negativa?"
            if guaio:
                tot += 1
                print("%s:%d  %s(%s)  %s" % (os.path.relpath(p, RAD), riga, m.group(1), ", ".join(arg)[:110], guaio))
print("TOTALE", tot)
