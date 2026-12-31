#!/usr/bin/env python3
"""La statua del titolo: il corpo di lei com'era nella 0.6.1 (nel gioco c'è quello nuovo), senza le immagini che il titolo prende già dai
materiali di godot/assets/models/medusa. Dal modello di allora, che sta nella storia del repository, toglie quelle e basta: forme, ossa e
animazioni non cambiano di un numero.

Uso: python3 assets_src/menu/medusa_titolo.py     (dalla radice del repository, col tag v0.6.1)
Scrive godot/assets/menu/medusa_titolo.glb e godot/assets/menu/medusa_titolo_ruvidezza.jpg (serve ai capelli)."""
import json
import struct
import subprocess

DA = "v0.6.1:godot/assets/models/medusa/medusa.glb"
A = "godot/assets/menu/medusa_titolo"
TIENI = {"campana_interno", "gola_gradiente"}     # le due piccole, dei materiali che nessuno cambia

b = subprocess.run(["git", "cat-file", "blob", DA], capture_output=True, check=True).stdout
lungo = struct.unpack("<I", b[12:16])[0]
j = json.loads(b[20:20 + lungo])
dati = b[20 + lungo + 8:]


def pezzo(i):
    v = j["bufferViews"][i]
    return dati[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]


for im in j["images"]:
    if im["name"] == "medusa_ruvidezza_4k":
        open(A + "_ruvidezza.jpg", "wb").write(pezzo(im["bufferView"]))

# le immagini tolte, le texture che le usano e i materiali che usano quelle
nuove = {}
immagini = []
for i, im in enumerate(j["images"]):
    if im["name"] in TIENI:
        nuove[i] = len(immagini)
        immagini.append(im)
via_viste = {im["bufferView"] for im in j["images"] if im["name"] not in TIENI}
texture = {}
elenco = []
for i, t in enumerate(j["textures"]):
    if t["source"] in nuove:
        texture[i] = len(elenco)
        elenco.append(dict(t, source=nuove[t["source"]]))
j["images"], j["textures"] = immagini, elenco


def sistema(d):
    for k in list(d):
        v = d[k]
        if isinstance(v, dict):
            if k.endswith("Texture") and "index" in v:
                if v["index"] in texture:
                    v["index"] = texture[v["index"]]
                else:
                    del d[k]
            else:
                sistema(v)


for m in j["materials"]:
    sistema(m)

# i dati, senza i pezzi tolti
viste, dove, corpo = [], {}, bytearray()
for i, v in enumerate(j["bufferViews"]):
    if i in via_viste:
        continue
    while len(corpo) % 4:
        corpo.append(0)
    dove[i] = len(viste)
    viste.append(dict(v, byteOffset=len(corpo)))
    corpo += pezzo(i)
for a in j["accessors"]:
    if "bufferView" in a:
        a["bufferView"] = dove[a["bufferView"]]
    for s in ("indices", "values"):
        if s in a.get("sparse", {}):
            a["sparse"][s]["bufferView"] = dove[a["sparse"][s]["bufferView"]]
for im in j["images"]:
    im["bufferView"] = dove[im["bufferView"]]
while len(corpo) % 4:
    corpo.append(0)
j["bufferViews"] = viste
j["buffers"] = [{"byteLength": len(corpo)}]
testo = json.dumps(j, separators=(",", ":")).encode()
testo += b" " * (-len(testo) % 4)
with open(A + ".glb", "wb") as f:
    f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(testo) + 8 + len(corpo)))
    f.write(struct.pack("<I4s", len(testo), b"JSON") + testo)
    f.write(struct.pack("<I4s", len(corpo), b"BIN\0") + bytes(corpo))
print("medusa_titolo.glb: %.1f MB (erano %.1f)" % ((28 + len(testo) + len(corpo)) / 1e6, len(b) / 1e6))
