"""I disegnini a pastello dell'interfaccia (build 3 «Le finiture», voce 16: le scritte diventano disegni).

Stessa mano dei disegni del bambino con la scatola (assets_src/storia_disegni): tratti a pastello a cera, un po' tremolanti,
con la grana della carta; sotto ogni tratto un bordo scuro, perché si leggano sul chiaro e sul buio. Senza parole.
Escono PNG con la trasparenza in godot/assets/ui/icone/ (512 px: a schermo stanno a 48-64 px).
Per il disegno vivo (DisegnoPastello: si traccia da solo e poi «bolle») ogni disegno esce anche in icone/vivi/ a 192 px:
_b e _c, lo stesso disegno rifatto due volte dalla stessa mano, e _tempo, in che ordine sono nati i tratti (0-255). La
prima variante è il disegno di sempre, uguale punto per punto.
Uso: /home/user/tools/blender-venv/bin/python assets_src/schermo/disegna_icone.py [anteprima.jpg]
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image

LATO = 512
## 0 il disegno di sempre; 1 e 2 le altre due mani dello stesso disegno (b e c).
VARIANTE = 0
QUI = os.path.dirname(os.path.abspath(__file__))
FUORI = os.path.normpath(os.path.join(QUI, "..", "..", "godot", "assets", "ui", "icone"))
VIVI = os.path.join(FUORI, "vivi")

# i pastelli (gli stessi colori dei disegni del bambino)
ARANCIO = (236, 120, 40)
TURCHESE = (40, 170, 175)
BLU = (50, 90, 200)
ROSA = (230, 90, 150)
GIALLO = (240, 200, 50)
BIANCO = (245, 240, 225)
GRIGIO = (150, 150, 150)
BORDO = (25, 22, 30)


class Foglio:
    def __init__(self, seme):
        self.rng = random.Random(seme + 1000 * VARIANTE)
        self.np = np.random.default_rng(seme + 1000 * VARIANTE)
        self.passo = 0
        self.quando = np.full((LATO, LATO), -1.0, np.float32)
        self.alfa = np.zeros((LATO, LATO), np.float32)
        self.rgb = np.zeros((LATO, LATO, 3), np.float32)
        # la grana della carta: dove la cera non prende
        g = self.np.random((LATO // 4, LATO // 4)).astype(np.float32)
        g = np.kron(g, np.ones((4, 4), np.float32))
        g = g * 0.6 + self.np.random((LATO, LATO)).astype(np.float32) * 0.4
        self.grana = g

    def _timbro(self, x, y, r, colore, forza):
        x0, x1 = int(max(0, x - r - 1)), int(min(LATO, x + r + 2))
        y0, y1 = int(max(0, y - r - 1)), int(min(LATO, y + r + 2))
        if x1 <= x0 or y1 <= y0:
            return
        yy, xx = np.mgrid[y0:y1, x0:x1]
        d = np.sqrt((xx - x) ** 2 + (yy - y) ** 2) / r
        m = np.clip(1.0 - d, 0, 1) ** 0.35
        m *= (self.grana[y0:y1, x0:x1] > 0.22 + 0.25 * (1 - forza)).astype(np.float32) * forza
        # (la cera si posa sopra quello che c'è già, anche sul bordo scuro)
        m = m * 0.55
        a = self.alfa[y0:y1, x0:x1]
        c = np.array(colore, np.float32) / 255.0
        self.rgb[y0:y1, x0:x1] = self.rgb[y0:y1, x0:x1] * (1 - m[..., None]) + c * m[..., None]
        self.alfa[y0:y1, x0:x1] = a + m * (1 - a)
        self.passo += 1
        q = self.quando[y0:y1, x0:x1]
        q[(d < 1.0) & (q < 0)] = self.passo

    def tratto(self, punti, colore, spessore=22, bordo=True, passate=3):
        """Una linea a pastello per i punti (in 0..1), con un bordo scuro sotto."""
        pts = [(p[0] * LATO, p[1] * LATO) for p in punti]
        # (prima il bordo scuro, più largo, poi la cera)
        strati = ([(BORDO, spessore + 24, 1.0, 1)] if bordo else []) + [(colore, spessore, 0.95, passate)]
        for col, sp, forza, n in strati:
            for k in range(n):
                off = (self.rng.uniform(-3, 3), self.rng.uniform(-3, 3)) if k else (0, 0)
                for (ax, ay), (bx, by) in zip(pts, pts[1:]):
                    lung = math.hypot(bx - ax, by - ay)
                    passi = max(1, int(lung / 3))
                    for i in range(passi + 1):
                        t = i / passi
                        x = ax + (bx - ax) * t + off[0] + self.rng.uniform(-1.2, 1.2)
                        y = ay + (by - ay) * t + off[1] + self.rng.uniform(-1.2, 1.2)
                        self._timbro(x, y, sp * 0.5 * self.rng.uniform(0.85, 1.05), col, forza)

    def pieno(self, poligono, colore):
        """Un riempimento a tratteggio di pastello dentro il poligono (0..1), senza bordo (lo fa il contorno)."""
        from PIL import ImageDraw
        m = Image.new("L", (LATO, LATO), 0)
        ImageDraw.Draw(m).polygon([(x * LATO, y * LATO) for x, y in poligono], fill=255)
        dentro = np.array(m) > 0
        ys = [y * LATO for _, y in poligono]
        xs = [x * LATO for x, _ in poligono]
        y = min(ys) - (max(xs) - min(xs)) * 0.35
        while y < max(ys):
            punti = [(x, y + (x - min(xs)) * 0.35) for x in np.arange(min(xs), max(xs), 4)]
            punti = [q for q in punti if 0 <= int(q[1]) < LATO and 0 <= int(q[0]) < LATO and dentro[int(q[1]), int(q[0])]]
            if len(punti) > 1:
                self.tratto([(q[0] / LATO, q[1] / LATO) for q in (punti[0], punti[-1])], colore, spessore=10, bordo=False, passate=1)
            y += 9

    def salva(self, nome):
        a = self.alfa[..., None]
        rgb = np.where(a > 1e-4, self.rgb / np.maximum(a, 1e-4), 0)
        rgba = np.dstack([rgb, self.alfa]) * 255
        im = Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA")
        if VARIANTE == 0:
            im.save(os.path.join(FUORI, nome + ".png"))
            # (dove non c'è cera il tempo prende quello del tratto più vicino: i bordi sfumati non fanno scalini)
            from scipy import ndimage
            vuoto = self.quando < 0
            if not vuoto.all():
                iy, ix = ndimage.distance_transform_edt(vuoto, return_distances=False, return_indices=True)
                q = self.quando[iy, ix] / max(self.passo, 1)
                Image.fromarray((np.clip(q, 0, 1) * 255).astype(np.uint8), "L").resize((192, 192), Image.LANCZOS).save(
                    os.path.join(VIVI, nome + "_tempo.png"))
        else:
            _dimezza(im).resize((192, 192), Image.LANCZOS).save(os.path.join(VIVI, nome + "_" + "abc"[VARIANTE] + ".png"))


def _dimezza(im):
    """A metà, col colore pesato dall'alfa: niente aloni scuri ai bordi."""
    a = np.asarray(im).astype(np.float32) / 255
    al = a[..., 3:4]
    pre = np.dstack([a[..., :3] * al, al])
    pre = pre.reshape(LATO // 2, 2, LATO // 2, 2, 4).mean((1, 3))
    rgb = np.where(pre[..., 3:4] > 1e-4, pre[..., :3] / np.maximum(pre[..., 3:4], 1e-4), 0)
    return Image.fromarray((np.clip(np.dstack([rgb, pre[..., 3:4]]), 0, 1) * 255).astype(np.uint8), "RGBA")


def vivo(*disegni):
    """Ogni disegno con le sue tre mani e l'ordine dei tratti."""
    global VARIANTE
    os.makedirs(VIVI, exist_ok=True)
    for VARIANTE in (0, 1, 2):
        for d in disegni:
            d()
    VARIANTE = 0


def arco(cx, cy, r, a0, a1, n=24, ry=None):
    ry = r if ry is None else ry
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def punta(f, a, b, colore, lunga=0.09):
    """La punta di una freccia in b, venendo da a."""
    ang = math.atan2(b[1] - a[1], b[0] - a[0])
    for s in (-1, 1):
        f.tratto([(b[0] - lunga * math.cos(ang + s * 0.55), b[1] - lunga * math.sin(ang + s * 0.55)), b], colore)


def mano(f, cx, cy, s=1.0, colore=ARANCIO):
    """Una mano aperta che scende a prendere, vista dal dorso: il palmo tondo, quattro dita corte in giù e il pollice
    di lato (correzione del coordinatore: a 70 px il palmo quadrato con quattro righe sembrava un pettine)."""
    # il palmo: un quadrato con gli angoli tondi, più largo in basso dove nascono le dita
    w, h, r = 0.13 * s, 0.11 * s, 0.05 * s
    palmo = (arco(cx + w - r, cy - h + r, r, 270, 360, 6) + arco(cx + w - r + 0.01 * s, cy + h - r, r, 0, 90, 6)
             + arco(cx - w + r - 0.01 * s, cy + h - r, r, 90, 180, 6) + arco(cx - w + r, cy - h + r, r, 180, 270, 6))
    palmo.append(palmo[0])
    # (prima le dita e il pollice, poi il palmo sopra: quattro dita separate, la media più lunga, e il pollice di lato)
    for dx, lung in ((-0.10, 0.11), (-0.034, 0.15), (0.034, 0.14), (0.10, 0.10)):
        x = cx + dx * s
        f.tratto([(x, cy + 0.06 * s), (x + dx * 0.15 * s, cy + (0.08 + lung) * s)], colore, spessore=28)
    f.tratto([(cx - 0.11 * s, cy - 0.01 * s), (cx - 0.21 * s, cy + 0.05 * s), (cx - 0.24 * s, cy + 0.12 * s)], colore, spessore=28)
    f.tratto(palmo, colore, spessore=26)
    f.pieno(palmo, colore)
    f.pieno(palmo, colore)


def prendere():
    f = Foglio(1)
    # la mano che scende sulla scatolina turchese, e una freccia corta in giù
    f.tratto([(0.36, 0.70), (0.64, 0.70), (0.64, 0.90), (0.36, 0.90), (0.36, 0.70)], TURCHESE)
    f.pieno([(0.38, 0.72), (0.62, 0.72), (0.62, 0.88), (0.38, 0.88)], TURCHESE)
    mano(f, 0.53, 0.27, 1.25)
    f.salva("prendere")


def anta(f, aperta, verso):
    """La porta nello stipite e una freccia curva grande. Aprire: l'anta spalancata, la freccia che va verso chi
    guarda; chiudere: l'anta quasi accostata, la freccia che torna (correzione del coordinatore: si devono distinguere)."""
    f.tratto([(0.24, 0.90), (0.24, 0.12), (0.70, 0.12), (0.70, 0.90)], BLU)
    bordo_anta = 0.44 if aperta else 0.62
    f.tratto([(0.26, 0.88), (0.26, 0.14), (bordo_anta, 0.24), (bordo_anta, 0.80), (0.26, 0.88)], ARANCIO)
    f.pieno([(0.27, 0.86), (0.27, 0.16), (bordo_anta - 0.01, 0.25), (bordo_anta - 0.01, 0.79)], ARANCIO)
    f.tratto([(bordo_anta - 0.06, 0.50), (bordo_anta - 0.02, 0.50)], BORDO, spessore=12, bordo=False)
    # la freccia curva sotto la maniglia: in fuori per aprire, verso lo stipite per chiudere
    a = arco(0.70, 0.52, 0.20, 160, 20, 16)
    if verso < 0:
        a = a[::-1]
    f.tratto(a, ROSA, spessore=26)
    punta(f, a[-2], a[-1], ROSA, 0.14)


def aprire():
    f = Foglio(2)
    anta(f, True, 1)
    f.salva("aprire")


def chiudere():
    f = Foglio(3)
    anta(f, False, -1)
    f.salva("chiudere")


def salire():
    f = Foglio(4)
    # la ciambella vista di lato e l'omino che ci sale, con la freccia in su
    f.tratto(arco(0.52, 0.80, 0.26, 0, 360, 36, ry=0.09), ROSA)
    f.tratto([(0.30, 0.30), (0.30, 0.10)], TURCHESE, spessore=16)
    punta(f, (0.30, 0.30), (0.30, 0.10), TURCHESE, 0.07)
    f.tratto(arco(0.56, 0.24, 0.06, 0, 360, 16), ARANCIO)
    f.tratto([(0.56, 0.30), (0.56, 0.52)], ARANCIO)
    f.tratto([(0.44, 0.40), (0.56, 0.36), (0.68, 0.40)], ARANCIO)
    f.tratto([(0.56, 0.52), (0.48, 0.70)], ARANCIO)
    f.tratto([(0.56, 0.52), (0.66, 0.62), (0.62, 0.72)], ARANCIO)
    f.salva("salire")


def agnello(f, cx, cy, s, parte):
    """L'agnello visto di lato (come sulla radiografia): la parte segnata ([testa, corpo, coda]) in rosa."""
    corpo = arco(cx, cy, 0.20 * s, 0, 360, 24, ry=0.12 * s)
    testa = arco(cx - 0.25 * s, cy - 0.08 * s, 0.07 * s, 0, 360, 14)
    coda = [(cx + 0.19 * s, cy - 0.04 * s), (cx + 0.30 * s, cy - 0.10 * s)]
    for nome, pts in (("corpo", corpo), ("testa", testa), ("coda", coda)):
        f.tratto(pts, ROSA if nome == parte else BIANCO, spessore=14)
    for dx in (-0.10, 0.10):
        f.tratto([(cx + dx * s, cy + 0.11 * s), (cx + dx * s, cy + 0.22 * s)], BIANCO, spessore=12)


def girare(parte):
    f = Foglio(5)
    # la rotella e la freccia che gira, l'agnello piccolo sotto con la parte della rotella
    f.tratto(arco(0.50, 0.36, 0.17, 0, 360, 28), GIALLO)
    f.tratto([(0.50, 0.36), (0.50, 0.22)], GIALLO, spessore=14)
    a = arco(0.50, 0.36, 0.28, 200, 330, 16)
    f.tratto(a, TURCHESE, spessore=16)
    punta(f, a[-3], a[-1], TURCHESE, 0.08)
    agnello(f, 0.52, 0.78, 0.9, parte)
    f.salva("girare_" + parte)


def tessera():
    f = Foglio(6)
    # il lettore e la keycard che ci entra, con la freccia
    f.tratto([(0.56, 0.18), (0.86, 0.18), (0.86, 0.82), (0.56, 0.82), (0.56, 0.18)], GRIGIO)
    f.tratto([(0.70, 0.30), (0.70, 0.62)], BORDO, spessore=12, bordo=False)
    f.tratto([(0.14, 0.38), (0.50, 0.38), (0.50, 0.62), (0.14, 0.62), (0.14, 0.38)], TURCHESE)
    f.pieno([(0.16, 0.40), (0.48, 0.40), (0.48, 0.60), (0.16, 0.60)], TURCHESE)
    f.tratto([(0.20, 0.80), (0.48, 0.80)], ROSA, spessore=14)
    punta(f, (0.20, 0.80), (0.48, 0.80), ROSA, 0.07)
    f.salva("tessera")


def manca_tessera():
    f = Foglio(7)
    # la keycard grigia, sbarrata: ne serve una
    f.tratto([(0.20, 0.32), (0.80, 0.32), (0.80, 0.68), (0.20, 0.68), (0.20, 0.32)], GRIGIO)
    f.tratto([(0.18, 0.18), (0.82, 0.82)], (220, 50, 50), spessore=20)
    f.salva("manca_tessera")


def appoggiare():
    f = Foglio(8)
    # lo schermo luminoso e la lastra che ci va sopra
    f.tratto([(0.18, 0.14), (0.82, 0.14), (0.82, 0.62), (0.18, 0.62), (0.18, 0.14)], BIANCO)
    f.tratto([(0.32, 0.74), (0.68, 0.74), (0.68, 0.94), (0.32, 0.94), (0.32, 0.74)], BLU)
    f.tratto([(0.50, 0.72), (0.50, 0.50)], ROSA, spessore=14)
    punta(f, (0.50, 0.72), (0.50, 0.50), ROSA, 0.07)
    f.salva("appoggiare")


def mirino_anello():
    f = Foglio(9)
    f.tratto(arco(0.5, 0.5, 0.34, 0, 372, 40), BIANCO, spessore=26)
    f.salva("mirino_anello")


def tasto(tondo):
    """Il tasto piccolo, vuoto: la lettera ce la scrive il gioco (cambia col dispositivo)."""
    f = Foglio(10 + int(tondo))
    if tondo:
        f.tratto(arco(0.5, 0.5, 0.36, 0, 372, 40), BIANCO, spessore=24)
    else:
        f.tratto([(0.16, 0.18), (0.84, 0.18), (0.84, 0.82), (0.16, 0.82), (0.16, 0.18)], BIANCO, spessore=24)
    f.salva("tasto_tondo" if tondo else "tasto")


def macchia():
    """La macchia scura morbida dietro al disegnino e al tasto, come una sfumatura di gesso (un'ellisse che sfuma, con
    la grana): così il disegno si stacca da ogni sfondo (correzione del coordinatore del 17 dicembre)."""
    W, H = 384, 224
    rng = np.random.default_rng(12)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    d = np.sqrt(((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2)
    a = np.clip(1.0 - d, 0, 1) ** 0.8
    a = np.clip(a * 1.6, 0, 1) * 0.8
    g = rng.random((H // 4, W // 4)).astype(np.float32)
    g = np.array(Image.fromarray((g * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)).astype(np.float32) / 255
    a *= 0.85 + 0.15 * g
    rgba = np.dstack([np.full((H, W), 10), np.full((H, W), 9), np.full((H, W), 13), a * 255]).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(os.path.join(FUORI, "macchia.png"))


def tutte():
    os.makedirs(FUORI, exist_ok=True)
    vivo(prendere, aprire, chiudere, salire, lambda: girare("testa"), lambda: girare("corpo"), lambda: girare("coda"),
         tessera, manca_tessera, appoggiare, mirino_anello)
    tasto(False); tasto(True); macchia()
    # il tasto da allargare (i nomi lunghi, «W/A/S/D»): piccolo, per i nove pezzi del gioco (margini di 30 px a 1:1)
    for n in ("tasto", "tasto_tondo"):
        im = Image.open(os.path.join(FUORI, n + ".png"))
        im.crop(im.getchannel("A").point(lambda a: 255 if a > 20 else 0).getbbox()).resize((96, 96), Image.LANCZOS).save(
            os.path.join(FUORI, n + "_piccolo.png"))


if __name__ == "__main__":
    tutte()
    if len(sys.argv) > 1:
        nomi = sorted(f for f in os.listdir(FUORI) if f.endswith(".png"))
        for fondo, y in ((190, 0), (25, 1)):
            pass
        W = Image.new("RGB", (160 * len(nomi), 320), (200, 200, 195))
        nero = Image.new("RGB", (160 * len(nomi), 160), (18, 18, 22))
        W.paste(nero, (0, 160))
        for i, n in enumerate(nomi):
            im = Image.open(os.path.join(FUORI, n)).resize((140, 140), Image.LANCZOS)
            for y in (10, 170):
                W.paste(im, (160 * i + 10, y), im)
        W.save(sys.argv[1], quality=88)
        print("anteprima:", sys.argv[1], nomi)
