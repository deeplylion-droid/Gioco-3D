#!/usr/bin/env python3
"""I quattordici disegni a pastello bianco: si vedono solo a muro bagnato (addons/superfici/pastello_bianco.gd).
    blender-venv/bin/python assets_src/scarabocchi/bianchi.py [foglio.jpg]
Solo la cera (un canale): 512 x 512, 1 pixel = 2 mm. Niente lettere, numeri, frecce. Escono in addons/superfici/pastello/.
"""
import math, os, sys
import numpy as np
from PIL import Image
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from pastello import Pastello
import motivi as M
import disegni as D
B, X = 'bianco', 'nero'          # il nero toglie la cera
N = 512


def bimbo(p, x, y, alto, mano=None, su=False, seduto=False, occhi=None):
    """Un bambino: testona, vestitino a triangolo, gambe corte. mano = (x, y) dove arriva la destra."""
    r = alto * .17
    cy = y - alto * .80
    p.ovale(x, cy, r, r * .95, B, larg_mm=11)
    for s in (-1, 1):
        if occhi == 'chiusi':
            p.tratto([(x + s * r * .42 + r * .24 * t, cy + r * .05 + r * .10 * (1 - t * t)) for t in (-1, -.5, 0, .5, 1)], B, larg_mm=7, volte=1)
        elif occhi != 'spalle':
            p.ovale(x + s * r * .38, cy - r * .05, r * .07, r * .09, B, larg_mm=8, volte=1)
    if occhi is None:
        p.tratto([(x + r * .4 * t, cy + r * .42 + r * .14 * (1 - t * t)) for t in (-1, -.5, 0, .5, 1)], B, larg_mm=7, volte=1)
    c, f = cy + r, y - alto * .24
    p.tratto([(x, c), (x - alto * .17, f), (x + alto * .17, f), (x, c)], B, larg_mm=11)
    for s in (-1, 1):
        if seduto:
            p.linea((x + s * alto * .08, f), (x + s * alto * .08 + alto * .16, f + alto * .02), B, larg_mm=11)
        else:
            p.linea((x + s * alto * .08, f), (x + s * alto * .09, y), B, larg_mm=11)
    spalla = (x, c + alto * .09)
    p.linea(spalla, mano or (x + alto * .27, spalla[1] + alto * (-.22 if su else .14)), B, larg_mm=10, curva=.05)
    p.linea(spalla, (x - alto * .27, spalla[1] + alto * (-.22 if su else .14)), B, larg_mm=10, curva=-.05)


def lei(p, x, y, r, occhio='aperto', tent=6, lungo=1.7):
    """Lei come la disegnano loro: la campana, un occhio solo, i fili."""
    p.tratto([(x + r * math.cos(a), y - r * .95 * math.sin(a)) for a in np.linspace(0, math.pi, 22)], B, larg_mm=13)
    p.tratto([(x - r + 2 * r * t, y + r * .09 * math.sin(t * math.pi * 6)) for t in np.linspace(0, 1, 30)], B, larg_mm=12)
    ox, oy = x, y - r * .42
    if occhio == 'aperto':
        p.ovale(ox, oy, r * .30, r * .27, B, larg_mm=11)
        p.riempi([(ox + r * .12 * math.cos(a), oy + r * .12 * math.sin(a)) for a in np.linspace(0, 6.28, 14)], B, larg_mm=9, passo_mm=7)
    else:
        p.tratto([(ox + r * .32 * t, oy + r * .16 * (1 - t * t)) for t in np.linspace(-1, 1, 9)], B, larg_mm=11)
        for t in (-.7, 0, .7):
            p.linea((ox + r * .32 * t, oy + r * .16 * (1 - t * t)), (ox + r * .42 * t, oy + r * .30 * (1 - t * t) + r * .07), B, larg_mm=8, n=3)
    for i in range(tent):
        tx = x - r * .8 + 1.6 * r * i / (tent - 1)
        p.tratto([(tx + r * .13 * math.sin(t * 6 + i * 1.7), y + r * .08 + r * lungo * t) for t in np.linspace(0, 1, 13)], B, larg_mm=9)


def grande(p, x, y, alto, spalle=True):
    """Tu: alto, di spalle, con lo zaino e il tubo."""
    r = alto * .085
    p.ovale(x, y - alto + r, r, r * 1.05, B, larg_mm=11)
    s, f = y - alto + r * 2.1, y - alto * .44
    l = alto * .15
    p.tratto([(x - l, s), (x + l, s), (x + l * .8, f), (x - l * .8, f), (x - l, s)], B, larg_mm=12)
    z = [(x - l * .62, s + alto * .05), (x + l * .62, s + alto * .05), (x + l * .62, f - alto * .05), (x - l * .62, f - alto * .05)]
    p.riempi(z, B, larg_mm=13, passo_mm=9)
    for k in (-1, 1):
        p.linea((x + k * l * .45, f), (x + k * l * .6, y), B, larg_mm=13)
        p.linea((x + k * l, s + alto * .01), (x + k * l * 1.55, f + alto * .02), B, larg_mm=12, curva=.05 * k)
    p.tratto([(x + l * .5, f - alto * .08), (x + l * 1.5, f - alto * .02), (x + l * 1.7, f + alto * .04), (x + l * 1.55, f + alto * .02)], B, larg_mm=8, volte=1)


def onde(p, y, x0=20, x1=492, alt=9, righe=1):
    M.onde(p, x0, x1, y, alt, B, righe)


def mano_per_mano(p):
    xs = [92, 200, 308, 416]
    h = [215, 245, 200, 230]
    for i, (x, a) in enumerate(zip(xs, h)):
        q = None
        if i < 3:
            q = ((x + xs[i + 1]) / 2, 430 - (a + h[i + 1]) / 2 * .42)
        bimbo(p, x, 430, a, mano=q)
        if i:
            p.linea((x, 430 - a * .54), ((x + xs[i - 1]) / 2, 430 - (a + h[i - 1]) / 2 * .42), B, larg_mm=10)
    p.linea((20, 440), (492, 436), B, larg_mm=12, curva=.004, n=30)


# --- le sei che aiutano
def canta_nasconditi(p):
    lei(p, 135, 190, 88)
    for k in range(3):                              # la nota: un tondo con la gambetta
        x, y = 262 + k * 40, 110 + (k % 2) * 26
        p.ovale(x, y, 9, 7, B, larg_mm=13); p.linea((x + 9, y), (x + 10, y - 40), B, larg_mm=8, n=4)
    p.linea((250, 300), (480, 300), B, larg_mm=16); p.linea((262, 300), (262, 440), B, larg_mm=13); p.linea((468, 300), (468, 440), B, larg_mm=13)
    bimbo(p, 360, 440, 130, occhi='chiusi')


def fai_finta(p):
    lei(p, 256, 145, 92, lungo=.75)
    p.tratto([(96, 330), (120, 395), (392, 395), (416, 330), (96, 330)], B, larg_mm=14)
    p.ovale(170, 312, 38, 34, B, larg_mm=11)
    for s in (-1, 1):
        p.tratto([(170 + s * 15 + 9 * t, 312 + 5 * (1 - t * t)) for t in (-1, 0, 1)], B, larg_mm=7, volte=1)
    p.tratto([(212, 318), (290, 296), (380, 326)], B, larg_mm=13)
    onde(p, 425, righe=2)


def acqua_chiara(p):
    lei(p, 390, 190, 82, occhio='chiuso', lungo=1.2)
    bimbo(p, 92, 440, 200, mano=(150, 330))
    for i in range(3):
        p.tratto([(160 + 150 * t, 326 - (110 - i * 22) * t + 40 * t * t) for t in np.linspace(0, 1, 9)], B, larg_mm=8, volte=1)
    for x, y in [(322, 236), (305, 262), (336, 284), (296, 214)]:
        p.linea((x, y), (x + 9, y + 15), B, larg_mm=12, n=3)


def acqua_sua(p):
    """L'acqua che luccica in mano, e lei dietro che la vede."""
    bimbo(p, 150, 440, 190, mano=(222, 330))
    p.tratto([(206, 330), (206, 376), (246, 376), (246, 330), (206, 330)], B, larg_mm=10)
    p.riempi([(210, 344), (242, 344), (242, 372), (210, 372)], B, larg_mm=9, passo_mm=6)
    for a in np.linspace(0, 6.28, 11)[:-1]:
        p.linea((226 + 42 * math.cos(a), 352 + 42 * math.sin(a)), (226 + 60 * math.cos(a), 352 + 60 * math.sin(a)), B, larg_mm=8, n=3)
    lei(p, 380, 210, 104, lungo=1.6)


def ruota(p):
    p.ovale(330, 230, 104, 104, B, larg_mm=15); p.ovale(330, 230, 18, 18, B, larg_mm=13)
    for a in np.linspace(0, 6.28, 7)[:-1]:
        p.linea((330 + 20 * math.cos(a), 230 + 20 * math.sin(a)), (330 + 98 * math.cos(a), 230 + 98 * math.sin(a)), B, larg_mm=13)
    bimbo(p, 92, 440, 190, mano=(150, 336))
    for i in range(3):
        p.tratto([(156 + 90 * t, 332 - (74 - i * 18) * t) for t in np.linspace(0, 1, 7)], B, larg_mm=8, volte=1)


def la_riga(p):
    """La mano sul muro: la riga che porta dalla parte giusta."""
    p.linea((14, 352), (498, 346), B, larg_mm=24, n=40, curva=.004)
    for x, a in [(120, 190), (236, 165), (340, 180)]:
        bimbo(p, x, 440, a, mano=(x + 44, 350), occhi='chiusi')
    p.tratto([(430, 440), (430, 170), (490, 170), (490, 440)], B, larg_mm=15)


# --- le cinque che raccontano
def il_posto(p):
    """Sei sedie coi bambini e una vuota, piu' grande."""
    for i in range(6):
        x = 52 + i * 58
        bimbo(p, x, 400, 118, seduto=False)
    p.linea((20, 404), (376, 404), B, larg_mm=12, n=30)
    p.tratto([(412, 200), (412, 420)], B, larg_mm=16); p.tratto([(412, 318), (486, 318), (486, 420)], B, larg_mm=16)
    p.linea((412, 204), (412, 318), B, larg_mm=16)


def li_teneva(p):
    """La cosa alta che cammina con loro, per mano."""
    lei(p, 256, 150, 78, lungo=3.3, tent=5)
    for x in (112, 400):
        bimbo(p, x, 445, 170, mano=(256 + (x - 256) * .30, 300))
        p.linea((x, 445 - 92), (256 + (x - 256) * .30, 300), B, larg_mm=10)


def nave_storta(p):
    pts = [(70, 250), (440, 190), (396, 312), (140, 352), (70, 250)]
    p.tratto(pts, B, larg_mm=16)
    p.tratto([(200, 228), (188, 150), (318, 128), (332, 206)], B, larg_mm=14)
    for i in range(4):
        p.ovale(158 + i * 62, 288 - i * 10, 13, 13, B, larg_mm=10)
    onde(p, 372, alt=22, righe=3)
    p.tratto([(400, 30), (366, 84), (398, 80), (360, 142)], B, larg_mm=13)


def la_torta(p):
    p.tratto([(150, 420), (150, 330), (362, 330), (362, 420), (150, 420)], B, larg_mm=14)
    p.tratto([(190, 330), (190, 268), (322, 268), (322, 330)], B, larg_mm=14)
    for i in range(6):
        x = 202 + i * 22
        p.linea((x, 266), (x, 238), B, larg_mm=9, n=4); p.ovale(x, 228, 4, 7, B, larg_mm=8)
    p.tratto([(152 + 210 * t, 350 + 10 * math.sin(t * 25)) for t in np.linspace(0, 1, 40)], B, larg_mm=10)
    bimbo(p, 82, 430, 160, su=True); bimbo(p, 430, 430, 160, su=True)
    lei(p, 256, 140, 62, occhio='chiuso', lungo=.9)


def il_cubo(p):
    """Quello col cubo in testa che disegna sul muro."""
    x, y = 190, 445
    p.tratto([(130, 150), (250, 150), (250, 262), (130, 262), (130, 150)], B, larg_mm=16)
    for s in (-1, 1):
        p.ovale(190 + s * 26, 200, 7, 9, B, larg_mm=11)
    p.tratto([(190, 264), (136, 376), (244, 376), (190, 264)], B, larg_mm=13)
    p.linea((172, 376), (170, y), B, larg_mm=12); p.linea((208, 376), (210, y), B, larg_mm=12)
    p.linea((190, 300), (318, 250), B, larg_mm=12, curva=.05); p.linea((190, 300), (140, 336), B, larg_mm=12)
    D.manina(p, 410, 190, 52, B)
    p.tratto([(330, 246), (352, 300), (392, 286), (430, 306), (468, 280)], B, larg_mm=15)


# --- le tre che ti ritraggono: la stessa figura, la cosa alta sempre piu' vicina
def _tu(p, dove, r):
    p.linea((372, 40), (372, 452), B, larg_mm=15, n=30)
    p.linea((14, 452), (498, 452), B, larg_mm=12, n=30)
    grande(p, 292, 448, 250)
    if dove:
        lei(p, dove, 452 - r * 3.35, r, lungo=2.3)


def tu_lontano(p):
    _tu(p, 62, 30)


def tu_vicino(p):
    _tu(p, 118, 66)


def tu_adesso(p):
    _tu(p, 176, 104)
    p.tratto([(232, 250), (262, 226), (284, 232)], B, larg_mm=12)


def da_finire(p):
    """L'ultimo, in basso: sei per mano, e accanto uno alto appena cominciato (la testa, le spalle, una mano che arriva)."""
    for i in range(6):
        x = 50 + i * 56
        bimbo(p, x, 440, 118 + (i * 37) % 22, mano=(x + 28, 382))
    p.ovale(436, 246, 25, 27, B, larg_mm=11)
    p.tratto([(436, 274), (398, 284), (404, 330)], B, larg_mm=12)
    p.linea((399, 288), (362, 372), B, larg_mm=11, curva=.05)
    p.tratto([(436, 274), (470, 282)], B, larg_mm=12)


def foglio(tutti, quanti=46, largo=2560, alto=640, seme=5):
    """Trent'anni di messaggi: un foglio largo 5,12 m e alto 1,28 che si ripete di lato."""
    r = np.random.default_rng(seme)
    F, posti = np.zeros((alto, largo)), []
    for k in range(quanti * 30):
        if len(posti) >= quanti:
            break
        s = r.uniform(.30, .62) if len(posti) > 8 else r.uniform(.62, .85)
        x, y = r.uniform(0, largo), r.uniform(0, alto - N * s * .86)
        c = (x + N * s / 2, y + N * s * .55)
        if any(math.hypot((c[0] - a + largo / 2) % largo - largo / 2, (c[1] - b) * 1.15) < (s + q) * N * .36 for a, b, q in posti):
            continue
        posti.append((*c, s))
        im = tutti[(len(posti) * 7) % 12].rotate(r.uniform(-9, 9), Image.BICUBIC)
        if r.random() < .5:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        im = im.resize((int(N * s),) * 2, Image.LANCZOS)
        a = np.asarray(im, float) * r.uniform(.65, 1.0)
        for j in range(a.shape[1]):
            i0 = int(y)
            h = min(a.shape[0], alto - i0)
            col = int(x + j) % largo
            F[i0:i0 + h, col] = np.maximum(F[i0:i0 + h, col], a[:h, j])
    print('foglio del finale:', len(posti), 'disegni ogni 5 metri')
    return Image.fromarray(F.astype('uint8'), 'L')


SERIE = [('mano_per_mano', mano_per_mano), ('canta_nasconditi', canta_nasconditi), ('fai_finta', fai_finta), ('acqua_chiara', acqua_chiara),
         ('acqua_sua', acqua_sua), ('ruota', ruota), ('la_riga', la_riga), ('il_posto', il_posto), ('li_teneva', li_teneva),
         ('nave_storta', nave_storta), ('la_torta', la_torta), ('il_cubo', il_cubo), ('tu_lontano', tu_lontano), ('tu_vicino', tu_vicino),
         ('tu_adesso', tu_adesso), ('da_finire', da_finire)]

if __name__ == '__main__':
    fuori = f'{QUI}/../../godot/addons/superfici/pastello'
    os.makedirs(fuori, exist_ok=True)
    tutti = []
    for i, (nome, f) in enumerate(SERIE):
        p = Pastello(N, N, 700 + i, mm=2.0)
        f(p)
        a = np.asarray(p.finisci(), float) / 255
        cera = a[..., 3]
        im = Image.fromarray((cera * 255).astype('uint8'), 'L')
        im.save(f'{fuori}/{nome}.png', optimize=True)
        if not os.path.exists(f'{fuori}/{nome}.png.import'):
            open(f'{fuori}/{nome}.png.import', 'w').write('[remap]\n\nimporter="image"\ntype="Image"\n')
        tutti.append(im)
    f = foglio(tutti)
    f.save(f'{fuori}/foglio_finale.png', optimize=True)
    if not os.path.exists(f'{fuori}/foglio_finale.png.import'):
        open(f'{fuori}/foglio_finale.png.import', 'w').write('[remap]\n\nimporter="image"\ntype="Image"\n')
    if len(sys.argv) > 1:
        f.resize((1600, 400), Image.LANCZOS).save(sys.argv[1] + '_foglio.jpg')
        s = Image.new('L', (5 * 316, 4 * 316), 40)
        for i, im in enumerate(tutti):
            s.paste(im.resize((310, 310), Image.LANCZOS), ((i % 5) * 316, (i // 5) * 316))
        s.save(sys.argv[1], quality=90)
