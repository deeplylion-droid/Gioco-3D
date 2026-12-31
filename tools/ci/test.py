#!/usr/bin/env python3
"""I test della CI: li legge da tools/ci/elenco/*.toml, li divide fra i lavori paralleli e li esegue.

    python3 tools/ci/test.py controlla               l'elenco è scritto bene e nessun godot/tests/test_*.gd è rimasto fuori
    python3 tools/ci/test.py elenca [parola...]      i test (o solo quelli che contengono una delle parole)
    python3 tools/ci/test.py esegui parola...        esegue qui quelli che contengono una delle parole (nome o file)
    python3 tools/ci/test.py esegui --subito         quelli veloci che la CI fa subito dopo l'importazione
    python3 tools/ci/test.py esegui --gruppo 3/10    il terzo di dieci gruppi (lo usa la CI)
    python3 tools/ci/test.py dividi 10               come vengono i gruppi
    python3 tools/ci/test.py riepilogo cartella      il verdetto: tutti eseguiti, tutti verdi (lo usa la CI)
    python3 tools/ci/test.py tempi cartella          aggiorna tools/ci/tempi.json dagli esiti di un giro

Com'è fatto un elenco: tools/ci/elenco/LEGGIMI.md. In una sessione gli "esegui" passano da soli dal lucchetto dei render.
"""
import glob
import hashlib
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import threading
import time
import tomllib

RADICE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ELENCO = os.path.join(RADICE, "tools/ci/elenco")
TEMPI = os.path.join(RADICE, "tools/ci/tempi.json")
FUORI = os.path.join(ELENCO, "fuori_dalla_ci.txt")
REGISTRI = os.environ.get("REGISTRI", os.path.join(RADICE, "build/registri"))
LUCCHETTO = "/home/user/tools/render.lock"
CHIAVI = {"nome", "file", "fps", "argomenti", "ambiente", "vulkan", "thread", "limite_minuti", "vietato", "subito", "da_zero", "comando", "crollo_in_chiusura"}
LIMITE_MINUTI = 10       # un test che dura di più (o più di 4 volte il suo tempo solito) viene fermato e conta come fallito
SECONDI_NUOVO = 45       # la stima per un test che non è ancora in tempi.json
CI = os.environ.get("GITHUB_ACTIONS") == "true"


def leggi():
    """Tutti i test, in ordine; esce con un errore chiaro se un elenco è scritto male."""
    tempi = json.load(open(TEMPI)) if os.path.exists(TEMPI) else {}
    test, errori, nomi = [], [], {}
    for percorso in sorted(glob.glob(os.path.join(ELENCO, "*.toml"))):
        breve = os.path.relpath(percorso, RADICE)
        try:
            with open(percorso, "rb") as f:
                dati = tomllib.load(f)
        except tomllib.TOMLDecodeError as e:
            errori.append(f"{breve}: non si legge: {e}")
            continue
        if set(dati) - {"test"}:
            errori.append(f"{breve}: fuori dai blocchi [[test]] c'è {sorted(set(dati) - {'test'})}")
        for t in dati.get("test", []):
            nome = t.get("nome", "")
            if not nome:
                errori.append(f"{breve}: un [[test]] senza nome")
                continue
            if set(t) - CHIAVI:
                errori.append(f"{breve}: «{nome[:70]}»: chiavi sconosciute {sorted(set(t) - CHIAVI)}")
            if ("file" in t) == ("comando" in t):
                errori.append(f"{breve}: «{nome[:70]}»: serve o file o comando, uno solo")
            if "file" in t and not os.path.exists(os.path.join(RADICE, "godot/tests", t["file"])):
                errori.append(f"{breve}: «{nome[:70]}»: godot/tests/{t['file']} non c'è")
            if nome in nomi:
                # (scritto due volte, di solito dopo un'unione: si esegue una volta sola, la prima)
                print(f"avviso: «{nome[:70]}» sta in {breve} e in {nomi[nome]}", file=sys.stderr)
                continue
            nomi[nome] = breve
            t["da"] = breve
            t["id"] = hashlib.sha1(nome.encode()).hexdigest()[:10]
            t["secondi"] = tempi.get(nome, SECONDI_NUOVO)
            test.append(t)
    # i test delle squadre si trovano da soli: godot/tests/squadre/<squadra>/test_*.gd, senza nessun elenco. Le opzioni, se
    # servono, in una riga del file: ## CI: {"fps": 0, "vulkan": true}
    scritti = {t.get("file") for t in test}
    for percorso in sorted(glob.glob(os.path.join(RADICE, "godot/tests/squadre/*/test_*.gd"))):
        f = os.path.relpath(percorso, os.path.join(RADICE, "godot/tests"))
        if f in scritti:
            continue
        righe = open(percorso, encoding="utf-8").read().splitlines()
        t = {"file": f, "nome": f}
        for r in righe[:40]:
            if r.startswith("## CI:"):
                try:
                    t.update(json.loads(r[6:]))
                except ValueError as e:
                    errori.append(f"godot/tests/{f}: la riga «## CI:» non è JSON: {e}")
        if set(t) - CHIAVI:
            errori.append(f"godot/tests/{f}: chiavi sconosciute {sorted(set(t) - CHIAVI)}")
        t["da"] = "godot/tests/" + f
        t["id"] = hashlib.sha1(f.encode()).hexdigest()[:10]
        t["secondi"] = tempi.get(t["nome"], SECONDI_NUOVO)
        test.append(t)
    if errori:
        print("\n".join("::error::" + e if CI else e for e in errori))
        sys.exit(1)
    return test


def usa_vulkan(t):
    return t.get("vulkan", False) or "vulkan" in t.get("comando", "")


def gruppi(test, n):
    """Divide i test (tranne quelli subito) in n gruppi: i più lunghi per primi, ognuno nel gruppo più scarico."""
    g = [[] for _ in range(n)]
    carico = [0.0] * n
    for t in sorted((t for t in test if not t.get("subito")), key=lambda t: (-t["secondi"], t["nome"])):
        i = carico.index(min(carico))
        g[i].append(t)
        # chi usa Vulkan paga una volta l'installazione dei driver
        carico[i] += t["secondi"] + 2 + (25 if usa_vulkan(t) and not any(usa_vulkan(x) for x in g[i][:-1]) else 0)
    ordine = {t["id"]: k for k, t in enumerate(test)}
    return [(sorted(x, key=lambda t: ordine[t["id"]]), c) for x, c in zip(g, carico)]


def comando(t):
    if "comando" in t:
        return t["comando"]
    fps = t.get("fps", 60)
    parti = ["godot"] + ([] if t.get("vulkan") else ["--headless"]) + ["--path", "godot"]
    if t.get("vulkan"):
        parti += ["--rendering-driver", "vulkan", "--resolution", "320x180"]
    if fps:
        parti += ["--fixed-fps", str(fps)]
    parti += ["--script", "res://tests/run.gd", "--", "res://tests/" + t["file"]]
    riga = " ".join(parti) + (" " + t["argomenti"] if t.get("argomenti") else "")
    if t.get("vulkan"):
        riga = 'tools/ci/senza_bug.sh xvfb-run -a -s "-screen 0 320x180x24" ' + riga
    return riga


def prepara_vulkan():
    if shutil.which("xvfb-run") and glob.glob("/usr/share/vulkan/icd.d/lvp_icd*.json"):
        return
    subprocess.run("sudo apt-get update -qq && sudo apt-get install -y -qq mesa-vulkan-drivers xvfb > /dev/null", shell=True, check=True)


# Il renderer software compila le pipeline nella RAM: vicino al limite della macchina il runner non risponde più a GitHub («lost
# communication», senza registro: tre lavori il 25 dicembre). Come nella prova su Vulkan (prova_vulkan.yml): i test col renderer vero girano
# in un recinto di memoria e a priorità bassa: oltre 13,5 GB vanno nello swap (32 GB, build.yml), e al runner ne resta per rispondere.
# («Pipeline del riscaldamento» ne prende più di 30 in tutto: con 16 di swap era un rosso o un runner perso)
# (con 14,5 GB un runner è caduto lo stesso, con 13,5 hanno sempre retto)
RECINTO = ["-p", "MemoryMax=13500M", "-p", "MemorySwapMax=40960M"]
# Un solo magazzino di malloc per tutti i thread che compilano: a parità di lavoro la prova delle pipeline sta in un 30% di memoria in meno
# (misurato il 25 dicembre: 7,9 GB contro 11,3 allo stesso punto; con jemalloc andava peggio)
LEGGERO = {"MALLOC_ARENA_MAX": "1"}
# (sudo butta via l'ambiente, e il suo -E sulle macchine di GitHub non c'è più: quello che serve si ripassa a mano)
AMBIENTE_RECINTO = ["HOME", "USER", "LOGNAME", "PATH", "LANG", "LC_ALL", "SHELL", "TERM", "CI", "GITHUB_ACTIONS", "GODOT_VERSION", "GODOT_BIN_DIR"]


def recinto(unita, suo):
    """Le parole da mettere davanti al comando di un test col renderer vero (vuoto dove systemd-run non c'è). In suo l'ambiente del test."""
    passa = {**{k: os.environ[k] for k in AMBIENTE_RECINTO if k in os.environ}, **suo}
    dopo = ["env"] + [f"{k}={v}" for k, v in passa.items()] + ["nice", "-n", "10", "ionice", "-c3"]

    def davanti(nome):
        return ["sudo", "-n", "systemd-run", "--scope", "--quiet", "--unit=" + nome] + RECINTO \
            + [f"--uid={os.getuid()}", f"--gid={os.getgid()}"] + dopo
    if subprocess.run(davanti(unita + "-c-e") + ["true"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode:
        print("::warning::niente recinto di memoria su questa macchina")
        return []
    return davanti(unita)


def ferma(p, unita):
    """Ferma un test e quello che ha lanciato (dentro il recinto è di un altro gruppo di processi, e sudo è di root)."""
    if unita:
        subprocess.run(["sudo", "-n", "systemctl", "kill", "-s", "KILL", unita + ".scope"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    else:
        os.killpg(p.pid, signal.SIGKILL)


def guarda_memoria(fine, picchi):
    """Ogni 5 secondi quanta memoria resta e quanto swap è preso: il minimo e il massimo vanno in fondo al registro."""
    while not fine.wait(5):
        m = {r.split(":")[0]: int(r.split()[1]) // 1024 for r in open("/proc/meminfo") if r.split()[1:2]}
        picchi["libera"] = min(picchi["libera"], m["MemAvailable"])
        picchi["swap"] = max(picchi["swap"], m["SwapTotal"] - m["SwapFree"])


FERMO_IN_CHIUSURA = "FERMO MENTRE SI CHIUDE"


def aspetta(p, unita, registro, limite, renderer_vero):
    """Aspetta la fine del test e ne dà il codice d'uscita. Col renderer vero Godot a volte resta fermo mentre si chiude, a prova finita e
    tutta verde («PROVA FINITA: verde», tests/run.gd): il 31 dicembre un test ha aspettato così 34 minuti ed è uscito rosso. Dopo un
    minuto lo si ferma e vale il risultato; nel registro resta dove erano fermi i thread. Nel gioco non succede: Game.esci() chiude da sé."""
    inizio, finita = time.monotonic(), 0.0
    while True:
        try:
            return p.wait(timeout=2)
        except subprocess.TimeoutExpired:
            if time.monotonic() - inizio > limite:
                raise
        if not renderer_vero:
            continue
        with open(registro, "rb") as f:
            f.seek(max(os.path.getsize(registro) - 4000, 0))
            if b"PROVA FINITA: verde" not in f.read():
                continue
        finita = finita or time.monotonic()
        if time.monotonic() - finita < 60:
            continue
        with open(registro, "a", encoding="utf-8") as f:
            f.write(f"\n{FERMO_IN_CHIUSURA}\n" + "\n".join(thread_di_godot()) + "\n")
        ferma(p, unita)
        p.wait()
        return 0


def thread_di_godot():
    """Nome, stato e punto d'attesa nel kernel di ogni thread dei processi di Godot."""
    fuori = []
    for d in glob.glob("/proc/[0-9]*/task/[0-9]*"):
        try:
            if "godot" in open(d + "/../../comm").read().lower():
                stato = open(d + "/stat").read().rsplit(")", 1)[1].split()[0]
                fuori.append("  %s %s %s" % (open(d + "/comm").read().strip(), stato, open(d + "/wchan").read().strip()))
        except OSError:
            pass
    return fuori


MEMORIA_ROVINATA = r"corrupted size vs\. prev_size|double free or corruption|corrupted double-linked list|malloc\(\): |free\(\): "


def finito_bene(testo):
    """Vero se l'ultimo RISULTATO dice zero falliti e solo dopo, alla pulizia finale, il motore trova la memoria rovinata."""
    r = list(re.finditer(r"^RISULTATO: (\d+) controlli ok, (\d+) falliti", testo, re.M))
    return bool(r) and int(r[-1][1]) > 0 and int(r[-1][2]) == 0 and bool(re.search(MEMORIA_ROVINATA, testo[r[-1].end():])) \
        and not re.search(MEMORIA_ROVINATA, testo[:r[-1].start()])


def esegui_uno(t):
    os.makedirs(REGISTRI, exist_ok=True)
    registro = os.path.join(REGISTRI, f"{t['id']}.log")
    if CI:
        # ogni test parte coi dati dell'utente vuoti: l'esito non dipende da quali test ha prima nel gruppo
        # (gli shader già compilati restano, come nella fila di prima: rifarli raddoppiava i test col renderer vero. Li vuole
        # vuoti solo chi prova il primo avvio, «da_zero»)
        for p in glob.glob(os.path.expanduser("~/.local/share/godot/app_userdata/*/*")):
            if t.get("da_zero") or os.path.basename(p) != "shader_cache":
                shutil.rmtree(p) if os.path.isdir(p) and not os.path.islink(p) else os.remove(p)
        if usa_vulkan(t):
            prepara_vulkan()
    pool = os.path.join(RADICE, "godot/override.cfg")
    if t.get("thread"):
        with open(pool, "w") as f:
            f.write(f"[threading]\n\nworker_pool/max_threads={t['thread']}\n")
    limite = int(t["limite_minuti"] * 60 if "limite_minuti" in t else max(LIMITE_MINUTI * 60, t["secondi"] * 4))
    suo = {**(LEGGERO if usa_vulkan(t) else {}), **{k: str(v) for k, v in t.get("ambiente", {}).items()}}
    ambiente = {**os.environ, **suo}
    inizio = time.monotonic()
    scaduto = False
    unita = "prova-" + re.sub(r"[^a-zA-Z0-9]+", "-", t["id"]).strip("-")[:80]
    davanti = recinto(unita, suo) if CI and usa_vulkan(t) else []
    unita = unita if davanti else ""
    fine, picchi = threading.Event(), {"libera": 1 << 30, "swap": 0}
    if davanti:
        threading.Thread(target=guarda_memoria, args=(fine, picchi), daemon=True).start()
    # l'uscita va in un file e non in una pipe: con una pipe le righe dei test costavano millisecondi (Build 51039577674)
    try:
        with open(registro, "wb") as f:
            p = subprocess.Popen(davanti + ["bash", "-e", "-c", comando(t)], cwd=RADICE, stdout=f, stderr=subprocess.STDOUT,
                                 env=ambiente, start_new_session=True)
            # (se fermano questo script, si ferma anche il test: se no resta a occupare la macchina)
            signal.signal(signal.SIGTERM, lambda *_: (ferma(p, unita), sys.exit(143)))
            try:
                codice = aspetta(p, unita, registro, limite, usa_vulkan(t))
            except subprocess.TimeoutExpired:
                scaduto = True
                ferma(p, unita)
                codice = p.wait()
    finally:
        fine.set()
        if t.get("thread") and os.path.exists(pool):
            os.remove(pool)
    secondi = time.monotonic() - inizio
    testo = open(registro, encoding="utf-8", errors="replace").read()
    motivi = []
    if scaduto:
        motivi.append(f"fermato dopo {limite // 60} minuti")
    elif codice == 134 and t.get("crollo_in_chiusura") and not usa_vulkan(t) and finito_bene(testo):
        # (il motore si interrompe mentre si chiude, a test finito e tutto verde: si vede, ma non è un rosso)
        print(f"{'::warning::' if CI else 'AVVISO '}{t['nome'][:120]}: codice 134 in chiusura, dopo il RISULTATO: {t['crollo_in_chiusura']}")
    elif codice:
        motivi.append(f"codice d'uscita {codice}")
    elif FERMO_IN_CHIUSURA in testo:
        print(f"{'::warning::' if CI else 'AVVISO '}{t['nome'][:120]}: a prova finita il motore è rimasto fermo mentre si chiudeva, l'ho fermato io")
        # (quello che avrebbe guardato senza_bug.sh)
        if "ERROR: BUG," in testo:
            motivi.append("errore interno del motore (ERROR: BUG,)")
    for v in t.get("vietato", []):
        if v in testo:
            motivi.append(f"nell'uscita c'è «{v}»")
    print(f"::group::{'ROSSO' if motivi else 'verde'} {secondi:5.0f} s  {t['nome']}" if CI else f"--- {t['nome']}")
    print(comando(t).strip())
    print(testo if CI or motivi else "\n".join(testo.splitlines()[-3:]))
    if davanti and picchi["libera"] < 1 << 30:
        print(f"MEMORIA della macchina: al minimo {picchi['libera']} MB liberi, swap fino a {picchi['swap']} MB")
    if CI:
        print("::endgroup::")
    righe = []
    if motivi:
        righe = [r.strip()[:300] for r in testo.splitlines()
                 if re.search(r"FALLITO|^\s*KO\s|^\s*FAIL|SCRIPT ERROR|Parse Error|ERROR: BUG|signal \d+|NUOVO |::error", r)][:12]
        print(f"{'::error::' if CI else ''}{t['nome'][:120]}: {'; '.join(motivi)}" + (f" ({t['da']})" if t["da"] else ""))
        for r in righe:
            print("    " + r)
    sys.stdout.flush()
    return {"nome": t["nome"], "id": t["id"], "da": t["da"], "secondi": round(secondi, 1), "ok": not motivi, "motivi": motivi, "righe": righe}


def aggiorna_classi():
    """Uno script nuovo con class_name non si vede finché Godot non rilegge il progetto: qui da solo, se serve."""
    cache = os.path.join(RADICE, "godot/.godot/global_script_class_cache.cfg")
    quando = os.path.getmtime(cache) if os.path.exists(cache) else 0
    note = open(cache, encoding="utf-8").read() if quando else ""
    for p in glob.glob(os.path.join(RADICE, "godot/**/*.gd"), recursive=True):
        if os.path.getmtime(p) > quando:
            m = re.search(r"^class_name\s+(\w+)", open(p, encoding="utf-8").read(), re.M)
            if m and f'"{m[1]}"' not in note:
                print(f"classe nuova {m[1]}: rileggo il progetto")
                subprocess.run(["godot", "--headless", "--path", "godot", "--import"], cwd=RADICE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                return


def esegui(test, etichetta):
    if not test:
        print("nessun test")
        sys.exit(1)
    if not CI and os.path.isdir(os.path.dirname(LUCCHETTO)) and not os.environ.get("LUCCHETTO_PRESO"):
        os.environ["LUCCHETTO_PRESO"] = "1"
        os.execvp("flock", ["flock", LUCCHETTO, sys.executable] + sys.argv)
    if not CI:
        aggiorna_classi()
    esiti = [esegui_uno(t) for t in test]
    with open(os.path.join(REGISTRI, f"esiti-{etichetta}.json"), "w") as f:
        json.dump(esiti, f, ensure_ascii=False, indent=1)
    rossi = [e for e in esiti if not e["ok"]]
    print(f"TEST: {len(esiti) - len(rossi)} verdi, {len(rossi)} rossi, {sum(e['secondi'] for e in esiti) / 60:.1f} minuti")
    for e in rossi:
        print("  ROSSO", e["nome"])
    sys.exit(1 if rossi else 0)


def leggi_esiti(cartella):
    esiti = {}
    for p in glob.glob(os.path.join(cartella, "**/esiti-*.json"), recursive=True):
        for e in json.load(open(p)):
            esiti[e["id"]] = e
    return esiti


def riepilogo(test, cartella):
    esiti = leggi_esiti(cartella)
    mancano = [t for t in test if t["id"] not in esiti]
    rossi = [e for e in esiti.values() if not e["ok"]]
    r = [f"## {'Rosso' if rossi or mancano else 'Verde'}: {len(esiti) - len(rossi)} test verdi, {len(rossi)} rossi, {len(mancano)} non eseguiti", ""]
    for e in rossi:
        r += [f"- **{e['nome']}** ({e['da']}): {'; '.join(e['motivi'])}"] + [f"    - `{x}`" for x in e["righe"]]
    r += [f"- NON ESEGUITO: {t['nome']} ({t['da']})" for t in mancano]
    r += ["", "I dieci più lunghi:", ""]
    r += [f"- {e['secondi']:.0f} s · {e['nome'][:100]}" for e in sorted(esiti.values(), key=lambda e: -e["secondi"])[:10]]
    testo = "\n".join(r)
    print(testo)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as f:
            f.write(testo + "\n")
    sys.exit(1 if rossi or mancano else 0)


def controlla(test):
    fuori = {r.split("#")[0].strip() for r in open(FUORI)} - {""}
    citati = " ".join(comando(t) for t in test)
    cartella = os.path.join(RADICE, "godot/tests")
    male = 0
    for p in sorted(glob.glob(os.path.join(cartella, "**/test_*.gd"), recursive=True)):
        f = os.path.relpath(p, cartella)
        if "res://tests/" + f not in citati and f not in fuori:
            print(f"{'::error::' if CI else ''}godot/tests/{f} non è in nessun elenco: mettilo in tools/ci/elenco/<squadra>.toml "
                  "(o, col motivo, in tools/ci/elenco/fuori_dalla_ci.txt)")
            male += 1
    print(f"elenco: {len(test)} test, {len(fuori)} fuori dalla CI col motivo, {male} dimenticati")
    sys.exit(1 if male else 0)


def scelti(test, parole):
    parole = [p.lower() for p in parole]
    return [t for t in test if any(p in (t["nome"] + " " + t.get("file", "") + " " + t["da"]).lower() for p in parole)]


def main():
    a = sys.argv[1:]
    cosa = a[0] if a else ""
    test = leggi()
    if cosa == "controlla":
        controlla(test)
    elif cosa == "elenca":
        for t in scelti(test, a[1:]) if a[1:] else test:
            print(f"{t['secondi']:5.0f} s  {t['nome'][:100]}  [{t['da']}]")
    elif cosa == "dividi":
        for i, (g, c) in enumerate(gruppi(test, int(a[1])), 1):
            print(f"gruppo {i}: {len(g)} test, circa {c / 60:.1f} minuti")
    elif cosa == "esegui" and len(a) > 1:
        if a[1] == "--subito":
            esegui([t for t in test if t.get("subito")], "subito")
        elif a[1] == "--gruppo":
            k, n = map(int, a[2].split("/"))
            esegui(gruppi(test, n)[k - 1][0], str(k))
        else:
            esegui(scelti(test, a[1:]), "scelti")
    elif cosa == "riepilogo":
        riepilogo(test, a[1])
    elif cosa == "tempi":
        tempi = {t["nome"]: t["secondi"] for t in test}
        tempi.update({e["nome"]: max(1, round(e["secondi"])) for e in leggi_esiti(a[1]).values() if e["nome"] in tempi and e["ok"]})
        json.dump(tempi, open(TEMPI, "w"), ensure_ascii=False, indent=0, sort_keys=True)
        print(f"{len(tempi)} tempi scritti")
    else:
        print(__doc__)
        sys.exit(2)


if __name__ == "__main__":
    main()
