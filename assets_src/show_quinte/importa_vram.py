"""Mette in VRAM con le mipmap tutte le texture di godot/assets/show_quinte (le normal map come normal map: nei GLB di Meshy sono
l'immagine 2). Va rilanciato quando se ne aggiunge una; poi `godot --headless --path godot --import`."""
import glob
import os
import re

QUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'assets', 'show_quinte')
for f in glob.glob(QUI + '/*.import') + glob.glob(QUI + '/texture/*.import'):
    t = open(f).read()
    if 'importer="texture"' not in t:
        continue
    n = '_nrm.' in f or '_Image_2.' in f
    v = {'compress/mode': 2, 'mipmaps/generate': 'true', 'detect_3d/compress_to': 0, 'compress/normal_map': 1 if n else 0}
    for k, x in v.items():
        t = re.sub(r'^%s=.*$' % re.escape(k), '%s=%s' % (k, x), t, flags=re.M)
    open(f, 'w').write(t)
