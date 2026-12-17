#!/usr/bin/env python3
"""Controllo delle attese bloccanti sul thread principale (regola in docs/tecnico/thread/LEGGIMI.md).

Sul thread principale non si aspetta MAI un compito o un caricamento prima che sia finito: si aspetta a fotogrammi
(while not ...is_task_completed(...): await get_tree().process_frame). Un compito nel pool che chiama il RenderingServer
(get_faces, create_convex_shape, surface_get_arrays...) aspetta a sua volta il thread principale: se il principale è
fermo ad aspettare il compito, il gioco si congela per sempre. È successo dalla 0.3.25 alla 0.4.0 (aspetta_facce in
sala_sottomarino.gd, commit a8d7fc57; diagnosi del 17 dicembre sulla Prova su Vulkan).

Cerca negli script del gioco e degli addons (godot/, tranne tests/ e i progetti di prova) ogni:
  wait_for_task_completion, wait_for_group_task_completion, wait_to_finish, Semaphore .wait() e load_threaded_get
e cade se ne trova uno in una funzione che non è nell'elenco dei casi ammessi (tools/ci/attese_ammesse.txt: file,
funzione e perché è sicuro; niente numeri di riga, che si spostano). Commenti e stringhe non contano.
Uso: python3 tools/ci/controllo_attese.py [cartella]   (esce con 1 se trova un caso non ammesso)
     python3 tools/ci/controllo_attese.py --prova       (il controllo stesso, sui file di tools/ci/prove/attese/)
"""
import os
import re
import sys

ELENCO = "tools/ci/attese_ammesse.txt"
PROVE = "tools/ci/prove/attese"
ESCLUSE = ("godot/tests/", "godot/addons/gut/")
ATTESE = [
    ("wait_for_task_completion", re.compile(r"\bwait_for_task_completion\s*\(")),
    ("wait_for_group_task_completion", re.compile(r"\bwait_for_group_task_completion\s*\(")),
    ("wait_to_finish", re.compile(r"\bwait_to_finish\s*\(")),
    ("Semaphore.wait", re.compile(r"\.wait\s*\(\s*\)")),
    ("load_threaded_get", re.compile(r"\bload_threaded_get\s*\(")),
]


def senza_stringhe_e_commenti(riga):
    out = []
    dentro = None
    i = 0
    while i < len(riga):
        c = riga[i]
        if dentro:
            if c == "\\":
                out.append("  ")
                i += 2
                continue
            out.append(" ")
            if c == dentro:
                dentro = None
        elif c in "\"'":
            dentro = c
            out.append(" ")
        elif c == "#":
            break
        else:
            out.append(c)
        i += 1
    return "".join(out)


def attese_del_file(percorso, nome=None):
    """[(nome del file, funzione, cosa, riga)] di ogni attesa nel file."""
    nome = nome or percorso
    trovate = []
    classi = []          # [(rientro, nome)]
    funzione = "(fuori da una funzione)"
    with open(percorso, encoding="utf-8") as f:
        for n, grezza in enumerate(f, 1):
            riga = senza_stringhe_e_commenti(grezza.rstrip("\n"))
            if not riga.strip():
                continue
            rientro = len(riga) - len(riga.lstrip("\t "))
            m = re.match(r"\s*class\s+(\w+)", riga)
            if m:
                classi = [c for c in classi if c[0] < rientro] + [(rientro, m.group(1))]
                continue
            m = re.match(r"\s*(?:static\s+)?func\s+(\w+)", riga)
            if m:
                classi = [c for c in classi if c[0] < rientro]
                funzione = ".".join([c[1] for c in classi] + [m.group(1)])
                continue
            for cosa, rx in ATTESE:
                if rx.search(riga):
                    trovate.append((nome, funzione, cosa, n))
    return trovate


def leggi_elenco(percorso):
    """{(file, funzione): motivo}"""
    ammessi = {}
    with open(percorso, encoding="utf-8") as f:
        for n, riga in enumerate(f, 1):
            riga = riga.strip()
            if not riga or riga.startswith("#"):
                continue
            parti = [p.strip() for p in riga.split("|")]
            if len(parti) < 3 or not parti[2]:
                print(f"{percorso}:{n}: ogni riga è «file | funzione | perché è sicuro»: {riga}")
                sys.exit(2)
            ammessi[(parti[0], parti[1])] = parti[2]
    return ammessi


def controlla(radice, ammessi, prefisso=""):
    trovate = []
    for cartella, _, files in os.walk(radice):
        for f in sorted(files):
            if not f.endswith(".gd"):
                continue
            p = os.path.join(cartella, f).replace(os.sep, "/")
            if any(p.startswith(e) for e in ESCLUSE):
                continue
            trovate += attese_del_file(p, prefisso + os.path.relpath(p, radice).replace(os.sep, "/") if prefisso else p)
    non_ammesse = [t for t in trovate if (t[0], t[1]) not in ammessi]
    usati = {(t[0], t[1]) for t in trovate}
    vecchi = [k for k in ammessi if k not in usati]
    return trovate, non_ammesse, vecchi


def prova():
    """Sui file di prova: devono uscire tutte e sole le righe segnate «# NON AMMESSA»."""
    ammessi = leggi_elenco(os.path.join(PROVE, "ammesse.txt"))
    _, non_ammesse, _ = controlla(PROVE, ammessi, prefisso="prove/")
    trovate = {(t[0], t[3]) for t in non_ammesse}
    attese = set()
    for cartella, _, files in os.walk(PROVE):
        for f in files:
            if f.endswith(".gd"):
                p = os.path.join(cartella, f)
                with open(p, encoding="utf-8") as fh:
                    for n, riga in enumerate(fh, 1):
                        if "# NON AMMESSA" in riga:
                            attese.add(("prove/" + os.path.relpath(p, PROVE).replace(os.sep, "/"), n))
    mancano = sorted(attese - trovate)
    in_piu = sorted(trovate - attese)
    for m in mancano:
        print(f"PROVA: non trovata {m[0]}:{m[1]}")
    for m in in_piu:
        print(f"PROVA: trovata in più {m[0]}:{m[1]}")
    print(f"prova del controllo delle attese: {len(attese)} casi da trovare, {len(trovate)} trovati, "
          f"{'ok' if not mancano and not in_piu else 'SBAGLIATO'}")
    return 0 if not mancano and not in_piu else 1


def main():
    if len(sys.argv) > 1 and sys.argv[1] == "--prova":
        sys.exit(prova())
    radice = sys.argv[1] if len(sys.argv) > 1 else "godot"
    ammessi = leggi_elenco(ELENCO)
    trovate, non_ammesse, vecchi = controlla(radice, ammessi)
    for t in trovate:
        if (t[0], t[1]) in ammessi:
            print(f"  ammessa  {t[0]}:{t[3]} {t[1]} ({t[2]}): {ammessi[(t[0], t[1])]}")
    for t in non_ammesse:
        print(f"NON AMMESSA {t[0]}:{t[3]} in {t[1]}: {t[2]} sul thread principale prima che il compito o il caricamento "
              f"sia finito può congelare il gioco (docs/tecnico/thread/LEGGIMI.md). Aspetta a fotogrammi, oppure, se è "
              f"sicuro, aggiungi a {ELENCO} la riga «{t[0]} | {t[1]} | perché non può bloccarsi»")
    for k in vecchi:
        print(f"(nell'elenco ma non più nel codice: {k[0]} | {k[1]}; si può togliere)")
    print(f"attese bloccanti: {len(trovate)} in tutto, {len(trovate) - len(non_ammesse)} ammesse, "
          f"{len(non_ammesse)} non ammesse")
    sys.exit(1 if non_ammesse else 0)


if __name__ == "__main__":
    main()
