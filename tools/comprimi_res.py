#!/usr/bin/env python3
"""comprimi_res.py <file.res> [...]: comprime una risorsa binaria di Godot come farebbe ResourceSaver con FLAG_COMPRESS, senza aprire il motore.

Per i rimbalzi cotti (VoxelGIData): dal motore senza schermo i dati tornano vuoti, e con lo schermo finto ci vogliono minuti. Qui il contenuto
resta identico byte per byte (si rilegge e si confronta), cambia solo l'involucro: RSRC diventa RSCC, a blocchi zstd.
Uso: /home/user/tools/blender-venv/bin/python tools/comprimi_res.py godot/scenes/sala/gi/sala.res
"""
import struct
import sys

import zstandard

BLOCCO = 65536


def comprimi(d: bytes) -> bytes:
    n = len(d) // BLOCCO + 1
    c = zstandard.ZstdCompressor(level=19)
    pezzi = [c.compress(d[i * BLOCCO:(i + 1) * BLOCCO]) for i in range(n)]
    return b"RSCC" + struct.pack("<III", 2, BLOCCO, len(d)) + struct.pack("<%dI" % n, *map(len, pezzi)) + b"".join(pezzi) + b"RSCC"


def apri(d: bytes) -> bytes:
    modo, blocco, tutto = struct.unpack("<III", d[4:16])
    assert modo == 2
    n = tutto // blocco + 1
    misure = struct.unpack("<%dI" % n, d[16:16 + 4 * n])
    p, fuori, z = 16 + 4 * n, [], zstandard.ZstdDecompressor()
    for m in misure:
        fuori.append(z.decompress(d[p:p + m], max_output_size=blocco))
        p += m
    return b"".join(fuori)


for f in sys.argv[1:]:
    d = open(f, "rb").read()
    if d[:4] == b"RSCC":
        print(f, "è già compresso:", len(d))
        continue
    assert d[:4] == b"RSRC", f + ": non è una risorsa binaria"
    k = comprimi(d)
    assert apri(k) == d, f + ": riletto è diverso"
    open(f, "wb").write(k)
    print("%s: %d -> %d byte, contenuto identico" % (f, len(d), len(k)))
