"""Mette insieme i quattro riquadri di scenes/ui/pausa/registra_occhio.gd (su, mezzo, giù, chiuso) in un atlante 2x2 da
1024: godot/assets/ui/pausa/occhio.webp.  Uso: python tools/caricamento/occhio_pausa.py <cartella dei riquadri>"""
import os
import sys

from PIL import Image

FUORI = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'assets', 'ui', 'pausa', 'occhio.webp'))
a = Image.new('RGB', (1024, 1024))
for i, n in enumerate(('su', 'mezzo', 'giu', 'chiuso')):
    im = Image.open(os.path.join(sys.argv[1], n + '.png')).convert('RGB').resize((512, 512), Image.LANCZOS)
    a.paste(im, ((i % 2) * 512, (i // 2) * 512))
a.save(FUORI, quality=90)
print(FUORI, os.path.getsize(FUORI) // 1024, 'KB')
