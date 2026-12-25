#!/usr/bin/env python3
"""Il vestito della bambola di Jilly (souvenir) sale fino alle spalle: dipinge un corpetto sul busto, viola come la gonna, con
l'orlo cremisi a smerli. Il modello di Meshy l'aveva solo dalla vita in giù, e nell'infermeria la bambola sta a mezzo metro.

Uso: bambola_souvenir_corpetto.py <bambola_souvenir.glb di partenza> <glb nuovo>
Cambia solo l'immagine del colore dentro il GLB: forma, UV e altre texture restano uguali. Poi si reimporta con Godot, che riscrive
bambola_souvenir_Image_0.jpg e il suo .import. L'originale è assets_src/infermeria/meshy/bambola_souvenir_N.glb e quello ridotto
nella storia di git.
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

VIOLA = np.array([54, 36, 54.0])      # la mediana della gonna
CREMISI = np.array([112, 14, 48.0])   # le bordure
SCOLLO = 0.2335                       # m, sul modello alto 40 cm
BUSTO = (1524, 1917, 2053, 2135)      # le isole di UV del busto (davanti, fianchi, dietro)
GONNA = (2336, 2230, 1511, 3256, 3275, 1294)
TRIANGOLO_SCHIENA = 1335              # un triangolo della schiena che sta nell'isola della gonna


def main():
    b = open(sys.argv[1], "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    g = json.loads(b[20:20 + n])
    binario = b[20 + n + 8:]

    def dati(i):
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        t = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}[a["componentType"]]
        k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        return np.frombuffer(binario[o:o + a["count"] * k * np.dtype(t).itemsize], t).reshape(-1, k)

    p = g["meshes"][0]["primitives"][0]
    P, U = dati(p["attributes"]["POSITION"]), dati(p["attributes"]["TEXCOORD_0"])
    I = dati(p["indices"]).reshape(-1, 3)
    quale = next(k for k, i in enumerate(g["images"]) if i["name"] == "Image_0")
    v = g["bufferViews"][g["images"][quale]["bufferView"]]
    T = np.asarray(Image.open(io.BytesIO(binario[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])).convert("RGB")).astype(np.float32).copy()
    H = T.shape[0]

    # le isole di UV: i triangoli che si toccano per un vertice
    padre = list(range(len(P)))

    def radice(a):
        while padre[a] != a:
            padre[a] = padre[padre[a]]
            a = padre[a]
        return a
    for t in I:
        for k in (1, 2):
            padre[radice(t[k])] = radice(t[0])
    isola = np.array([radice(i) for i in I[:, 0]])
    grana = ndimage.gaussian_filter(np.random.default_rng(12).normal(0, 1, (H, H)), 0.7)
    grana /= grana.std()

    def zona(t):
        """I texel del triangolo [t] (con un bordo di 3), la loro posizione sul modello, e quali stanno proprio dentro."""
        x, y = (U[t][:, 0] % 1) * (H - 1), (U[t][:, 1] % 1) * (H - 1)
        den = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2])
        if x.max() - x.min() > H / 2 or y.max() - y.min() > H / 2 or abs(den) < 1e-9:
            return None
        s = (slice(int(max(0, y.min() - 4)), int(min(H - 1, y.max() + 4)) + 1), slice(int(max(0, x.min() - 4)), int(min(H - 1, x.max() + 4)) + 1))
        Y, X = np.mgrid[s]
        a = ((y[1] - y[2]) * (X - x[2]) + (x[2] - x[1]) * (Y - y[2])) / den
        c = ((y[2] - y[0]) * (X - x[2]) + (x[0] - x[2]) * (Y - y[2])) / den
        d = 1 - a - c
        e = 3.0 / max(1.0, np.sqrt(abs(den)))
        q = a[..., None] * P[t[0]] + c[..., None] * P[t[1]] + d[..., None] * P[t[2]]
        return s, q, (a >= -e) & (c >= -e) & (d >= -e), (a >= -1e-3) & (c >= -1e-3) & (d >= -1e-3)

    fatto = np.zeros((H, H), bool)
    for r in BUSTO:
        for t in I[isola == r]:
            z = zona(t)
            if z is None:
                continue
            s, q, m, dentro = z
            orlo = SCOLLO + 0.0009 * np.cos(q[..., 0] * 2 * np.pi / 0.0085)
            colore = np.where((q[..., 1] > orlo - 0.0052)[..., None], CREMISI, VIOLA) * (1 + 0.075 * grana[s])[..., None]
            sel = m & (q[..., 1] < orlo) & (dentro | ~fatto[s])
            T[s][sel] = colore[sel]
            fatto[s] |= dentro & (q[..., 1] < orlo)

    def copri(triangoli, dove):
        """Solo i texel ancora color pelle."""
        for t in triangoli:
            z = zona(t)
            if z is None:
                continue
            s, q, m, _ = z
            pelle = (T[s][..., 1] > T[s][..., 0] - 2) & (T[s].mean(-1) > 62)
            sel = m & dove(q) & pelle
            T[s][sel] = (VIOLA * (1 + 0.075 * grana[s])[..., None])[sel]
    copri(I[np.isin(isola, GONNA)], lambda q: (q[..., 1] > 0.182) & (q[..., 1] < 0.2) & (np.abs(q[..., 0]) < 0.034))
    copri(I[TRIANGOLO_SCHIENA:TRIANGOLO_SCHIENA + 1], lambda q: q[..., 1] < SCOLLO)

    nuova = io.BytesIO()
    Image.fromarray(np.clip(T, 0, 255).astype(np.uint8)).save(nuova, "JPEG", quality=93, subsampling=0)
    fuori = bytearray()
    for k, v in enumerate(g["bufferViews"]):
        pezzo = nuova.getvalue() if k == g["images"][quale]["bufferView"] else binario[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
        fuori += b"\0" * (-len(fuori) % 4)
        v["byteOffset"], v["byteLength"] = len(fuori), len(pezzo)
        fuori += pezzo
    fuori += b"\0" * (-len(fuori) % 4)
    g["buffers"][0]["byteLength"] = len(fuori)
    testo = json.dumps(g, separators=(",", ":"), ensure_ascii=False).encode()
    testo += b" " * (-len(testo) % 4)
    with open(sys.argv[2], "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(testo) + 8 + len(fuori)))
        f.write(struct.pack("<I4s", len(testo), b"JSON") + testo)
        f.write(struct.pack("<I4s", len(fuori), b"BIN\0") + bytes(fuori))


main()
