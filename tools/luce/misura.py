#!/usr/bin/env python3
"""Dice se uno scatto sta nello stile «com'era» (0.6.1), e di quanto esce. Servono solo PIL e numpy.

  misura.py cartella/*.jpg --tipo interni      ogni scatto e la media della zona (è la media che decide)
  misura.py scatto.jpg                         senza tipo: li prova tutti e dice i più vicini
  misura.py foglio.jpg --griglia 3x4 --tipo sala [--sopra 20]   le celle di un provino (20 px di titolo sopra ognuna)
  misura.py prima.jpg dopo.jpg --confronta     stessa camera: di quanti stop è cambiata (+1 = il doppio della luce), e se è cambiato il colore
  misura.py --tipi                             la tabella delle forbici
  --lancia  si vede la lancia: non misura l'angolo in basso a destra     --scritta  c'è una targhetta in alto a sinistra
  --json f.json   --foglio f.jpg (provino coi numeri)
Esce con 0 se la media è dentro o vicina (distanza sotto 0,20), con 1 se è fuori.
DENTRO vuol dire che la luce è al livello giusto, non che la stanza è giusta: corridoio, spogliatoi e stanzino della 0.8.2 sono dentro,
e l'autore li ha bocciati perché erano cambiati il colore e la forma della luce. Quelli si guardano a occhio, accanto agli scatti di prima.

Tutto in punti da 0 (nero) a 100 (bianco), sulla luce che si vede a schermo. Gli scatti si fanno con scatti_veri.gd, ai valori di
serie. Le forbici vengono dagli scatti della 0.6.1 (la scheda dice quali): non si toccano a mano, le scrive misure_tutte.py.
"""
import argparse, json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

LAVORO = (480, 270)   # si misura sempre a questa grandezza: uno scatto a 640 e uno a 1920 danno gli stessi numeri
# tinte in gradi: rosso d'emergenza, caldo delle lampade, verdi, verde-acqua, blu, viola e rosa
TINTE = [("rosso", 345, 18), ("caldo", 18, 70), ("verde", 70, 150), ("acqua", 150, 200), ("blu", 200, 255), ("viola", 255, 345)]
# le misure che decidono, col loro peso («stop»: la luce vera rispetto alla media di quella stanza)
PESI = {"stop": 4, "mediana": 2, "nero5": 2, "p95": 2, "media": 1, "croma": 2, "strada": 1, "contrasto": 1}
_L = np.array([0.2126, 0.7152, 0.0722], np.float32)

# --- BERSAGLI (scritti da misure_tutte.py) ---
BERSAGLI = {
    "interni": {"n": 20, "y": 0.571,
        "scatto": {"media": [4.5, 18.1], "mediana": [1.1, 14.6], "nero5": [26, 100], "p95": [19, 47], "croma": [3.5, 16.7], "freddo": [2, 45], "strada": [0.1, 12.2], "contrasto": [1.6, 5], "stop": [-1.5, 1.5]},
        "zona": {"media": [6, 14.3], "mediana": [3.1, 11.7], "nero5": [36, 100], "p95": [22, 40], "croma": [5.7, 12.9], "freddo": [10, 40], "strada": [1.7, 9.8], "contrasto": [2.2, 4.3], "stop": [-1, 0.9]}},
    "tecnici": {"n": 24, "y": 0.17,
        "scatto": {"media": [1.4, 5.6], "mediana": [0.1, 3.6], "nero5": [59, 100], "p95": [6, 20], "croma": [2.4, 7.5], "freddo": [51, 100], "strada": [0, 7.3], "contrasto": [1.1, 3], "stop": [-1.1, 0.9]},
        "zona": {"media": [2.2, 4.8], "mediana": [0.7, 2.9], "nero5": [66, 100], "p95": [8, 16], "croma": [3.5, 6.5], "freddo": [65, 99], "strada": [0.3, 5.3], "contrasto": [1.3, 2.5], "stop": [-0.6, 0.6]}},
    "fiume": {"n": 9, "y": 0.186,
        "scatto": {"media": [1, 6], "mediana": [0.3, 4.3], "nero5": [58, 100], "p95": [4, 16], "croma": [1.3, 16.7], "freddo": [3, 46], "strada": [0.3, 4.8], "contrasto": [0.7, 2], "stop": [-1.3, 1.6]},
        "zona": {"media": [1.8, 4.7], "mediana": [0.7, 3.2], "nero5": [67, 100], "p95": [7, 15], "croma": [2.4, 11.1], "freddo": [7, 31], "strada": [0.5, 4.1], "contrasto": [1, 1.6], "stop": [-0.8, 0.8]}},
    "corridoi rossi": {"n": 10, "y": 0.237,
        "scatto": {"media": [1.5, 4.9], "mediana": [0.9, 3.3], "nero5": [69, 100], "p95": [5, 16], "croma": [5.6, 15.5], "freddo": [1, 8], "strada": [0.4, 4.4], "contrasto": [0.5, 1.5], "stop": [-0.9, 0.9]},
        "zona": {"media": [2.1, 4.3], "mediana": [1.4, 3.1], "nero5": [73, 100], "p95": [7, 14], "croma": [7.4, 13.5], "freddo": [2, 6], "strada": [1.2, 3.7], "contrasto": [0.7, 1.3], "stop": [-0.6, 0.6]}},
    "torre": {"n": 15, "y": 0.689,
        "scatto": {"media": [5.2, 15.2], "mediana": [3.3, 13.3], "nero5": [13, 100], "p95": [13, 38], "croma": [5.3, 13.7], "freddo": [3, 14], "strada": [1, 11.6], "contrasto": [2.4, 5.3], "stop": [-1.2, 1.3]},
        "zona": {"media": [6.7, 13.5], "mediana": [4.8, 11.1], "nero5": [23, 100], "p95": [19, 35], "croma": [6.3, 11.3], "freddo": [4, 14], "strada": [3.3, 9.4], "contrasto": [2.9, 4.7], "stop": [-0.9, 0.8]}},
    "condotte": {"n": 14, "y": 0.527,
        "scatto": {"media": [2.4, 23.9], "mediana": [0.6, 14.6], "nero5": [14, 100], "p95": [11, 63], "croma": [2.4, 13.9], "freddo": [5, 48], "strada": [0.1, 14.4], "contrasto": [0.9, 4.4], "stop": [-2.1, 2.3]},
        "zona": {"media": [5.4, 17.9], "mediana": [2.4, 10.5], "nero5": [28, 100], "p95": [18, 50], "croma": [4.4, 11.2], "freddo": [10, 36], "strada": [1.6, 10.7], "contrasto": [1.7, 3.6], "stop": [-1.2, 1.2]}},
    "tunnel": {"n": 31, "y": 0.114,
        "scatto": {"media": [0.8, 1.9], "mediana": [0.5, 1.2], "nero5": [95, 100], "p95": [1, 5], "croma": [2.4, 4.9], "freddo": [98, 100], "strada": [0.5, 1.7], "contrasto": [0.2, 0.9], "stop": [-0.3, 0.4]},
        "zona": {"media": [1, 2.1], "mediana": [0.6, 1], "nero5": [92, 100], "p95": [2, 8], "croma": [2.7, 4.5], "freddo": [98, 100], "strada": [0.7, 3.8], "contrasto": [0.3, 0.7], "stop": [-0.2, 0.3]}},
    "sala": {"n": 51, "y": 0.402,
        "scatto": {"media": [4.2, 6.6], "mediana": [2.5, 4.2], "nero5": [58, 100], "p95": [10, 22], "croma": [8, 10.9], "freddo": [83, 98], "strada": [2.5, 6.3], "contrasto": [1.4, 2.5], "stop": [-0.4, 0.3]},
        "zona": {"media": [4.6, 6.2], "mediana": [2.8, 4], "nero5": [63, 100], "p95": [12, 19], "croma": [8.6, 10.2], "freddo": [86, 97], "strada": [3.1, 8.6], "contrasto": [1.6, 2.3], "stop": [-0.2, 0.2]}},
    "infermeria": {"n": 4, "y": 0.795,
        "scatto": {"media": [4.4, 14.5], "mediana": [3.9, 12.6], "nero5": [8, 100], "p95": [9, 30], "croma": [6.5, 13.5], "freddo": [62, 100], "strada": [5.8, 20.2], "contrasto": [0.8, 3.2], "stop": [-1.3, 1.1]},
        "zona": {"media": [7.1, 10.6], "mediana": [6.4, 9.6], "nero5": [20, 100], "p95": [14, 21], "croma": [7.4, 11.1], "freddo": [73, 100], "strada": [9.1, 13.6], "contrasto": [1.2, 1.9], "stop": [-0.4, 0.4]}},
    "sala al buio": {"n": 6, "y": 0.32,
        "scatto": {"media": [2.2, 9.5], "mediana": [1.7, 6.8], "nero5": [37, 100], "p95": [5, 30], "croma": [7.1, 12.6], "freddo": [64, 100], "strada": [2.2, 6.3], "contrasto": [0.8, 3.4], "stop": [-0.9, 1.2]},
        "zona": {"media": [3.5, 5.2], "mediana": [2.5, 3.7], "nero5": [62, 100], "p95": [10, 14], "croma": [7.7, 11.5], "freddo": [75, 100], "strada": [3.2, 4.8], "contrasto": [1.4, 2.1], "stop": [-0.4, 0.4]}},
    "lava-piedi": {"n": 3, "y": 2.041,
        "scatto": {"media": [11.3, 34.7], "mediana": [3.7, 33.9], "nero5": [4, 100], "p95": [48, 72], "croma": [4.6, 9.2], "freddo": [72, 100], "strada": [8.3, 28.5], "contrasto": [3.9, 6.7], "stop": [-2, 1.6]},
        "zona": {"media": [17.7, 26.6], "mediana": [13.9, 20.8], "nero5": [21, 100], "p95": [48, 72], "croma": [5.7, 8.6], "freddo": [73, 100], "strada": [13.1, 19.7], "contrasto": [4.2, 6.2], "stop": [-0.4, 0.4]}},
    "pozze": {"n": 5, "y": 2.776,
        "scatto": {"media": [16.4, 26.1], "mediana": [15.8, 27.3], "nero5": [4, 100], "p95": [32, 52], "croma": [4.2, 7.5], "freddo": [57, 100], "strada": [20.3, 47.7], "contrasto": [2.7, 5.3], "stop": [-0.4, 0.4]},
        "zona": {"media": [17.2, 25.8], "mediana": [17.3, 26], "nero5": [9, 100], "p95": [34, 50], "croma": [4.8, 7.2], "freddo": [64, 96], "strada": [28.3, 42.5], "contrasto": [3.3, 4.9], "stop": [-0.4, 0.4]}},
    "tecnici al buio": {"n": 3, "y": 0.184,
        "scatto": {"media": [1.5, 3.6], "mediana": [1, 2.2], "nero5": [69, 100], "p95": [4, 11], "croma": [6, 14.3], "freddo": [2, 7], "strada": [0.1, 2.6], "contrasto": [0.8, 1.3], "stop": [-0.6, 0.8]},
        "zona": {"media": [1.8, 2.7], "mediana": [1.2, 1.8], "nero5": [73, 100], "p95": [5, 7], "croma": [7.1, 10.6], "freddo": [4, 6], "strada": [0.9, 1.3], "contrasto": [0.8, 1.2], "stop": [-0.4, 0.4]}},
    "tunnel senza nebbia": {"n": 3, "y": 0.083,
        "scatto": {"media": [0.8, 1.8], "mediana": [0.2, 0.5], "nero5": [80, 100], "p95": [2, 8], "croma": [1.8, 2.8], "freddo": [77, 100], "strada": [0.4, 0.7], "contrasto": [0.5, 1.1], "stop": [-0.4, 0.4]},
        "zona": {"media": [0.9, 1.4], "mediana": [0.3, 0.5], "nero5": [77, 100], "p95": [3, 5], "croma": [1.9, 2.8], "freddo": [75, 100], "strada": [0.5, 0.7], "contrasto": [0.6, 0.9], "stop": [-0.4, 0.4]}},
}
# --- FINE BERSAGLI ---


def _lineare(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def _gradino(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def _macchie(m):
    """Quante sorgenti accese si vedono: isole di pixel sopra soglia, larghe almeno 5 px."""
    m, n = m.copy(), 0
    h, w = m.shape
    for y, x in zip(*np.nonzero(m)):
        if not m[y, x]:
            continue
        pila, area = [(y, x)], 0
        m[y, x] = False
        while pila:
            a, b = pila.pop()
            area += 1
            for p in range(max(a - 2, 0), min(a + 3, h)):
                for q in range(max(b - 2, 0), min(b + 3, w)):
                    if m[p, q]:
                        m[p, q] = False
                        pila.append((p, q))
        n += area >= 5
    return n


def misura(im, lancia=False, scritta=False, angolo=0.0):
    """Le misure di uno scatto. lancia, scritta: le parti da non guardare; angolo: quanto togliere in basso a destra (0,2 = un quinto
    per lato). Il mirino non si guarda mai."""
    im = im.convert("RGB")
    if im.size != LAVORO:
        im = im.resize(LAVORO, Image.BOX if im.width >= LAVORO[0] else Image.BICUBIC)
    a = np.asarray(im, np.float32) / 255
    H, W = a.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W]
    ok = np.ones((H, W), bool)
    ok[H // 2 - 4:H // 2 + 5, W // 2 - 4:W // 2 + 5] = False
    if scritta:
        ok[:int(H * 0.075), :int(W * 0.62)] = False
    if lancia:
        ok[(xx > W * 0.50) & (yy > H * 0.55)] = False
    if angolo:
        ok[int(H * (1 - angolo)):, int(W * (1 - angolo)):] = False
    luma = (a @ _L) * 100
    lin = _lineare(a) @ _L
    v = luma[ok]
    mx, mn = a.max(2), a.min(2)
    croma = mx - mn
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    with np.errstate(divide="ignore", invalid="ignore"):
        tinta = np.nan_to_num(np.where(mx == r, (g - b) / croma % 6, np.where(mx == g, (b - r) / croma + 2, (r - g) / croma + 4)) * 60)
        sat = np.where(mx > 0, croma / mx, 0)
    d = {"media": v.mean(), "mediana": np.median(v)}
    for p in (5, 25, 75, 95, 99):
        d["p%d" % p] = np.percentile(v, p)
    d["nero2"], d["nero5"], d["chiaro80"] = (v < 2).mean() * 100, (v < 5).mean() * 100, (v > 80).mean() * 100
    vis = ok & (luma > 3)
    d["satura"] = sat[vis].mean() * 100 if vis.any() else 0
    d["croma"] = croma[ok].mean() * 100
    # quanta parte del colore che si vede (peso: croma) sta in ogni tinta
    peso, ang = croma[ok], tinta[ok]
    for nome, da, a_ in TINTE:
        d[nome] = peso[(ang >= da) | (ang < a_) if da > a_ else (ang >= da) & (ang < a_)].sum() / (peso.sum() + 1e-9) * 100
    d["freddo"] = d["acqua"] + d["blu"] + d["viola"]
    omb = ok & (luma >= 1) & (luma <= 8)
    d["ombra_fredda"] = (b[omb] - r[omb]).mean() * 100 if omb.any() else 0
    # contrasto locale: quanto cambia la luce in un riquadro di 15 px; a pozze: quanto è disuguale da un riquadro all'altro
    q = np.where(ok, luma, np.nan)[:H // 15 * 15, :W // 15 * 15].reshape(H // 15, 15, W // 15, 15).transpose(0, 2, 1, 3).reshape(-1, 225)
    q = q[np.isfinite(q).mean(1) > 0.5]
    d["contrasto"] = np.nanstd(q, axis=1).mean()
    q = np.nanmean(q, axis=1)
    d["pozze"] = q.std() / (q.mean() + 1e-6)
    # il pavimento davanti ai piedi: il trapezio in basso al centro
    t = (yy - H * 0.62) / (H * 0.38)
    d["strada"] = np.median(luma[(t >= 0) & (np.abs(xx - W / 2) < W * (0.10 + 0.22 * t)) & ok])
    d["luci"] = _macchie((luma > 55) & ok)
    d["y_occhio"] = np.exp(np.log(lin[ok] + 0.0004).mean()) * 100   # la luce vera, in media geometrica: serve per gli stop
    d = {k: round(float(x), 2) for k, x in d.items()}
    d["dominante"] = max(TINTE, key=lambda t: d[t[0]])[0]
    return d


# --- il giudizio ------------------------------------------------------------------------------------------------------
def media_di(l):
    m = {k: float(np.mean([d[k] for d in l])) for k in l[0] if k != "dominante"}
    m["y_occhio"] = float(np.exp(np.mean([np.log(d["y_occhio"]) for d in l])))
    m["dominante"] = max(TINTE, key=lambda t: m[t[0]])[0]
    return m


def stop(d, rif):
    return float(np.log2(d["y_occhio"] / rif))


def distanza(d, tipo, zona=False):
    """0 = dentro. 1 = fuori, in media, di una forbice intera. Più scuro del bersaglio pesa la metà di più chiaro."""
    b = BERSAGLI[tipo]
    d = dict(d, stop=stop(d, b["y"]))
    tot, fuori = 0.0, {}
    for k, p in PESI.items():
        lo, hi = b["zona" if zona else "scatto"][k]
        largo = 1.0 if k == "stop" else max(b["scatto"][k][1] - b["scatto"][k][0], {"nero5": 20, "p95": 8}.get(k, 3))
        chiaro = k != "nero5"
        su, giu = max(0.0, d[k] - hi) / largo, max(0.0, lo - d[k]) / largo
        e = min(su * (1 if chiaro else 0.5) + giu * (0.5 if chiaro else 1), 3.0)
        if e > 0.02:
            fuori[k] = (d[k] - hi) if su else (d[k] - lo)
        tot += p * e
    return tot / sum(PESI.values()), fuori


def parola(x):
    return "DENTRO" if x < 0.05 else "VICINO" if x < 0.20 else "FUORI"


def consigli(d, tipo, fuori):
    b, out = BERSAGLI[tipo], []
    s = stop(d, b["y"])
    chiaro = any(fuori.get(k, 0) > 0 for k in ("stop", "mediana", "media", "p95", "strada")) or fuori.get("nero5", 0) < 0
    if chiaro and s > 0.3:
        out.append("troppo chiaro di %.1f stop: lampade a circa ×%.2f (energia e materiale acceso insieme), mai l'esposizione" % (s, 2 ** -s))
    if fuori.get("nero5", 0) < 0:
        out.append("manca il nero: %d%% sotto 5, ne serve almeno %d%%. Portate più corte (4-8 m), lampade spente, niente riempimento" % (d["nero5"], d["nero5"] - fuori["nero5"]))
    if fuori.get("p95", 0) > 0:
        out.append("le luci alte bucano: P95 %.0f, massimo %.0f" % (d["p95"], d["p95"] - fuori["p95"]))
    if fuori.get("croma", 0) > 0:
        out.append("troppo colore: %.0f, massimo %.0f. Il colore pieno solo sulle rosse e sui giocattoli, non sui muri" % (d["croma"], d["croma"] - fuori["croma"]))
    if fuori.get("strada", 0) > 0:
        out.append("il pavimento davanti ai piedi è illuminato (%.0f): deve restare quasi nero, con un riflesso" % d["strada"])
    if fuori.get("contrasto", 0) > 0:
        out.append("troppo dettaglio acceso dappertutto (contrasto locale %.1f)" % d["contrasto"])
    if d["freddo"] < b["scatto"]["freddo"][0] - 1:
        out.append("non c'è freddo (%.0f%%, minimo %.0f): ambiente (0,06 0,10 0,11) a 0,7 e niente ombre calde" % (d["freddo"], b["scatto"]["freddo"][0]))
    if not chiaro and s < -0.7:
        out.append("più scuro del bersaglio di %.1f stop: va bene solo se si capisce dove andare" % -s)
    return out


def tinte_cambiate(a, b, soglia=15):
    """Le tinte che si sono mosse di almeno soglia punti (parti del colore che si vede), dalla più mossa. Se il colore è quasi zero non contano."""
    if max(a["croma"], b["croma"]) < 2.5:
        return []
    l = sorted(((abs(b[t] - a[t]), t) for t, _, _ in TINTE), reverse=True)
    return [(t, a[t], b[t]) for x, t in l if x >= soglia]


def cambi(a, b):
    """Che cosa è cambiato fra due scatti dalla stessa camera (soglie messe a occhio). Vuoto = uguale a prima."""
    s, out = stop(b, a["y_occhio"]), []
    if abs(s) > 0.3:
        out.append("più %s di %.1f stop" % ("chiara" if s > 0 else "scura", abs(s)))
    if tinte_cambiate(a, b):
        out.append("un'altra tinta (" + ", ".join("%s %.0f → %.0f%%" % x for x in tinte_cambiate(a, b)) + ")")
    if abs(b["croma"] - a["croma"]) >= 2 and not 0.75 <= b["croma"] / max(a["croma"], 0.1) <= 1.33:
        out.append("%s colore (%.0f → %.0f)" % ("più" if b["croma"] > a["croma"] else "meno", a["croma"], b["croma"]))
    if abs(b["strada"] - a["strada"]) >= 5:
        out.append("pavimento %s (%.0f → %.0f)" % ("acceso" if b["strada"] > a["strada"] else "spento", a["strada"], b["strada"]))
    return out


COLONNE = [("media", "luce"), ("mediana", "mediana"), ("nero5", "nero<5"), ("p95", "P95"), ("croma", "colore"), ("freddo", "freddo"), ("strada", "pavim."), ("contrasto", "contr.")]


def riga(nome, d, tipo=None, zona=False):
    s = "%-34s " % nome[:34] + " ".join("%7.1f" % d[k] for k, _ in COLONNE)
    if tipo:
        x, _ = distanza(d, tipo, zona)
        s += "  %+5.1f stop  dist. %.2f  %s" % (stop(d, BERSAGLI[tipo]["y"]), x, parola(x))
    return s


def tabella_tipi():
    print("%-16s %3s  forbice per uno scatto | media di una zona (almeno 4 scatti)" % ("tipo", "n"))
    for t, b in BERSAGLI.items():
        print("%-16s %3d  " % (t, b["n"]) + "  ".join("%s %g-%g | %g-%g" % ((n, *b["scatto"][k], *b["zona"][k])) for k, n in COLONNE if k in b["zona"]))


def ritagli(p, griglia, sopra):
    im = Image.open(p).convert("RGB")
    if not griglia:
        return [(os.path.basename(p), im)]
    c, r = (int(x) for x in griglia.split("x"))
    w, h = im.width // c, im.height // r
    celle = [("%s %d" % (os.path.basename(p), i), im.crop((i % c * w, i // c * h + sopra, i % c * w + w, i // c * h + h))) for i in range(c * r)]
    return [x for x in celle if np.asarray(x[1]).max() > 40]   # (senza le celle vuote in fondo al foglio)


def provino(fuori, righe, dove, tipo):
    w, h, col = 480, 270, min(4, len(righe))
    f = ImageFont.load_default(15)
    o = Image.new("RGB", (col * w, (len(righe) + col - 1) // col * (h + 44)), (24, 24, 24))
    g = ImageDraw.Draw(o)
    for i, (nome, im, d) in enumerate(righe):
        x, y = i % col * w, i // col * (h + 44)
        o.paste(im.resize((w - 4, h)), (x, y + 42))
        g.text((x + 4, y + 2), nome[-52:], fill=(235, 235, 235), font=f)
        t = "luce %.0f  mediana %.0f  nero %.0f%%  P95 %.0f  colore %.0f" % (d["media"], d["mediana"], d["nero5"], d["p95"], d["croma"])
        k = ""
        if tipo:
            e, _ = distanza(d, tipo)
            k = "  %+.1f stop  %s" % (stop(d, BERSAGLI[tipo]["y"]), parola(e))
        g.text((x + 4, y + 21), t + k, fill=(255, 150, 120) if k.endswith("FUORI") else (160, 230, 160), font=f)
    o.save(dove, quality=88)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("immagini", nargs="*")
    ap.add_argument("--tipo", choices=list(BERSAGLI) or None)
    ap.add_argument("--griglia"); ap.add_argument("--sopra", type=int, default=0)
    for x in ("lancia", "scritta", "confronta", "tipi"):
        ap.add_argument("--" + x, action="store_true")
    ap.add_argument("--json"); ap.add_argument("--foglio")
    o = ap.parse_args()
    if o.tipi:
        return tabella_tipi()
    if not o.immagini:
        ap.error("serve almeno un'immagine")
    righe = [(n, im, misura(im, o.lancia, o.scritta)) for p in o.immagini for n, im in ritagli(p, o.griglia, o.sopra)]
    print("%-34s " % "" + " ".join("%7s" % n for _, n in COLONNE))
    for n, _, d in righe:
        print(riga(n, d, o.tipo))
    esito = 0
    if o.confronta and len(righe) == 2:
        a, b = righe[0][2], righe[1][2]
        print("dopo rispetto a prima: %+.1f stop; mediana %.1f → %.1f; nero %.0f%% → %.0f%%; P95 %.0f → %.0f; pavimento %.1f → %.1f" % (
            stop(b, a["y_occhio"]), a["mediana"], b["mediana"], a["nero5"], b["nero5"], a["p95"], b["p95"], a["strada"], b["strada"]))
        print("CAMBIATA: " + "; ".join(cambi(a, b)) if cambi(a, b) else "UGUALE a prima, per i numeri: la forma delle luci si guarda a occhio")
    else:
        m = media_di([d for _, _, d in righe])
        tipi = [o.tipo] if o.tipo else sorted(BERSAGLI, key=lambda t: distanza(m, t, len(righe) >= 4)[0])[:3]
        for t in tipi:
            x, fuori = distanza(m, t, len(righe) >= 4)
            print(riga("MEDIA di %d, contro «%s»" % (len(righe), t), m, t, len(righe) >= 4))
            for c in consigli(m, t, fuori) if x >= 0.05 else []:
                print("    - " + c)
        if o.tipo and x < 0.05:
            print("    (il livello è giusto; colore e forma della luce si guardano a occhio, accanto agli scatti di prima)")
        esito = 0 if distanza(m, tipi[0], len(righe) >= 4)[0] < 0.20 else 1
    if o.json:
        json.dump([dict(nome=n, **d) for n, _, d in righe], open(o.json, "w"), ensure_ascii=False, indent=1)
    if o.foglio:
        provino(None, righe, o.foglio, o.tipo)
    return esito


if __name__ == "__main__":
    sys.exit(main())
