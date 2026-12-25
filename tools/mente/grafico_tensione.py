#!/usr/bin/env python3
"""Il grafico della tensione minuto per minuto, da tests/partita_intera.gd. Uso: grafico_tensione.py tensione.csv uscita.svg"""
import csv, json, os, sys
qui = os.path.dirname(os.path.abspath(__file__)); G = os.path.join(qui, '..', '..', 'godot', 'assets')
R = list(csv.DictReader(open(sys.argv[1])))
Z = json.load(open(os.path.join(G, 'regia', 'curva.json')))['zone']
I = json.load(open(os.path.join(G, 'lei', 'incontri.json')))['incontri']
W, L, D, H, S, T = 1500, 60, 150, 190, 66, 120
X = lambda m: L + (W - L - D) * m / 110
o = []
def t(x, y, s, c='#666666', k=13, a='start', w=400, e=''): o.append(f'<text x="{x:.1f}" y="{y:.1f}" fill="{c}" font-size="{k}" text-anchor="{a}" font-weight="{w}" {e}>{s}</text>')
t(L, 34, 'La tensione di una partita da 110 minuti', '#191919', 22, w=600)
t(L, 58, 'Simulazione: tre giocatori finti, 40 partite l’uno. Linea: media. Fascia: 8 partite su 10. I secondi degli incontri scritti sono stime.', k=14)
nomi = [('attento', 'Attento: tace e si copre'), ('normale', 'Normale'), ('rumoroso', 'Rumoroso: corre e spruzza')]
for n, (tipo, titolo) in enumerate(nomi):
    y0 = T + n * (H + S); Y = lambda v: y0 + H * (1 - v / 10)
    r = [q for q in R if q['tipo'] == tipo]; m = [float(q['minuto']) for q in r]
    t(L, y0 - 12, titolo, '#191919', 15, w=600)
    for v in (0, 5, 10):
        o.append(f'<line x1="{L}" x2="{W-D}" y1="{Y(v):.1f}" y2="{Y(v):.1f}" stroke="#e6e6e6"/>'); t(L - 8, Y(v) + 4, v, a='end')
    su = ' '.join(f'{X(a):.1f},{Y(float(q["p90"])):.1f}' for a, q in zip(m, r)); giu = ' '.join(f'{X(a):.1f},{Y(float(q["p10"])):.1f}' for a, q in reversed(list(zip(m, r))))
    o.append(f'<polygon points="{su} {giu}" fill="#257de0" fill-opacity=".18"/>')
    pt = lambda k: ' '.join(f'{X(a):.1f},{Y(float(q[k])):.1f}' for a, q in zip(m, r))
    o.append(f'<polyline points="{pt("voluta")}" fill="none" stroke="#666666" stroke-width="1.5" stroke-dasharray="6 4"/>')
    o.append(f'<polyline points="{pt("media")}" fill="none" stroke="#257de0" stroke-width="2" stroke-linejoin="round"/>')
    if n == 0:
        t(W - D + 12, Y(9.3), 'la curva voluta', k=12); o.append(f'<line x1="{W-D+12}" x2="{W-D+52}" y1="{Y(8.6):.1f}" y2="{Y(8.6):.1f}" stroke="#666666" stroke-width="1.5" stroke-dasharray="6 4"/>')
        t(W - D + 12, Y(7.2), 'la partita, media', k=12); o.append(f'<line x1="{W-D+12}" x2="{W-D+52}" y1="{Y(6.5):.1f}" y2="{Y(6.5):.1f}" stroke="#257de0" stroke-width="2"/>')
    for q in I:
        if q['vista'] > 0: o.append(f'<line x1="{X(q["minuto"]):.1f}" x2="{X(q["minuto"]):.1f}" y1="{Y(0):.1f}" y2="{Y(0)+7:.1f}" stroke="#191919" stroke-width="2"/>')
y = T + 3 * (H + S) - S + 22
for v in range(0, 111, 10): t(X(v), y + 4, f'{v}′' if v else '0', a='middle')
ult = -99
for z, q in Z.items():
    x = X(sum(q['minuti']) / 2)
    if x - ult > 26: t(x, y + 24, z.replace('_', ' '), k=11, a='end', e=f'transform="rotate(-45 {x:.1f} {y+24:.1f})"'); ult = x
t(L, y + 118, 'Tacche nere: gli incontri scritti in cui la si vede. Solo rapide, fiume, pozze e acquari simulano la sua mente: altrove la linea ricopia la curva voluta, più gli incontri.', k=12)
A = y + 134
open(sys.argv[2], 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {A:.0f}" width="{W}" height="{A:.0f}" font-family="Inter,Helvetica,Arial,sans-serif"><rect width="100%" height="100%" fill="#fff"/>' + ''.join(o) + '</svg>')
