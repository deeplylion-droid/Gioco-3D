#!/usr/bin/env python3
"""Controllo delle attese a fotogrammi fuori dall'albero (regola in docs/tecnico/thread/LEGGIMI.md, terza regola).

Un ciclo che a ogni giro fa «await get_tree().process_frame» (o physics_frame, o create_timer) in un nodo che può
uscire dalla scena (una zona scaricata, una morte, il ritorno al titolo) si interrompe con un errore appena il nodo è
fuori dall'albero: get_tree() è nullo, «Invalid access to property or key 'process_frame' on a base object of type
'null instance'», e la funzione resta a metà (i compiti nel thread non aspettati, le luci e le viste non liberate).
Collaudo della 0.5.0, 17 dicembre: SalaTorre._prepara_triangoli_luci in test_continua.

Per ogni «await get_tree()» dentro un ciclo (for o while) controlla che il ciclo più interno che lo contiene abbia un
«is_inside_tree()» (nella testa del ciclo o nel suo corpo) oppure che aspetti dall'albero del gioco
(Engine.get_main_loop()). Gli autoload (sempre nell'albero, [autoload] di project.godot) non contano. I casi sicuri
per altre ragioni si scrivono in tools/ci/attese_albero_ammesse.txt («file | funzione | perché è sicuro»).
Commenti e stringhe non contano. Uso: python3 tools/ci/controllo_attese_albero.py   (esce con 1 se trova un caso)
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
from controllo_attese import senza_stringhe_e_commenti, leggi_elenco  # noqa: E402

ELENCO = "tools/ci/attese_albero_ammesse.txt"
# (i test, gli strumenti e le prove: girano come radice della scena e non escono a metà)
ESCLUSE = ("godot/tests/", "godot/addons/gut/", "godot/tools/", "godot/proposte/")
AWAIT = re.compile(r"\bawait\s+get_tree\s*\(\s*\)")
CICLO = re.compile(r"^\s*(for|while)\b.*:\s*$")
FUNC = re.compile(r"^\s*(?:static\s+)?func\s+(\w+)")
CLASSE = re.compile(r"^\s*class\s+(\w+)")


def autoload(progetto="godot/project.godot"):
    out = set()
    dentro = False
    with open(progetto, encoding="utf-8") as f:
        for riga in f:
            riga = riga.strip()
            if riga.startswith("["):
                dentro = riga == "[autoload]"
                continue
            if dentro and "=" in riga:
                p = riga.split("=", 1)[1].strip().strip('"').lstrip("*")
                out.add(p.replace("res://", "godot/"))
    return out


def casi_del_file(percorso):
    """[(funzione, riga dell'await, riga del ciclo)] degli await get_tree() in un ciclo senza controllo."""
    righe = []
    with open(percorso, encoding="utf-8") as f:
        for grezza in f:
            r = senza_stringhe_e_commenti(grezza.rstrip("\n"))
            righe.append((len(r) - len(r.lstrip("\t ")), r))
    casi = []
    funzione = "(fuori da una funzione)"
    classi = []
    cicli = []   # [(rientro, indice della riga)]
    for i, (rientro, r) in enumerate(righe):
        if not r.strip():
            continue
        cicli = [c for c in cicli if c[0] < rientro]
        m = CLASSE.match(r)
        if m:
            classi = [c for c in classi if c[0] < rientro] + [(rientro, m.group(1))]
            continue
        m = FUNC.match(r)
        if m:
            classi = [c for c in classi if c[0] < rientro]
            funzione = ".".join([c[1] for c in classi] + [m.group(1)])
            continue
        if CICLO.match(r):
            cicli.append((rientro, i))
        if AWAIT.search(r) and cicli:
            rc, ic = cicli[-1]
            corpo = [righe[ic][1]]
            for j in range(ic + 1, len(righe)):
                if righe[j][1].strip() and righe[j][0] <= rc:
                    break
                corpo.append(righe[j][1])
            testo = "\n".join(corpo)
            if "is_inside_tree()" not in testo and "Engine.get_main_loop()" not in testo:
                casi.append((funzione, i + 1, ic + 1))
    return casi


def main():
    ammessi = leggi_elenco(ELENCO) if os.path.exists(ELENCO) else {}
    sempre = autoload()
    trovati, non_ammessi = 0, 0
    usati = set()
    for cartella, _, files in os.walk("godot"):
        for f in sorted(files):
            if not f.endswith(".gd"):
                continue
            p = os.path.join(cartella, f).replace(os.sep, "/")
            if any(p.startswith(e) for e in ESCLUSE) or p in sempre:
                continue
            for funzione, riga, riga_ciclo in casi_del_file(p):
                trovati += 1
                if (p, funzione) in ammessi:
                    usati.add((p, funzione))
                    print(f"  ammessa  {p}:{riga} {funzione}: {ammessi[(p, funzione)]}")
                    continue
                non_ammessi += 1
                print(f"NON AMMESSA {p}:{riga} in {funzione}: «await get_tree()» nel ciclo della riga {riga_ciclo} senza "
                      f"is_inside_tree(): se il nodo esce dalla scena a metà, get_tree() è nullo e la funzione si "
                      f"interrompe con un errore. Dopo l'attesa controlla is_inside_tree() e finisci pulito, oppure "
                      f"aspetta dall'albero del gioco ((Engine.get_main_loop() as SceneTree).process_frame); se è "
                      f"sicuro per altre ragioni, aggiungi a {ELENCO} la riga «{p} | {funzione} | perché»")
    for k in ammessi:
        if k not in usati:
            print(f"(nell'elenco ma non più nel codice: {k[0]} | {k[1]}; si può togliere)")
    print(f"attese a fotogrammi nei cicli fuori dall'albero: {trovati} in tutto, {trovati - non_ammessi} ammesse, "
          f"{non_ammessi} non ammesse")
    sys.exit(1 if non_ammessi else 0)


if __name__ == "__main__":
    main()
