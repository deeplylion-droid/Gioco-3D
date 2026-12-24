#!/usr/bin/env python3
"""Misura la luce di uno scatto: classe (C, L, B, N), strada, meta, tinta. Le soglie: docs/visione/reparti/luce.md, 3.2.

  python3 tools/luce/misura_luce.py scatto.jpg --classe B               # passa o no, e perché (esce con 1 se no)
  python3 tools/luce/misura_luce.py cartella/ --cartoline docs/luce/cartoline.json --foglio foglio.jpg   # tante, con classe e meta scritte lì
  python3 tools/luce/misura_luce.py --prima prima/ --dopo dopo/ --foglio confronto.jpg    # coppie con lo stesso nome
Altro: --meta x,y,l,a (0..1, il riquadro della porta o dell'uscita), --griglia 3x2 (un foglio di scatti), --json file,
--riempimento (con le sole schede, a luci spente: deve bocciare). Serve python3 con numpy e pillow (c'è nel venv di Blender).
La luminanza è il segnale sullo schermo da 0 a 100. Lo scatto è quello vero del motore, 16:9, senza scritte né menu."""
import argparse, colorsys, json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

LUMA = np.array([0.2126, 0.7152, 0.0722], np.float32)
#         sotto 4 (max), mediana, P95, P99, strada (min)
CLASSI = {"C": (35, 8.0, 35, 55, 10), "L": (53, 3.5, 25, 40, 6), "B": (65, 2.5, 14, 30, 4)}
# tinte in gradi: chi è il padrone della luce
TINTE = [("rosso", 345, 18), ("giallo", 18, 75), ("verde", 75, 155), ("turchese", 155, 188), ("azzurro", 188, 255),
         ("viola", 255, 290), ("rosa", 290, 345)]


def carica(via):
    im = Image.open(via).convert("RGB")
    return im


def misura(im, meta=None):
    im = im.resize((480, max(1, round(480 * im.height / im.width))), Image.BOX)
    a = np.asarray(im).astype(np.float32) / 255
    H, W = a.shape[:2]
    L = a @ LUMA * 100
    ok = np.ones((H, W), bool)
    ok[H // 2 - 3:H // 2 + 3, W // 2 - 3:W // 2 + 3] = False      # il mirino
    v = L[ok]
    y, x = np.mgrid[0:H, 0:W]
    t = np.clip((y - H * 0.60) / (H * 0.40), 0, 1)
    strada = (y > H * 0.60) & (np.abs(x - W / 2) < W * (0.10 + 0.30 * t)) & ok
    mx, mn = a.max(-1), a.min(-1)
    sat = np.where(mx > 0.02, (mx - mn) / np.maximum(mx, 1e-4), 0)
    d = np.maximum(mx - mn, 1e-5)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    hue = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    col = (sat > 0.25) & (L > 4) & ok
    n = max(col.sum(), 1)
    tinte = {}
    for nome, da, a_ in TINTE:
        q = (hue >= da) & (hue < a_) if da < a_ else (hue >= da) | (hue < a_)
        tinte[nome] = float((q & col).sum() / n * 100)
    out = dict(nero=float((v < 4).mean() * 100), mediana=float(np.median(v)), p95=float(np.percentile(v, 95)),
               p99=float(np.percentile(v, 99)), strada=float(np.median(L[strada])), bruciato=float((v > 92).mean() * 100),
               colorati=float(col.sum() / ok.sum() * 100), tinte=tinte,
               rosa=float(((hue >= 290) & (hue < 345) & col).sum() / ok.sum() * 100))
    if meta:
        mx0, my0, ml, ma = meta
        x0, x1, y0, y1 = int(mx0 * W), int((mx0 + ml) * W), int(my0 * H), int((my0 + ma) * H)
        dentro = np.zeros((H, W), bool)
        dentro[max(y0, 0):y1, max(x0, 0):x1] = True
        bx, by = max(int(ml * W * 0.6), 6), max(int(ma * H * 0.6), 6)
        fuori = np.zeros((H, W), bool)
        fuori[max(y0 - by, 0):y1 + by, max(x0 - bx, 0):x1 + bx] = True
        fuori &= ~dentro
        out["meta"] = float((L[dentro].mean() + 0.5) / (L[fuori].mean() + 0.5)) if dentro.any() and fuori.any() else 0.0
    return out


def classe_di(m):
    for c in "CLB":
        if not difetti(m, c, solo_buio=True):
            return c
    return "N"


def difetti(m, classe, solo_buio=False):
    out = []
    if classe in CLASSI:
        nero, med, p95, p99, st = CLASSI[classe]
        if m["nero"] > nero: out.append("nero %.0f%% (max %d)" % (m["nero"], nero))
        if m["mediana"] < med: out.append("mediana %.1f (min %.1f)" % (m["mediana"], med))
        if m["p95"] < p95: out.append("P95 %.0f (min %d)" % (m["p95"], p95))
        if m["p99"] < p99: out.append("P99 %.0f (min %d)" % (m["p99"], p99))
        if m["strada"] < st: out.append("strada %.1f (min %d)" % (m["strada"], st))
    if solo_buio:
        return out
    if classe != "N" and m["colorati"] > 5:
        t = sorted(m["tinte"].items(), key=lambda q: -q[1])
        mas = 85 if t[0][0] == "azzurro" else 65      # (il freddo della tempesta può comandare: gli scatti approvati arrivano a 82)
        if t[0][1] > mas: out.append("tinta %s %.0f%% (max %d)" % (*t[0], mas))
        if t[1][1] < 8: out.append("seconda tinta %.0f%% (min 8)" % t[1][1])
    if m["bruciato"] > 1.5: out.append("bruciato %.1f%% (max 1,5)" % m["bruciato"])
    if "meta" in m and m["meta"] < 2: out.append("meta %.1f volte (min 2)" % m["meta"])
    return out


def riga(nome, m, classe, dif):
    t = sorted(m["tinte"].items(), key=lambda q: -q[1])[:2]
    s = "%-34s %s->%s nero %3.0f med %4.1f p95 %3.0f p99 %3.0f strada %4.1f rosa %3.0f%% %s %.0f/%s %.0f" % (
        nome[-34:], classe or "-", classe_di(m), m["nero"], m["mediana"], m["p95"], m["p99"], m["strada"], m["rosa"],
        t[0][0], t[0][1], t[1][0], t[1][1])
    if "meta" in m: s += " meta %.1f" % m["meta"]
    return s + ("" if not classe else "  OK" if not dif else "  NO: " + "; ".join(dif))


def scatti(vie, griglia):
    for v in vie:
        fs = [v]
        if os.path.isdir(v):
            fs = [os.path.join(v, f) for f in sorted(os.listdir(v)) if f.lower().endswith((".jpg", ".png", ".webp"))]
        for f in fs:
            im, nome = carica(f), os.path.splitext(os.path.basename(f))[0]
            if not griglia:
                yield nome, im
                continue
            cx, cy = griglia
            l, a = im.width // cx, im.height // cy
            for k in range(cx * cy):
                t = im.crop((k % cx * l, k // cx * a, k % cx * l + l, k // cx * a + a))
                if np.asarray(t).max() > 11: yield "%s#%d" % (nome, k), t


def foglio(righe, via, colonne):
    """righe: [[(titolo, immagine, passa o None)]]: largo al più 1600, ogni scatto con la sua miniatura grigia 160x90."""
    piatte = [c for r in righe for c in r]
    largo = 1600 // colonne
    alto = round(largo * piatte[0][1].height / piatte[0][1].width)
    try: car = ImageFont.truetype("DejaVuSans.ttf", 13)
    except OSError: car = ImageFont.load_default()
    out = Image.new("RGB", (largo * colonne, (alto + 20) * -(-len(piatte) // colonne)), (24, 24, 24))
    d = ImageDraw.Draw(out)
    for i, (tit, im, passa) in enumerate(piatte):
        x, y = i % colonne * largo, i // colonne * (alto + 20)
        out.paste(im.resize((largo, alto), Image.LANCZOS), (x, y + 20))
        m = im.resize((160, 90), Image.BOX).convert("L").convert("RGB")
        out.paste(m.resize((120, 68)), (x + largo - 120, y + 20 + alto - 68))
        d.text((x + 4, y + 3), tit[:largo // 7], fill=(220, 220, 220) if passa is None else (120, 230, 120) if passa else (255, 120, 100), font=car)
    os.makedirs(os.path.dirname(os.path.abspath(via)), exist_ok=True)
    out.save(via, quality=86)
    print("foglio", via, out.size)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("scatti", nargs="*")
    p.add_argument("--classe", choices=list("CLBN"))
    p.add_argument("--cartoline", help="json: {nome: {classe, meta}}; il nome è l'inizio del nome dello scatto")
    p.add_argument("--meta"), p.add_argument("--griglia"), p.add_argument("--foglio"), p.add_argument("--json")
    p.add_argument("--prima"), p.add_argument("--dopo"), p.add_argument("--colonne", type=int)
    p.add_argument("--riempimento", action="store_true")
    a = p.parse_args()
    if not a.scatti and not (a.prima and a.dopo): p.error("serve uno scatto, una cartella, o --prima e --dopo")
    cart = json.load(open(a.cartoline)) if a.cartoline else {}
    meta = [float(q) for q in a.meta.split(",")] if a.meta else None
    gr = tuple(int(q) for q in a.griglia.split("x")) if a.griglia else None

    def scheda(nome):
        k = max((q for q in cart if nome.startswith(q)), key=len, default=None)
        c = cart.get(k, {})
        return a.classe or c.get("classe"), meta or c.get("meta")

    tutte, righe, male = {}, [], 0
    if a.prima and a.dopo:
        prima, dopo = dict(scatti([a.prima], gr)), dict(scatti([a.dopo], gr))
        for nome in [n for n in dopo if n in prima] or list(zip(prima, dopo)):
            np_, nd = nome if isinstance(nome, tuple) else (nome, nome)
            cl, me = scheda(nd)
            r = []
            for q, n, im in (("prima", np_, prima[np_]), ("dopo", nd, dopo[nd])):
                m = misura(im, me); dif = difetti(m, cl) if cl else []
                print(q.ljust(6) + riga(n, m, cl, dif))
                tutte["%s/%s" % (q, n)] = m
                r.append(("%s %s  nero %.0f p95 %.0f strada %.1f" % (q, n, m["nero"], m["p95"], m["strada"]), im, None if not cl else not dif))
            male += bool(dif)
            righe.append(r)
    else:
        for nome, im in scatti(a.scatti, gr):
            cl, me = scheda(nome)
            m = misura(im, me)
            if a.riempimento:
                dif = [] if m["mediana"] <= 3 else ["il riempimento da solo passa: mediana %.1f (max 3)" % m["mediana"]]
                cl = cl or "-"
            else:
                dif = difetti(m, cl) if cl else []
            print(riga(nome, m, cl, dif))
            male += bool(dif)
            tutte[nome] = m
            righe.append([("%s %s nero %.0f p95 %.0f strada %.1f" % (nome, cl or classe_di(m), m["nero"], m["p95"], m["strada"]), im, None if not cl else not dif)])
    print("%d scatti, %d fuori soglia" % (len(righe), male))
    if a.json: json.dump(tutte, open(a.json, "w"), indent=1)
    if a.foglio and righe: foglio(righe, a.foglio, a.colonne or (2 if a.prima else min(3, len(righe))))
    return 1 if male else 0


if __name__ == "__main__":
    sys.exit(main())
