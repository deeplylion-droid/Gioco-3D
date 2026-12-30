#!/usr/bin/env python3
"""I lavori di tools/ci/scatti.txt, per il workflow «Scatti dal motore» (rami scatti/<nome>).

Una riga per lavoro, quattro campi separati da |:
    nome | variabili (A=1 B=2, o niente) | test in godot/tests | argomenti dopo la cartella
{} negli argomenti è la cartella degli scatti; se non c'è, la cartella va davanti. Le righe con # non contano.
Al posto del test si può scrivere:
    ci        esegue i test dell'elenco della CI che contengono una delle parole (gli argomenti), come farebbe la build
    script    esegue uno script di godot/tests senza schermo, per esempio check_scripts.gd (il primo argomento)
In questi due casi non servono immagini: conta il codice d'uscita, e i registri tornano con gli scatti.

Uso: scatti.py nomi | elenco | esegui <nome>
Le immagini finiscono in build/scatti/<nome>/, col registro e una riga di tempi e memoria.
"""
import json, os, re, resource, shlex, subprocess, sys, time

RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ELENCO = os.path.join(RADICE, "tools", "ci", "scatti.txt")


def lavori():
    fuori = {}
    for n, riga in enumerate(open(ELENCO, encoding="utf-8"), 1):
        riga = riga.strip()
        if not riga or riga.startswith("#"):
            continue
        campi = [c.strip() for c in riga.split("|")]
        if len(campi) != 4 or not re.fullmatch(r"[a-z0-9_-]+", campi[0]) or campi[0] in fuori:
            sys.exit(f"::error::scatti.txt, riga {n}: servono 4 campi e un nome nuovo ({riga})")
        if campi[2] not in ("ci", "script") and not os.path.exists(os.path.join(RADICE, "godot", "tests", campi[2])):
            sys.exit(f"::error::scatti.txt, riga {n}: godot/tests/{campi[2]} non c'è")
        fuori[campi[0]] = campi[1:]
    return fuori


def esegui(nome):
    variabili, test, argomenti = lavori()[nome]
    dove = os.path.join(RADICE, "build", "scatti", nome)
    os.makedirs(dove, exist_ok=True)
    amb = dict(os.environ, MALLOC_ARENA_MAX="1", XDG_DATA_HOME=os.path.join(RADICE, "build", "dati"))
    os.makedirs(amb["XDG_DATA_HOME"], exist_ok=True)
    for v in shlex.split(variabili):
        k, _, x = v.partition("=")
        amb[k] = x
    arg = [a.replace("{}", dove) for a in shlex.split(argomenti)]
    if test in ("ci", "script"):
        amb["REGISTRI"] = os.path.join(dove, "registri")
        comando = (["python3", "tools/ci/test.py", "esegui", *arg] if test == "ci" else
                   ["godot", "--headless", "--path", "godot", "--script", "res://tests/" + arg[0], "--", *arg[1:]])
        inizio = time.time()
        with open(os.path.join(dove, "registro.txt"), "w", encoding="utf-8") as r:
            esce = subprocess.run(comando, cwd=RADICE, env=amb, stdout=r, stderr=subprocess.STDOUT).returncode
        righe = open(os.path.join(dove, "registro.txt"), encoding="utf-8", errors="replace").read()
        conta = [x.strip() for x in righe.splitlines() if re.search(r"^TEST: |ROSSO|FALLITO|CHECK:|Parse Error", x)]
        riga = "%s: esce %d in %d s\n%s" % (nome, esce, time.time() - inizio, "\n".join("   " + x[:300] for x in conta[:40]))
        open(os.path.join(dove, "esito.txt"), "w", encoding="utf-8").write(riga + "\n")
        print(riga + "\n" + righe[-6000:])
        return esce
    if "{}" not in argomenti:
        arg.insert(0, dove)
    comando = ["xvfb-run", "-a", "-s", "-screen 0 1280x720x24", "godot", "--path", "godot", "--rendering-driver", "vulkan", "--fixed-fps", "60",
               "--resolution", "1280x720", "--script", "res://tests/run.gd", "--", "res://tests/" + test, *arg]
    print(" ".join(shlex.quote(c) for c in comando), flush=True)
    inizio = time.time()
    with open(os.path.join(dove, "registro.txt"), "w", encoding="utf-8") as r:
        esce = subprocess.run(comando, cwd=RADICE, env=amb, stdout=r, stderr=subprocess.STDOUT).returncode
    registro = open(os.path.join(dove, "registro.txt"), encoding="utf-8", errors="replace").read()
    foto = sorted(f for f in os.listdir(dove) if f.endswith((".jpg", ".png")))
    riga = "%s: esce %d in %d s, %.1f GB, %d immagini, %d errori di script" % (
        nome, esce, time.time() - inizio, resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss / 1e6, len(foto), registro.count("SCRIPT ERROR"))
    open(os.path.join(dove, "esito.txt"), "w", encoding="utf-8").write(riga + "\n")
    print(riga)
    print("\n".join(foto))
    print(registro[-3000:])
    return 0 if foto else 1


if __name__ == "__main__":
    if sys.argv[1:] == ["nomi"]:
        print(json.dumps(list(lavori())))
    elif sys.argv[1:] == ["elenco"]:
        for k, v in lavori().items():
            print(k, "|", " | ".join(v))
    elif len(sys.argv) == 3 and sys.argv[1] == "esegui":
        sys.exit(esegui(sys.argv[2]))
    else:
        sys.exit(__doc__)
