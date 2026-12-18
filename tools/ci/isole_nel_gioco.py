"""I pezzi staccati dei modelli (tools/blender/controllo_isole.py) guardati nel gioco montato.

Per ogni caso dell'elenco delle isole (--json di controllo_isole.py) prende i vertici del pezzo, li porta in
coordinate di mondo con ogni istanza del suo modello nella zona (tests/strumenti/geometria_zona.gd scrive la
geometria della zona come la costruisce il gioco: mesh visibili, collisioni, CSG, multimesh, anche le parti fatte in
GDScript) e guarda se entro TOLLERANZA c'è un'altra mesh o collisione della scena. Tre esiti:
  STACCATO   in nessuna istanza c'è qualcosa entro 2 mm;
  APPOGGIATO in ogni istanza c'è qualcosa entro 2 mm (il sostegno sta fuori dal modello: era un falso);
  NON_SO     il modello non è in nessuna delle zone date, o le istanze danno esiti diversi.
Non contano come sostegno: il pezzo stesso (i triangoli coi tre vertici sul pezzo) e le collisioni dello stesso
modello (le forme -colonly coprono il pezzo).

Uso: /home/user/tools/blender-venv/bin/python tools/ci/isole_nel_gioco.py isole.json zona1 [zona2 ...] \
         [--uscita esiti.json]
(zona = il prefisso dei file .bin/.json di geometria_zona.gd)
"""

import argparse
import json
import math
import os
import sys

import numpy as np
from scipy.spatial import cKDTree

import bpy  # noqa: F401 (carica mathutils)
from mathutils import Vector
from mathutils.bvhtree import BVHTree

TOLLERANZA = 0.002
## Fin dove si cerca il vicino più vicino (per dire di quanto è staccato nel gioco).
CERCA = 0.5


def carica_zona(pref):
    with open(pref + ".json", encoding="utf-8") as f:
        meta = json.load(f)
    tri = np.fromfile(pref + ".bin", dtype=np.float32).reshape(-1, 3, 3).astype(np.float64)
    nodo = np.empty(len(tri), dtype=np.int32)
    tipo = []
    for k, n in enumerate(meta["nodi"]):
        nodo[n["da"]:n["a"]] = k
    lo = tri.min(axis=1)
    hi = tri.max(axis=1)
    return {"meta": meta, "tri": tri, "nodo": nodo, "lo": lo, "hi": hi, "nome": pref}


def _xf(a):
    b = np.array([[a[0], a[3], a[6]], [a[1], a[4], a[7]], [a[2], a[5], a[8]]])
    return b, np.array(a[9:12])


def esamina(caso, zone):
    v0 = np.array(caso["vertici"], dtype=np.float64)
    tt = caso["triangoli_idx"]
    esiti = []
    for z in zone:
        for ist in z["meta"]["istanze"]:
            if ist["file"] != caso["modello"].replace("godot/", ""):
                continue
            # le copie dei pezzi dei kit: solo l'oggetto del pezzo
            if "radice" in ist and ist["radice"] != caso["pezzo"][0].split("/")[0]:
                continue
            b, o = _xf(ist["xf"])
            v = v0 @ b.T + o
            lo = v.min(axis=0)
            hi = v.max(axis=0)
            m = np.all(z["hi"] >= lo - CERCA, axis=1) & np.all(z["lo"] <= hi + CERCA, axis=1)
            idx = np.nonzero(m)[0]
            # niente le collisioni dello stesso modello
            nodi = z["meta"]["nodi"]
            pref = ist["nodo"] + "/"
            idx = np.array([i for i in idx if not (nodi[z["nodo"][i]]["tipo"] == "collisione"
                                                   and nodi[z["nodo"][i]]["nodo"].startswith(pref))], dtype=np.int64)
            # niente il pezzo stesso: i triangoli coi tre vertici sul pezzo
            if len(idx):
                kd = cKDTree(v)
                t = z["tri"][idx].reshape(-1, 3)
                d, _ = kd.query(t, distance_upper_bound=0.0005)
                proprio = np.isfinite(d).reshape(-1, 3).all(axis=1)
                # il pezzo nel gioco: le sue mesh (i triangoli suoi che non sono collisioni)
                visibile = any(nodi[z["nodo"][i]]["tipo"] != "collisione" for i in idx[proprio])
                idx = idx[~proprio]
            else:
                visibile = False
            # niente i nodi col nome dell'oggetto del pezzo: nel modello il pezzo non tocca niente del suo oggetto, quindi
            # nel gioco sono copie o altre parti dello stesso oggetto (la stessa mesh rifatta, come le travi della sala)
            ogg = caso["pezzo"][0].split("/")[0]
            idx = np.array([i for i in idx if not nodi[z["nodo"][i]]["nodo"].rsplit("/", 1)[-1].startswith(ogg)], dtype=np.int64)
            if not visibile:
                esiti.append({"zona": z["nome"], "istanza": ist["nodo"], "dist": -1.0, "vicino": "", "centro": ((lo + hi) / 2).tolist(),
                              "nascosto": True})
                continue
            centro = ((lo + hi) / 2).tolist()
            if not len(idx):
                esiti.append({"zona": z["nome"], "istanza": ist["nodo"], "dist": math.inf, "vicino": "", "centro": centro})
                continue
            t = z["tri"][idx]
            bvh = BVHTree.FromPolygons([Vector(p) for p in t.reshape(-1, 3)], [(3 * k, 3 * k + 1, 3 * k + 2) for k in range(len(t))])
            best = math.inf
            vic = -1
            for p in v:
                r = bvh.find_nearest(Vector(p), CERCA)
                if r[0] is not None and r[3] < best:
                    best = r[3]
                    vic = r[2]
            # e i vertici della scena vicino alla superficie del pezzo
            isola = BVHTree.FromPolygons([Vector(p) for p in v], tt)
            tv = t.reshape(-1, 3)
            mm = np.all(tv >= lo - CERCA, axis=1) & np.all(tv <= hi + CERCA, axis=1)
            for k in np.nonzero(mm)[0]:
                r = isola.find_nearest(Vector(tv[k]), CERCA)
                if r[0] is not None and r[3] < best:
                    best = r[3]
                    vic = k // 3
            # (le altre parti dello stesso oggetto ci sono anche nel gioco, alla distanza misurata nel modello)
            if caso["distacco_mm"] is not None and caso["distacco_mm"] / 1000.0 < best:
                best = caso["distacco_mm"] / 1000.0
                vic = -1
            esiti.append({"zona": z["nome"], "istanza": ist["nodo"], "dist": best,
                          "vicino": nodi[z["nodo"][idx[vic]]]["nodo"] if vic >= 0 else caso["vicino"], "centro": centro,
                          "checkpoint": min((math.dist(centro, c["p"]) for c in z["meta"]["checkpoint"]), default=None)})
    if not esiti:
        f = caso["modello"].replace("godot/", "")
        if any(i["file"] == f for z in zone for i in z["meta"]["istanze"]):
            return "NON_SO", "pezzo del kit non usato nel gioco", esiti
        if f.startswith("assets/spot/") or f.endswith("sala_monumento.glb"):
            return "NON_SO", "non usato nel gioco (solo nella scena dello spot)", esiti
        return "NON_SO", "il modello non è nelle zone guardate", esiti
    if all(e.get("nascosto") for e in esiti):
        return "NON_SO", "il pezzo non si vede nel gioco (nascosto o tolto dalla scena)", esiti
    esiti = [e for e in esiti if not e.get("nascosto")]
    st = [e["dist"] > TOLLERANZA for e in esiti]
    if all(st):
        return "STACCATO", "", esiti
    if not any(st):
        return "APPOGGIATO", "", esiti
    return "NON_SO", "staccato in %d istanze su %d" % (sum(st), len(st)), esiti


## Di chi è ogni modello (chi lo genera), dal percorso: il primo prefisso che corrisponde.
PROPRIETARI = [
    ("assets/ambiente/torre/", "ambienti-2"), ("assets/ambiente/inseguimento/", "ambienti-2"),
    ("assets/ambienti_tecnici/stanza_pozze/", "enigmi"), ("assets/ambienti_tecnici/corridoio_fiume/", "enigmi"),
    ("assets/ambienti_tecnici/", "ambienti-2"), ("assets/ambiente/dettagli/", "ambienti-2"),
    ("assets/enigma_acquari/", "enigmi"), ("assets/ambiente/sala/", "ambienti-1"), ("assets/ambiente/angoli_sala/", "ambienti-1"),
    ("assets/ambienti_interni/", "ambienti-1"), ("assets/spot/", "ambienti-1"),
]


def proprietario(modello):
    f = modello.replace("godot/", "")
    return next((q for p, q in PROPRIETARI if f.startswith(p)), "?")


def rapporto(out, percorso):
    """L'elenco ripulito in Markdown: staccati davvero (sopra 5 mm e fra 2 e 5 mm nel gioco), appoggiati, non so;
    per proprietario, i pezzi uguali in una riga."""
    def chiave(c):
        d = c["istanze"][0]["dist"] if c["istanze"] else None
        return (c["modello"], c["pezzo"][0].split("/")[0], round(c["dimensione_m"], 2), str(d))

    def righe(cs):
        g = {}
        for c in cs:
            g.setdefault(chiave(c), []).append(c)
        r = []
        for k, v in sorted(g.items(), key=lambda kv: -kv[1][0]["dimensione_m"]):
            c = v[0]
            i = c["istanze"][0] if c["istanze"] else {}
            ck = i.get("checkpoint")
            r.append("| %s | %s | %s | %.2f m %s | %s | %s | %s | %s |" % (
                ("x%d" % len(v)) if len(v) > 1 else "", c["modello"].replace("assets/", ""), c["pezzo"][0].split("/")[0],
                c["dimensione_m"], c["misure_m"], c["distacco_mm"] if c["distacco_mm"] is not None else ">500",
                i.get("dist", "-"), i.get("vicino", "").split("/")[-1][:40] or "-",
                ("%.0f m" % ck) if ck is not None else "-"))
        return r

    testa = ["| n | modello | oggetto | pezzo | nel modello (mm) | nel gioco (mm) | vicino nel gioco | dal checkpoint più vicino |",
             "|---|---|---|---|---|---|---|---|"]
    L = ["# Pezzi staccati guardati nel gioco montato", "",
         "Generato da tools/ci/isole_nel_gioco.py sulle righe sopra i 5 mm di tools/blender/controllo_isole.py.", ""]

    def nel_gioco(c):
        d = c["istanze"][0]["dist"] if c["istanze"] else None
        return 999.0 if isinstance(d, str) else (d or 0.0)

    for titolo, filtro in (
            ("STACCATO DAVVERO, sopra 5 mm nel gioco", lambda c: c["esito"] == "STACCATO" and nel_gioco(c) > 5),
            ("STACCATO di poco, fra 2 e 5 mm nel gioco", lambda c: c["esito"] == "STACCATO" and nel_gioco(c) <= 5),
            ("APPOGGIATO nel gioco (falso nel modello: il sostegno sta fuori)", lambda c: c["esito"] == "APPOGGIATO"),
            ("NON SO", lambda c: c["esito"] == "NON_SO")):
        cs = [c for c in out if filtro(c)]
        L += ["## %s: %d" % (titolo, len(cs)), ""]
        for q in sorted({proprietario(c["modello"]) for c in cs}):
            sub = [c for c in cs if proprietario(c["modello"]) == q]
            L += ["### %s (%d)" % (q, len(sub)), ""] + testa + righe(sub) + [""]
            if titolo == "NON SO":
                L += ["Motivi: " + "; ".join(sorted({c["perche"] for c in sub})), ""]
    with open(percorso, "w", encoding="utf-8") as f:
        f.write("\n".join(L) + "\n")


def _ammesse():
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "isole_ammesse.txt")
    out = []
    for r in open(p, encoding="utf-8"):
        r = r.strip()
        if r and not r.startswith("#"):
            x = [s.strip() for s in r.split("|")]
            if len(x) >= 5:
                out.append(x)
    return out


def _nome_vicino(percorso):
    """Il nodo del vicino nel gioco, senza i corpi e le collisioni sotto (torre_scivolo_5/StaticBody3D/CollisionShape3D)."""
    parti = [x for x in percorso.split("|")[-1].split("/") if x]
    while parti and (parti[-1].startswith(("StaticBody", "CollisionShape", "@"))):
        parti.pop()
    return parti[-1].replace("-col", "") if parti else ""


def _coppia_ammessa(c, ammesse):
    """La riga degli ammessi con i vicini che copre il pezzo in ogni istanza del gioco ('' se nessuna)."""
    ist = [e for e in c["istanze"] if isinstance(e["dist"], (int, float)) and not e.get("nascosto")]
    if not ist:
        return ""
    for a in ammesse:
        m, o, mm, vicini = a[0], a[1], float(a[2]), tuple(x.strip() for x in a[3].split(","))
        if c["modello"].replace("godot/", "").startswith(m) and c["pezzo"][0].startswith(o) and \
                all(e["dist"] <= mm and _nome_vicino(e["vicino"]).startswith(vicini) for e in ist):
            return "coppia ammessa: " + a[-1]
    return ""


def main():
    a = argparse.ArgumentParser()
    a.add_argument("isole")
    a.add_argument("zone", nargs="*")
    a.add_argument("--uscita", default="")
    a.add_argument("--sopra_mm", type=float, default=5.0)
    a.add_argument("--rapporto", default="")
    a.add_argument("--appoggiate", default="", help="scrive l'elenco degli appoggiati nel gioco per tools/ci/controllo_isole.py")
    args = a.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])
    with open(args.isole, encoding="utf-8") as f:
        dati = json.load(f)
    # (un elenco di esiti già fatti, --uscita di un giro prima: solo il rapporto e gli appoggiati)
    if isinstance(dati, list):
        out = dati
        args.uscita = ""
        casi = []
    else:
        casi = dati["casi"]
        out = []
    casi = [c for c in casi if c["distacco_mm"] is None or c["distacco_mm"] > args.sopra_mm]
    zone = [carica_zona(p) for p in args.zone] if casi else []
    for c in casi:
        esito, perche, es = esamina(c, zone)
        c2 = {k: c[k] for k in c if k not in ("vertici", "triangoli_idx")}
        c2.update({"esito": esito, "perche": perche, "istanze": [
            {k: (round(v * 1000, 1) if k == "dist" and math.isfinite(v) else (">%d" % (CERCA * 1000) if k == "dist" else v))
             for k, v in e.items()} for e in es]})
        out.append(c2)
        print("%-10s %-50s %-45s pezzo %.2f m  distacco nel modello %s mm  nel gioco %s  %s" % (
            esito, c["modello"], c["pezzo"][0][:45], c["dimensione_m"], c["distacco_mm"],
            ", ".join(str(i["dist"]) for i in c2["istanze"][:3]) or "-", perche), flush=True)
    # le coppie ammesse col vicino (il gioco dell'intaglio della torre): nel modello il vicino è una collisione (-col,
    # fuori dal controllo) e il pezzo risulta lontano da tutto; nel gioco si vede il vicino vero e la distanza
    ammesse = _ammesse()
    for c in out:
        if c["esito"] == "STACCATO":
            perche = _coppia_ammessa(c, ammesse)
            if perche:
                c["esito"], c["perche"] = "APPOGGIATO", perche
    if args.uscita:
        with open(args.uscita, "w", encoding="utf-8") as f:
            json.dump(out, f, ensure_ascii=False, indent=1)
    if args.rapporto:
        rapporto(out, args.rapporto)
    if args.appoggiate:
        righe = ["# Pezzi staccati nel modello ma appoggiati nel gioco montato (il sostegno sta fuori dal modello: una parte fatta",
                 "# in GDScript, un altro file, una collisione). Generato da tools/ci/isole_nel_gioco.py --appoggiate; lo legge",
                 "# tools/ci/controllo_isole.py. Una riga: modello | oggetto | centro del pezzo (x y z, ±3 cm) | motivo",
                 "# (il vicino nel gioco e la distanza). Da rigenerare quando cambiano i modelli o le zone (LEGGIMI delle isole)."]
        visti = set()
        for c in sorted(out, key=lambda c: (c["modello"], c["pezzo"][0], c["punto"])):
            if c["esito"] != "APPOGGIATO":
                continue
            i = min(c["istanze"], key=lambda e: e["dist"] if isinstance(e["dist"], (int, float)) else 1e9)
            k = (c["modello"], c["pezzo"][0].split("/")[0], tuple(c["punto"]))
            if k in visti:
                continue
            visti.add(k)
            righe.append("%s | %s | %.3f %.3f %.3f | appoggiato nel gioco su %s (%s mm)" % (
                c["modello"], k[1], c["punto"][0], c["punto"][1], c["punto"][2], i["vicino"].split("/")[-1] or "-", i["dist"]))
        with open(args.appoggiate, "w", encoding="utf-8") as f:
            f.write("\n".join(righe) + "\n")


if __name__ == "__main__":
    main()
