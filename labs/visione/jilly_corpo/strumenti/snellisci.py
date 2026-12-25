"""Toglie dal GLB le immagini sopra i 50 kB (stanno già come file nella cartella del modello: i materiali li mette CorpoLei) e lascia tutto il resto identico.
uso: snellisci.py entrata.glb uscita.glb"""
import json, struct, sys
f = open(sys.argv[1], 'rb').read()
n = struct.unpack('<I', f[12:16])[0]
j = json.loads(f[20:20 + n]); b0 = 20 + n + 8
binario = f[b0:b0 + struct.unpack('<I', f[20 + n:24 + n])[0]]
tolte = [i for i, im in enumerate(j.get('images', [])) if j['bufferViews'][im['bufferView']]['byteLength'] > 50000]
via = {j['images'][i]['bufferView'] for i in tolte}
nuova_im = {v: k for k, v in enumerate(i for i in range(len(j['images'])) if i not in tolte)}
nuova_tex = {}
tex = []
for i, t in enumerate(j['textures']):
    if t['source'] in nuova_im:
        nuova_tex[i] = len(tex); tex.append({**t, 'source': nuova_im[t['source']]})
def pulisci(o):
    if isinstance(o, dict):
        for k in [k for k, v in o.items() if k.endswith('Texture') and isinstance(v, dict)]:
            if o[k]['index'] in nuova_tex: o[k]['index'] = nuova_tex[o[k]['index']]
            else: del o[k]
        for v in o.values(): pulisci(v)
    elif isinstance(o, list):
        for v in o: pulisci(v)
pulisci(j['materials'])
j['images'] = [im for i, im in enumerate(j['images']) if i not in tolte]; j['textures'] = tex
nuovo, viste, mappa = bytearray(), [], {}
for i, bv in enumerate(j['bufferViews']):
    if i in via: continue
    while len(nuovo) % 4: nuovo.append(0)
    o = bv.get('byteOffset', 0); d = binario[o:o + bv['byteLength']]
    mappa[i] = len(viste); bv = dict(bv); bv['byteOffset'] = len(nuovo); viste.append(bv); nuovo += d
def rimappa(o):
    if isinstance(o, dict):
        if 'bufferView' in o: o['bufferView'] = mappa[o['bufferView']]
        for v in o.values(): rimappa(v)
    elif isinstance(o, list):
        for v in o: rimappa(v)
rimappa(j['accessors']); rimappa(j['images']); j['bufferViews'] = viste
while len(nuovo) % 4: nuovo.append(0)
j['buffers'] = [{'byteLength': len(nuovo)}]
t = json.dumps(j, separators=(',', ':')).encode()
t += b' ' * (-len(t) % 4)
open(sys.argv[2], 'wb').write(struct.pack('<4sII', b'glTF', 2, 12 + 8 + len(t) + 8 + len(nuovo)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(nuovo), b'BIN\0') + bytes(nuovo))
print(round(len(f) / 1e6, 1), '->', round((28 + len(t) + len(nuovo)) / 1e6, 1), 'MB')
