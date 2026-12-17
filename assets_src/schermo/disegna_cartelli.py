"""I due cartelli d'aiuto a disegni (build 3 «Le finiture», voce 16): i comandi all'inizio e «aspira e spruzza» quando si
prende lo zaino. Stile dei cartelli del parco (assets/ambiente/dettagli/gltf/texture/cartello_*_col.jpg): pittogrammi
neri pieni, l'omino a bastoncini con la testa tonda, su una lastra chiara un po' arrugginita, senza parole. I tasti li
scrive il gioco accanto a ogni pittogramma (cambiano col dispositivo, Tasti).
Escono PNG con la trasparenza in godot/assets/ui/cartelli/ (pittogrammi 256 px, la lastra 512×256).
Uso: /home/user/tools/blender-venv/bin/python assets_src/schermo/disegna_cartelli.py [anteprima.jpg]
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

QUI = os.path.dirname(os.path.abspath(__file__))
FUORI = os.path.normpath(os.path.join(QUI, "..", "..", "godot", "assets", "ui", "cartelli"))
NERO = (22, 20, 24, 255)
ACQUA = (40, 150, 200, 255)
S = 4          # si disegna 4 volte più grande e si rimpicciolisce (bordi morbidi)
L = 256


class Pitto:
    def __init__(self):
        self.im = Image.new("RGBA", (L * S, L * S), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def linea(self, punti, w=22, col=NERO):
        p = [(x * L * S, y * L * S) for x, y in punti]
        self.d.line(p, fill=col, width=int(w * S), joint="curve")
        for x, y in (p[0], p[-1]):
            r = w * S / 2
            self.d.ellipse([x - r, y - r, x + r, y + r], fill=col)

    def tondo(self, cx, cy, r, col=NERO):
        self.d.ellipse([(cx - r) * L * S, (cy - r) * L * S, (cx + r) * L * S, (cy + r) * L * S], fill=col)

    def anello(self, cx, cy, r, w, col=NERO):
        self.d.ellipse([(cx - r) * L * S, (cy - r) * L * S, (cx + r) * L * S, (cy + r) * L * S], outline=col, width=int(w * S))

    def poligono(self, punti, col=NERO):
        self.d.polygon([(x * L * S, y * L * S) for x, y in punti], fill=col)

    def freccia(self, a, b, w=14, col=NERO, punta=0.09):
        self.linea([a, b], w, col)
        ang = math.atan2(b[1] - a[1], b[0] - a[0])
        p1 = (b[0] + punta * 0.6 * math.cos(ang), b[1] + punta * 0.6 * math.sin(ang))
        p2 = (b[0] - punta * math.cos(ang + 0.6), b[1] - punta * math.sin(ang + 0.6))
        p3 = (b[0] - punta * math.cos(ang - 0.6), b[1] - punta * math.sin(ang - 0.6))
        self.poligono([p1, p2, p3], col)

    def salva(self, nome):
        self.im.resize((L, L), Image.LANCZOS).save(os.path.join(FUORI, nome + ".png"))


def omino(p, testa, collo, anca, mani, piedi, w=22):
    """L'omino dei cartelli: testa tonda, busto, braccia e gambe a bastoncini (mani e piedi: liste di due punti, con
    il gomito o il ginocchio in mezzo se ci sono)."""
    p.tondo(testa[0], testa[1], 0.075)
    p.linea([collo, anca], w + 2)
    for m in mani:
        p.linea([collo] + m, w)
    for g in piedi:
        p.linea([anca] + g, w)


def cammina():
    p = Pitto()
    omino(p, (0.50, 0.17), (0.50, 0.30), (0.48, 0.58),
          [[(0.40, 0.42), (0.34, 0.52)], [(0.60, 0.42), (0.66, 0.50)]],
          [[(0.40, 0.73), (0.36, 0.88)], [(0.56, 0.73), (0.62, 0.88)]])
    p.salva("cammina")


def corri():
    p = Pitto()
    omino(p, (0.58, 0.16), (0.54, 0.29), (0.44, 0.55),
          [[(0.42, 0.36), (0.36, 0.46)], [(0.66, 0.38), (0.74, 0.30)]],
          [[(0.30, 0.66), (0.16, 0.66)], [(0.58, 0.70), (0.56, 0.88)]])
    for y in (0.36, 0.48, 0.60):    # le righe della velocità
        p.linea([(0.06, y), (0.18, y)], 10)
    p.salva("corri")


def abbassati():
    p = Pitto()
    omino(p, (0.52, 0.40), (0.50, 0.52), (0.42, 0.72),
          [[(0.40, 0.60), (0.36, 0.70)], [(0.62, 0.60), (0.66, 0.70)]],
          [[(0.58, 0.78), (0.50, 0.90)], [(0.30, 0.82), (0.34, 0.90)]])
    p.freccia((0.82, 0.18), (0.82, 0.48), 12)
    p.salva("abbassati")


def salta():
    p = Pitto()
    omino(p, (0.50, 0.12), (0.50, 0.25), (0.50, 0.50),
          [[(0.38, 0.18), (0.32, 0.08)], [(0.62, 0.18), (0.68, 0.08)]],
          [[(0.40, 0.60), (0.36, 0.70)], [(0.60, 0.60), (0.64, 0.70)]])
    p.linea([(0.22, 0.90), (0.78, 0.90)], 12)
    p.freccia((0.86, 0.80), (0.86, 0.48), 12)
    p.salva("salta")


def usa():
    """La mano aperta che prende (come il disegnino di «prendere», ma nera e piena)."""
    p = Pitto()
    cx, cy = 0.52, 0.40
    p.d.rounded_rectangle([(cx - 0.15) * L * S, (cy - 0.16) * L * S, (cx + 0.15) * L * S, (cy + 0.08) * L * S],
                          radius=0.06 * L * S, fill=NERO)
    # quattro dita separate (lo spazio fra l'una e l'altra si vede), il pollice di lato
    for dx, lung in ((-0.114, 0.15), (-0.038, 0.20), (0.038, 0.19), (0.114, 0.14)):
        p.linea([(cx + dx, cy + 0.04), (cx + dx * 1.25, cy + 0.06 + lung)], 15)
    p.linea([(cx - 0.13, cy - 0.04), (cx - 0.25, cy + 0.04), (cx - 0.28, cy + 0.13)], 17)
    p.d.rectangle([0.36 * L * S, 0.82 * L * S, 0.70 * L * S, 0.94 * L * S], outline=NERO, width=int(12 * S))
    p.salva("usa")


def pausa():
    p = Pitto()
    p.d.rounded_rectangle([0.30 * L * S, 0.22 * L * S, 0.44 * L * S, 0.78 * L * S], radius=6 * S, fill=NERO)
    p.d.rounded_rectangle([0.56 * L * S, 0.22 * L * S, 0.70 * L * S, 0.78 * L * S], radius=6 * S, fill=NERO)
    p.salva("pausa")


def zaino(p, cx, cy):
    """L'omino di lato con lo zaino-pompa e la lancia in mano, puntata a destra."""
    omino(p, (cx, cy - 0.30), (cx, cy - 0.17), (cx - 0.02, cy + 0.10),
          [[(cx + 0.10, cy - 0.08), (cx + 0.20, cy - 0.10)]],
          [[(cx - 0.08, cy + 0.26), (cx - 0.10, cy + 0.40)], [(cx + 0.06, cy + 0.26), (cx + 0.08, cy + 0.40)]])
    p.d.rounded_rectangle([(cx - 0.17) * L * S, (cy - 0.20) * L * S, (cx - 0.05) * L * S, (cy + 0.04) * L * S],
                          radius=0.03 * L * S, fill=NERO)
    p.linea([(cx + 0.14, cy - 0.10), (cx + 0.30, cy - 0.14)], 16)


def aspira():
    p = Pitto()
    zaino(p, 0.36, 0.52)
    # l'acqua (tre gocce) che va dentro la lancia
    for i, (x, y) in enumerate(((0.92, 0.30), (0.84, 0.34), (0.76, 0.37))):
        p.tondo(x, y, 0.035 - i * 0.004, ACQUA)
    p.freccia((0.92, 0.48), (0.74, 0.48), 10)
    p.salva("aspira")


def spruzza():
    p = Pitto()
    zaino(p, 0.32, 0.52)
    # lo spruzzo che esce dalla lancia
    for k, dy in enumerate((-0.08, 0.0, 0.08)):
        p.linea([(0.68, 0.38), (0.92, 0.38 + dy * 1.6)], 9, ACQUA)
    p.freccia((0.70, 0.56), (0.90, 0.56), 10)
    p.salva("spruzza")


def mouse(destro):
    """Il mouse col tasto sinistro o destro pieno (al posto della scritta «Tasto destro»)."""
    p = Pitto()
    x0, y0, x1, y1 = 0.30, 0.14, 0.70, 0.86
    p.d.rounded_rectangle([x0 * L * S, y0 * L * S, x1 * L * S, y1 * L * S], radius=0.18 * L * S, outline=NERO, width=int(16 * S))
    p.linea([(0.50, y0 + 0.02), (0.50, 0.44)], 12)
    p.linea([(x0 + 0.02, 0.44), (x1 - 0.02, 0.44)], 12)
    if destro:
        p.poligono([(0.52, 0.17), (0.60, 0.19), (0.66, 0.26), (0.68, 0.42), (0.52, 0.42)])
    else:
        p.poligono([(0.48, 0.17), (0.40, 0.19), (0.34, 0.26), (0.32, 0.42), (0.48, 0.42)])
    p.salva("mouse_destro" if destro else "mouse_sinistro")


def levetta():
    """La levetta sinistra del joypad vista dall'alto: l'anello, il pomello con la L e le quattro frecce (al posto della
    scritta «Levetta sinistra»)."""
    p = Pitto()
    p.anello(0.5, 0.5, 0.36, 12)
    p.tondo(0.5, 0.5, 0.18)
    p.linea([(0.46, 0.42), (0.46, 0.58), (0.56, 0.58)], 9, (240, 236, 225, 255))
    for a in (0, 90, 180, 270):
        c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a))
        b = (0.5 + 0.44 * c, 0.5 + 0.44 * s_)
        p.poligono([(b[0] + 0.05 * c, b[1] + 0.05 * s_), (b[0] - 0.04 * s_, b[1] + 0.04 * c), (b[0] + 0.04 * s_, b[1] - 0.04 * c)])
    p.salva("levetta_sinistra")


def lastra():
    """La lastra del cartello: chiara, col filo scuro e la ruggine sui bordi (come i cartelli del parco)."""
    W, H = 512, 256
    rng = np.random.default_rng(7)
    base = np.ones((H, W, 3), np.float32) * np.array([232, 228, 216], np.float32)
    # le macchie grigie di sporco
    n = rng.random((H // 16, W // 16)).astype(np.float32)
    n = np.array(Image.fromarray((n * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)).astype(np.float32) / 255
    base *= (0.90 + 0.10 * n)[..., None]
    # la ruggine verso i bordi
    yy, xx = np.mgrid[0:H, 0:W]
    bordo = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)).astype(np.float32)
    r = rng.random((H // 8, W // 8)).astype(np.float32)
    r = np.array(Image.fromarray((r * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)).astype(np.float32) / 255
    ruggine = np.clip((18 - bordo) / 18, 0, 1) * (r > 0.45)
    base = base * (1 - ruggine[..., None] * 0.7) + np.array([120, 60, 30], np.float32) * ruggine[..., None] * 0.7
    a = np.ones((H, W), np.float32) * 255
    im = Image.fromarray(np.dstack([np.clip(base, 0, 255), a]).astype(np.uint8), "RGBA")
    # angoli tondi e il filo scuro
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, W - 1, H - 1], radius=22, fill=255)
    im.putalpha(m)
    ImageDraw.Draw(im).rounded_rectangle([6, 6, W - 7, H - 7], radius=18, outline=NERO, width=6)
    im.save(os.path.join(FUORI, "lastra.png"))


def tutti():
    os.makedirs(FUORI, exist_ok=True)
    cammina(); corri(); abbassati(); salta(); usa(); pausa(); aspira(); spruzza(); mouse(False); mouse(True); levetta(); lastra()


if __name__ == "__main__":
    tutti()
    if len(sys.argv) > 1:
        nomi = sorted(f for f in os.listdir(FUORI) if f.endswith(".png") and f != "lastra.png")
        lastra_im = Image.open(os.path.join(FUORI, "lastra.png")).resize((140 * len(nomi), 160))
        W = Image.new("RGB", (140 * len(nomi), 160), (30, 30, 34))
        W.paste(lastra_im, (0, 0), lastra_im)
        for i, n in enumerate(nomi):
            im = Image.open(os.path.join(FUORI, n)).resize((120, 120), Image.LANCZOS)
            W.paste(im, (140 * i + 10, 20), im)
        W.save(sys.argv[1], quality=88)
        print("anteprima:", sys.argv[1], nomi)
