"""Il tronco della palma della sala. La riduzione di sala_palma.py (DECIMATE) se l'era mangiato: restava una lama a un metro da terra
sopra il vaso (collaudo del 25 dicembre). Qui si tolgono i resti e si rifà: anelli di plastica infilati uno nell'altro, come nelle
palme finte vere, dal terriccio dentro il vaso fin dentro la chioma. Anche il vaso è rifatto, tondo. Solo numpy, senza Blender.
Colore dei vertici: r = quanto pende, g = 1 tronco (o terriccio, se b = 1), b = vaso. UV del tronco: x giro, y anelli.
Uso: python tools/sala_palma_tronco.py [palma_sala.glb]   (dopo tools/blender/sala_palma.py)"""
import json
import math
import random
import struct
import sys

import numpy as np

P = sys.argv[1] if len(sys.argv) > 1 else "godot/assets/ambiente/sala/palma_sala.glb"
CT = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
LATI, ANELLO, SOTTO, CIMA = 16, 0.15, 0.46, 3.12


def leggi(p):
    b = open(p, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    o = 20 + n
    return j, b[o + 8:o + 8 + struct.unpack("<I", b[o:o + 4])[0]]


def dati(j, b, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    t, k = np.dtype(CT[a["componentType"]]), NC[a["type"]]
    o, s = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride", 0)
    if s and s != t.itemsize * k:
        return np.stack([np.frombuffer(b, t, k, o + s * q) for q in range(a["count"])])
    return np.frombuffer(b, t, a["count"] * k, o).reshape(-1, k)


def pende(p):
    return np.minimum(np.maximum(0.0, (p[:, 1] - 0.5) / 3.9) ** 1.6 + 0.35 * np.maximum(0.0, np.hypot(p[:, 0], p[:, 2]) - 0.35), 1.0)


def tronco():
    """Anelli svasati verso l'alto; il centro va dal mezzo del vaso all'attacco della chioma."""
    rng = random.Random(7)
    pos, nor, uv, tri = [], [], [], []
    n = int(round((CIMA - SOTTO) / ANELLO))
    for q in range(n):
        y0, y1 = SOTTO + q * ANELLO, SOTTO + (q + 1) * ANELLO
        t = q / (n - 1)
        raggio = (0.128 - 0.036 * min(1.0, t * 3.0) - 0.008 * t) * rng.uniform(0.97, 1.03)
        largo = raggio * rng.uniform(1.15, 1.22)
        giro, dx, dz = rng.uniform(0, math.tau), rng.uniform(-0.005, 0.005), rng.uniform(-0.005, 0.005)
        def centro(y):
            k = min(1.0, max(0.0, (y - SOTTO) / 2.4))
            k = k * k * (3 - 2 * k)
            return -0.095 * k + dx, -0.075 * k + dz
        # (la parete svasata, il labbro tondo, il bordo in piano che rientra: i raggi e le quote della sezione)
        sez = [(raggio, y0 - 0.012), (raggio * 1.04, y0 + ANELLO * 0.45), (largo, y1 - 0.016), (largo * 0.985, y1 - 0.004), (raggio * 0.80, y1 + 0.001)]
        base = len(pos)
        for s, (r, y) in enumerate(sez):
            a, b = sez[max(0, s - 1)], sez[min(len(sez) - 1, s + 1)]
            tr, ty = b[0] - a[0], b[1] - a[1]
            lung = math.hypot(tr, ty)
            nr, ny = ty / lung, -tr / lung
            cx, cz = centro(y)
            for i in range(LATI + 1):
                g = giro + i / LATI * math.tau
                # (non tondo perfetto: appena schiacciato, ogni anello a modo suo)
                rr = r * (1.0 + 0.02 * math.sin(2 * g + q))
                pos.append((cx + rr * math.cos(g), y, cz + rr * math.sin(g)))
                nor.append((nr * math.cos(g), ny, nr * math.sin(g)))
                uv.append((i / LATI * 2.0, q + min(1.0, max(0.0, (y - y0) / ANELLO)) * 0.999))
        for s in range(len(sez) - 1):
            for i in range(LATI):
                a = base + s * (LATI + 1) + i
                c = a + LATI + 1
                tri += [(a, c, a + 1), (a + 1, c, c + 1)]
    return (np.array(pos, np.float32), np.array(nor, np.float32), np.array(uv, np.float32), np.array(tri, np.uint32))


def vaso():
    """Il vaso di cemento: quaranta lati, il piede smussato e il labbro tondo; dentro, il terriccio appena bombato."""
    prof = [(0.0, 0.0), (0.385, 0.0), (0.402, 0.014), (0.516, 0.470), (0.522, 0.490), (0.558, 0.496), (0.574, 0.508), (0.580, 0.530),
            (0.578, 0.556), (0.566, 0.572), (0.545, 0.580), (0.522, 0.578), (0.504, 0.568), (0.494, 0.548), (0.484, 0.480)]
    terra = [(0.0, 0.520), (0.16, 0.518), (0.33, 0.509), (0.487, 0.494)]
    n = 40
    pos, nor, uv, col, tri = [], [], [], [], []

    def giro(sez, e_terra):
        base = len(pos)
        for s, (r, y) in enumerate(sez):
            a, b = sez[max(0, s - 1)], sez[min(len(sez) - 1, s + 1)]
            lung = math.hypot(b[0] - a[0], b[1] - a[1])
            nr, ny = (b[1] - a[1]) / lung, -(b[0] - a[0]) / lung
            if e_terra:
                nr, ny = -nr, -ny
            for i in range(n + 1):
                g = i / n * math.tau
                pos.append((r * math.cos(g), y, r * math.sin(g)))
                nor.append((nr * math.cos(g), ny, nr * math.sin(g)))
                uv.append((i / n * 3.0, y * 1.5 + r))
                col.append((0, 65535 if e_terra else 0, 65535, 65535))
        for s in range(len(sez) - 1):
            for i in range(n):
                q = base + s * (n + 1) + i
                c = q + n + 1
                if e_terra:
                    tri.extend([(q, q + 1, c), (q + 1, c + 1, c)])
                else:
                    tri.extend([(q, c, q + 1), (q + 1, c, c + 1)])
    giro(prof, False)
    giro(terra, True)
    return (np.array(pos, np.float32), np.array(nor, np.float32), np.array(uv, np.float32), np.array(col, np.uint16), np.array(tri, np.uint32))


def main():
    j, b = leggi(P)
    prim = j["meshes"][0]["primitives"]
    fuori = []
    for k, pr in enumerate(prim):
        p, n, u, c = (dati(j, b, pr["attributes"][x]).copy() for x in ("POSITION", "NORMAL", "TEXCOORD_0", "COLOR_0"))
        i = dati(j, b, pr["indices"]).reshape(-1, 3).astype(np.uint32)
        assert c.dtype == np.uint16
        if k == 0:
            i = i[p[i][:, :, 1].min(1) > 2.35]          # (via la lama rimasta sotto la chioma)
            usati, i = np.unique(i, return_inverse=True)
            i = i.reshape(-1, 3).astype(np.uint32)
            p, n, u, c = p[usati], n[usati], u[usati], c[usati]
            c[:, 1] = 0
            tp, tn, tu, ti = tronco()
            tc = np.zeros((len(tp), 4), np.uint16)
            tc[:, 0] = np.round(pende(tp.astype(np.float64)) * 65535)
            tc[:, 1] = 65535
            tc[:, 3] = 65535
            i = np.vstack([i, ti + len(p)])
            p, n, u, c = np.vstack([p, tp]), np.vstack([n, tn]), np.vstack([u, tu]), np.vstack([c, tc])
            print("chioma e tronco:", len(i), "triangoli, di cui tronco", len(ti))
        else:
            p, n, u, c, i = vaso()
            print("vaso:", len(i), "triangoli")
        fuori.append((p.astype(np.float32), n.astype(np.float32), u.astype(np.float32), c, i))
    buf, viste, acc = b"", [], []

    def metti(a, tipo, comp, target, norm=False, mm=False):
        nonlocal buf
        buf += b"\0" * (-len(buf) % 4)
        d = a.tobytes()
        viste.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(d), "target": target})
        buf += d
        x = {"bufferView": len(viste) - 1, "componentType": comp, "count": a.shape[0], "type": tipo}
        if norm:
            x["normalized"] = True
        if mm:
            x["min"], x["max"] = [float(v) for v in a.min(0)], [float(v) for v in a.max(0)]
        acc.append(x)
        return len(acc) - 1

    for pr, (p, n, u, c, i) in zip(prim, fuori):
        pr["attributes"] = {"POSITION": metti(p, "VEC3", 5126, 34962, mm=True), "NORMAL": metti(n, "VEC3", 5126, 34962),
                            "TEXCOORD_0": metti(u, "VEC2", 5126, 34962), "COLOR_0": metti(c, "VEC4", 5123, 34962, norm=True)}
        pr["indices"] = metti(i.reshape(-1, 1), "SCALAR", 5125, 34963)
    buf += b"\0" * (-len(buf) % 4)
    j["accessors"], j["bufferViews"], j["buffers"] = acc, viste, [{"byteLength": len(buf)}]
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    open(P, "wb").write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(t) + 8 + len(buf)) + struct.pack("<I4s", len(t), b"JSON") + t
                        + struct.pack("<I4s", len(buf), b"BIN\0") + buf)


if __name__ == "__main__":
    main()
