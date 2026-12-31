#!/usr/bin/env python3
"""Il corpo di lei per il gioco (godot/assets/models/medusa/medusa.glb): quello approvato, lo stesso della 0.6.1
(assets_src/medusa/medusa.glb, che non cambia). Forme, pesi, colori, ossa e animazioni restano quelli, numero per numero. Fa tre cose:
 1. toglie le immagini grandi: stanno già come file accanto al modello, e dentro il GLB occupavano la memoria video una seconda volta;
 2. sulla campana scrive in CUSTOM0.x (TEXCOORD_2) i metri dalla vita all'orlo: ci scende il battito (medusa_campana.gdshader);
 3. mette i capelli (la massa e le ciocche) in due mesh con tre forme, capelli_x, capelli_y e capelli_z: a 1 le punte vanno un metro da
    quella parte e la radice resta ferma. Le muove CorpoLei quando la testa parte e loro restano indietro; da fermi valgono zero.
Uso: blender-venv/bin/python tools/medusa_corpo.py [uscita.glb]        (serve solo numpy)
     blender-venv/bin/python tools/medusa_corpo.py --ruvidezza x.jpg   (la ruvidezza dei capelli asciutti, per la statua del titolo)"""
import json
import os
import struct
import subprocess
import sys

import numpy as np

QUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SORGENTE = "assets_src/medusa/medusa.glb"
USCITA = "godot/assets/models/medusa/medusa.glb"
# le due immagini piccole dei materiali che nessuno cambia (la fodera della campana e la gola) restano nel modello
TIENI = {"campana_interno", "gola_gradiente"}
TIPI = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
LARGHI = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def leggi_sorgente():
    p = os.path.join(QUI, SORGENTE)
    if os.path.exists(p):
        return open(p, "rb").read()
    return subprocess.run(["git", "-C", QUI, "cat-file", "blob", "HEAD:" + SORGENTE], capture_output=True, check=True).stdout


class Glb:
    def __init__(self, b):
        n = struct.unpack("<I", b[12:16])[0]
        self.j = json.loads(b[20:20 + n])
        self.d = bytearray(b[28 + n:])

    def pezzo(self, i):
        v = self.j["bufferViews"][i]
        o = v.get("byteOffset", 0)
        return self.d[o:o + v["byteLength"]]

    def leggi(self, i):
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        t, n = np.dtype(TIPI[a["componentType"]]), LARGHI[a["type"]]
        assert v.get("byteStride", n * t.itemsize) == n * t.itemsize and "sparse" not in a
        return np.frombuffer(bytes(self.d), t, a["count"] * n, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n)

    def aggiungi(self, x, limiti=False):
        """Un attributo nuovo dei vertici (numeri a 32 bit); torna il numero dell'accessorio."""
        x = np.asarray(x, np.float32)
        while len(self.d) % 4:
            self.d.append(0)
        self.j["bufferViews"].append({"buffer": 0, "byteOffset": len(self.d), "byteLength": x.nbytes, "target": 34962})
        self.d += x.tobytes()
        a = {"bufferView": len(self.j["bufferViews"]) - 1, "componentType": 5126, "count": len(x), "type": "VEC%d" % x.shape[1]}
        if limiti:
            a["min"], a["max"] = x.min(0).tolist(), x.max(0).tolist()
        self.j["accessors"].append(a)
        return len(self.j["accessors"]) - 1

    def compatta(self):
        """Tiene solo le immagini piccole, e i dati che qualcuno usa ancora."""
        j = self.j
        nuove, tex = {}, {}
        imm = [im for im in j["images"] if im["name"] in TIENI]
        for i, im in enumerate(j["images"]):
            if im["name"] in TIENI:
                nuove[i] = imm.index(im)
        elenco = []
        for i, t in enumerate(j["textures"]):
            if t["source"] in nuove:
                tex[i] = len(elenco)
                elenco.append(dict(t, source=nuove[t["source"]]))
        j["images"], j["textures"] = imm, elenco

        def senza(o):
            for k in list(o):
                v = o[k]
                if not isinstance(v, dict):
                    continue
                if k.endswith("Texture") and "index" in v:
                    if v["index"] in tex:
                        v["index"] = tex[v["index"]]
                    else:
                        del o[k]
                else:
                    senza(v)
        for m in j["materials"]:
            senza(m)
        chi = [(a, "bufferView") for a in j["accessors"] if "bufferView" in a]
        chi += [(a["sparse"][s], "bufferView") for a in j["accessors"] if "sparse" in a for s in ("indices", "values")]
        chi += [(im, "bufferView") for im in j["images"]]
        viste, dove, corpo = [], {}, bytearray()
        for i in sorted({o[k] for o, k in chi}):
            while len(corpo) % 4:
                corpo.append(0)
            dove[i] = len(viste)
            viste.append(dict(j["bufferViews"][i], byteOffset=len(corpo)))
            corpo += self.pezzo(i)
        for o, k in chi:
            o[k] = dove[o[k]]
        while len(corpo) % 4:
            corpo.append(0)
        j["bufferViews"], j["buffers"], self.d = viste, [{"byteLength": len(corpo)}], corpo

    def scrivi(self, p):
        t = json.dumps(self.j, separators=(",", ":")).encode()
        t += b" " * (-len(t) % 4)
        with open(p, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(self.d)))
            f.write(struct.pack("<I4s", len(t), b"JSON") + t + struct.pack("<I4s", len(self.d), b"BIN\0") + bytes(self.d))
        return (28 + len(t) + len(self.d)) / 1e6


def liscio(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def forme_dei_capelli(g, pr):
    """Le tre forme di una mesh di capelli: quanto segue ogni vertice, da niente in cima alla testa a tutto alle punte."""
    y = g.leggi(pr["attributes"]["POSITION"])[:, 1]
    quanto = liscio(4.02, 3.45, y) ** 2
    pr["targets"] = []
    for asse in range(3):
        d = np.zeros((len(y), 3))
        d[:, asse] = np.round(quanto * 1024) / 1024
        pr["targets"].append({"POSITION": g.aggiungi(d, True)})


def main(uscita):
    b = leggi_sorgente()
    g = Glb(b)
    j = g.j
    nome = lambda pr: j["materials"][pr["material"]]["name"]
    corpo = next(m for m in j["meshes"] if any(nome(p) == "M_campana" for p in m["primitives"]))
    campana = next(p for p in corpo["primitives"] if nome(p) == "M_campana")
    y = g.leggi(campana["attributes"]["POSITION"])[:, 1]
    metri = np.clip((2.63 - y) / 0.84, 0, 1) * 0.85
    campana["attributes"]["TEXCOORD_2"] = g.aggiungi(np.stack([np.round(metri * 1024) / 1024, np.zeros(len(y))], 1))
    # la massa dei capelli esce dalla mesh del corpo (le sue forme, bocca e campana, lì sono tutte a zero)
    massa = next(p for p in corpo["primitives"] if nome(p) == "M_capelli")
    corpo["primitives"].remove(massa)
    ciocche = next(m for m in j["meshes"] if nome(m["primitives"][0]) == "M_ciocche")
    j["meshes"].append({"name": "Medusa_Capelli", "primitives": [massa]})
    for m in (j["meshes"][-1], ciocche):
        forme_dei_capelli(g, m["primitives"][0])
        m["weights"] = [0.0, 0.0, 0.0]
        m["extras"] = {"targetNames": ["capelli_x", "capelli_y", "capelli_z"]}
    vicino = next(i for i, n in enumerate(j["nodes"]) if n["name"] == "Medusa_Ciocche")
    j["nodes"].append({"name": "Medusa_Capelli", "mesh": len(j["meshes"]) - 1, "skin": j["nodes"][vicino]["skin"]})
    next(n for n in j["nodes"] if vicino in n.get("children", []))["children"].append(len(j["nodes"]) - 1)
    g.compatta()
    mb = g.scrivi(uscita)
    tri = sum(j["accessors"][p["indices"]]["count"] // 3 for m in j["meshes"] for p in m["primitives"])
    print("%s: %.1f MB (il modello approvato %.1f), %d triangoli" % (uscita, mb, len(b) / 1e6, tri))


if __name__ == "__main__":
    if sys.argv[1:2] == ["--ruvidezza"]:
        g = Glb(leggi_sorgente())
        open(sys.argv[2], "wb").write(g.pezzo(next(im["bufferView"] for im in g.j["images"] if im["name"] == "medusa_ruvidezza_4k")))
    else:
        main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(QUI, USCITA))
