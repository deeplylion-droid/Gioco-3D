"""La carta cerata dei cerotti dei bambini, per la scrivania dell'infermeria: otto posti segnati, i cerotti li mette il gioco sopra
(godot/scripts/regia/foglio_cerotti.gd), così ne mancano quanti ne hai sul guanto.
Uso: python assets_src/regia/foglio_cerotti.py   (scrive godot/assets/regia/foglio_cerotti.png, 512x420)"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

QUI = Path(__file__).resolve().parents[2]
W, H, S = 512, 420, 3
r = np.random.default_rng(12)

img = Image.new("RGB", (W * S, H * S), (226, 219, 200))
d = ImageDraw.Draw(img)
# i posti: gli stessi rettangoli di foglio_cerotti.gd (COLONNE 2, RIGHE 4, cerotto 0,40 x 0,19 del foglio)
for i in range(8):
    cx, cy = (0.265 + 0.47 * (i % 2)) * W * S, (0.14 + 0.24 * (i // 2)) * H * S
    lx, ly = 0.205 * W * S, 0.0975 * H * S
    d.rounded_rectangle([cx - lx, cy - ly, cx + lx, cy + ly], radius=ly, fill=(214, 204, 181), outline=(176, 163, 138), width=S * 2)
    d.rectangle([cx - lx * 0.45, cy - ly * 0.8, cx + lx * 0.45, cy + ly * 0.8], outline=(192, 180, 155), width=S)
# il taglio a metà della carta, da cui si stacca
d.line([(W * S * 0.5, 0), (W * S * 0.5, H * S)], fill=(186, 175, 150), width=S)
a = np.asarray(img.resize((W, H), Image.LANCZOS)).astype(np.float32)
macchie = Image.fromarray((r.random((14, 17)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(9))
m = np.asarray(macchie).astype(np.float32)[..., None] / 255.0
a *= 0.88 + 0.16 * m
a += r.normal(0, 2.2, (H, W, 1))
# gli orli ingialliti dal tempo e un angolo bagnato
y, x = np.mgrid[0:H, 0:W]
orlo = np.minimum(np.minimum(x, W - x) / W, np.minimum(y, H - y) / H)[..., None]
a *= 1.0 - 0.22 * np.exp(-orlo * 38) * np.array([0.6, 0.9, 1.5])
bagnato = np.exp(-(((x - W * 0.97) / 120.0) ** 2 + ((y - H * 0.95) / 90.0) ** 2))[..., None]
a *= 1.0 - 0.28 * np.clip(bagnato * 1.6, 0, 1)
Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(QUI / "godot/assets/regia/foglio_cerotti.png", optimize=True)
