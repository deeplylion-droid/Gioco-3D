#!/usr/bin/env python3
"""La giuria cieca: prepara i mazzi e raccoglie i voti (docs/griglia/LEGGIMI.md).
  giuria.py prepara <cartella di scatti> <mazzo> --viste docs/griglia/viste.json [--tutte] [--giurati 5]
     una cartella per giurato (g1..g5) con le immagini a 1280 e la miniatura grigia 160x90 accanto, nomi senza senso e
     ordine diverso; dentro anche 3 immagini di controllo buone. La chiave sta in <mazzo>/chiave.json: ai giurati non si dà.
  giuria.py raccogli <mazzo> <uscita.json>     unisce le risposte <mazzo>/g*.json (un oggetto per immagine)
"""
import argparse, json, os, random
from PIL import Image

RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CONTROLLO = ["ok_stanzino", "sala_lampo", "fiume_a"]


def prepara(a):
    v = json.load(open(a.viste)); buone = json.load(open(os.path.join(RADICE, "tools/griglia/buone.json")))
    im = {n: os.path.join(a.scatti, n + ".jpg") for n, q in v.items() if a.tutte or q.get("cartolina")}
    im = {n: f for n, f in im.items() if os.path.exists(f)}
    for f in a.altre: im[os.path.splitext(os.path.basename(f))[0]] = f
    im.update({"controllo_" + n: os.path.join(RADICE, buone[n]) for n in CONTROLLO})
    chiave = {}
    for g in range(1, a.giurati + 1):
        d = os.path.join(a.mazzo, "g%d" % g); os.makedirs(d, exist_ok=True)
        nomi = sorted(im); random.Random(g * 7919).shuffle(nomi)
        for i, n in enumerate(nomi):
            p = Image.open(im[n]).convert("RGB"); p.thumbnail((1280, 720)); k = "%02d" % (i + 1)
            p.save(os.path.join(d, k + ".jpg"), quality=90)
            p.resize((160, 90), Image.BOX).convert("L").resize((480, 270), Image.NEAREST).save(os.path.join(d, k + "_mini.png"))
            chiave["g%d/%s" % (g, k)] = n
    json.dump(chiave, open(os.path.join(a.mazzo, "chiave.json"), "w"), indent=0)
    print(len(im), "immagini,", a.giurati, "giurati")


def raccogli(a):
    chiave = json.load(open(os.path.join(a.mazzo, "chiave.json"))); out = {}
    for g in range(1, 20):
        f = os.path.join(a.mazzo, "g%d.json" % g)
        if not os.path.exists(f): continue
        for k, r in json.load(open(f)).items():
            out.setdefault(chiave["g%d/%s" % (g, k)], {})["g%d" % g] = r
    json.dump(dict(sorted(out.items())), open(a.uscita, "w"), ensure_ascii=False, indent=1)
    for n, r in sorted(out.items()):
        print("##", n)
        for g, q in r.items(): print("  ", g, json.dumps(q, ensure_ascii=False))


p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter); s = p.add_subparsers(dest="c", required=True)
q = s.add_parser("prepara"); q.add_argument("scatti"); q.add_argument("mazzo"); q.add_argument("--viste", default=os.path.join(RADICE, "docs/griglia/viste.json")); q.add_argument("--tutte", action="store_true"); q.add_argument("--giurati", type=int, default=5); q.add_argument("--altre", nargs="*", default=[])
q = s.add_parser("raccogli"); q.add_argument("mazzo"); q.add_argument("uscita")
a = p.parse_args(); prepara(a) if a.c == "prepara" else raccogli(a)
