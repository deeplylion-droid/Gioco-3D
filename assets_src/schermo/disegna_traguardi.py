"""I quattordici adesivi dei traguardi (build di stupore, interfaccia 11): un tondo di carta e un disegno dei bambini, stessa
mano di disegna_icone.py. Il rosa c'è solo dove c'è lei. Esce godot/assets/ui/traguardi.webp, 4 x 4 da 160 px.
Uso: /home/user/tools/blender-venv/bin/python assets_src/schermo/disegna_traguardi.py [anteprima.jpg]
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from disegna_aiuti import CARTA, CEROTTO, omino
from disegna_icone import ARANCIO, BIANCO, BLU, BORDO, GIALLO, GRIGIO, LATO, ROSA, TURCHESE, Foglio, arco, mano

FUORI = os.path.join(os.path.dirname(__file__), "../../godot/assets/ui/traguardi.webp")


def polaroid(f, x, y, s, storta=0.0, dentro=TURCHESE):
    def g(px, py):
        c, z = math.cos(storta), math.sin(storta)
        return x + s * (px * c - py * z), y + s * (px * z + py * c)
    q = [g(-.5, -.6), g(.5, -.6), g(.5, .6), g(-.5, .6)]
    f.pieno(q, BIANCO)
    f.tratto(q + [q[0]], BIANCO, spessore=16)
    w = [g(-.38, -.47), g(.38, -.47), g(.38, .22), g(-.38, .22)]
    f.pieno(w, dentro)


def luna(f, x, y, r, colore, verso=1):
    a = arco(x, y, r, 60, 300, 20)
    b = [(x + verso * 0.0 + (px - x) * 0.55 + r * 0.42, y + (py - y) * 0.86) for px, py in reversed(a)]
    p = [(x + verso * (px - x), py) for px, py in a + b]
    f.pieno(p, colore)
    f.tratto(p + [p[0]], colore, spessore=14)


def ricordo():
    f = Foglio(11)
    polaroid(f, .5, .5, .5, -.12)
    omino(f, (.48, .38), (.48, .47), (.48, .55), [[(.42, .50)], [(.55, .44)]], [[(.44, .60)], [(.53, .60)]])
    return f


def ricordi():
    f = Foglio(12)
    for i, (x, y, a) in enumerate([(.35, .40, -.35), (.63, .38, .3), (.40, .62, .15), (.62, .60, -.12)]):
        polaroid(f, x, y, .32, a, [TURCHESE, GIALLO, BLU, ARANCIO][i])
    return f


def foglio():
    f = Foglio(13)
    q = [(.28, .24), (.72, .26), (.71, .76), (.29, .74)]
    f.pieno(q, BIANCO)
    f.tratto(q + [q[0]], BIANCO, spessore=14)
    for y in (.41, .57):
        f.tratto([(.28, y), (.72, y + .01)], GRIGIO, spessore=8, bordo=False)
    f.tratto([(.50, .25), (.50, .75)], GRIGIO, spessore=8, bordo=False)
    f.tratto([(.33, .66), (.42, .45), (.52, .58), (.60, .36), (.68, .5)], TURCHESE, spessore=24)
    return f


def luce():
    f = Foglio(14)
    f.pieno([(.50, .20), (.80, .80), (.20, .80)], ROSA)
    polaroid(f, .5, .62, .34, .1, BIANCO)
    f.tratto([(.42, .56), (.50, .62), (.58, .55)], ROSA, spessore=16, bordo=False)
    f.tratto(arco(.5, .22, .06, 0, 360, 14), ROSA, spessore=26)
    return f


def una_luna():
    f = Foglio(15)
    luna(f, .52, .5, .27, TURCHESE)
    return f


def luna_sua():
    f = Foglio(16)
    luna(f, .27, .36, .11, TURCHESE)
    luna(f, .75, .68, .11, TURCHESE)
    luna(f, .50, .52, .23, ROSA, -1)
    return f


def rimani():
    f = Foglio(17)
    f.pieno([(.16, .52), (.34, .48), (.52, .53), (.70, .48), (.84, .52), (.80, .74), (.5, .86), (.2, .74)], BLU)
    f.tratto([(.16, .52), (.34, .48), (.52, .53), (.70, .48), (.84, .52)], TURCHESE, spessore=22)
    f.tratto(arco(.5, .36, .17, 0, 360, 24, ry=.10), ROSA, spessore=20)
    f.pieno(arco(.5, .36, .055, 0, 360, 14), BORDO)
    return f


def fine():
    f = Foglio(18)
    f.tratto([(.18, .72), (.82, .72)], TURCHESE, spessore=16)
    for x in (.28, .5, .72):
        omino(f, (x, .46), (x, .55), (x, .64), [[(x - .07, .62)], [(x + .07, .62)]], [[(x - .09, .69)], [(x + .09, .69)]])
    return f


def mai_avuto():
    f = Foglio(19)
    omino(f, (.62, .30), (.60, .39), (.54, .56), [[(.70, .47), (.76, .40)], [(.49, .47)]], [[(.66, .62), (.70, .74)], [(.46, .66), (.36, .66)]])
    f.tratto([(.14, .36), (.24, .42), (.17, .50), (.26, .56), (.20, .64)], ROSA, spessore=22)
    return f


def rimesso():
    f = Foglio(20)
    for a in (-.6, .6):
        c, s = math.cos(a), math.sin(a)
        r = [(.5 + c * x - s * y, .5 + s * x + c * y) for x, y in ((-.28, -.07), (.28, -.07), (.28, .07), (-.28, .07))]
        f.pieno(r, CEROTTO)
        f.tratto(r + [r[0]], CEROTTO, spessore=14)
    for d in ((-.03, -.03), (.03, .03), (-.03, .03), (.03, -.03)):
        f.tratto([(.5 + d[0], .5 + d[1]), (.505 + d[0], .505 + d[1])], BORDO, spessore=12, bordo=False)
    return f


def ci_sei_gia():
    f = Foglio(21)
    f.tratto(arco(.5, .5, .27, -60, 230, 26), TURCHESE, spessore=26)
    f.tratto([(.76, .32), (.63, .27), (.65, .41)], TURCHESE, spessore=24)
    omino(f, (.5, .42), (.5, .50), (.5, .59), [[(.43, .55)], [(.57, .55)]], [[(.45, .67)], [(.55, .67)]])
    return f


def ninna_nanna():
    f = Foglio(22)
    for x, y in ((.36, .62), (.62, .56)):
        f.pieno(arco(x, y, .075, 0, 360, 14, ry=.055), GIALLO)
        f.tratto(arco(x, y, .07, 0, 360, 14, ry=.05), GIALLO, spessore=14)
        f.tratto([(x + .07, y), (x + .07, y - .28)], GIALLO, spessore=18)
    f.tratto([(.43, .34), (.69, .28)], GIALLO, spessore=30)
    return f


def palmo():
    f = Foglio(23)
    mano(f, .36, .54, .62, ARANCIO)
    mano(f, .66, .54, .62, ROSA)
    f.tratto([(.51, .20), (.51, .82)], TURCHESE, spessore=12, bordo=False)
    return f


def in_posa():
    f = Foglio(24)
    q = [(.24, .36), (.76, .36), (.76, .72), (.24, .72)]
    f.pieno(q, BLU)
    f.tratto(q + [q[0]], BLU, spessore=18)
    f.tratto([(.40, .35), (.44, .28), (.56, .28), (.60, .35)], BLU, spessore=20)
    f.pieno(arco(.5, .54, .13, 0, 360, 22), BIANCO)
    f.tratto(arco(.5, .54, .13, 0, 360, 22), BIANCO, spessore=16)
    f.pieno(arco(.5, .54, .06, 0, 360, 16), BORDO)
    for a in (-50, -20, 10):
        r = math.radians(a - 40)
        f.tratto([(.76 + .06 * math.cos(r), .30 + .06 * math.sin(r)), (.76 + .13 * math.cos(r), .30 + .13 * math.sin(r))], GIALLO, spessore=16)
    return f


# (l'ordine è quello di Traguardi.TUTTI)
TUTTI = [ricordo, ricordi, foglio, luce, una_luna, luna_sua, rimani, fine, mai_avuto, rimesso, ci_sei_gia, ninna_nanna, palmo, in_posa]


def adesivo(disegno, k):
    f = disegno()
    a = Image.fromarray((np.dstack([np.clip(f.rgb, 0, 1), f.alfa]) * 255).astype(np.uint8), "RGBA")
    base = Image.new("RGBA", (LATO, LATO))
    d = ImageDraw.Draw(base)
    m = LATO * 0.02
    d.ellipse([m, m, LATO - m, LATO - m], fill=(16, 14, 20, 90))
    base = base.filter(ImageFilter.GaussianBlur(LATO * 0.008))
    d = ImageDraw.Draw(base)
    m = LATO * 0.035
    d.ellipse([m, m, LATO - m, LATO - m], fill=CARTA + (255,))
    m = LATO * 0.07
    d.ellipse([m, m, LATO - m, LATO - m], fill=(62, 58, 66, 255))
    base.alpha_composite(a)
    return base.rotate([-6, 4, -3, 7][k % 4], Image.BICUBIC).resize((160, 160), Image.LANCZOS)


if __name__ == "__main__":
    foglio_tutti = Image.new("RGBA", (640, 640))
    for i, dis in enumerate(TUTTI):
        foglio_tutti.paste(adesivo(dis, i), ((i % 4) * 160, (i // 4) * 160))
    foglio_tutti.save(FUORI, quality=88, method=6)
    if len(sys.argv) > 1:
        s = Image.new("RGB", (640, 640), (24, 30, 34))
        s.paste(foglio_tutti, (0, 0), foglio_tutti)
        s.save(sys.argv[1], quality=92)
