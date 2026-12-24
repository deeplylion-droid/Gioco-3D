#!/usr/bin/env python3
"""La griglia: trenta domande sì/no (tools/griglia/domande.json), le risposte in docs/griglia/<zona>.json.
Il perché e le regole: docs/griglia/LEGGIMI.md. Serve python3 con numpy e pillow.

  griglia.py taratura                          le 12 immagini buone: almeno 11 verdi, se no esce con 1
  griglia.py misura <cartella> [--foglio f.jpg] [--json f.json]     luce, miniatura e tinta di ogni scatto
  griglia.py segna <zona> <n> si|no --foto f.jpg --firma chi --motivo "..." [--build b]   scrive una risposta
  griglia.py segna-misura <zona> <cartella> --build b [--prefisso p]     la 2 dalle misure (e la parte misurata di 1 e 3)
  griglia.py tabella [--scrivi]                i voti, zona per zona (con --scrivi in docs/griglia/TABELLA.md)
  griglia.py controlla [--contro ref]          formato, foto e firme; con --contro, nessun sì del ref che torna no
"""
import argparse, datetime, json, os, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from misure import misura

RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
QUI = os.path.join(RADICE, "tools", "griglia")
RISPOSTE = os.path.join(RADICE, "docs", "griglia")
CATALOGO = json.load(open(os.path.join(QUI, "domande.json")))
DOMANDE = {d["n"]: d for d in CATALOGO["domande"]}


def giudica(r):
    """Dalle misure di una vista ai sì e no (le soglie di ricerca.md, 1.2 e 3.1, e di luce.md, 3.2)."""
    L = r["sotto4"] <= 53 and r["med"] >= 3.5 and r["p95"] >= 25 and r["p99"] >= 40
    B = r["sotto4"] <= 65 and r["med"] >= 2.5 and r["p95"] >= 14 and r["p99"] >= 30
    return dict(classe="L" if L else "B" if B else "-", cieca=bool(r["sotto6"] >= 90), miniatura=bool(r["mini_stacca"] >= 40),
                monotinta=bool(r["colorati"] > 30 and r["dom"] > 85))


def verde(g):
    """Verde = buio leggibile (L o B) e non cieca. Miniatura e tinta sono altre domande, dette a parte."""
    return g["classe"] != "-" and not g["cieca"]


def scatti(cartella, prefisso=""):
    v = os.path.join(RISPOSTE, "viste.json")
    confine = {n + ".jpg" for n, q in json.load(open(v)).items() if q.get("confine")} if os.path.exists(v) else set()
    for f in sorted(os.listdir(cartella)):
        if f.lower().endswith((".jpg", ".png")) and f.startswith(prefisso) and f not in confine:
            im = Image.open(os.path.join(cartella, f)).convert("RGB")
            r = misura(im)
            yield os.path.splitext(f)[0], im, r, giudica(r)


def riga(nome, r, g):
    return "%-34s %s <4 %3.0f%% <6 %3.0f%% med %4.1f P95 %3.0f P99 %3.0f | mini %3.0f%% %s | tinta %3.0f%% 2a %2.0f%% %s | piatti %2.0f%% %s" % (
        nome[-34:], g["classe"], r["sotto4"], r["sotto6"], r["med"], r["p95"], r["p99"], r["mini_stacca"], "ok" if g["miniatura"] else "NO",
        r["dom"], r["seconda"], "SOLA" if g["monotinta"] else "ok", r["piatti"], "CIECA" if g["cieca"] else "")


def riassunto(tutte):
    n = max(1, len(tutte)); p = lambda c: round(100 * sum(map(bool, c)) / n)
    return dict(viste=len(tutte), buio=p(verde(g) for *_, g in tutte), cieche=p(g["cieca"] for *_, g in tutte),
                miniatura=p(g["miniatura"] for *_, g in tutte), monotinta=p(g["monotinta"] for *_, g in tutte))


def foglio(tutte, via, colonne=4):
    l = 1600 // colonne; a = l * 9 // 16
    try: car = ImageFont.truetype("DejaVuSans.ttf", 12)
    except OSError: car = ImageFont.load_default()
    out = Image.new("RGB", (l * colonne, (a + 18) * -(-len(tutte) // colonne)), (24, 24, 24)); d = ImageDraw.Draw(out)
    for i, (nome, im, r, g) in enumerate(tutte):
        x, y = i % colonne * l, i // colonne * (a + 18)
        out.paste(im.resize((l, a), Image.LANCZOS), (x, y + 18))
        d.text((x + 3, y + 2), "%s  %s%s%s%s" % (nome, g["classe"], " CIECA" if g["cieca"] else "", "" if g["miniatura"] else " mini", " tinta" if g["monotinta"] else ""),
               fill=(120, 230, 120) if verde(g) else (255, 120, 100), font=car)
    os.makedirs(os.path.dirname(os.path.abspath(via)), exist_ok=True)
    out.save(via, quality=82)


def leggi(zona):
    f = os.path.join(RISPOSTE, zona + ".json")
    return json.load(open(f)) if os.path.exists(f) else {"zona": zona, "risposte": {}}


def scrivi(zona, d):
    d["risposte"] = dict(sorted(d["risposte"].items(), key=lambda q: int(q[0])))
    with open(os.path.join(RISPOSTE, zona + ".json"), "w") as f:
        f.write(json.dumps(d, ensure_ascii=False, indent=1) + "\n")


def segna(zona, n, si, foto, firma, motivo, build, extra=None):
    assert zona in CATALOGO["zone"], "zona sconosciuta: " + zona
    assert zona in DOMANDE[n]["zone"], "la domanda %d non riguarda %s" % (n, zona)
    d = leggi(zona)
    d["risposte"][str(n)] = dict(si=si, data=datetime.date.today().isoformat(), build=build, foto=foto, firma=firma, motivo=motivo, **(extra or {}))
    scrivi(zona, d)


def voto(risposte, zona):
    """Sì diviso le domande che riguardano la zona, da 0 a 10. Senza risposta conta no. Con un'eliminatoria no si ferma a 5."""
    sue = [d for d in DOMANDE.values() if zona in d["zone"]]
    si = [d["n"] for d in sue if risposte.get(str(d["n"]), {}).get("si")]
    ferma = [d["n"] for d in sue if d["eliminatoria"] and d["n"] not in si]
    v = 10 * len(si) / len(sue)
    return (min(v, 5.0) if ferma else v), si, [d["n"] for d in sue if d["n"] not in si], ferma


def tabella():
    righe = ["| Zona | Voto | Sì | No | Eliminatorie no | Senza prova |", "|---|---|---|---|---|---|"]
    r = {z: leggi(z)["risposte"] for z in CATALOGO["zone"]}
    for z in CATALOGO["zone"]:
        v, si, no, ferma = voto(r[z], z)
        senza = [n for n in no if r[z].get(str(n), {}).get("si") is None]
        f = lambda l: ", ".join(map(str, l)) or "·"
        righe.append("| %s | %s | %s | %s | %s | %s |" % (z, ("%.1f" % v).replace(".", ","), f(si), f([n for n in no if n not in senza]), f([n for n in ferma if n not in senza]), f(senza)))
    # una domanda è sì per il gioco solo se lo è in tutte le sue zone
    tot = [n for n, d in DOMANDE.items() if all(r[z].get(str(n), {}).get("si") for z in d["zone"])]
    pronte = [z for z in CATALOGO["zone"] if z != "gioco" and voto(r[z], z)[0] >= 8 and not voto(r[z], z)[3]]
    righe += ["", "**Domande sì in tutto il gioco: %d su 30** (%s). Zone pronte (8 su 10 con le eliminatorie sì): %s." % (
        len(tot), ", ".join(map(str, tot)) or "nessuna", ", ".join(pronte) or "nessuna")]
    return "\n".join(righe)


def controlla(contro):
    male = []
    for z in CATALOGO["zone"]:
        d = leggi(z)["risposte"]
        for n, q in d.items():
            if int(n) not in DOMANDE or z not in DOMANDE[int(n)]["zone"]: male.append("%s %s: domanda che non la riguarda" % (z, n))
            for k in ("data", "firma", "motivo", "build"):
                if not q.get(k): male.append("%s %s: manca %s" % (z, n, k))
            if q.get("si") and not q.get("foto") and "S" in DOMANDE[int(n)]["tipo"]: male.append("%s %s: un sì senza foto" % (z, n))
            for f in [q["foto"]] if q.get("foto") else []:
                if not os.path.exists(os.path.join(RADICE, f)): male.append("%s %s: la foto non c'è: %s" % (z, n, f))
        if contro:
            p = subprocess.run(["git", "-C", RADICE, "show", "%s:docs/griglia/%s.json" % (contro, z)], capture_output=True, text=True)
            for n, q in (json.loads(p.stdout)["risposte"] if p.returncode == 0 else {}).items():
                if q.get("si") and not d.get(n, {}).get("si"): male.append("%s %s: era sì in %s e adesso no" % (z, n, contro))
    return male


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    s = p.add_subparsers(dest="c", required=True)
    s.add_parser("taratura")
    q = s.add_parser("misura"); q.add_argument("cartella"); q.add_argument("--prefisso", default=""); q.add_argument("--foglio"); q.add_argument("--json"); q.add_argument("--zitto", action="store_true")
    q = s.add_parser("segna"); q.add_argument("zona"); q.add_argument("n", type=int); q.add_argument("si", choices=["si", "no", "mai"])
    for k in ("--foto", "--firma", "--motivo", "--build"): q.add_argument(k, required=k != "--foto")
    q = s.add_parser("segna-misura"); q.add_argument("zona"); q.add_argument("cartella"); q.add_argument("--prefisso", default=""); q.add_argument("--build", required=True); q.add_argument("--foto", required=True)
    q = s.add_parser("tabella"); q.add_argument("--scrivi", action="store_true")
    q = s.add_parser("controlla"); q.add_argument("--contro")
    a = p.parse_args()
    if a.c == "taratura":
        buone = json.load(open(os.path.join(QUI, "buone.json"))); v = m = 0
        for nome, f in buone.items():
            r = misura(Image.open(os.path.join(RADICE, f)).convert("RGB")); g = giudica(r); v += verde(g); m += verde(g) and g["miniatura"]
            print(riga(nome, r, g))
        print("TARATURA: buio leggibile %d su %d; con la miniatura %d (ne servono 11)" % (v, len(buone), m))
        return 0 if m >= 11 else 1
    if a.c == "misura" and not any(scatti(a.cartella, a.prefisso)):
        print("nessuno scatto"); return 1
    if a.c == "misura":
        t = list(scatti(a.cartella, a.prefisso))
        if not a.zitto:
            for nome, _, r, g in t: print(riga(nome, r, g))
        print(json.dumps(riassunto(t)))
        if a.foglio: foglio(t, a.foglio)
        if a.json: json.dump({n: dict({k: round(float(x), 2) for k, x in r.items()}, **g) for n, _, r, g in t}, open(a.json, "w"), indent=1)
    if a.c == "segna":
        segna(a.zona, a.n, {"si": True, "no": False, "mai": None}[a.si], a.foto, a.firma, a.motivo, a.build)
    if a.c == "segna-misura":
        t = list(scatti(a.cartella, a.prefisso)); r = riassunto(t); assert t, "nessuno scatto"
        rosse = [n for n, _, _, g in t if not verde(g)]
        segna(a.zona, 2, not rosse, a.foto, "misura", "%d viste su %d col buio leggibile, %d%% cieche%s" % (len(t) - len(rosse), len(t), r["cieche"], "; rosse: " + ", ".join(rosse[:8]) if rosse else ""), a.build, dict(numeri=r))
        print(a.zona, r)
    if a.c == "tabella":
        t = tabella(); print(t)
        if a.scrivi:
            with open(os.path.join(RISPOSTE, "TABELLA.md"), "w") as f: f.write("# La griglia: i voti\n\nLa scrive `tools/griglia/griglia.py tabella --scrivi`: non si tocca a mano.\n\n" + t + "\n")
    if a.c == "controlla":
        m = controlla(a.contro)
        for x in m: print("NO:", x)
        print("GRIGLIA: %d problemi" % len(m))
        return 1 if m else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
