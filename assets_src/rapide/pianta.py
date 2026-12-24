"""La pianta delle rapide, una sola per tutti: la leggono la roccia (roccia.py), il gioco (scripts/rapide/pianta_rapide.gd) e
i test. Coordinate R: x est, z sud, y su; origine sulla soglia della porta nuova nel muro est del pianerottolo L1.
Mondo = (9.4 + x, -5.425 + y, 52.96 + z). Parte da labs/visione/rapide/rapide_lav/pianta.py; differenze, viste dal vivo:
- il bacino nord e' una laguna sola (70 cm d'acqua, e un fondo che non si vede sotto il traghetto): il tramonto ci si specchia
  dappertutto e «il pavimento e' lava» si capisce da solo. Li' il bagnato si misura in altezza: la sua mano arriva a 50 cm sopra
  il pelo (la riga del sale sui fianchi degli scogli); R3 e' tutto sotto la riga: si attraversa in fretta. Sulla spiaggia e nella
  gola si misura in pianta dal bordo della pozza (PRESA, BAGNATO);
- il canale del giro esce dal vulcano piu' a est e passa sotto H1 e sotto lo scoglio del bivio (prima tagliava la pozza B).
Uso: python3 assets_src/rapide/pianta.py   -> godot/assets/rapide/pianta.json"""
import json, math, os
C = (22.0, 11.0)
def pol(t, r): a = math.radians(t); return [round(C[0]+r*math.cos(a), 3), round(C[1]+r*math.sin(a), 3)]
SOLE = [43.4, 9.1]
# pozze profonde: centro, semiassi, pelo, fondo sotto il pelo
FONDE = {'A': {'c': pol(-113, 15.3), 'r': [2.4, 2.1], 'pelo': -0.95, 'fondo': 2.6},
         'B': {'c': pol(-68.5, 14.6), 'r': [4.4, 3.1], 'pelo': -1.15, 'fondo': 2.6},
         'D1': {'c': pol(-20, 13.6), 'r': [2.1, 2.1], 'pelo': -1.45, 'fondo': 2.4},
         'D2': {'c': pol(1, 16.9), 'r': [2.1, 2.1], 'pelo': -1.55, 'fondo': 2.4}}
# pozze della gola: centro, mezzo lato, pelo
PICC = {'S1': {'c': [35.3, 19.0], 'pelo': -1.35}, 'S2': {'c': [33.0, 21.8], 'pelo': -1.75},
        'S3': {'c': [28.7, 25.5], 'pelo': -2.3}, 'S4': {'c': [25.3, 26.7], 'pelo': -2.6}}
def s(n, p, y, r=1.1): return {'n': n, 'p': [round(p[0], 3), round(p[1], 3)], 'y': y, 'r': r}
CUBO = [s('R1', pol(-132, 14.6), 0.1, 0.95), s('R2', pol(-124, 13.0), 0.05, 0.9), s('R3', pol(-113, 12.45), -0.55, 1.05),
        s('R4', pol(-102, 13.0), -0.1, 0.92), s('R5', pol(-91.5, 14.6), -0.2, 1.05)]
F0 = s('F0', pol(-49.5, 14.6), -0.5, 1.6)
ALTA = [F0, s('H1', pol(-38, 11.6), 0.3, 1.0), s('H2', pol(-24, 10.3), 0.9, 1.0), s('H3', pol(-9, 10.2), 1.0, 1.05),
        s('H4', pol(6, 10.9), 0.5, 1.0), s('H5', pol(18, 12.7), -0.2, 1.05), s('F1', pol(25, 15.2), -0.9, 1.3)]
BASSA = [s('b1', pol(-33, 16.3), -0.7), s('b2', pol(-20, 17.4), -0.8), s('b3', pol(-9.5, 14.9), -0.85), s('b4', pol(1, 13.6), -0.9),
         s('b5', pol(14, 14.6), -0.9)]
GOLA = [s('F1', pol(25, 15.2), -0.9), s('g1', [35.3, 19.0], -1.2), s('g2', [33.0, 21.8], -1.5), s('gomito', [31.0, 24.2], -1.8),
        s('g3', [28.7, 25.5], -2.1), s('g4', [25.3, 26.7], -2.4), s('U', [21.6, 27.0], -2.7), s('G', [17.4, 25.2], -2.9)]
INGRESSO = [[0, 0, 0], [2.6, 0, 0], [2.6, 3.2, 0], [7.2, 3.2, 0.6]]
PEDANA = {'x': [6.8, 11.6], 'z': [-2.6, 4.8], 'y': 0.6}
# la corsa: dal gommone, un giro e quattro decimi nel gorgo, fuori sotto gli scogli, il salto, il fondo del nastro
corsa = [[17.4, 25.2, -2.6], [14.2, 21.6, -2.6], [13.4, 18.2, -2.6], [14.6, 14.4, -2.6]]
for i in range(0, 50): corsa.append(pol(180 + i*10, 4.2) + [-2.6])
corsa += [[26.6, 7.0, -2.6], [29.4, 4.6, -2.62], [33.2, 1.0, -2.65], [34.0, -2.2, -2.7], [33.7, -5.4, -2.75], [33.0, -7.6, -5.4], [31.6, -9.6, -5.9], [28.0, -10.05, -5.9]]
NASTRO = {'da': [28.0, -5.9, -10.05], 'a': [5.9, 3.6, -10.05]}
d = SOLE; f = F0['p']; L = math.dist(d, f)
agn = [round(d[0]+(f[0]-d[0])/L*2.5, 3), round(d[1]+(f[1]-d[1])/L*2.5, 3)]
out = {'C': C, 'SOLE': SOLE, 'FONDE': FONDE, 'PICC': PICC, 'CUBO': CUBO, 'ALTA': ALTA, 'BASSA': BASSA, 'GOLA': GOLA, 'INGRESSO': INGRESSO,
       'PEDANA': PEDANA, 'corsa': corsa, 'NASTRO': NASTRO, 'agnellino': agn, 'R_CIELO': 21.5, 'PRESA': 1.2, 'BAGNATO': 1.35,
       'laguna': {'soglia': -91.0, 'a': -0.95, 'b': -1.15, 'da': -164.0, 'fino': -43.0, 'mano': 0.5}}
qui = os.path.dirname(os.path.abspath(__file__))
if __name__ == '__main__':
    p = os.path.join(qui, '../../godot/assets/rapide/pianta.json'); json.dump(out, open(p, 'w'), indent=0)
    for a, b in list(zip(CUBO, CUBO[1:])) + list(zip(ALTA, ALTA[1:])):
        print(a['n'], b['n'], 'vuoto', round(math.dist(a['p'], b['p'])-a['r']-b['r'], 2), 'dislivello', round(b['y']-a['y'], 2))
    print('pedana-R1', round(CUBO[0]['p'][0]-CUBO[0]['r']-11.6, 2), 'corsa', round(sum(math.dist(a, b) for a, b in zip(corsa, corsa[1:])), 1))
