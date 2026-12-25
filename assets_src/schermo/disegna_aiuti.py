"""Gli aiuti dei bambini (build di stupore, reparto interfaccia, 4 e 6): i disegni che si tracciano da soli davanti a chi non
sa cosa fare, il segno del salvataggio, la freccia delle didascalie, i segni del mirino. Stessa mano e stessi pastelli di
disegna_icone.py. Tu sei sempre l'omino arancione; il turchese indica; il rosa non si usa mai, perché il rosa è lei.
Nessuna parola. Escono in godot/assets/ui/icone/ (512 px) e in icone/vivi/ (le altre due mani e l'ordine dei tratti).
Uso: /home/user/tools/blender-venv/bin/python assets_src/schermo/disegna_aiuti.py [anteprima.jpg]
"""
import math
import os
import sys

from PIL import Image

import disegna_icone as di
from disegna_icone import ARANCIO, BIANCO, BLU, BORDO, GIALLO, GRIGIO, TURCHESE, Foglio, arco, mano, punta

CARTA = (238, 228, 205)
CEROTTO = (232, 186, 142)


def freccia(f, a, b, colore=TURCHESE, sp=22, lunga=0.10):
    f.tratto([a, b], colore, spessore=sp)
    punta(f, a, b, colore, lunga)


def testa(f, x, y, r=0.075, dorme=False):
    f.tratto(arco(x, y, r, 0, 368, 18), ARANCIO)
    f.pieno(arco(x, y, r * 0.9, 0, 360, 12), ARANCIO)
    if dorme:
        for dx in (-0.032, 0.032):
            f.tratto(arco(x + dx, y - 0.01, 0.02, 20, 160, 5), BORDO, spessore=9, bordo=False)
    else:
        for dx in (-0.028, 0.028):
            f.tratto([(x + dx, y - 0.012), (x + dx, y + 0.006)], BORDO, spessore=12, bordo=False)


def omino(f, t, collo, anca, braccia, gambe, dorme=False):
    for g in gambe:
        f.tratto([anca] + g, ARANCIO)
    f.tratto([collo, anca], ARANCIO, spessore=28)
    for b in braccia:
        f.tratto([collo] + b, ARANCIO)
    testa(f, t[0], t[1], dorme=dorme)


def guarda():
    f = Foglio(31)
    testa(f, 0.50, 0.46, 0.17)
    for s in (-1, 1):
        a = arco(0.50, 0.46, 0.34, -62, 38, 14) if s > 0 else arco(0.50, 0.46, 0.34, 242, 142, 14)
        f.tratto(a, TURCHESE, spessore=24)
        punta(f, a[-3], a[-1], TURCHESE, 0.12)
    f.salva("guarda")


def cammina():
    f = Foglio(32)
    omino(f, (0.42, 0.17), (0.42, 0.29), (0.41, 0.56),
          [[(0.31, 0.42), (0.27, 0.53)], [(0.53, 0.41), (0.60, 0.48)]],
          [[(0.34, 0.71), (0.25, 0.86)], [(0.51, 0.70), (0.57, 0.87)]])
    freccia(f, (0.70, 0.64), (0.92, 0.64))
    f.salva("cammina")


def corri():
    f = Foglio(33)
    for y, x in ((0.30, 0.20), (0.45, 0.14), (0.60, 0.10)):
        f.tratto([(x - 0.06, y), (x + 0.13, y)], TURCHESE, spessore=16)
    omino(f, (0.64, 0.17), (0.59, 0.29), (0.48, 0.54),
          [[(0.46, 0.32), (0.38, 0.43)], [(0.70, 0.41), (0.82, 0.34)]],
          [[(0.34, 0.62), (0.21, 0.74)], [(0.63, 0.66), (0.61, 0.86)]])
    f.salva("corri")


def abbassati():
    f = Foglio(34)
    f.tratto([(0.10, 0.30), (0.90, 0.30)], BLU, spessore=36)
    omino(f, (0.44, 0.50), (0.43, 0.61), (0.33, 0.76),
          [[(0.53, 0.70), (0.60, 0.79)]], [[(0.50, 0.77), (0.42, 0.91)], [(0.24, 0.84), (0.30, 0.92)]])
    freccia(f, (0.80, 0.46), (0.80, 0.80))
    f.salva("abbassati")


def salta():
    f = Foglio(35)
    f.tratto([(0.06, 0.88), (0.30, 0.88)], BLU, spessore=30)
    f.tratto([(0.70, 0.88), (0.94, 0.88)], BLU, spessore=30)
    a = arco(0.50, 0.78, 0.36, 196, 338, 18, ry=0.40)
    f.tratto(a, TURCHESE, spessore=20)
    punta(f, a[-3], a[-1], TURCHESE, 0.10)
    omino(f, (0.50, 0.12), (0.50, 0.24), (0.49, 0.44),
          [[(0.38, 0.22), (0.31, 0.12)], [(0.62, 0.22), (0.69, 0.12)]],
          [[(0.38, 0.51), (0.34, 0.62)], [(0.60, 0.50), (0.68, 0.58)]])
    f.salva("salta")


def sdraiati():
    f = Foglio(36)
    f.tratto([(0.08, 0.78), (0.92, 0.78)], BLU, spessore=30)
    f.tratto([(0.34, 0.62), (0.62, 0.63)], ARANCIO, spessore=30)
    f.tratto([(0.62, 0.63), (0.88, 0.66)], ARANCIO)
    f.tratto([(0.40, 0.62), (0.52, 0.52), (0.58, 0.58)], ARANCIO)
    testa(f, 0.22, 0.58, 0.095, dorme=True)
    freccia(f, (0.60, 0.14), (0.60, 0.40))
    f.salva("sdraiati")


def siediti():
    f = Foglio(37)
    f.tratto([(0.26, 0.34), (0.26, 0.90)], BLU)
    f.tratto([(0.26, 0.64), (0.60, 0.64), (0.60, 0.90)], BLU)
    omino(f, (0.42, 0.17), (0.41, 0.30), (0.40, 0.55), [[(0.50, 0.44), (0.60, 0.48)]],
          [[(0.64, 0.56), (0.66, 0.80)]])
    freccia(f, (0.84, 0.24), (0.84, 0.54))
    f.salva("siediti")


def lancia(f, x, y):
    """La lancia vista di fianco, con la bocca a destra, e il tubo che scende."""
    f.tratto([(x - 0.24, y + 0.30), (x - 0.26, y + 0.16), (x - 0.18, y + 0.05)], GRIGIO, spessore=16)
    f.tratto([(x - 0.20, y), (x + 0.12, y)], ARANCIO, spessore=44)
    f.tratto([(x - 0.08, y + 0.02), (x - 0.11, y + 0.18)], ARANCIO, spessore=30)
    f.tratto([(x + 0.12, y), (x + 0.20, y)], GRIGIO, spessore=26)


def goccia_in(f, x, y, r, verso=0.0):
    a = [(x + r * 1.0 * p[0], y + r * p[1]) for p in ((0, -1.5), (0.75, -0.1), (0.62, 0.62), (0, 0.95), (-0.62, 0.62), (-0.75, -0.1), (0, -1.5))]
    f.tratto(a, TURCHESE, spessore=15)
    f.pieno(a, TURCHESE)


def aspira():
    f = Foglio(38)
    lancia(f, 0.32, 0.36)
    a = [(0.90, 0.82), (0.86, 0.62), (0.76, 0.46), (0.60, 0.38)]
    f.tratto(a, TURCHESE, spessore=24)
    punta(f, a[-2], a[-1], TURCHESE, 0.13)
    f.tratto(arco(0.78, 0.88, 0.17, 0, 366, 24, ry=0.05), BLU, spessore=20)
    f.salva("aspira")


def spruzza():
    f = Foglio(39)
    lancia(f, 0.30, 0.42)
    for dy in (-0.15, 0.0, 0.15):
        f.tratto([(0.58, 0.42 + dy * 0.25), (0.76, 0.42 + dy * 0.7), (0.93, 0.42 + dy * 1.5)], TURCHESE, spessore=20)
    f.salva("spruzza")


def lampada():
    """La mano sulla lampada: la luce si spegne sotto il palmo."""
    f = Foglio(40)
    f.tratto([(0.16, 0.80), (0.34, 0.80)], GRIGIO, spessore=50)
    f.tratto(arco(0.52, 0.80, 0.13, 0, 366, 22), GIALLO)
    f.pieno(arco(0.52, 0.80, 0.11, 0, 360, 14), GIALLO)
    for a, b in (((0.72, 0.74), (0.86, 0.68)), ((0.73, 0.84), (0.88, 0.88))):
        f.tratto([a, b], GIALLO, spessore=16)
    mano(f, 0.53, 0.30, 1.15)
    f.salva("lampada")


def gira_foto():
    f = Foglio(41)
    q = [(0.30, 0.30), (0.70, 0.30), (0.70, 0.82), (0.30, 0.82), (0.30, 0.30)]
    f.tratto(q, BIANCO)
    f.pieno([(0.32, 0.32), (0.68, 0.32), (0.68, 0.80), (0.32, 0.80)], CARTA)
    f.tratto([(0.37, 0.37), (0.63, 0.37), (0.63, 0.66), (0.37, 0.66), (0.37, 0.37)], BLU, spessore=16)
    a = arco(0.50, 0.24, 0.34, 200, 342, 18, ry=0.15)
    f.tratto(a, TURCHESE, spessore=24)
    punta(f, a[-3], a[-1], TURCHESE, 0.13)
    f.salva("gira_foto")


def volantino():
    """Il volantino della porta stagna, e da che parte gira."""
    f = Foglio(61)
    f.tratto(arco(.47, .55, .25, 0, 364, 30), GRIGIO, spessore=30)
    for a in (0, 60, 120):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        f.tratto([(.47 - .23 * c, .55 - .23 * s), (.47 + .23 * c, .55 + .23 * s)], GRIGIO, spessore=18)
    giro = arco(.47, .55, .39, 215, 320, 18)
    f.tratto(giro, TURCHESE, spessore=24)
    punta(f, giro[-4], giro[-1], TURCHESE, .10)
    mano(f, .72, .66, .55)
    f.salva("volantino")


def fischietto():
    """Il fischietto del bagnino, e il suono che esce."""
    f = Foglio(62)
    corpo = arco(.44, .60, .17, 0, 360, 26)
    f.tratto(corpo, GIALLO)
    f.pieno(corpo, GIALLO)
    becco = [(.44, .43), (.78, .43), (.78, .56), (.58, .56)]
    f.pieno(becco, GIALLO)
    f.tratto(becco, GIALLO)
    f.tratto(arco(.44, .60, .06, 0, 360, 14), BORDO, spessore=14, bordo=False)
    f.tratto([(.27, .60), (.17, .72), (.20, .86)], GRIGIO, spessore=14)
    for a in (-62, -90, -118):
        c, z = math.cos(math.radians(a)), math.sin(math.radians(a))
        f.tratto([(.50 + .24 * c, .42 + .20 * z), (.50 + .38 * c, .42 + .34 * z)], TURCHESE, spessore=20)
    f.salva("fischietto")


def fiocco():
    """Il fiocco, e il capo da tirare in giù."""
    f = Foglio(63)
    for v in (-1, 1):
        asola = [(.46, .34), (.46 + v * .15, .20), (.46 + v * .30, .24), (.46 + v * .30, .42), (.46 + v * .15, .46), (.46, .34)]
        f.pieno(asola, BLU)
        f.tratto(asola, BLU, spessore=20)
    f.tratto([(.45, .36), (.36, .60)], BLU, spessore=20)
    f.tratto([(.47, .36), (.60, .58)], BLU, spessore=20)
    mano(f, .64, .60, .62)
    freccia(f, (.84, .56), (.84, .86))
    f.salva("fiocco")


def tira_carta():
    """Un foglio che si stacca: l'angolo già preso fra le dita."""
    f = Foglio(64)
    q = [(.18, .16), (.66, .16), (.66, .44), (.48, .66), (.18, .66), (.18, .16)]
    f.pieno(q, CARTA)
    f.tratto(q, CARTA, spessore=18)
    f.tratto([(.26, .30), (.56, .30)], GRIGIO, spessore=12, bordo=False)
    f.tratto([(.26, .42), (.48, .42)], GRIGIO, spessore=12, bordo=False)
    lembo = [(.66, .44), (.50, .46), (.48, .66), (.66, .44)]
    f.pieno(lembo, BIANCO)
    f.tratto(lembo, BIANCO, spessore=14)
    mano(f, .64, .60, .58)
    freccia(f, (.78, .74), (.90, .90))
    f.salva("tira_carta")


def passa_mano():
    """La mano che passa di lato su qualcosa di appannato, e quello che si vede sotto."""
    f = Foglio(65)
    for k in range(3):
        f.tratto([(.16 + .02 * k, .34 + .13 * k), (.50, .32 + .13 * k)], TURCHESE, spessore=26)
    mano(f, .64, .44, .85)
    giro = [(.24, .84), (.50, .88), (.80, .84)]
    f.tratto(giro, TURCHESE, spessore=20)
    punta(f, giro[1], giro[2], TURCHESE, .09)
    punta(f, giro[1], giro[0], TURCHESE, .09)
    f.salva("passa_mano")


def maniglia():
    """La maniglia da provare: si abbassa, e non è detto che si apra."""
    f = Foglio(66)
    piastra = [(.24, .20), (.40, .20), (.40, .80), (.24, .80), (.24, .20)]
    f.pieno(piastra, GRIGIO)
    f.tratto(piastra, GRIGIO, spessore=18)
    f.tratto([(.32, .40), (.74, .40)], ARANCIO, spessore=40)
    f.tratto([(.32, .62), (.32, .68)], BORDO, spessore=16, bordo=False)
    a = arco(.34, .40, .42, 12, 52, 10)
    f.tratto(a, TURCHESE, spessore=22)
    punta(f, a[-3], a[-1], TURCHESE, .10)
    f.salva("maniglia")


def orecchio():
    f = Foglio(42)
    f.tratto([(0.40, 0.84), (0.30, 0.66), (0.24, 0.42), (0.32, 0.20), (0.50, 0.13), (0.66, 0.22), (0.70, 0.40), (0.62, 0.55),
              (0.55, 0.66), (0.54, 0.80), (0.46, 0.88), (0.40, 0.84)], ARANCIO)
    f.tratto([(0.38, 0.42), (0.42, 0.29), (0.53, 0.28), (0.57, 0.40), (0.48, 0.50), (0.45, 0.62)], ARANCIO, spessore=16)
    for r in (0.12, 0.22):
        f.tratto(arco(0.70, 0.42, r, -38, 38, 8), TURCHESE, spessore=16)
    f.salva("orecchio")


def salvato():
    """La firma del cubo: il cubo turchese con la sua faccina. Vuol dire «ti ho tenuto il segno»."""
    f = Foglio(43)
    q = [(0.20, 0.36), (0.62, 0.36), (0.62, 0.82), (0.20, 0.82), (0.20, 0.36)]
    f.tratto(q, TURCHESE)
    f.tratto([(0.20, 0.36), (0.38, 0.18), (0.80, 0.18), (0.80, 0.62), (0.62, 0.82)], TURCHESE)
    f.tratto([(0.62, 0.36), (0.80, 0.18)], TURCHESE)
    f.pieno([(0.22, 0.38), (0.60, 0.38), (0.60, 0.80), (0.22, 0.80)], TURCHESE)
    for x in (0.33, 0.49):
        f.tratto([(x, 0.51), (x, 0.56)], BORDO, spessore=20, bordo=False)
    f.tratto(arco(0.41, 0.60, 0.08, 25, 155, 8), BORDO, spessore=13, bordo=False)
    f.salva("salvato")


def freccia_suono():
    """La freccia delle didascalie (in su: il gioco la gira in otto direzioni)."""
    f = Foglio(44)
    freccia(f, (0.50, 0.84), (0.50, 0.20), BIANCO, 40, 0.24)
    f.salva("freccia_suono")


def goccia():
    f = Foglio(45)
    a = [(0.50, 0.10), (0.70, 0.44), (0.76, 0.62), (0.68, 0.80), (0.50, 0.88), (0.32, 0.80), (0.24, 0.62), (0.30, 0.44), (0.50, 0.10)]
    f.tratto(a, TURCHESE, spessore=30)
    f.pieno(a, TURCHESE)
    f.salva("goccia")


def corona():
    """Il getto è arrivato: gli schizzi in tondo, senza niente in mezzo."""
    f = Foglio(46)
    import math
    for k in range(8):
        a = math.radians(k * 45 + 12)
        f.tratto([(0.5 + 0.25 * math.cos(a), 0.5 + 0.25 * math.sin(a)), (0.5 + 0.41 * math.cos(a), 0.5 + 0.41 * math.sin(a))], TURCHESE, spessore=26)
    f.salva("corona")


def cerotto():
    f = Foglio(47)
    q = [(0.13, 0.56), (0.76, 0.24), (0.88, 0.44), (0.25, 0.76), (0.13, 0.56)]
    f.tratto(q, CEROTTO, spessore=24)
    f.pieno(q, CEROTTO)
    f.pieno(q, CEROTTO)
    # il pesciolino
    f.tratto(arco(0.49, 0.50, 0.09, 0, 366, 18, ry=0.055), TURCHESE, spessore=12)
    f.tratto([(0.58, 0.49), (0.65, 0.43), (0.65, 0.53), (0.58, 0.49)], TURCHESE, spessore=12)
    f.tratto([(0.45, 0.49), (0.45, 0.50)], BORDO, spessore=9, bordo=False)
    f.salva("cerotto")


def topo(nome, lato):
    """Il mouse, col tasto da premere pieno."""
    f = Foglio(48 + (lato or 0) + 1)
    corpo = arco(0.5, 0.36, 0.20, 180, 360, 16) + arco(0.5, 0.66, 0.20, 0, 180, 16) + [(0.30, 0.36)]
    if lato:
        x = 0.5 + lato * 0.10
        f.pieno([(x - 0.085, 0.24), (x + 0.085, 0.24), (x + 0.085, 0.45), (x - 0.085, 0.45)], TURCHESE)
        f.pieno([(x - 0.085, 0.24), (x + 0.085, 0.24), (x + 0.085, 0.45), (x - 0.085, 0.45)], TURCHESE)
    f.tratto(corpo, BIANCO, spessore=22)
    f.tratto([(0.31, 0.47), (0.69, 0.47)], BIANCO, spessore=16)
    f.tratto([(0.50, 0.18), (0.50, 0.46)], BIANCO, spessore=16)
    if not lato:
        for s in (-1, 1):
            freccia(f, (0.5 + s * 0.28, 0.52), (0.5 + s * 0.43, 0.52), TURCHESE, 18, 0.08)
    f.salva(nome)


def mouse():
    topo("mouse", 0)


def mouse_sinistro():
    topo("mouse_sinistro", -1)


def mouse_destro():
    topo("mouse_destro", 1)


TUTTI = [mouse, mouse_sinistro, mouse_destro, guarda, cammina, corri, abbassati, salta, sdraiati, siediti, aspira, spruzza, lampada, gira_foto, volantino, fischietto, fiocco, tira_carta, passa_mano, maniglia, orecchio,
         salvato, freccia_suono, goccia, corona, cerotto]


def anteprima(dove, nomi, lato=230, colonne=6):
    righe = (len(nomi) + colonne - 1) // colonne
    w = Image.new("RGB", (lato * colonne, lato * righe), (17, 18, 22))
    for i, n in enumerate(nomi):
        im = Image.open(os.path.join(di.FUORI, n + ".png")).convert("RGBA").resize((lato - 16, lato - 16), Image.LANCZOS)
        w.paste(im, (lato * (i % colonne) + 8, lato * (i // colonne) + 8), im)
    w.save(dove, quality=88)


if __name__ == "__main__":
    scelti = [d for d in TUTTI if not os.environ.get("SOLO") or d.__name__ in os.environ["SOLO"].split(",")]
    di.vivo(*scelti)
    if len(sys.argv) > 1:
        anteprima(sys.argv[1], [d.__name__ for d in TUTTI])
