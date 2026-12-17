"""Le forme sui colori (build 0.6.0, «Le finiture»; GDD: «Aiuto per chi confonde i colori: sì. Un'opzione spenta
all'inizio»): una sagoma a pastello per ogni colore degli enigmi, sempre la stessa in tutto il gioco, disegnata come i
disegni del bambino col cubo (è lui che aiuta): tratti di cera obliqui, un po' storti, dentro una sagoma piena del
colore, e intorno un bordo largo di pastello bianco crema, così la sagoma si legge anche in scala di grigi e sul fondo
scuro. La grana della carta lascia qualche buco nella cera.

Esporta godot/assets/forme_colori/forma_<colore>.png (512x512, RGBA) e un foglio di anteprima con tutte le forme, a
colori e in scala di grigi (assets_src/forme_colori/anteprima.png).
Uso: python3 genera_forme.py   (Pillow e numpy)"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

QUI = os.path.dirname(os.path.abspath(__file__))
USCITA = os.path.join(QUI, '..', '..', 'godot', 'assets', 'forme_colori')
N = 1024          # si disegna grande e poi si riduce
FINALE = 512
BORDO_PX = 44     # il bordo di pastello bianco, a 1024
CREMA = (246, 240, 222)


def _pol(d: ImageDraw.ImageDraw, punti, scala=1.0, cx=N / 2, cy=N / 2):
    d.polygon([(cx + x * scala, cy + y * scala) for x, y in punti], fill=255)


def sole(d):
    r = 220
    d.ellipse((N / 2 - r, N / 2 - r, N / 2 + r, N / 2 + r), fill=255)
    for k in range(8):
        a = 2 * math.pi * k / 8
        b0, b1 = a - 0.17, a + 0.17
        p = [(math.cos(b0) * 250, math.sin(b0) * 250), (math.cos(a) * 420, math.sin(a) * 420), (math.cos(b1) * 250, math.sin(b1) * 250)]
        _pol(d, p)


def goccia(d):
    pts = []
    for k in range(200):
        t = 2 * math.pi * k / 200
        # una goccia: tonda in basso, a punta in alto
        x = 300 * math.sin(t) * (1 - math.cos(t)) * 0.5 * 1.25
        y = -400 * math.cos(t) * 0.95 + 60
        pts.append((x, y))
    _pol(d, pts)
    d.ellipse((N / 2 - 290, N / 2 + 60, N / 2 + 290, N / 2 + 420), fill=255)


def cuore(d):
    pts = []
    for k in range(240):
        t = 2 * math.pi * k / 240
        x = 16 * math.sin(t) ** 3
        y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        pts.append((x * 24, y * 24 - 20))
    _pol(d, pts)


def foglia(d):
    pts = []
    for k in range(200):
        t = math.pi * k / 199
        pts.append((math.cos(t) * 400, -math.sin(t) * 210))
    for k in range(200):
        t = math.pi * k / 199
        pts.append((-math.cos(t) * 400, math.sin(t) * 210))
    a = -math.pi / 4
    rot = [(x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)) for x, y in pts]
    _pol(d, rot)
    # il picciolo
    d.line((N / 2 - 260, N / 2 + 260, N / 2 - 380, N / 2 + 380), fill=255, width=46)


def stella(d):
    pts = []
    for k in range(10):
        a = -math.pi / 2 + math.pi * k / 5
        r = 430 if k % 2 == 0 else 180
        pts.append((math.cos(a) * r, math.sin(a) * r + 30))
    _pol(d, pts)


def luna(d):
    d.ellipse((N / 2 - 400, N / 2 - 400, N / 2 + 400, N / 2 + 400), fill=255)
    d.ellipse((N / 2 - 160, N / 2 - 470, N / 2 + 520, N / 2 + 250), fill=0)


def fiore(d):
    for k in range(5):
        a = -math.pi / 2 + 2 * math.pi * k / 5
        cx, cy = N / 2 + math.cos(a) * 230, N / 2 + math.sin(a) * 230
        d.ellipse((cx - 170, cy - 170, cx + 170, cy + 170), fill=255)
    d.ellipse((N / 2 - 160, N / 2 - 160, N / 2 + 160, N / 2 + 160), fill=255)


def nuvola(d):
    for cx, cy, r in [(-200, 60, 190), (0, -60, 250), (210, 50, 200), (0, 140, 180)]:
        d.ellipse((N / 2 + cx - r, N / 2 + cy - r, N / 2 + cx + r, N / 2 + cy + r), fill=255)
    d.rectangle((N / 2 - 330, N / 2 + 60, N / 2 + 340, N / 2 + 250), fill=255)


def pesce(d):
    d.ellipse((N / 2 - 360, N / 2 - 230, N / 2 + 200, N / 2 + 230), fill=255)
    _pol(d, [(140, 0), (420, -230), (420, 230)])


def triangolo(d):
    _pol(d, [(0, -400), (420, 330), (-420, 330)])


FORME = {"sole": sole, "goccia": goccia, "cuore": cuore, "foglia": foglia, "stella": stella, "luna": luna,
         "fiore": fiore, "nuvola": nuvola, "pesce": pesce, "triangolo": triangolo}


def maschera(funzione) -> np.ndarray:
    im = Image.new("L", (N, N), 0)
    funzione(ImageDraw.Draw(im))
    return np.asarray(im, dtype=np.float32) / 255.0


def _tratti(m: np.ndarray, colore, seme: int, angolo: float, quanti: int, largo=(9, 15)) -> np.ndarray:
    """Tratti di cera dentro la maschera m: righe oblique un po' storte, ognuna col suo colore e la sua forza."""
    rng = random.Random(seme)
    strato = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(strato)
    ys, xs = np.nonzero(m > 0.5)
    if len(xs) == 0:
        return np.zeros((N, N, 4), np.float32)
    for _ in range(quanti):
        i = rng.randrange(len(xs))
        x, y = xs[i], ys[i]
        a = angolo + rng.uniform(-0.15, 0.15)
        lun = rng.uniform(60, 220)
        dx, dy = math.cos(a) * lun, math.sin(a) * lun
        j = rng.uniform(0.86, 1.08)
        c = tuple(int(max(0, min(255, v * j))) for v in colore)
        al = int(rng.uniform(150, 235))
        d.line((x - dx * 0.5, y - dy * 0.5, x + dx * 0.5, y + dy * 0.5), fill=c + (al,), width=int(rng.uniform(*largo)))
    a = np.asarray(strato, dtype=np.float32) / 255.0
    a[..., 3] *= m
    return a


def _grana(seme: int) -> np.ndarray:
    """La carta: puntini dove la cera non entra."""
    rng = np.random.default_rng(seme)
    g = rng.random((N // 4, N // 4)).astype(np.float32)
    g = np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize((N, N), Image.BILINEAR), np.float32) / 255.0
    return np.clip((g - 0.12) * 3.0, 0.0, 1.0)


def forma(nome: str, colore, seme: int) -> Image.Image:
    m = maschera(FORME[nome])
    # un contorno un po' storto, come fatto a mano
    mi = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6))
    m = (np.asarray(mi, np.float32) / 255.0 > 0.5).astype(np.float32)
    largo = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(2 * (BORDO_PX // 2) + 1))
    largo = Image.fromarray(np.asarray(largo)).filter(ImageFilter.MaxFilter(2 * (BORDO_PX // 2) + 1))
    mb = np.asarray(largo, np.float32) / 255.0
    anello = np.clip(mb - m, 0.0, 1.0)
    bianco = _tratti(anello + m * 0.0, CREMA, seme + 1, -0.6, 2600, (14, 22))
    cera = _tratti(m, colore, seme, -0.6, 3200)
    # una seconda passata più fitta, incrociata: la sagoma piena
    cera2 = _tratti(m, colore, seme + 7, 0.5, 1800)
    out = np.zeros((N, N, 4), np.float32)
    for strato in (bianco, cera, cera2):
        a = strato[..., 3:4]
        out[..., :3] = strato[..., :3] * a + out[..., :3] * (1 - a)
        out[..., 3:4] = a + out[..., 3:4] * (1 - a)
    out[..., 3] *= 0.55 + 0.45 * _grana(seme + 3)
    im = Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), "RGBA")
    return im.resize((FINALE, FINALE), Image.LANCZOS)


# colore (nome usato nel gioco) -> forma, e il colore della cera (sRGB)
COLORI = {
    # gli acquari, i giocattoli, le turbine (proposta approvata dal coordinatore, 17 dicembre)
    "giallo": ("sole", (240, 196, 40)),
    "blu": ("goccia", (40, 90, 200)),
    "rosso": ("cuore", (205, 40, 40)),
    "verde": ("foglia", (60, 160, 60)),
    # la stanza delle pozze e il suo cartello (proposta di enigmi)
    "arancione": ("stella", (250, 110, 20)),
    "rosa": ("fiore", (250, 120, 180)),
    "viola": ("luna", (130, 50, 200)),
    "turchese": ("pesce", (20, 190, 175)),
    "bianco_latte": ("nuvola", (236, 230, 210)),
    # l'acqua torbida degli acquari (il miscuglio sbagliato)
    "torbida": ("triangolo", (120, 100, 70)),
}


def main(colori=COLORI):
    os.makedirs(USCITA, exist_ok=True)
    fatte = []
    for i, (col, (nome, rgb)) in enumerate(colori.items()):
        im = forma(nome, rgb, 100 + i * 17)
        p = os.path.join(USCITA, f"forma_{col}.png")
        im.save(p)
        fatte.append((col, nome, im))
        print(p)
    # anteprima: a colori sopra, in scala di grigi sotto, su fondo scuro
    w = 256
    foglio = Image.new("RGB", (w * len(fatte), w * 2), (28, 26, 30))
    for k, (_c, _n, im) in enumerate(fatte):
        s = im.resize((w, w), Image.LANCZOS)
        foglio.paste(s, (k * w, 0), s)
        g = s.convert("LA").convert("RGBA")
        foglio.paste(g, (k * w, w), s)
    foglio.save(os.path.join(QUI, "anteprima.png"))


if __name__ == "__main__":
    main()
