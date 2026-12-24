"""Texture del kit «ferro, carta, stoffa» degli interni (docs/visione/reparti/interni.md, intervento 1).
  carta_conchiglie_col.png  il disegno della carta da parati: righe e ventagli di conchiglia, niente scritte (tileabile, 0,625 m)
  carta_conchiglie_alt.png  R rilievo della goffratura, G ventagli (per la doratura)
  ruggine_*.jpg             Rust007 di ambientCG (CC0), la stessa sorgente di ambienti1_texture.py, a 1024
Uso: /home/user/tools/blender-venv/bin/python tools/blender/interni_texture.py"""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))
OUT = os.path.join(ROOT, 'godot/assets/interni/texture')
SRC = os.path.join(ROOT, 'assets_src/ambienti_interni/texture')
os.makedirs(OUT, exist_ok=True)
N = 1024
S = 3           # sovracampionamento
G = N * S

FONDO = (214, 200, 166)
RIGA = (190, 186, 156)
VENTAGLIO = (104, 142, 134)
FILO = (176, 140, 74)


def maschera(disegna):
    """Disegna in una tela 3x3 ripetuta, così i bordi combaciano."""
    im = Image.new('L', (G, G), 0)
    d = ImageDraw.Draw(im)
    for ox in (-G, 0, G):
        for oy in (-G, 0, G):
            disegna(d, ox, oy)
    return im


def ventaglio(d, cx, cy, r, modo):
    """Una conchiglia a ventaglio (pettine) con la cerniera in basso: coste che si aprono, bordo a smerli."""
    coste = 9
    a0, a1 = math.radians(198), math.radians(342)      # in alto (y in giù)
    def punto(a, k):
        return (cx + math.cos(a) * r * k, cy + math.sin(a) * r * k)
    passo = (a1 - a0) / coste
    if modo == 'pieno':
        pts = [(cx - r * 0.10, cy + r * 0.10)]
        for i in range(coste):
            for j in range(7):
                t = j / 6
                a = a0 + passo * (i + t)
                pts.append(punto(a, 1.0 + 0.055 * math.sin(math.pi * t)))
        pts.append((cx + r * 0.10, cy + r * 0.10))
        d.polygon(pts, fill=255)
        d.polygon([(cx - r * 0.26, cy + r * 0.02), (cx + r * 0.26, cy + r * 0.02), (cx + r * 0.15, cy + r * 0.17), (cx - r * 0.15, cy + r * 0.17)], fill=255)
    elif modo == 'coste':
        for i in range(1, coste):
            a = a0 + passo * i
            d.line([punto(a, 0.10), punto(a, 0.97)], fill=255, width=int(r * 0.028))
        for k in (0.55, 0.78):
            pts = [punto(a0 + (a1 - a0) * t / 60, k + 0.02 * math.sin(math.pi * coste * t / 60) ** 2) for t in range(61)]
            d.line(pts, fill=255, width=int(r * 0.018))


def main():
    r = G * 0.150
    # due conchiglie sfalsate per tessera, sulle righe larghe; un puntino a goccia in mezzo
    posti = [(0.25, 0.32), (0.75, 0.82)]
    pieno = maschera(lambda d, ox, oy: [ventaglio(d, ox + G * x, oy + G * y, r, 'pieno') for x, y in posti])
    coste = maschera(lambda d, ox, oy: [ventaglio(d, ox + G * x, oy + G * y, r, 'coste') for x, y in posti])

    def goccie(d, ox, oy):
        for x, y in [(0.25, 0.82), (0.75, 0.32)]:
            cx, cy = ox + G * x, oy + G * y
            q = G * 0.030
            d.ellipse([cx - q * 0.55, cy - q * 0.4, cx + q * 0.55, cy + q * 0.7], fill=255)
            d.polygon([(cx - q * 0.48, cy - q * 0.05), (cx + q * 0.48, cy - q * 0.05), (cx, cy - q * 1.5)], fill=255)
            for s in (-1, 1):
                d.ellipse([cx + s * q * 1.5 - q * 0.22, cy - q * 0.1, cx + s * q * 1.5 + q * 0.22, cy + q * 0.34], fill=255)
    gocce = maschera(goccie)

    def righe(d, ox, oy):
        if oy:
            return
        for x in (0.0, 0.5):
            c = ox + G * x
            d.rectangle([c - G * 0.045, 0, c + G * 0.045, G], fill=255)

    def fili(d, ox, oy):
        if oy:
            return
        for x in (0.0, 0.5):
            for s in (-1, 1):
                c = ox + G * x + s * G * 0.062
                d.rectangle([c - G * 0.0035, 0, c + G * 0.0035, G], fill=255)
    m_righe, m_fili = maschera(righe), maschera(fili)

    def a(im):
        return np.asarray(im.resize((N, N), Image.LANCZOS), np.float32) / 255
    P, C, D, Rr, F = map(a, (pieno, coste, gocce, m_righe, m_fili))
    rng = np.random.default_rng(3)
    # stampa a rullo: inchiostro irregolare, fibra della carta
    def rum(k, seme):
        g = np.random.default_rng(seme).random((k, k)).astype(np.float32)
        g = np.tile(g, (3, 3))
        im = Image.fromarray((g * 255).astype(np.uint8)).resize((N * 3, N * 3), Image.BICUBIC)
        return np.asarray(im, np.float32)[N:2 * N, N:2 * N] / 255
    ink = 0.62 + 0.38 * (0.5 * rum(64, 1) + 0.5 * rum(256, 2))
    fibra = 0.965 + 0.035 * rum(512, 4)
    col = np.ones((N, N, 3), np.float32) * np.array(FONDO, np.float32)
    def stendi(col, m, c, forza=1.0):
        k = (m * ink * forza)[..., None]
        return col * (1 - k) + np.array(c, np.float32) * k
    col = stendi(col, Rr, RIGA, 1.0)
    col = stendi(col, F, FILO, 1.0)
    col = stendi(col, P, VENTAGLIO, 0.92)
    col = stendi(col, C * P, FONDO, 1.0)
    col = stendi(col, D, FILO, 0.95)
    col *= fibra[..., None]
    Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).save(os.path.join(OUT, 'carta_conchiglie_col.png'))
    # goffratura: i ventagli in rilievo coi solchi delle coste, tela fine sul fondo
    x = np.arange(N)
    tela = 0.5 + 0.25 * np.sin(x * 2 * np.pi * 128 / N)[None, :] + 0.25 * np.sin(x * 2 * np.pi * 128 / N)[:, None]
    morb = lambda m, q: np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(q)), np.float32) / 255
    alt = 0.30 + 0.45 * morb(P, 2.5) - 0.32 * morb(C * P, 1.2) + 0.35 * morb(D, 2) + 0.12 * morb(F, 1) + 0.06 * tela
    oro = np.clip(F + D, 0, 1)
    Image.fromarray((np.dstack([np.clip(alt, 0, 1), oro, P]) * 255).astype(np.uint8)).save(os.path.join(OUT, 'carta_conchiglie_alt.png'))
    for s in ('col', 'nrm', 'rgh'):
        f = os.path.join(SRC, f'ruggine_{s}.jpg')
        if os.path.exists(f):
            Image.open(f).resize((1024, 1024), Image.LANCZOS).save(os.path.join(OUT, f'ruggine_{s}.jpg'), quality=88)
        else:
            print('manca', f, '(prima ambienti1_texture.py)')


main()
