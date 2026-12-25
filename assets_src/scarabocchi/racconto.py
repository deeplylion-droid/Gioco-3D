"""I segni del racconto, tutti coi pastelli di pastello.py (mai immagini generate dall'IA):
  contrassegni   gli otto disegnini dell'asilo, a colori e a pastello bianco (atlante 4 x 2)
  bianchi        i disegni che escono solo col muro bagnato, e i sei a colori del muro del fiume
  contorno       la sagoma a pastello arancione attorno a dov'eri steso (risveglio, lenzuolo della barca)
  orme           lo stesso piede bagnato in due misure
  targhette      le trentatré targhette degli spogliatoi (atlante 6 x 6) e l'omino arancione, che si stacca
Uso: /home/user/tools/blender-venv/bin/python assets_src/scarabocchi/racconto.py [contrassegni bianchi contorno orme targhette]
Scrive in godot/assets/racconto/. Come si usano: godot/scripts/racconto/LEGGIMI.md. Niente lettere né numeri, mai.
"""
import math
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from pastello import Pastello, COLORI, rumore  # noqa: E402

USCITA = os.path.join(QUI, '..', '..', 'godot', 'assets', 'racconto')
RAME = (176, 66, 30)
CELESTE = (96, 176, 226)
TURCHESE = (40, 178, 172)
# l'ordine vale ovunque (atlante, Contrassegni.ID, quadro della stazione): non si cambia
SEGNI = ['margherita', 'berretto', 'squalo', 'aquilone', 'ape', 'balena', 'treccia', 'fiocco']


# ------------------------------------------------------------------ geometria
def curva(pts, chiusa=False, n=8):
    """Catmull-Rom: pochi punti a mano, una linea morbida."""
    p = [np.array(q, float) for q in pts]
    m = len(p)
    out = []
    for i in range(m if chiusa else m - 1):
        a, b, c, d = (p[(i - 1) % m], p[i], p[(i + 1) % m], p[(i + 2) % m]) if chiusa else \
            (p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, m - 1)])
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    out.append(out[0] if chiusa else tuple(p[-1]))
    return out


def tondo(cx, cy, rx, ry=None, da=0.0, a=2 * math.pi, n=24):
    ry = rx if ry is None else ry
    return [(cx + rx * math.cos(da + (a - da) * i / n), cy + ry * math.sin(da + (a - da) * i / n)) for i in range(n + 1)]


class Foglio:
    """Disegna in coordinate comode (u, v) su un Pastello. [bianco]: solo il contorno, col pastello bianco."""

    def __init__(self, p, cx, cy, r, bianco=False, lw=17.0):
        self.p, self.cx, self.cy, self.r, self.bianco, self.lw = p, cx, cy, r, bianco, lw

    def _px(self, pts):
        return [(self.cx + u * self.r, self.cy + v * self.r) for u, v in pts]

    def riga(self, pts, colore, lw=1.0, volte=2):
        self.p.tratto(self._px(pts), 'bianco' if self.bianco else colore, self.lw * lw, volte=volte, trem=0.7)

    def forma(self, pts, dentro, bordo, lw=1.0, ang=None):
        if dentro is not None and not self.bianco:
            self.p.riempi(self._px(pts), dentro, larg_mm=self.lw * 1.05, passo_mm=self.lw * 0.72, ang=ang)
        self.riga(pts, bordo, lw)

    def punto(self, u, v, r, colore):
        self.riga(tondo(u, v, r * 0.5, n=8), colore, lw=max(0.5, r * self.r / self.lw * 1.1))


# ------------------------------------------------------------------ gli otto contrassegni
def margherita(f):
    f.riga(curva([(0.02, 0.30), (0.06, 0.62), (-0.02, 0.96)]), 'verde')
    f.forma(curva([(0.04, 0.72), (0.30, 0.50), (0.46, 0.56), (0.28, 0.76)], True), 'verde', 'verde', 0.8)
    for i in range(7):
        a = 2 * math.pi * i / 7 - math.pi / 2
        cu, cv = 0.40 * math.cos(a), -0.24 + 0.40 * math.sin(a)
        pet = [(cu + 0.27 * math.cos(t) * math.cos(a) - 0.17 * math.sin(t) * math.sin(a),
                cv + 0.27 * math.cos(t) * math.sin(a) + 0.17 * math.sin(t) * math.cos(a)) for t in np.linspace(0, 2 * math.pi, 18)]
        f.forma(pet, 'bianco', 'rosa', 0.8)
    f.forma(tondo(0, -0.24, 0.16), 'giallo', 'arancio', 0.9)


def berretto(f):
    f.forma(curva([(-0.66, 0.24), (-0.62, -0.26), (-0.20, -0.62), (0.28, -0.50), (0.46, 0.0), (0.46, 0.22)]) + [(-0.66, 0.24)], 'rosso', 'rosso')
    f.forma(curva([(0.40, 0.08), (0.78, 0.14), (0.96, 0.36), (0.66, 0.38), (0.30, 0.26)], True), 'rosso', 'nero', 0.8)
    f.riga(curva([(-0.16, -0.58), (-0.02, -0.20), (-0.02, 0.22)]), 'nero', 0.7)
    f.riga(curva([(-0.66, 0.26), (-0.10, 0.30), (0.44, 0.24)]), 'nero', 0.8)
    f.punto(-0.14, -0.66, 0.10, 'nero')


def squalo(f):
    f.forma(curva([(-0.92, 0.04), (-0.50, -0.26), (0.10, -0.30), (0.62, -0.06), (0.62, 0.06), (0.10, 0.34), (-0.50, 0.30)], True), 'verde', 'verde')
    f.forma([(-0.16, -0.30), (0.12, -0.82), (0.24, -0.26)], 'verde', 'verde')
    f.forma([(0.58, 0.0), (0.94, -0.46), (0.82, 0.02), (0.92, 0.40), (0.58, 0.06)], 'verde', 'verde')
    f.riga([(-0.78, 0.14), (-0.66, 0.24), (-0.60, 0.10), (-0.48, 0.24), (-0.42, 0.10), (-0.30, 0.22), (-0.24, 0.08)], 'nero', 0.65)
    f.punto(-0.54, -0.08, 0.09, 'nero')


def aquilone(f):
    a, b, c, d = (0.10, -0.94), (0.58, -0.36), (0.02, 0.36), (-0.44, -0.44)
    f.forma([a, b, c, d, a], 'viola', 'viola')
    f.riga([a, c], 'nero', 0.65)
    f.riga([d, b], 'nero', 0.65)
    f.riga(curva([(0.02, 0.36), (0.26, 0.54), (-0.10, 0.70), (0.18, 0.94)]), 'nero', 0.65)
    for u, v in ((0.20, 0.54), (-0.02, 0.74)):
        f.forma([(u - 0.17, v - 0.08), (u + 0.17, v + 0.08), (u + 0.17, v - 0.10), (u - 0.17, v + 0.10), (u - 0.17, v - 0.08)], None, 'giallo', 0.8)


def ape(f):
    f.forma(curva([(-0.06, -0.24), (-0.40, -0.78), (-0.06, -0.90), (0.12, -0.52)], True), CELESTE, 'blu', 0.8)
    f.forma(curva([(0.10, -0.24), (0.20, -0.80), (0.54, -0.74), (0.42, -0.40)], True), CELESTE, 'blu', 0.8)
    f.forma(tondo(0.06, 0.12, 0.62, 0.40), 'giallo', 'nero', 0.9)
    for u in (0.0, 0.28, 0.52):
        h = 0.36 * math.sqrt(max(0.0, 1 - ((u - 0.06) / 0.62) ** 2))
        f.riga(curva([(u, 0.12 - h), (u + 0.07, 0.12), (u, 0.12 + h)]), 'nero', 1.0)
    f.punto(-0.30, 0.02, 0.09, 'nero')
    f.riga(curva([(-0.40, 0.20), (-0.30, 0.28), (-0.20, 0.24)]), 'rosso', 0.6)
    f.riga(curva([(-0.36, -0.20), (-0.52, -0.42), (-0.68, -0.40)]), 'nero', 0.6)


def balena(f, coda_sola=False):
    f.forma(curva([(-0.88, 0.16), (-0.80, -0.26), (-0.36, -0.46), (0.14, -0.30), (0.48, 0.02), (0.72, -0.12), (0.76, 0.10),
                   (0.46, 0.44), (-0.10, 0.60), (-0.66, 0.50)], True), CELESTE, 'blu')
    f.forma(curva([(0.70, -0.06), (0.52, -0.44), (0.76, -0.40), (0.84, -0.30), (0.98, -0.46), (0.98, -0.20)], True), CELESTE, 'blu')
    f.punto(-0.56, 0.04, 0.10, 'nero')
    f.riga(curva([(-0.84, 0.26), (-0.62, 0.36), (-0.40, 0.26)]), 'nero', 0.7)
    # lo spruzzo è arancione: è il suo colore
    f.riga(curva([(-0.36, -0.50), (-0.38, -0.72), (-0.60, -0.86), (-0.74, -0.70)]), 'arancio', 0.9)
    f.riga(curva([(-0.34, -0.50), (-0.32, -0.74), (-0.10, -0.88), (0.04, -0.70)]), 'arancio', 0.9)


def treccia(f):
    f.riga(curva([(-0.34, -0.92), (-0.12, -0.80), (0.0, -0.66)]), RAME, 1.2)
    f.riga(curva([(0.34, -0.92), (0.12, -0.80), (0.0, -0.66)]), RAME, 1.2)
    for i in range(4):
        v = -0.50 + i * 0.30
        r = 0.34 - i * 0.03
        s = -1 if i % 2 else 1
        f.forma(curva([(-s * r, v - 0.20), (-s * r * 0.1, v - 0.16), (s * r * 0.9, v + 0.02), (s * r * 0.75, v + 0.20), (0.0, v + 0.14), (-s * r * 0.85, v - 0.04)], True), RAME, 'nero', 0.5)
    f.forma([(-0.24, 0.62), (0.22, 0.76), (0.24, 0.60), (-0.22, 0.78), (-0.24, 0.62)], 'verde', 'verde', 0.9)
    for u in (-0.12, 0.0, 0.12):
        f.riga([(u * 0.4, 0.72), (u, 0.98)], RAME, 0.8)


def fiocco(f):
    f.forma(curva([(-0.08, 0.0), (-0.50, -0.46), (-0.90, -0.34), (-0.88, 0.26), (-0.48, 0.34)], True), 'rosa', 'rosso', 0.85)
    f.forma(curva([(0.08, 0.0), (0.50, -0.46), (0.90, -0.34), (0.88, 0.26), (0.48, 0.34)], True), 'rosa', 'rosso', 0.85)
    f.forma([(-0.06, 0.12), (-0.44, 0.84), (-0.20, 0.72), (-0.06, 0.90), (0.04, 0.14)], 'rosa', 'rosso', 0.8)
    f.forma([(0.04, 0.14), (0.12, 0.88), (0.26, 0.70), (0.46, 0.80), (0.08, 0.10)], 'rosa', 'rosso', 0.8)
    f.forma(tondo(0, 0, 0.15, 0.17), 'rosso', 'rosso', 0.9)


def sorriso(f):
    """Il cubo non ha un contrassegno: gli basta il sorriso."""
    f.riga(curva([(-0.70, -0.66), (0.66, -0.70), (0.72, 0.64), (-0.68, 0.70), (-0.70, -0.66)], n=6), TURCHESE)
    f.punto(-0.30, -0.18, 0.13, TURCHESE)
    f.punto(0.28, -0.20, 0.13, TURCHESE)
    f.riga(curva([(-0.40, 0.18), (0.0, 0.42), (0.42, 0.16)]), TURCHESE)


def omino_arancione(f):
    """L'omino di D1 e DZ: senza volto, le braccia larghe, lo zaino."""
    f.riga(tondo(0, -0.62, 0.24, 0.25), 'arancio')
    f.riga(curva([(0, -0.36), (0.02, 0.0), (0, 0.28)]), 'arancio')
    f.riga(curva([(-0.52, -0.10), (-0.24, -0.16), (0, -0.22), (0.26, -0.18), (0.54, -0.30)]), 'arancio')
    f.riga(curva([(0, 0.28), (-0.14, 0.58), (-0.30, 0.94)]), 'arancio')
    f.riga(curva([(0, 0.28), (0.18, 0.58), (0.28, 0.94)]), 'arancio')
    f.forma([(0.08, -0.20), (0.30, -0.16), (0.28, 0.16), (0.07, 0.14), (0.08, -0.20)], 'arancio', 'arancio', 0.8)


DISEGNA = {k: globals()[k] for k in SEGNI}


def cella(nome_o_funzione, lato, seme, bianco=False, lw=12.5, scala=0.86):
    """Un segno da solo, disegnato al doppio e ridotto (la grana resta fine)."""
    p = Pastello(lato * 2, lato * 2, seme, mm=1.0)
    fn = DISEGNA.get(nome_o_funzione, nome_o_funzione)
    fn(Foglio(p, lato, lato, lato * scala, bianco, lw * lato / 128.0))
    return p.finisci().resize((lato, lato), Image.LANCZOS)


def sbava(im, colore=None):
    """Riempie di colore anche i pixel trasparenti, così ai bordi e nelle mipmap non esce l'alone nero."""
    a = np.asarray(im, np.float32)
    rgb, al = a[..., :3], a[..., 3:] / 255.0
    if colore is not None:
        rgb = np.ones_like(rgb) * np.array(colore, np.float32)
    else:
        num, den = rgb * al, al
        for r in (3, 9, 31):
            n2, d2 = cv2.GaussianBlur(num, (0, 0), r), cv2.GaussianBlur(den, (0, 0), r)[..., None]
            num, den = num + n2 * (1 - np.clip(den, 0, 1)) * 0.5, den + d2 * (1 - np.clip(den, 0, 1)) * 0.5
        med = num / np.maximum(den, 1e-4)
        rgb = np.where(al > 0.5, rgb, med)
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), al[..., 0] * 255]).astype(np.uint8), 'RGBA')


def salva(im, nome):
    os.makedirs(USCITA, exist_ok=True)
    im.save(os.path.join(USCITA, nome), optimize=True)
    print(nome, im.size, os.path.getsize(os.path.join(USCITA, nome)) // 1024, 'KB')


def fai_contrassegni():
    for bianco in (False, True):
        foglio = Image.new('RGBA', (1024, 512))
        for i, s in enumerate(SEGNI):
            foglio.paste(cella(s, 256, 970 + i, bianco, 13.5 if bianco else 12.0), ((i % 4) * 256, (i // 4) * 256))
        salva(sbava(foglio, COLORI['bianco'] if bianco else None), 'contrassegni_bianchi.png' if bianco else 'contrassegni.png')


# ------------------------------------------------------------------ i bambini, come li disegnano loro
def bimbo(f, x, y, alto, chi, colore, braccio=(True, True), lw=1.0):
    """Uno stecchino coi piedi in (x, y), alto [alto]; [chi] mette i capelli e quello che si porta addosso.
    Rende i due punti delle mani."""
    r = alto * 0.135
    cy = y - alto + r * 1.1
    collo = cy + r
    vita = y - alto * 0.34
    f.riga(tondo(x, cy, r, r * 1.05, da=0.3, a=0.3 + 2 * math.pi * 1.05, n=20), colore, lw)
    f.riga([(x, collo), (x + alto * 0.01, vita)], colore, lw)
    for s in (-1, 1):
        f.riga(curva([(x, vita), (x + s * alto * 0.07, y - alto * 0.16), (x + s * alto * 0.11, y)]), colore, lw)
        f.riga([(x + s * alto * 0.11, y), (x + s * alto * 0.16, y)], colore, lw)
    mani = []
    for s, giu in zip((-1, 1), braccio):
        m = (x + s * alto * 0.24, collo + alto * (0.24 if giu else -0.10))
        f.riga(curva([(x, collo + alto * 0.07), (x + s * alto * 0.13, collo + alto * (0.13 if giu else 0.02)), m]), colore, lw)
        mani.append(m)
    # la faccia: due punti e un sorriso
    for s in (-1, 1):
        f.punto(x + s * r * 0.36, cy - r * 0.12, r * 0.13, colore)
    f.riga(curva([(x - r * 0.42, cy + r * 0.28), (x, cy + r * 0.52), (x + r * 0.42, cy + r * 0.26)]), colore, lw * 0.7)
    if chi == 'treccia':
        f.riga(curva([(x - r * 0.9, cy - r * 0.6), (x, cy - r * 1.25), (x + r * 0.9, cy - r * 0.6)]), colore, lw)
        for i in range(5):
            yy = cy + r * (0.1 + 0.62 * i)
            xx = x + r * 1.28
            f.riga([(xx - r * 0.24, yy), (xx + r * 0.24, yy + r * 0.36)], colore, lw * 0.85)
            f.riga([(xx + r * 0.24, yy), (xx - r * 0.24, yy + r * 0.36)], colore, lw * 0.85)
        f.riga([(x + r * 0.9, cy - r * 0.6), (x + r * 1.28, cy + r * 0.1)], colore, lw)
    elif chi == 'ape':
        for s in (-1, 1):
            f.riga(tondo(x + s * r * 0.40, cy - r * 0.10, r * 0.34, n=12), colore, lw * 0.7)
    elif chi == 'berretto':
        f.riga(curva([(x - r * 1.0, cy - r * 0.42), (x - r * 0.6, cy - r * 1.25), (x + r * 0.4, cy - r * 1.3), (x + r * 1.0, cy - r * 0.46), (x + r * 1.9, cy - r * 0.40)]), colore, lw)
        f.riga([(x - r, cy - r * 0.42), (x + r * 1.9, cy - r * 0.40)], colore, lw)
    elif chi in ('aquilone', 'fiocco'):
        for s in (-1, 1):
            if chi == 'aquilone':
                f.riga(tondo(x + s * r * 1.15, cy - r * 0.95, r * 0.48, n=12), colore, lw)
            else:
                q = x + s * r * 1.0
                f.riga([(q, cy - r * 0.8), (q - r * 0.4, cy - r * 1.35), (q + r * 0.4, cy - r * 1.35), (q, cy - r * 0.8)], colore, lw * 0.8)
                f.riga(curva([(q, cy - r * 0.7), (q + s * r * 0.55, cy - r * 0.2), (q + s * r * 0.45, cy + r * 0.6)]), colore, lw)
    elif chi == 'squalo':
        for i in range(7):
            a = math.pi * (1.12 + 0.76 * i / 6)
            f.riga([(x + r * math.cos(a), cy + r * math.sin(a)), (x + r * 1.5 * math.cos(a), cy + r * 1.5 * math.sin(a))], colore, lw * 0.9)
    elif chi == 'margherita':
        for i in range(8):
            a = math.pi * (0.92 + 1.16 * i / 7)
            f.riga(tondo(x + r * 1.18 * math.cos(a), cy + r * 1.1 * math.sin(a), r * 0.30, n=9), colore, lw * 0.75)
    elif chi == 'balena':
        # i braccioli: due cerchi alle braccia, la cosa più ripassata del disegno
        for s in (-1, 1):
            f.riga(tondo(x + s * alto * 0.125, collo + alto * 0.13, alto * 0.075, alto * 0.085, n=14), colore, lw * 1.15, volte=3)
    if chi in ('treccia', 'fiocco', 'margherita', 'aquilone'):
        f.riga([(x, collo + alto * 0.18), (x - alto * 0.13, y - alto * 0.22), (x + alto * 0.13, y - alto * 0.22), (x, collo + alto * 0.18)], colore, lw)
    return mani


ALTEZZE = [('treccia', 1.0), ('ape', 0.93), ('berretto', 0.88), ('aquilone', 0.86), ('squalo', 0.81), ('fiocco', 0.74), ('margherita', 0.66), ('balena', 0.55)]


def fila(f, bambini, y, x0, x1, scala, colori=None):
    """Una fila di bambini che si tengono per mano, dal più alto al più basso."""
    n = len(bambini)
    prima = None
    for i, (chi, h) in enumerate(bambini):
        x = x0 + (x1 - x0) * i / (n - 1)
        c = colori[i] if colori else 'bianco'
        mani = bimbo(f, x, y + f.p.rng.normal(0, 0.008), h * scala, chi, c)
        if prima:
            f.riga(curva([prima, ((prima[0] + mani[0][0]) / 2, (prima[1] + mani[0][1]) / 2 + 0.015), mani[0]]), c, 0.9)
        prima = mani[1]


def barca(f, x, y, largo, colore='bianco', dentro=None, remi=False):
    """La barchetta di D1-D4: il fondo tondo, il bordo, due panche."""
    b = curva([(x - largo / 2, y), (x - largo * 0.36, y + largo * 0.24), (x, y + largo * 0.30), (x + largo * 0.36, y + largo * 0.24), (x + largo / 2, y)])
    f.forma(b + [(x - largo / 2, y)], dentro, colore)
    f.riga([(x - largo * 0.42, y + largo * 0.10), (x + largo * 0.42, y + largo * 0.10)], colore, 0.8)


def onda(f, x0, x1, y, alt, colore='bianco', gobbe=5):
    f.riga([(x0 + (x1 - x0) * t, y + alt * abs(math.sin(math.pi * gobbe * t)) * -1) for t in np.linspace(0, 1, gobbe * 9)], colore)


def d_otto(f):
    """Otto per mano, dalla più alta al più basso: l'ultimo ha due cerchi alle braccia. Sul foglio di lei sono sei."""
    fila(f, ALTEZZE, 0.40, -1.72, 1.74, 0.86)


def d_letti(f):
    """Otto letti in fila, e uno è una barca."""
    for i in range(8):
        x = -1.46 + (i % 4) * 0.98
        y = -0.18 if i < 4 else 0.38
        if i == 7:
            barca(f, x, y - 0.10, 0.86)
            f.riga(tondo(x - 0.20, y - 0.17, 0.09), 'bianco')
            f.riga([(x - 0.38, y - 0.12), (x - 0.38, y - 0.42)], 'bianco', 0.8)
            f.riga([(x + 0.38, y - 0.12), (x + 0.38, y - 0.42)], 'bianco', 0.8)
            continue
        f.riga([(x - 0.40, y - 0.26), (x - 0.40, y + 0.12)], 'bianco')
        f.riga([(x + 0.40, y - 0.12), (x + 0.40, y + 0.12)], 'bianco')
        f.riga([(x - 0.40, y), (x + 0.40, y)], 'bianco')
        f.riga(tondo(x - 0.25, y - 0.11, 0.085), 'bianco')
        f.riga(curva([(x - 0.14, y - 0.03), (x + 0.04, y - 0.16), (x + 0.34, y - 0.06)]), 'bianco')


def d_corde(f):
    """La più grande, con la treccia, taglia due corde: sotto c'è la barca, già storta."""
    f.riga([(-1.75, -0.44), (0.62, -0.44)], 'bianco')
    barca(f, -0.66, 0.02, 1.26)
    f.riga(tondo(-0.86, -0.07, 0.10), 'bianco')
    f.riga(curva([(-1.20, 0.02), (-1.24, -0.20), (-1.20, -0.44)]), 'bianco')
    # la seconda corda è tagliata: i due capi sfilacciati non si toccano
    f.riga([(-0.06, -0.44), (-0.03, -0.30)], 'bianco')
    f.riga([(-0.12, 0.0), (-0.10, -0.12)], 'bianco')
    for s in (-1, 1):
        f.riga([(-0.03, -0.30), (-0.03 + s * 0.07, -0.23)], 'bianco', 0.6)
        f.riga([(-0.10, -0.12), (-0.10 + s * 0.07, -0.18)], 'bianco', 0.6)
    m = bimbo(f, 0.62, 0.40, 0.84, 'treccia', 'bianco', braccio=(False, True))
    a, b = m[0], (m[0][0] - 0.36, m[0][1] - 0.02)
    f.riga([a, b], 'bianco', 0.8)
    f.riga([(a[0], a[1] + 0.09), (b[0], b[1] - 0.10)], 'bianco', 0.8)
    f.riga(tondo(a[0] + 0.03, a[1] + 0.13, 0.05, n=10), 'bianco', 0.8)
    onda(f, -1.8, 0.28, 0.46, 0.06, gobbe=7)


def d_riga(f):
    """La stessa, altissima: la testa tocca in cima, la mano sta su una riga. Sotto, sei piccoli."""
    bimbo(f, -0.28, 0.92, 1.80, 'treccia', 'bianco', braccio=(True, False), lw=1.05)
    f.riga([(-0.95, -0.55), (-0.62, -0.54)], 'bianco', 1.2, volte=3)
    f.riga(curva([(0.12, -0.55), (0.5, -0.53), (0.95, -0.56)]), 'bianco', 1.2, volte=3)
    for i in range(6):
        x = 0.28 + (i % 6) * 0.125
        f.riga(tondo(x, 0.68, 0.035, n=8), 'bianco', 0.6)
        f.riga([(x, 0.72), (x, 0.84)], 'bianco', 0.6)
        f.riga([(x - 0.03, 0.92), (x, 0.84), (x + 0.03, 0.92)], 'bianco', 0.6)


def d_torna(f):
    """Per il soffitto del finale: la barca torna sotto la luna, e accanto, in acqua, una treccia."""
    f.riga(tondo(0.0, -0.36, 0.17, n=24), 'bianco')
    barca(f, -0.42, 0.02, 0.92)
    m = bimbo(f, -0.42, 0.14, 0.46, 'balena', 'bianco', braccio=(False, True), lw=0.8)
    del m
    onda(f, -1.7, 1.7, 0.34, 0.07, gobbe=11)
    f.riga(tondo(0.70, 0.12, 0.13, n=20), 'bianco')
    for i in range(6):
        x, y = 0.86 + i * 0.13, 0.14 + 0.05 * math.sin(i * 1.4)
        f.riga([(x, y - 0.05), (x + 0.12, y + 0.06)], 'bianco', 0.85)
        f.riga([(x, y + 0.06), (x + 0.12, y - 0.05)], 'bianco', 0.85)
    f.riga(curva([(0.60, 0.22), (0.34, 0.20), (0.06, 0.10)]), 'bianco')


def d_sei(f):
    """A colori, sul muro del fiume: si contano, e sono sei. È lo stesso foglio di quello bianco, con due che mancano e uno che non c'era."""
    dati = [('ape', 0.93, 'blu'), ('aquilone', 0.88, 'viola'), ('berretto', 0.86, 'rosso'), ('squalo', 0.80, 'verde'), ('margherita', 0.70, 'nero')]
    fila(f, [(c, h) for c, h, _ in dati], 0.40, -1.20, 0.75, 0.86, [c for _, _, c in dati])
    # il cubo: la testa quadrata col sorriso, turchese
    x, y, a = 1.26, 0.40, 0.62
    t = a * 0.17
    cy = y - a + t
    f.riga([(x - t, cy - t), (x + t, cy - t * 1.05), (x + t * 1.05, cy + t), (x - t, cy + t), (x - t, cy - t)], TURCHESE)
    f.punto(x - t * 0.4, cy - t * 0.15, t * 0.2, TURCHESE)
    f.punto(x + t * 0.4, cy - t * 0.15, t * 0.2, TURCHESE)
    f.riga(curva([(x - t * 0.5, cy + t * 0.3), (x, cy + t * 0.6), (x + t * 0.5, cy + t * 0.3)]), TURCHESE, 0.7)
    f.riga([(x, cy + t), (x, y - a * 0.34)], TURCHESE)
    for s in (-1, 1):
        f.riga(curva([(x, y - a * 0.34), (x + s * a * 0.08, y - a * 0.16), (x + s * a * 0.12, y)]), TURCHESE)
        f.riga(curva([(x, cy + t + a * 0.07), (x + s * a * 0.14, cy + t + a * 0.13), (x + s * a * 0.27, cy + t + a * 0.17)]), TURCHESE)
    f.riga([(0.75 + 0.70 * 0.86 * 0.24, 0.40 - 0.70 * 0.86 * (1 - 0.27 * 1.04 - 0.24)), (x - a * 0.27, cy + t + a * 0.17)], TURCHESE, 0.9)


#          nome: (funzione, larghezza e altezza in pixel, metri di larghezza sul muro)
BIANCHI = {
    'bianco_otto': (d_otto, 1024, 256 * 2, 2.4), 'bianco_letti': (d_letti, 1024, 512, 2.0), 'bianco_corde': (d_corde, 1024, 512, 1.8),
    'bianco_riga': (d_riga, 512, 512, 1.3), 'bianco_torna': (d_torna, 1024, 512, 2.4), 'colori_sei': (d_sei, 1024, 512, 2.4),
}


def fai_bianchi():
    for i, (nome, (fn, w, h, metri)) in enumerate(BIANCHI.items()):
        p = Pastello(w * 2, h * 2, 1201 + i, mm=1.0)
        # un pastello a cera: 13 mm di tratto, qualunque sia la misura del disegno
        fn(Foglio(p, w, h, h * (1.0 if w > h else 0.98), lw=max(12.0, 0.013 / metri * w * 2)))
        im = p.finisci(sbiadito=0.0).resize((w, h), Image.LANCZOS)
        x0, y0, x1, y1 = im.getchannel('A').point(lambda v: 255 if v > 20 else 0).getbbox()
        x0, y0, x1, y1 = max(0, x0 - 14) // 4 * 4, max(0, y0 - 14) // 4 * 4, min(w, (x1 + 17) // 4 * 4), min(h, (y1 + 17) // 4 * 4)
        im = im.crop((x0, y0, x1, y1))
        print('    misura sul muro: %.2f x %.2f m' % ((x1 - x0) * metri / w, (y1 - y0) * metri / w))
        salva(sbava(im, None if nome.startswith('colori') else COLORI['bianco']), nome + '.png')


# ------------------------------------------------------------------ il contorno a pastello arancione
def fai_contorno():
    """La sagoma di chi dormiva su un fianco, ricalcata da terra da una mano piccola che gli gira intorno: 2,0 x 1,0 m."""
    W, H, k = 2048, 1024, 1024.0          # si disegna al doppio: 1024 pixel per metro
    m = np.zeros((H, W), np.uint8)

    def osso(a, b, ra, rb):
        for t in np.linspace(0, 1, 40):
            x, y, r = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, ra + (rb - ra) * t
            cv2.circle(m, (int(x * k), int(y * k)), int(r * k), 255, -1)
    def mano(x, y, verso):
        for i, d in enumerate((-0.95, -0.38, 0.0, 0.36)):
            g = verso + d
            osso((x, y), (x + 0.088 * math.cos(g), y + 0.088 * math.sin(g)), 0.030, 0.010)
    # metri, testa a sinistra: un braccio su accanto alla testa, uno lungo il fianco, un ginocchio piegato
    osso((0.24, 0.50), (0.27, 0.50), 0.112, 0.108)
    osso((0.36, 0.50), (0.46, 0.50), 0.050, 0.075)
    osso((0.49, 0.36), (0.49, 0.64), 0.070, 0.070)
    osso((0.50, 0.50), (0.80, 0.50), 0.165, 0.125)
    osso((0.80, 0.50), (0.98, 0.50), 0.125, 0.150)
    osso((0.99, 0.58), (1.40, 0.63), 0.092, 0.062)
    osso((1.40, 0.63), (1.80, 0.62), 0.062, 0.040)
    osso((1.80, 0.62), (1.84, 0.75), 0.042, 0.030)
    osso((1.00, 0.41), (1.34, 0.21), 0.090, 0.064)
    osso((1.34, 0.21), (1.60, 0.42), 0.062, 0.040)
    osso((1.60, 0.42), (1.70, 0.34), 0.040, 0.030)
    osso((0.49, 0.36), (0.70, 0.17), 0.062, 0.046)
    osso((0.70, 0.17), (0.93, 0.11), 0.044, 0.032)
    mano(0.96, 0.10, -0.1)
    osso((0.49, 0.64), (0.37, 0.86), 0.062, 0.046)
    osso((0.37, 0.86), (0.17, 0.80), 0.044, 0.032)
    mano(0.14, 0.79, math.pi + 0.25)
    m = cv2.dilate(m, np.ones((3, 3), np.uint8), iterations=9)
    m = (cv2.GaussianBlur(m, (0, 0), 7) > 127).astype(np.uint8)
    c = max(cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)[:, 0, :].astype(float)
    passo = 17
    c = c[::passo]
    rng = np.random.default_rng(812)
    # la mano trema piano, non punto per punto, e all'inizio e alla fine non combacia
    tr = np.stack([np.convolve(rng.normal(0, 1, len(c) + 8), np.ones(9) / 9, 'valid') for _ in range(2)], 1)
    c = c + tr * 9 + np.array([0, 26])
    ini = len(c) // 5
    giro = np.concatenate([c[ini:], c[:ini + 4]])
    giro[-5:] += np.linspace(0, 1, 5)[:, None] * np.array([14, -12])
    p = Pastello(W, H, 1997, mm=1.0)
    lw = 0.0145 * k
    p.tratto([tuple(q) for q in giro], 'arancio', lw, volte=2, trem=1.6)
    # dove ha ripreso il pastello: due pezzi ripassati forte
    for a, b in ((0.06, 0.20), (0.55, 0.72)):
        n = len(giro)
        p.tratto([tuple(q + 5) for q in giro[int(a * n):int(b * n)]], 'arancio', lw * 0.9, volte=1, trem=2.0)
    # un occhio solo, fatto dopo e calcato forte: riempie la testa
    cx, cy = 0.245 * k, 0.520 * k
    for v in (1, -1):
        p.tratto(curva([(cx - 0.088 * k, cy), (cx - 0.045 * k, cy - v * 0.050 * k), (cx, cy - v * 0.064 * k), (cx + 0.048 * k, cy - v * 0.048 * k), (cx + 0.088 * k, cy)]), 'arancio', lw * 0.85, volte=3)
    p.tratto(tondo(cx, cy, 0.036 * k, da=0.5, a=0.5 + 2.15 * math.pi), 'arancio', lw * 0.8, volte=3)
    p.tratto(tondo(cx, cy, 0.009 * k, n=8), 'arancio', lw * 1.3, volte=3)
    im = p.finisci().resize((W // 2, H // 2), Image.LANCZOS)
    salva(sbava(im, COLORI['arancio']), 'contorno_arancione.png')


# ------------------------------------------------------------------ le orme
def fai_orme():
    """Lo stesso piede: il secondo dito lungo, il mignolo di traverso. A 26 cm è il tuo, a 19 è di qualcun altro.
    Sono due file diversi (il piccolo ha la pianta un po' più tonda), ma i due segni restano gli stessi."""
    for nome, tondi in (('grande', 0.0), ('piccola', 1.0)):
        W, H = 512, 1024
        m = np.zeros((H, W), np.uint8)
        g = 1.0 + 0.09 * tondi
        # pianta, bordo esterno, tallone (piede sinistro: l'alluce sta a destra)
        pianta = curva([(0.30, 0.335), (0.46, 0.285), (0.64, 0.262), (0.77, 0.30), (0.79, 0.385), (0.70, 0.47), (0.575 + 0.05 * tondi, 0.56),
                        (0.545 + 0.06 * tondi, 0.67), (0.60 + 0.02 * tondi, 0.79), (0.61, 0.885), (0.50, 0.945), (0.375, 0.93), (0.31, 0.85),
                        (0.315, 0.72), (0.285, 0.57), (0.245, 0.43)], True)
        cv2.fillPoly(m, [np.array([((0.5 + (u - 0.5) * g) * W, v * H) for u, v in pianta], np.int32)], 255)
        #  u, v, mezza larghezza, mezza lunghezza, giro
        for u, v, a, b, gira in ((0.715, 0.165, 0.088, 0.060, 8), (0.565, 0.112, 0.055, 0.047, 4), (0.445, 0.150, 0.050, 0.038, -4),
                                 (0.335, 0.198, 0.046, 0.034, -14), (0.215, 0.292, 0.050, 0.026, -62)):
            cv2.ellipse(m, (int((0.5 + (u - 0.5) * g) * W), int(v * H)), (int(a * W), int(b * H)), gira, 0, 360, 255, -1)
        a = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 5)
        # l'acqua: più fonda dove il piede preme e lungo l'orlo, con buchi piccoli dove il pavimento è asciutto, e tre gocce fuori
        gr = rumore((H, W), 31, 26) * 0.6 + rumore((H, W), 32, 9) * 0.4
        bordo = np.clip((a - 0.45) * 5 + (gr - 0.5) * 1.6, 0, 1)
        dentro = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 26)
        orlo = np.clip(1.0 - np.abs(a - 0.72) * 3.2, 0, 1) * 0.35
        acqua = bordo * np.clip(0.50 + 0.30 * dentro + orlo + (gr - 0.5) * 0.55, 0, 1)
        for x, y, r in ((0.90, 0.30, 7), (0.13, 0.52, 5), (0.74, 0.70, 6)):
            cv2.circle(acqua, (int(x * W), int(y * H)), r, 0.8, -1)
        acqua = cv2.resize(cv2.GaussianBlur(acqua, (0, 0), 1.6), (W // 2, H // 2), interpolation=cv2.INTER_AREA)
        al = (np.clip(acqua, 0, 1) * 255).astype(np.uint8)
        # colore: bianca (il Decal la scurisce col suo modulate); ORM: ruvidezza quasi zero dove è bagnato
        col = np.dstack([np.full_like(al, 255)] * 3 + [al])
        orm = np.dstack([np.full_like(al, 255), (255 * (1 - 0.93 * np.clip(acqua, 0, 1))).astype(np.uint8), np.zeros_like(al), al])
        for lato, giraX in (('sx', False), ('dx', True)):
            for dati, suff in ((col, ''), (orm, '_orm')):
                im = Image.fromarray(dati[:, ::-1].copy() if giraX else dati, 'RGBA')
                salva(im, 'orma_%s_%s%s.png' % (nome, lato, suff))
            # il pelo dell'acqua: gonfio, coll'orlo tondo. È quello che prende la luce al buio
            q = np.clip(acqua, 0, 1)[:, ::-1] if giraX else np.clip(acqua, 0, 1)
            alto = np.clip(cv2.GaussianBlur(q, (0, 0), 3.0) * 1.5, 0, 1) + 0.30 * cv2.GaussianBlur(q, (0, 0), 1.2)
            dy, dx = np.gradient(alto * 9.0)
            nn = np.dstack([-dx, dy, np.ones_like(dx)])
            nn /= np.linalg.norm(nn, axis=-1, keepdims=True)
            salva(Image.fromarray(((nn * 0.5 + 0.5) * 255).astype(np.uint8), 'RGB'), 'orma_%s_%s_nrm.png' % (nome, lato))


# ------------------------------------------------------------------ le targhette
def semplici():
    """I disegnini dei cartellini vecchi: ventiquattro, uno diverso dall'altro, che non sono di nessuno di loro."""
    def pesce(f, c):
        f.forma(curva([(-0.7, 0), (-0.1, -0.42), (0.45, 0), (-0.1, 0.42)], True), c, c)
        f.riga([(0.42, 0), (0.85, -0.36), (0.85, 0.36), (0.42, 0)], c)
        f.punto(-0.4, -0.08, 0.08, 'nero')

    def stella(f, c):
        f.forma([(0.85 * (1 if i % 2 == 0 else 0.42) * math.sin(math.pi * i / 5), -0.85 * (1 if i % 2 == 0 else 0.42) * math.cos(math.pi * i / 5)) for i in range(11)], c, c)

    def sole(f, c):
        f.forma(tondo(0, 0, 0.42), c, c)
        for i in range(8):
            a = math.pi * i / 4
            f.riga([(0.58 * math.cos(a), 0.58 * math.sin(a)), (0.9 * math.cos(a), 0.9 * math.sin(a))], c)

    def ombrello(f, c):
        f.forma(tondo(0, 0.05, 0.8, 0.75, da=math.pi) [:13] + [(-0.8, 0.05)], c, c)
        f.riga(curva([(0, 0.05), (0, 0.70), (0.14, 0.88), (0.30, 0.72)]), c)

    def casa(f, c):
        f.riga([(-0.55, 0.75), (-0.55, -0.10), (0.55, -0.10), (0.55, 0.75), (-0.55, 0.75)], c)
        f.forma([(-0.75, -0.08), (0, -0.80), (0.75, -0.08), (-0.75, -0.08)], c, c)

    def conchiglia(f, c):
        f.riga(tondo(0, 0.35, 0.8, 0.95, da=math.pi, a=2 * math.pi) + [(0, 0.72), (-0.8, 0.35)], c)
        for u in (-0.42, 0, 0.42):
            f.riga([(u, -0.42 + abs(u) * 0.4), (0, 0.65)], c, 0.8)

    def mela(f, c):
        f.forma(curva([(0, -0.30), (0.45, -0.46), (0.72, -0.05), (0.40, 0.66), (0, 0.56), (-0.40, 0.66), (-0.72, -0.05), (-0.45, -0.46)], True), c, c)
        f.riga(curva([(0, -0.30), (0.06, -0.62), (0.22, -0.78)]), 'marrone')

    def ancora(f, c):
        f.riga(tondo(0, -0.66, 0.16), c)
        f.riga([(0, -0.48), (0, 0.70)], c)
        f.riga([(-0.34, -0.26), (0.34, -0.26)], c)
        f.riga(curva([(-0.70, 0.22), (-0.42, 0.66), (0, 0.76), (0.42, 0.66), (0.70, 0.22)]), c)
    tipi = [pesce, stella, sole, ombrello, casa, conchiglia, mela, ancora]
    col = ['blu', 'rosso', 'arancio', 'verde', 'viola', 'marrone', 'rosa', 'verde_chiaro', 'azzurro', 'giallo']
    return [(lambda f, t=tipi[i % 8], c=col[(i * 3 + i // 8) % 10]: t(f, c)) for i in range(24)]


def cartellino(lato, seme, disegno=None, via=0.0, raschiato=False):
    """Un cartoncino di 7 cm col suo disegno, gonfio d'umidità e con lo scotch in cima. [via] 0-1: quanto è sbiadito."""
    s = lato * 2
    rng = np.random.default_rng(seme)
    base = np.ones((s, s, 3), np.float32) * np.array([0.80, 0.755, 0.64], np.float32) * rng.uniform(0.93, 1.03)
    base *= (0.90 + 0.18 * rumore((s, s), seme, 60) + 0.05 * (rng.random((s, s)) - 0.5))[..., None]
    # l'orlo di una macchia d'acqua
    q = rumore((s, s), seme + 1, 110)
    orlo = np.clip(1 - np.abs(q - 0.56) * 34, 0, 1)
    base *= (1 - 0.22 * orlo - 0.10 * (q > 0.56))[..., None]
    if disegno is not None:
        p = Pastello(s, s, seme + 5, mm=1.0)
        disegno(Foglio(p, s * 0.5, s * 0.54, s * 0.34, lw=s * 0.045))
        d = np.asarray(p.finisci(bagnato=0.45 * via), np.float32) / 255
        rgb = d[..., :3] * (1 - 0.55 * via) + np.array([0.72, 0.68, 0.60]) * 0.55 * via
        al = d[..., 3:] * (1 - 0.62 * via)
        base = base * (1 - al) + rgb * al
    if raschiato:
        # qualcuno l'ha grattato via con le unghie: strisce nella carta, il disegno non si legge più
        g = np.zeros((s, s), np.float32)
        for _ in range(46):
            x, y = rng.uniform(0.22, 0.78) * s, rng.uniform(0.26, 0.82) * s
            a, l = rng.normal(0.9, 0.22), rng.uniform(0.12, 0.34) * s
            cv2.line(g, (int(x - l * math.cos(a)), int(y - l * math.sin(a))), (int(x + l * math.cos(a)), int(y + l * math.sin(a))), float(rng.uniform(0.6, 1)), int(rng.uniform(4, 11)), cv2.LINE_AA)
        g = np.clip(cv2.GaussianBlur(g, (0, 0), 1.2) * (0.7 + 0.6 * rng.random((s, s))), 0, 1)[..., None]
        base = base * (1 - g) + np.array([0.90, 0.88, 0.82]) * g
        base *= 1 - 0.25 * np.clip(np.roll(g, 3, 0) - g, 0, 1)
    # gli angoli tondi e smangiati, e sotto lo scotch ingiallito
    ma = Image.new('L', (s, s), 0)
    ImageDraw.Draw(ma).rounded_rectangle((s * 0.07, s * 0.09, s * 0.93, s * 0.95), s * 0.05, fill=255)
    al = np.asarray(ma.filter(ImageFilter.GaussianBlur(1.5)), np.float32) / 255
    al = np.clip((al - 0.5) * 6 + 0.5 + (rumore((s, s), seme + 8, 14) - 0.5) * 2.2 * (al < 0.98), 0, 1)
    bordo = cv2.GaussianBlur(al, (0, 0), s * 0.02)
    base *= (0.70 + 0.30 * np.clip(bordo * 2 - 1, 0, 1))[..., None]
    sc = np.zeros((s, s), np.float32)
    sto = rng.normal(0, 0.03)
    cv2.fillPoly(sc, [np.int32([(s * 0.36, s * (0.03 - sto)), (s * 0.64, s * (0.03 + sto)), (s * 0.64, s * (0.17 + sto)), (s * 0.36, s * (0.17 - sto))])], 1.0, cv2.LINE_AA)
    base = base * (1 - 0.55 * sc[..., None]) + np.array([0.70, 0.58, 0.34]) * 0.55 * sc[..., None]
    al = np.maximum(al, sc * 0.75)
    im = Image.fromarray((np.dstack([np.clip(base, 0, 1), al]) * 255).astype(np.uint8), 'RGBA')
    return im.resize((lato, lato), Image.LANCZOS)


def fai_targhette():
    """Celle 0-5 ripassate di fresco (margherita, berretto, squalo, aquilone, ape, il sorriso) · 6 la balena, che va sotto l'omino ·
    7 e 8 raschiate (treccia, fiocco) · 9-32 sbiadite · 33 cartoncino vuoto."""
    L = 256
    foglio = Image.new('RGBA', (6 * L, 6 * L))
    vecchi = semplici()
    rng = np.random.default_rng(33)
    for i in range(34):
        if i < 5:
            im = cartellino(L, 3000 + i, DISEGNA[SEGNI[i]])
        elif i == 5:
            im = cartellino(L, 3005, sorriso)
        elif i == 6:
            im = cartellino(L, 3006, balena, via=0.25)
        elif i < 9:
            im = cartellino(L, 3000 + i, DISEGNA[SEGNI[i - 1]], via=0.5, raschiato=True)
        elif i < 33:
            im = cartellino(L, 3000 + i, vecchi[i - 9], via=float(rng.uniform(0.70, 1.0)))
        else:
            im = cartellino(L, 3033)
        foglio.paste(im, ((i % 6) * L, (i // 6) * L))
    salva(sbava(foglio.resize((1024, 1024), Image.LANCZOS)), 'targhette.png')
    # l'omino, su un ritaglio di carta nuova: copre la balena e lascia fuori la coda
    s = 512
    p = Pastello(s, s, 3100, mm=1.0)
    omino_arancione(Foglio(p, s * 0.5, s * 0.52, s * 0.38, lw=s * 0.045))
    d = np.asarray(p.finisci(), np.float32) / 255
    base = np.ones((s, s, 3), np.float32) * np.array([0.93, 0.91, 0.84], np.float32) * (0.96 + 0.06 * rumore((s, s), 3, 40))[..., None]
    base = base * (1 - d[..., 3:]) + d[..., :3] * d[..., 3:]
    ma = Image.new('L', (s, s), 0)
    ImageDraw.Draw(ma).polygon([(s * .15, s * .05), (s * .80, s * .03), (s * .86, s * .40), (s * .82, s * .97), (s * .17, s * .95), (s * .13, s * .5)], fill=255)
    al = np.asarray(ma.filter(ImageFilter.GaussianBlur(1.2)), np.float32) / 255
    im = Image.fromarray((np.dstack([np.clip(base, 0, 1), al]) * 255).astype(np.uint8), 'RGBA').resize((256, 256), Image.LANCZOS)
    salva(sbava(im), 'targhetta_omino.png')


FA = {'contrassegni': fai_contrassegni, 'bianchi': fai_bianchi, 'contorno': fai_contorno, 'orme': fai_orme, 'targhette': fai_targhette}



# ------------------------------------------------------------------ il soffitto del finale
def fai_soffitto():
    """Il foglio che si ripete (3,2 x 3,2 m): cento disegni bianchi, uno accanto all'altro, trent'anni di messaggi."""
    N = 2048
    rng = np.random.default_rng(5151)
    tela = np.zeros((N, N), np.float32)

    def timbra(fn, x, y, r, gira, i):
        # ognuno disegnato da solo, storto, e poi messo giù: dove si toccano resta il segno più forte (il foglio si ripete: gira intorno)
        q = int(r * 2.5) // 2 * 2
        p = Pastello(q, q, 6000 + i, mm=1.0)
        fn(Foglio(p, q / 2, q / 2, r * 0.95, True, float(np.clip(r * 0.085, 6.0, 13.0))))
        a = np.asarray(p.finisci().getchannel('A').rotate(gira, Image.BICUBIC), np.float32) * rng.uniform(0.55, 1.0)
        ys, xs = (np.arange(q) + int(y) - q // 2) % N, (np.arange(q) + int(x) - q // 2) % N
        tela[np.ix_(ys, xs)] = np.maximum(tela[np.ix_(ys, xs)], a)

    def stella(f):
        f.riga([(0.9 * (1 if i % 2 == 0 else 0.42) * math.sin(math.pi * i / 5), -0.9 * (1 if i % 2 == 0 else 0.42) * math.cos(math.pi * i / 5)) for i in range(11)], 'bianco')

    def mano(f):
        f.riga(curva([(-0.45, 0.30), (-0.80, -0.10), (-0.62, -0.16), (-0.36, 0.06), (-0.42, -0.72), (-0.24, -0.74), (-0.14, -0.06), (-0.08, -0.92), (0.10, -0.92),
                      (0.12, -0.06), (0.26, -0.78), (0.42, -0.72), (0.34, 0.04), (0.54, -0.44), (0.68, -0.36), (0.46, 0.44), (0.20, 0.84), (-0.22, 0.80)], True, 5), 'bianco')

    def luna(f):
        f.riga(tondo(0, 0, 0.8), 'bianco')

    def barchetta(f):
        barca(f, 0, 0.1, 1.6)
        onda(f, -0.95, 0.95, 0.75, 0.10, gobbe=5)

    def pesce(f):
        f.riga(curva([(-0.8, 0), (-0.1, -0.42), (0.45, 0), (-0.1, 0.42)], True), 'bianco')
        f.riga([(0.42, 0), (0.9, -0.36), (0.9, 0.36), (0.42, 0)], 'bianco')
        f.punto(-0.45, -0.08, 0.07, 'bianco')

    def otto(f):
        g = Foglio(f.p, f.cx, f.cy, f.r * 0.56, True, f.lw)
        fila(g, ALTEZZE, 0.45, -1.72, 1.74, 0.86)

    def medusone(f):
        # come la vedono loro: una campana, un occhio, le braccia che arrivano a tutti
        f.riga(curva([(-0.62, -0.10), (-0.52, -0.62), (0.0, -0.88), (0.52, -0.62), (0.62, -0.10), (0.0, 0.02), (-0.62, -0.10)]), 'bianco')
        f.riga(tondo(0, -0.42, 0.17), 'bianco')
        f.punto(0, -0.42, 0.06, 'bianco')
        for i in range(6):
            u = -0.50 + 0.2 * i
            f.riga(curva([(u, 0.0), (u * 1.25 + 0.07, 0.34), (u * 1.45 - 0.06, 0.62), (u * 1.75, 0.95)]), 'bianco')

    def bimbo_solo(chi):
        return lambda f: bimbo(f, 0, 0.9, 1.75, chi, 'bianco')
    piccoli = [stella, stella, stella, mano, mano, pesce, pesce, barchetta, luna, sorriso] + [DISEGNA[c] for c in SEGNI] + \
        [bimbo_solo(c) for c in ('treccia', 'balena', 'margherita', 'berretto', 'ape')]
    presi = []

    def posto(x, y, r, stretto):
        return all((min(abs(x - a), N - abs(x - a))) ** 2 + (min(abs(y - b), N - abs(y - b))) ** 2 > (stretto * (r + q)) ** 2 for a, b, q in presi)
    n = 0
    # pochi disegni grandi, di chi arrivava in alto; poi i grappoli, dove si sono messi in tanti; in mezzo, il muro
    for fn, r, x, y in ((otto, 330, 620, 560), (barchetta, 250, 1500, 1180), (luna, 170, 1560, 420), (bimbo_solo('treccia'), 230, 300, 1420), (mano, 150, 1080, 1720), (medusone, 210, 1010, 980)):
        timbra(fn, x, y, r, rng.normal(0, 7), n)
        presi.append((x, y, r * 0.8))
        n += 1
    grappoli = [(rng.uniform(0, N), rng.uniform(0, N), rng.uniform(110, 300)) for _ in range(13)]
    for k in range(330):
        cx, cy, largo = grappoli[int(rng.integers(len(grappoli)))]
        r = float(np.clip(rng.lognormal(3.95, 0.42), 24, 130))
        for _ in range(14):
            x, y = (cx + rng.normal(0, largo)) % N, (cy + rng.normal(0, largo)) % N
            if posto(x, y, r, 0.62):
                presi.append((x, y, r))
                timbra(piccoli[int(rng.integers(len(piccoli)))], x, y, r, rng.normal(0, 17), n)
                n += 1
                break
    print('disegni', n)
    salva(Image.fromarray(np.clip(tela, 0, 255).astype(np.uint8), 'L'), 'soffitto_bianco.png')


FA['soffitto'] = fai_soffitto

# ------------------------------------------------------------------ i disegni falsi
CIELI = {'alba': ('rosa', 'giallo'), 'giorno': ('azzurro', 'giallo'), 'tramonto': ('arancio', 'rosso'), 'notte': ('blu', 'giallo')}
# nome: (freccia, cielo, firma, bava). La strada giusta segue il giorno: alba, giorno, tramonto, notte. Un falso sbaglia una cosa sola.
FOGLI = {
    'j1_vero': ('su', 'giorno', 'sorriso', False), 'j1_falso': ('destra', 'giorno', 'sorriso', True),
    'j2_vero': ('destra', 'giorno', 'sorriso', False), 'j2_falso': ('sinistra', 'giorno', 'zoccolo', True),
    'j3_vero': ('su', 'tramonto', 'sorriso', False), 'j3_falso': ('sinistra', 'tramonto', 'rovescio', True),
    'j3_prova': ('sinistra', 'tramonto', 'rovescio', True),      # (sotto il falso: la prova venuta male, FoglioStorto)
    'j4_vero': ('destra', 'notte', 'sorriso', False), 'j4_falso': ('sinistra', 'alba', 'sorriso', False),
}


class FoglioStorto(Foglio):
    """La mano di chi copia e non sa disegnare: le linee vanno per conto loro, i colori escono dai bordi."""

    def _px(self, pts):
        return super()._px([(u + 0.035 * math.sin(9 * v + 2.0) + 0.018 * math.sin(31 * v + 17 * u), v + 0.030 * math.sin(8 * u + 1.0) + 0.016 * math.sin(27 * u + 11 * v)) for u, v in pts])

    def forma(self, pts, dentro, bordo, lw=1.0, ang=None):
        if dentro is not None:
            c = np.mean(np.array(pts), axis=0)
            fuori = [tuple(c + (np.array(q) - c) * (1.55 + 0.35 * math.sin(5 * i)) + np.array([0.045, 0.03])) for i, q in enumerate(pts)]
            self.p.riempi(self._px(fuori), dentro, larg_mm=self.lw * 1.3, passo_mm=self.lw * 1.25, ang=ang)
        self.riga(pts, bordo, lw * 1.25)


def foglio_strada(f, freccia, cielo, firma, bava):
    """Un A3 in piedi, u da -0.707 a 0.707, v da -1 a 1: l'omino in basso, la strada, in alto la barca sotto il suo cielo."""
    c1, c2 = CIELI[cielo]
    # il cielo: tre strisce storte e il suo astro
    for i in range(4):
        v = -0.90 + 0.055 * i
        f.riga(curva([(-0.60, v + 0.02), (-0.2, v - 0.015), (0.2, v + 0.02), (0.60, v - 0.01)]), c1 if i % 2 else c2 if cielo in ('alba', 'tramonto') else c1, 0.9)
    x = {'alba': -0.42, 'giorno': 0.0, 'tramonto': 0.42, 'notte': 0.36}[cielo]
    if cielo == 'notte':
        f.forma(curva([(x - 0.02, -0.80), (x + 0.09, -0.72), (x + 0.07, -0.58), (x - 0.06, -0.54), (x + 0.02, -0.66)], True), 'giallo', 'giallo', 0.7)
        for u, v in ((-0.45, -0.62), (-0.15, -0.70), (0.10, -0.60)):
            for a in (0.0, 1.05, 2.1):
                f.riga([(u - 0.035 * math.cos(a), v - 0.035 * math.sin(a)), (u + 0.035 * math.cos(a), v + 0.035 * math.sin(a))], 'giallo', 0.5)
    else:
        basso = cielo != 'giorno'
        y = -0.56 if basso else -0.68
        f.forma(tondo(x, y, 0.085), c2, 'arancio' if c2 == 'giallo' else c2, 0.8)
        for i in range(9):
            a = 2 * math.pi * i / 9 if not basso else math.pi + math.pi * i / 8
            f.riga([(x + 0.12 * math.cos(a), y + 0.12 * math.sin(a)), (x + 0.18 * math.cos(a), y + 0.18 * math.sin(a))], c2, 0.7)
    # dove porta: la barca, con le onde
    bx, by = {'su': (0.0, -0.29), 'destra': (0.40, -0.20), 'sinistra': (-0.40, -0.20)}[freccia]
    barca(f, bx, by - 0.06, 0.34, 'arancio', 'arancio')
    f.riga([(bx, by - 0.06), (bx, by - 0.24)], 'arancio', 0.8)
    f.riga([(bx, by - 0.24), (bx + 0.09, by - 0.20), (bx, by - 0.16)], 'arancio', 0.8)
    for k in range(3):
        f.riga([(bx - 0.27 + 0.54 * t, by + 0.05 + 0.045 * k + 0.018 * math.sin(14 * t + k)) for t in np.linspace(0, 1, 22)], 'blu', 0.8)
    # la strada: tratti blu dall'omino alla barca, e la punta
    # (grossa: si deve leggere camminando, tests/squadre/racconto/giro_labirinto.gd)
    p0 = {'su': (0.0, 0.36), 'destra': (-0.30, 0.34), 'sinistra': (0.30, 0.34)}[freccia]
    p2 = {'su': (0.0, 0.00), 'destra': (0.46, 0.14), 'sinistra': (-0.46, 0.14)}[freccia]
    via = curva([p0, ((p0[0] + p2[0]) / 2, 0.18 if freccia == 'su' else 0.13), p2], n=10)
    f.riga(via, 'blu', 3.8, volte=3)
    d = np.array(via[-1]) - np.array(via[-4])
    a = math.atan2(d[1], d[0])
    for s in (-1, 1):
        f.riga([p2, (p2[0] - 0.23 * math.cos(a + s * 0.68), p2[1] - 0.23 * math.sin(a + s * 0.68))], 'blu', 3.4, volte=3)
    # tu, di spalle
    g = Foglio(f.p, f.cx, f.cy + 0.66 * f.r, f.r * 0.27, False, f.lw)
    omino_arancione(g)
    # la firma in basso a destra
    h = Foglio(f.p, f.cx + 0.565 * f.r, f.cy + 0.85 * f.r, f.r * 0.085, False, f.lw * 0.42)
    if firma == 'zoccolo':
        for s in (-1, 1):
            h.forma(curva([(s * 0.10, -0.75), (s * 0.62, -0.35), (s * 0.70, 0.45), (s * 0.30, 0.80), (s * 0.08, 0.30)], True), TURCHESE, TURCHESE)
    else:
        h.riga(curva([(-0.70, -0.66), (0.66, -0.70), (0.72, 0.64), (-0.68, 0.70), (-0.70, -0.66)], n=6), TURCHESE, volte=3)
        for s in (-1, 1):
            h.punto(s * 0.28, -0.20, 0.14, TURCHESE)
        su = -1 if firma == 'rovescio' else 1
        h.riga(curva([(-0.40, 0.28 - 0.08 * su), (0.0, 0.28 + 0.14 * su), (0.42, 0.28 - 0.09 * su)]), TURCHESE)


def fai_falsi():
    """L'inchiostro di ogni foglio senza la carta (la carta è una per tutti): così il falso può colare. La bava ha il tratto più
    pieno e liscio della cera; chi guarda da vicino lo vede."""
    W, H = 512, 724
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    rng = np.random.default_rng(44)
    carta = np.ones((H, W, 3), np.float32) * np.array([0.905, 0.868, 0.765], np.float32)
    carta *= (0.93 + 0.12 * rumore((H, W), 4, 150) + 0.035 * (rng.random((H, W)) - 0.5) + 0.05 * (rumore((H, W), 9, 12) - 0.5))[..., None]
    q = rumore((H, W), 12, 190)
    carta *= (1 - 0.10 * np.clip(1 - np.abs(q - 0.6) * 26, 0, 1))[..., None]
    bordo = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y))
    carta *= (0.86 + 0.14 * np.clip(bordo / 40, 0, 1))[..., None]
    # due pieghe: era in una tasca
    for d in (np.abs(y - H * 0.5), np.abs(x - W * 0.49)):
        carta *= (1 - 0.13 * np.exp(-(d / 1.6) ** 2) + 0.05 * np.exp(-((d - 4) / 2.5) ** 2))[..., None]
    salva(Image.fromarray((np.clip(carta, 0, 1) * 255).astype(np.uint8)), 'falsi_carta.png')

    def inchiostro(disegna, seme, bava, storto=False):
        p = Pastello(W * 2, H * 2, seme, mm=1.0)
        disegna((FoglioStorto if storto else Foglio)(p, W, H, H * 0.96, False, 19.0))
        im = p.finisci()
        if bava:
            # niente grana: la bava riempie, e fa un orlo più scuro dove si è fermata
            a = np.asarray(im, np.float32) / 255
            al = cv2.GaussianBlur(a[..., 3], (0, 0), 2.4)
            pieno = np.clip((al - 0.30) * 4.5, 0, 1)
            col = cv2.GaussianBlur(a[..., :3] * a[..., 3:], (0, 0), 2.4) / np.maximum(al, 0.02)[..., None]
            orlo = np.clip(1 - np.abs(al - 0.50) * 4, 0, 1) * pieno
            col = col * (1 - 0.28 * orlo[..., None]) * 0.94 + np.array([0.06, 0.0, 0.03])
            im = Image.fromarray((np.clip(np.dstack([col, pieno * 0.88]), 0, 1) * 255).astype(np.uint8), 'RGBA')
        return sbava(im.resize((W, H), Image.LANCZOS))
    semi = [n for n in FOGLI if n != 'j3_prova'] + ['j3_prova']      # (i fogli di prima tengono il loro seme)
    for nome, (fr, ci, fi, bava) in FOGLI.items():
        i = semi.index(nome)
        # (j4: stessa mano per tutti e due, stesso seme: cambiano solo la strada e il cielo)
        salva(inchiostro(lambda f: foglio_strada(f, fr, ci, fi, bava), 7000 + (6 if nome.startswith('j4') else i), bava, nome == 'j3_prova'), 'falsi_%s.png' % nome)

    def lei(quanto):
        def fn(f):
            x, y, r = {1: (0.30, 0.38, 0.09), 2: (0.24, 0.52, 0.17), 3: (0.10, 0.50, 0.34)}[quanto]
            f.forma(curva([(x - r, y), (x - r * 0.85, y - r * 0.8), (x, y - r * 1.15), (x + r * 0.85, y - r * 0.8), (x + r, y)]) + [(x - r, y)], 'rosa', 'rosa', 0.8)
            f.forma(tondo(x, y - r * 0.45, r * 0.30), 'bianco', 'viola', 0.6)
            f.punto(x, y - r * 0.45, r * 0.13, 'nero')
            for k in range(6):
                u = x - r * 0.8 + r * 0.32 * k
                f.riga(curva([(u, y), (u + 0.02, y + r * 0.6), (u - 0.02, y + r * 1.0), (u + 0.015, y + r * 1.5)]), 'rosa', 0.7)
        return fn
    for q in (1, 2, 3):
        salva(inchiostro(lei(q), 7100 + q, True), 'falsi_lei_%d.png' % q)


FA['falsi'] = fai_falsi


# ------------------------------------------------------------------ il metro delle altezze della torre
METRO = (0.62, 1.50)          # m; il bordo di sotto sta a 0,40 m da terra


def fai_metro():
    """Un cartone inchiodato all'ingresso: sei file di tacche crescono per tre anni e poi si fermano, sempre alla stessa altezza, ripassate
    tante volte. In fondo a destra la balena: una tacca sola. Niente numeri."""
    PX = 1000                                     # punti per metro
    W, H = int(METRO[0] * PX), int(METRO[1] * PX)
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    rng = np.random.default_rng(1997)
    # cartone ondulato: costole verticali, macchie d'umido dal basso, bordi mangiati
    c = np.ones((H, W, 3), np.float32) * np.array([0.47, 0.345, 0.215], np.float32)
    c *= (0.90 + 0.05 * np.sin(x * 2 * math.pi / 7.0) + 0.16 * (rumore((H, W), 3, 160) - 0.5) + 0.07 * (rumore((H, W), 5, 9) - 0.5) + 0.04 * (rng.random((H, W)) - 0.5))[..., None]
    um = np.clip((y / H - 0.72) * 3 + (rumore((H, W), 8, 120) - 0.5) * 1.3, 0, 1)
    c *= (1 - 0.42 * um)[..., None]
    c *= (1 - 0.30 * np.exp(-((um - 0.35) / 0.05) ** 2))[..., None]
    for yy in (0.335, 0.67):                      # era piegato in tre
        d = np.abs(y - H * yy + 3 * (rumore((H, W), 21, 60) - 0.5))
        c *= (1 - 0.30 * np.exp(-(d / 2.5) ** 2) + 0.08 * np.exp(-((d - 7) / 4) ** 2))[..., None]
    b = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y))
    al = np.clip((b - 2 - 13 * np.clip(rumore((H, W), 33, 34) - 0.42, 0, 1) - 40 * np.clip(rumore((H, W), 34, 90) - 0.70, 0, 1)) / 1.5, 0, 1)
    carta = np.dstack([np.clip(c, 0, 1), al])
    p = Pastello(W, H, 77, mm=1.0)
    alto = lambda m: (0.40 + METRO[1] - m) * PX   # noqa: E731   (altezza da terra -> riga)
    disegni = {'margherita': margherita, 'berretto': berretto, 'squalo': squalo, 'aquilone': aquilone, 'ape': ape, 'balena': balena}
    # (le stesse altezze delle tacche dell'infermeria: assets_src/infermeria/disegni_infermeria.py, tacche())
    file = [('margherita', 'rosa', (0.93, 1.02, 1.08, 1.13)), ('berretto', 'rosso', (1.00, 1.09, 1.15, 1.19)), ('squalo', 'verde', (1.02, 1.11, 1.18, 1.22)),
            ('aquilone', 'viola', (0.96, 1.05, 1.11, 1.16)), ('ape', 'giallo', (1.01, 1.10, 1.16, 1.20)), ('cubo', TURCHESE, (0.90, 0.98, 1.03, 1.07)),
            ('balena', 'arancio', (1.02,))]
    for i, (chi, col, anni) in enumerate(file):
        cx = (0.075 + i * 0.0783) * PX
        g = Foglio(p, cx, alto(0.52), 0.030 * PX, False, 4.2)
        if chi == 'cubo':
            g.riga(curva([(-0.75, -0.70), (0.72, -0.74), (0.76, 0.70), (-0.72, 0.74), (-0.75, -0.70)], n=6), col, volte=2)
            for s in (-1, 1):
                g.punto(s * 0.30, -0.20, 0.16, col)
            g.riga(curva([(-0.42, 0.20), (0.0, 0.44), (0.44, 0.18)]), col)
        else:
            disegni[chi](g)
        def tacca(m, forte):
            s = rng.uniform(-3, 3)
            p.tratto([(cx - 27 + s, alto(m) + rng.uniform(-2, 2)), (cx + s, alto(m) + rng.uniform(-2, 2)), (cx + 27 + s, alto(m) + rng.uniform(-2, 2))], col, 9.0 * forte, volte=3, trem=0.8)
        # tre anni: qualche tacca per anno, sempre più su
        for a, m in enumerate(anni):
            tacca(m, 1.0)
            if a + 1 < len(anni):
                tacca(m + (anni[a + 1] - m) * 0.52, 0.8)
        # e poi sempre lì
        if chi != 'balena':
            for k in range(26):
                tacca(anni[-1] + rng.normal(0, 0.0035), rng.uniform(0.7, 1.15))
    im = Image.alpha_composite(Image.fromarray((carta * 255).astype(np.uint8), 'RGBA'), p.finisci().convert('RGBA'))
    a = np.asarray(im).copy()
    a[..., 3] = (al * 255).astype(np.uint8)
    salva(sbava(Image.fromarray(a, 'RGBA').resize((848, 2048), Image.LANCZOS)), 'metro_torre.png')


FA['metro'] = fai_metro


if __name__ == '__main__':
    for nome in (sys.argv[1:] or FA):
        FA[nome]()
