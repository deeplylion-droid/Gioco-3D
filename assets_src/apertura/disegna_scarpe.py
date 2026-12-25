"""Il disegno del comando «Infilati le scarpe»: due stivaletti arancioni e la freccia in giù, con la mano di
assets_src/schermo/disegna_icone.py. Uso: /home/user/tools/blender-venv/bin/python assets_src/apertura/disegna_scarpe.py"""
import os
import sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'schermo'))
import disegna_icone as d


def stivale(f, x, y, colore):
    p = [(x, y), (x + 0.17, y), (x + 0.17, y + 0.27), (x + 0.30, y + 0.31), (x + 0.34, y + 0.42), (x, y + 0.42), (x, y)]
    f.tratto(p, colore, spessore=24)
    f.pieno(p, colore)
    f.pieno(p, colore)


def infila_scarpe():
    f = d.Foglio(71)
    stivale(f, 0.10, 0.36, d.ARANCIO)
    stivale(f, 0.52, 0.48, d.ARANCIO)
    f.tratto([(0.66, 0.08), (0.66, 0.34)], d.TURCHESE)
    d.punta(f, (0.66, 0.08), (0.66, 0.36), d.TURCHESE)
    f.salva("infila_scarpe")


d.vivo(infila_scarpe)
