"""Disegna la curva della tensione: quella voluta (assets/regia/curva.json) e, se c'è un diario di partita, quella vera.
Uso: /home/user/tools/blender-venv/bin/python tools/regia/curva.py uscita.png [regia_diario.csv]
Il diario lo scrive il Regista provando dal banco (F9, Spaventi) o con Regista.diario = true: user://regia_diario.csv.
"""
import csv
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

RADICE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
W, H, SX, SOTTO, SU = 1600, 620, 60, 120, 40


def main():
    curva = json.load(open(os.path.join(RADICE, 'godot/assets/regia/curva.json'), encoding='utf-8'))['zone']
    im = Image.new('RGB', (W, H), (250, 249, 246))
    d = ImageDraw.Draw(im)
    f = ImageFont.load_default(13)
    fine = max(z['minuti'][1] for z in curva.values())
    diario = []
    if len(sys.argv) > 2:
        diario = list(csv.DictReader(open(sys.argv[2], encoding='utf-8')))
        fine = max(fine, max((float(r['tempo']) for r in diario), default=0) / 60)

    def x(m):
        return SX + (W - SX - 20) * m / fine

    def y(t):
        return SU + (H - SU - SOTTO) * (1 - t / 10)
    for t in range(0, 11, 2):
        d.line([(SX, y(t)), (W - 20, y(t))], fill=(225, 223, 216))
        d.text((SX - 24, y(t) - 7), str(t), fill=(110, 108, 100), font=f)
    d.text((SX, 12), 'Tensione (0-10) per minuto: grigio la curva voluta' + (', rosso la partita del diario' if diario else ''), fill=(60, 58, 52), font=f)
    for k, (nome, z) in enumerate(curva.items()):
        a, b = z['minuti']
        if k % 2:
            d.rectangle([x(a), SU, x(b), H - SOTTO], fill=(243, 241, 235))
        d.line([(x(a), y(z['tensione'][0])), (x(b), y(z['tensione'][1]))], fill=(120, 118, 110), width=4)
        t = Image.new('RGBA', (130, 18), (0, 0, 0, 0))
        ImageDraw.Draw(t).text((0, 0), nome, fill=(70, 68, 62), font=f)
        t = t.rotate(-60, expand=True)
        im.paste(t, (int(x((a + b) / 2)) - 8, H - SOTTO + 6), t)
        if z['colpo']:
            m = a + (b - a) * 0.6
            d.ellipse([x(m) - 5, y(9.6) - 5, x(m) + 5, y(9.6) + 5], fill=(196, 40, 60))
    pt = [(x(float(r['tempo']) / 60), y(float(r['tensione']))) for r in diario]
    if len(pt) > 1:
        d.line(pt, fill=(196, 40, 60), width=2)
        for r, p in zip(diario, pt):
            if r['evento']:
                d.ellipse([p[0] - 4, p[1] - 4, p[0] + 4, p[1] + 4], outline=(196, 40, 60), width=2)
    im.save(sys.argv[1])


if __name__ == '__main__':
    main()
