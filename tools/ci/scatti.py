#!/usr/bin/env python3
"""I lavori di tools/ci/scatti.txt, per il workflow «Scatti dal motore» (rami scatti/<nome>).

Una riga per lavoro, quattro campi separati da |:
    nome | variabili (A=1 B=2, o niente) | test in godot/tests | argomenti dopo la cartella
{} negli argomenti è la cartella degli scatti; se non c'è, la cartella va davanti. Le righe con # non contano.
Al posto del test si può scrivere:
    ci        esegue i test dell'elenco della CI che contengono una delle parole (gli argomenti), come farebbe la build
    script    esegue uno script di godot/tests senza schermo, per esempio check_scripts.gd (il primo argomento)
    sh        esegue uno script di shell del progetto, per esempio tools/ci/robustezza.sh 12 nuova 8
    gioco     il gioco vero, dal titolo, coi suoi argomenti (--partenza=torre --preset=basso ...: menu_principale.gd), come la prova su
              Vulkan ma dal progetto. Se resta fermo ad aspettare un caricamento, le tracce di tutti i thread (tracce_*.txt)
In questi casi non servono immagini: conta il codice d'uscita, e i registri tornano con gli scatti.

Uso: scatti.py nomi | elenco | esegui <nome>
Le immagini finiscono in build/scatti/<nome>/, col registro e una riga di tempi e memoria.
"""
import json, os, re, resource, shlex, shutil, subprocess, sys, time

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
        if campi[2] not in ("ci", "script", "sh", "gioco") and not os.path.exists(os.path.join(RADICE, "godot", "tests", campi[2])):
            sys.exit(f"::error::scatti.txt, riga {n}: godot/tests/{campi[2]} non c'è")
        fuori[campi[0]] = campi[1:]
    return fuori


def figli(capo):
    """I processi col gioco avviati da «capo», e solo quelli: su una macchina con altri Godot aperti non si tocca nient'altro."""
    padri = {}
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            padri[int(pid)] = int(open("/proc/%s/stat" % pid).read().rsplit(")", 1)[1].split()[1])
        except OSError:
            pass
    fuori = []
    for pid in padri:
        su = pid
        while su > 1 and su != capo:
            su = padri.get(su, 0)
        try:
            if su == capo and "godot" in os.path.basename(os.readlink("/proc/%d/exe" % pid)).lower():
                fuori.append(pid)
        except OSError:
            pass
    return fuori


def corri(comando, amb, registro):
    """Lancia la prova e la aspetta. Col renderer vero Godot a volte resta fermo mentre si chiude, a immagini già fatte: quando run.gd ha
    scritto «SI CHIUDE» e dopo mezzo minuto il processo c'è ancora, si scrive nel registro dove sono fermi i suoi thread e lo si termina.
    (Nel gioco non succede: Game.esci() chiude il processo da sé.)"""
    with open(registro, "w", encoding="utf-8") as r:
        p = subprocess.Popen(comando, cwd=RADICE, env=amb, stdout=r, stderr=subprocess.STDOUT)
        da = 0.0
        while p.poll() is None:
            time.sleep(2)
            if da == 0.0:
                da = time.time() if "SI CHIUDE" in open(registro, encoding="utf-8", errors="replace").read() else 0.0
            elif time.time() - da > 30:
                for pid in figli(p.pid):
                    r.write("\nFERMO MENTRE SI CHIUDE, processo %d:\n" % pid)
                    for t in sorted(os.listdir("/proc/%d/task" % pid)):
                        try:
                            stato = open("/proc/%s/task/%s/stat" % (pid, t)).read().rsplit(")", 1)[1].split()[0]
                            nome, dove = (open("/proc/%s/task/%s/%s" % (pid, t, f)).read().strip() for f in ("comm", "wchan"))
                            r.write("   %s %s %s\n" % (nome, stato, dove))
                        except OSError:
                            pass
                    r.flush()
                    os.kill(pid, 9)
                break
        return p.wait()


def gioco(dove, amb, arg):
    """Il gioco vero con gli argomenti della prova. THREAD=8 nelle variabili: tanti thread nel pool, come su un PC normale."""
    prova = os.path.join(dove, "prova.log")
    open(prova, "w").close()
    if amb.get("THREAD"):
        with open(os.path.join(RADICE, "godot", "override.cfg"), "a", encoding="utf-8") as f:
            f.write("\n[threading]\nworker_pool/max_threads=%s\n" % amb["THREAD"])
    if not shutil.which("gdb"):
        subprocess.run("sudo apt-get install -y -qq gdb > /dev/null", shell=True)
    comando = ["xvfb-run", "-a", "-s", "-screen 0 640x360x24", "godot", "--path", "godot", "--rendering-driver", "vulkan", "--resolution", "640x360", "--",
               *arg, "--registro-prova=" + prova]
    # (MUTA: la prima immagine di una zona, qui senza scheda video, tiene fermo tutto anche 11 minuti: gli shader si compilano disegnando)
    limite, fermo, muta_da, tracce, da = float(amb.get("LIMITE", 3000)), float(amb.get("FERMO", 240)), float(amb.get("MUTA", 960)), 0, 0.0
    inizio = time.time()
    with open(os.path.join(dove, "registro.txt"), "w", encoding="utf-8") as r:
        p = subprocess.Popen(comando, cwd=RADICE, env=amb, stdout=r, stderr=subprocess.STDOUT)
        while p.poll() is None and time.time() - inizio < limite:
            time.sleep(10)
            righe = open(prova, encoding="utf-8", errors="replace").read().splitlines()
            ultima = next((x for x in reversed(righe) if "PROVA t=" in x), "")
            muta = time.time() - os.path.getmtime(prova) > muta_da and "Caricamento" not in ultima
            if muta or "carica=[" in ultima:
                da = da or time.time()
            else:
                da = 0.0
            if da and (muta or time.time() - da > fermo) and tracce < 3:
                tracce += 1
                da = time.time() - fermo / 2
                for pid in figli(p.pid):
                    with open(os.path.join(dove, "tracce_%d.txt" % tracce), "w", encoding="utf-8") as f:
                        f.write(ultima + "\n")
                        f.flush()
                        subprocess.run(["sudo", "timeout", "120", "gdb", "-p", str(pid), "-batch", "-nx", "-ex", "set pagination off", "-ex", "info threads",
                                        "-ex", "thread apply all bt 40"], stdout=f, stderr=subprocess.STDOUT)
            if muta and tracce >= 3:
                break
        if p.poll() is None:
            for pid in figli(p.pid):
                os.kill(pid, 9)
            p.wait()
    righe = open(prova, encoding="utf-8", errors="replace").read()
    eventi = [x for x in righe.splitlines() if "PROVA: " in x]
    riga = "esce %s in %d s, %d tracce\n%s" % (p.returncode, time.time() - inizio, tracce, "\n".join("   " + x[:300] for x in eventi[-12:]))
    open(os.path.join(dove, "esito.txt"), "w", encoding="utf-8").write(riga + "\n")
    print(riga + "\n" + righe[-6000:])
    return 0 if "PROVA: RESTATO" in righe else 1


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
    if test == "gioco":
        return gioco(dove, amb, arg)
    if test in ("ci", "script", "sh"):
        amb["REGISTRI"] = os.path.join(dove, "registri")
        comando = (["python3", "tools/ci/test.py", "esegui", *arg] if test == "ci" else ["bash", *arg] if test == "sh" else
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
    esce = corri(comando, amb, os.path.join(dove, "registro.txt"))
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
