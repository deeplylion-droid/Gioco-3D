"""Il quadro dell'appello della stazione (racconto, 11): lamiera smaltata 1,6 x 0,9 m con una scialuppa dipinta e otto tondini a sedere, coi
contrassegni dell'atlante. Nessuna scritta, nessuna immagine generata. Scrive godot/assets/racconto/quadro_appello.jpg (1600 x 900) e
quadro_appello_ruvido.png (rosso: ruvidità, verde: ruggine dove lo smalto è saltato)."""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); A = R + '/godot/assets/racconto/'
W, H, K = 1600, 900, 2; random.seed(11); rng = np.random.default_rng(11)
def rumore(s, o=4):
    n = np.zeros((H, W)); a = 1.0
    for i in range(o):
        q = max(2, int(s * 2 ** i)); g = Image.fromarray((rng.random((max(2, q * H // W), q)) * 255).astype('uint8')).resize((W, H), Image.BICUBIC); n += a * np.asarray(g) / 255; a *= .5
    return n / n.max()
blu, latte = (24, 48, 66), (222, 219, 203)
im = Image.new('RGB', (W * K, H * K), latte); d = ImageDraw.Draw(im); k = lambda *v: [x * K for x in v]
d.rounded_rectangle(k(22, 22, W - 22, H - 22), 46 * K, outline=blu, width=16 * K)
# il mare, tre onde a pennello, e la scialuppa: chiglia, bordo, cinta di cordame
for j, y in enumerate((716, 760, 804)):
    d.line([(x * K, (y + 13 * math.sin(x / 62 + j * 1.9)) * K) for x in range(80, W - 79, 6)], fill=(70, 118, 132), width=(13 - 2 * j) * K, joint='curve')
sc = [(150, 470), (196, 600), (300, 690), (1300, 690), (1420, 590), (1470, 440)]
alto = [(1470 - 1320 * t, 440 + 92 * math.sin(math.pi * t) + 30 * t) for t in np.linspace(0, 1, 40)]
d.polygon([(x * K, y * K) for x, y in sc + alto], fill=(205, 92, 34)); d.line([(x * K, y * K) for x, y in alto], fill=blu, width=17 * K, joint='curve')
d.line([(x * K, y * K) for x, y in [(150, 470), (196, 600), (300, 690), (1300, 690), (1420, 590), (1470, 440)]], fill=blu, width=13 * K, joint='curve')
corda = [(1440 - 1255 * t, 505 + 88 * math.sin(math.pi * t) + 24 * abs(math.sin(math.pi * 9 * t))) for t in np.linspace(0, 1, 400)]; d.line([(x * K, y * K) for x, y in corda], fill=(238, 226, 190), width=7 * K, joint='curve')
im = im.resize((W, H), Image.LANCZOS)
atl = Image.open(A + 'contrassegni.png').convert('RGBA'); cw, ch = atl.width // 4, atl.height // 2; posti = []
for i in range(8):
    x = 262 + i * 153; y = 330 + 54 * math.sin(math.pi * (i + .3) / 7.6); r = 66 if i != 5 else 54; posti.append((x, y, r))
ordine = [0, 1, 2, 3, 4, 6, 7, 5]                     # (la balena in fondo, la più piccola: quella partita)
posti = [(262 + n * 153, 330 + 54 * math.sin(math.pi * (n + .3) / 7.6), 54 if i == 5 else 66, i) for n, i in enumerate(ordine)]
d = ImageDraw.Draw(im)
for x, y, r, i in posti:
    t = Image.new('RGBA', (r * 8, r * 8)); q = ImageDraw.Draw(t); q.ellipse((8, 8, r * 8 - 9, r * 8 - 9), fill=(236, 233, 219, 255), outline=(*blu, 255), width=30); t = t.resize((r * 2, r * 2), Image.LANCZOS); im.paste(t, (int(x - r), int(y - r)), t)
    s = atl.crop(((i % 4) * cw, (i // 4) * ch, (i % 4 + 1) * cw, (i // 4 + 1) * ch)).resize((int(r * 1.45),) * 2, Image.LANCZOS); im.paste(s, (int(x - s.width / 2), int(y - s.height / 2)), s)
    d.ellipse((x - 27, 208 - 27, x + 27, 208 + 27), fill=(30, 32, 34))
# lo smalto: ditate, colature, scheggiature con la ruggine
a = np.asarray(im).astype(float) / 255; n = rumore(6); a *= (0.80 + .24 * n)[..., None]; col = rumore(60, 2) ; giu = np.asarray(Image.fromarray((rng.random((8, W // 6)) * 255).astype('uint8')).resize((W, H), Image.BICUBIC)) / 255.
a *= (1 - .20 * np.clip(giu - .62, 0, 1) * 2)[..., None] * np.array([1, .96, .88])
yy, xx = np.mgrid[0:H, 0:W]; bordo = np.minimum.reduce([xx, W - xx, yy, H - yy]) / 60.; s = rumore(14, 5) + .30 * np.exp(-bordo)
for bx, by in ((60, 60), (W - 60, 60), (60, H - 60), (W - 60, H - 60), (820, 610)): s += .34 * np.exp(-((xx - bx) ** 2 + (yy - by) ** 2) / 2600.)
rug = np.clip((s - .93) * 12, 0, 1); orlo = np.clip((s - .885) * 12, 0, 1) - rug; f = rumore(90, 3)[..., None]
a = a * (1 - rug[..., None]) + rug[..., None] * (np.array([.20, .085, .035]) * (.5 + f)); a = a * (1 - .5 * orlo[..., None]) + .5 * orlo[..., None] * np.array([.55, .36, .20])
Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')).save(A + 'quadro_appello.jpg', quality=90)
ru = np.clip(.16 + .16 * n + .65 * rug, 0, 1); Image.fromarray((np.dstack([ru, rug, 0 * ru]) * 255).astype('uint8')).resize((800, 450)).save(A + 'quadro_appello_ruvido.png')
import json; json.dump([{'x': round((x / W - .5) * 1.6, 4), 'y': round((.5 - 208 / H) * .9, 4), 'chi': i} for x, y, r, i in posti], open(A + 'quadro_appello.json', 'w')); print('quadro', len(posti))
