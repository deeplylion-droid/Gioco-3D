"""Lo scheletro nuovo del mostro-squalo A: dove stanno le giunture, le ossa, i loro assi.

Coordinate del modello in Blender: x di lato (+x la sua sinistra, "L"), -y avanti (il muso), z in alto, piedi a z = 0.
Il modello è scolpito in movimento (gamba L avanti, R dietro; braccio R alzato, L che pende; testa inclinata di 9 gradi): le
giunture stanno in mezzo alla carne, trovate con le linee di mezzo del volume (voxel.centra) e con gli artigli.

Ogni osso ha assi propri: Y lungo l'osso, X la cerniera (si piega girando attorno a X), Z = X x Y. Nelle ossa delle braccia, delle
gambe e delle dita un giro positivo attorno a X piega (gomito, ginocchio all'indietro, dita verso il palmo); nella schiena, nel
collo e nella testa X va verso la sua sinistra e un giro positivo abbassa il muso.
Le ossa della versione vecchia ci sono tutte con lo stesso nome (gli script di Godot le cercano): vedi VECCHIE.
"""
import numpy as np

V = lambda *a: np.array(a, float)
unit = lambda v: np.asarray(v, float) / np.linalg.norm(v)

VECCHIE = ['radice', 'bacino', 'spina', 'petto', 'collo', 'testa', 'mascella', 'bocca', 'mento_punta', 'coda1', 'coda2', 'coda3'] + \
    [f'{o}.{s}' for s in 'LR' for o in ('coscia', 'stinco', 'piede', 'clavicola', 'braccio', 'avambraccio', 'mano')]

# --- la testa: assi suoi (è inclinata: l'occhio destro sta 6 cm più su del sinistro)
OCCHIO = {'L': (V(.3736, -.8736, 1.6938), .0375), 'R': (V(-.0325, -.8818, 1.7581), .0365)}      # centro e raggio del bulbo: passa per la calotta scolpita e per l'anello della palpebra
ASSE_OCCHIO = {'L': unit(V(.945, -.292, -.120)), 'R': unit(V(-.932, -.327, .156))}              # dove guarda a riposo: perpendicolare all'anello della palpebra
TESTA_X = unit(V(.988, .018, -.158))                      # di lato (verso la sua sinistra)
TESTA_Z = unit(np.cross(TESTA_X, V(0, 1, 0)))             # in su
TESTA_Z = TESTA_Z if TESTA_Z[2] > 0 else -TESTA_Z
TESTA_Y = np.cross(TESTA_Z, TESTA_X)                      # indietro
ANGOLO_BOCCA = {'R': V(-.082, -.884, 1.638), 'L': V(.378, -.880, 1.581)}                         # gli angoli della bocca
# la cerniera della mascella: dietro gli angoli della bocca e un poco sotto (negli squali sta dietro l'occhio)
CERNIERA = V(.147, -.765, 1.575)

G = {
    # schiena: più vicina al dorso che alla pancia (la pancia si schiaccia, il dorso resta teso)
    'bacino': V(.030, .455, 1.045), 'lombare1': V(.036, .415, 1.200), 'lombare2': V(.044, .310, 1.375), 'spina': V(.054, .155, 1.520),
    'dorsale': V(.066, -.030, 1.620), 'petto': V(.078, -.215, 1.675), 'collo': V(.092, -.430, 1.690), 'collo2': V(.104, -.560, 1.680),
    'testa': V(.116, -.690, 1.665), 'muso': V(.150, -1.165, 1.640),
    'bocca': V(.14, -1.02, 1.50), 'bocca_avanti': V(.14, -1.22, 1.50), 'mento': V(.14, -1.05, 1.40), 'mento_avanti': V(.14, -1.20, 1.38),
    'mento_osso': V(.128, -1.045, 1.415),
    # coda: il peduncolo e i due lobi della pinna
    'coda1': V(.085, .640, 1.325), 'coda2': V(.135, .800, 1.300), 'coda3': V(.180, .905, 1.297), 'coda4': V(.236, .990, 1.302),
    'coda5': V(.292, 1.066, 1.318), 'coda6': V(.340, 1.126, 1.330), 'coda_fine': V(.400, 1.185, 1.345),
    'lobo_su1': V(.385, 1.165, 1.405), 'lobo_su2': V(.468, 1.240, 1.610), 'lobo_su_fine': V(.590, 1.362, 1.808),
    'lobo_giu1': V(.392, 1.172, 1.268), 'lobo_giu2': V(.462, 1.232, 1.135), 'lobo_giu_fine': V(.542, 1.288, 1.003),
    'pinnetta.L': V(.300, .865, 1.205), 'pinnetta_fine.L': V(.315, .930, 1.108), 'pinnetta.R': V(.072, .985, 1.205), 'pinnetta_fine.R': V(.112, 1.095, 1.066),
    # pinna dorsale
    'pinna1': V(.145, .350, 1.870), 'pinna2': V(.156, .420, 2.000), 'pinna3': V(.172, .485, 2.100), 'pinna_fine': V(.190, .550, 2.192),
    # gambe
    'anca.L': V(.225, .425, .905), 'ginocchio.L': V(.355, .248, .500), 'caviglia.L': V(.347, .388, .272), 'pianta.L': V(.418, .190, .052), 'dita_fine.L': V(.460, .050, .040),
    'anca.R': V(-.215, .440, .905), 'ginocchio.R': V(-.325, .330, .475), 'caviglia.R': V(-.130, .668, .300), 'pianta.R': V(-.245, .550, .055), 'dita_fine.R': V(-.310, .430, .042),
    # braccia
    'clavicola.L': V(.195, -.420, 1.575), 'spalla.L': V(.372, -.402, 1.462), 'gomito.L': V(.568, -.376, 1.022), 'polso.L': V(.662, -.822, .888),
    'clavicola.R': V(-.020, -.420, 1.640), 'spalla.R': V(-.245, -.392, 1.590), 'gomito.R': V(-.545, -.384, 1.240), 'polso.R': V(-.622, -.836, 1.325),
    'scapola.L': V(.300, -.300, 1.800), 'scapola_fine.L': V(.250, -.040, 1.790), 'scapola.R': V(-.130, -.300, 1.830), 'scapola_fine.R': V(-.095, -.040, 1.800),
}
# le dita: base, due nocche, attacco dell'artiglio, punta. Mano destra cinque dita, mano sinistra quattro (tre con l'artiglio e un
# moncone con l'artiglio spezzato); piede sinistro cinque, piede destro quattro (più uno sperone di fianco, che segue il piede)
DITA = {
    'pollice.R': [(-.522, -.962, 1.402), (-.444, -1.004, 1.395), (-.378, -1.046, 1.391), (-.342, -1.098, 1.377), (-.339, -1.150, 1.287)],
    'indice.R': [(-.546, -1.052, 1.535), (-.521, -1.128, 1.634), (-.518, -1.205, 1.654), (-.504, -1.268, 1.634), (-.472, -1.338, 1.569)],
    'medio.R': [(-.628, -1.064, 1.498), (-.659, -1.142, 1.552), (-.655, -1.226, 1.560), (-.636, -1.290, 1.533), (-.586, -1.360, 1.468)],
    'anulare.R': [(-.718, -1.075, 1.394), (-.725, -1.190, 1.396), (-.713, -1.262, 1.367), (-.694, -1.308, 1.312), (-.644, -1.344, 1.235)],
    'mignolo.R': [(-.752, -1.050, 1.308), (-.773, -1.125, 1.250), (-.757, -1.168, 1.204), (-.724, -1.196, 1.160), (-.647, -1.214, 1.097)],
    'indice.L': [(.712, -.995, .895), (.746, -1.085, .862), (.752, -1.155, .810), (.733, -1.194, .752), (.677, -1.180, .701)],
    'medio.L': [(.744, -.930, .792), (.759, -.972, .752), (.759, -.998, .706), (.755, -1.005, .672), (.713, -1.010, .565)],
    'anulare.L': [(.712, -.866, .768), (.722, -.862, .720), (.724, -.862, .682), (.717, -.866, .642), (.675, -.871, .555)],
    'moncone.L': [(.676, -.898, .772), (.660, -.906, .722), (.657, -.911, .684), (.660, -.913, .650), (.664, -.913, .612)],
}
DITA_PIEDE = {
    'dito1.L': [(.332, .205, .050), (.322, .118, .050), (.330, .094, .028)], 'dito2.L': [(.396, .165, .058), (.394, .066, .062), (.403, .020, .038)],
    'dito3.L': [(.456, .150, .056), (.492, .052, .052), (.511, .004, .021)], 'dito4.L': [(.508, .210, .050), (.556, .138, .041), (.581, .099, .014)],
    'dito5.L': [(.512, .366, .048), (.582, .360, .040), (.617, .335, .019)],
    'dito1.R': [(-.196, .545, .060), (-.196, .458, .062), (-.229, .436, .025)], 'dito2.R': [(-.268, .515, .062), (-.314, .430, .056), (-.350, .402, .020)],
    'dito3.R': [(-.318, .562, .060), (-.378, .528, .050), (-.413, .512, .025)], 'dito4.R': [(-.300, .735, .058), (-.372, .722, .052), (-.388, .711, .037)],
}


def _asse(y, x):
    """rotazione con Y = y e X il più vicino possibile a x"""
    y = unit(y); x = np.asarray(x, float); x = x - y * (x @ y); x = unit(x); return np.stack([x, y, np.cross(x, y)], 1)


def _costruisci():
    """[(nome, padre, testa, coda, assi 3x3, gruppo)]"""
    L = []; X = V(1, 0, 0)
    def osso(nome, padre, a, b, x=X, gruppo='', assi=None):
        a = G[a] if isinstance(a, str) else np.asarray(a, float); b = G[b] if isinstance(b, str) else np.asarray(b, float)
        L.append((nome, padre, a, b, _asse(b - a, x) if assi is None else assi, gruppo))
    # la radice: assi del mondo (Y indietro, come prima)
    L.append(('radice', None, V(0, 0, 0), V(0, .3, 0), np.eye(3), 'tronco'))
    for n, p, b in (('bacino', 'radice', 'lombare1'), ('lombare1', 'bacino', 'lombare2'), ('lombare2', 'lombare1', 'spina'), ('spina', 'lombare2', 'dorsale'),
                    ('dorsale', 'spina', 'petto'), ('petto', 'dorsale', 'collo')): osso(n, p, n, b, gruppo='tronco')
    osso('collo', 'petto', 'collo', 'collo2', gruppo='collo'); osso('collo2', 'collo', 'collo2', 'testa', gruppo='collo')
    osso('testa', 'collo2', 'testa', 'muso', TESTA_X, 'collo')
    # coda e pinne
    c = ['coda1', 'coda2', 'coda3', 'coda4', 'coda5', 'coda6', 'coda_fine']
    for i in range(6): osso(c[i], 'bacino' if i == 0 else c[i - 1], c[i], c[i + 1], gruppo='coda')
    osso('pinna_coda_su1', 'coda6', 'lobo_su1', 'lobo_su2', V(.6, -.7, 0), 'coda'); osso('pinna_coda_su2', 'pinna_coda_su1', 'lobo_su2', 'lobo_su_fine', V(.6, -.7, 0), 'coda')
    osso('pinna_coda_giu1', 'coda6', 'lobo_giu1', 'lobo_giu2', V(.6, -.7, 0), 'coda'); osso('pinna_coda_giu2', 'pinna_coda_giu1', 'lobo_giu2', 'lobo_giu_fine', V(.6, -.7, 0), 'coda')
    for s in 'LR': osso(f'pinnetta.{s}', 'coda2' if s == 'L' else 'coda3', f'pinnetta.{s}', f'pinnetta_fine.{s}', gruppo='coda')
    osso('pinna1', 'spina', 'pinna1', 'pinna2', gruppo='pinna'); osso('pinna2', 'pinna1', 'pinna2', 'pinna3', gruppo='pinna'); osso('pinna3', 'pinna2', 'pinna3', 'pinna_fine', gruppo='pinna')
    # braccia
    for s in 'LR':
        k = 1 if s == 'L' else -1; sp, go, po = G[f'spalla.{s}'], G[f'gomito.{s}'], G[f'polso.{s}']
        xg = unit(np.cross(go - sp, po - go))                       # la cerniera del gomito: perpendicolare al piano del braccio piegato
        g = f'braccio {s}'; osso(f'clavicola.{s}', 'petto', f'clavicola.{s}', sp, V(0, -1, 0), g)
        osso(f'scapola.{s}', 'petto', f'scapola.{s}', f'scapola_fine.{s}', V(k, 0, 0), g)
        osso(f'braccio.{s}', f'clavicola.{s}', sp, go, xg, g); osso(f'braccio_torce.{s}', f'braccio.{s}', sp + (go - sp) * .15, sp + (go - sp) * .6, xg, g)
        osso(f'avambraccio.{s}', f'braccio.{s}', go, po, xg, g)
        osso(f'avambraccio_torce.{s}', f'avambraccio.{s}', go + (po - go) * .45, go + (po - go) * .80, xg, g); osso(f'polso.{s}', f'avambraccio.{s}', po, po + (po - go) * .12, xg, g)
        # la mano: Y verso la nocca del medio, X di traverso nel palmo (piega verso il palmo)
        d = {n.split('.')[0]: np.array(p, float) for n, p in DITA.items() if n.endswith(s)}
        if s == 'R': trav = d['indice'][0] - d['mignolo'][0]; punta = (d['medio'][0] + d['anulare'][0]) / 2
        else: trav = d['indice'][0] - d['anulare'][0]; punta = d['medio'][0]
        palmo = palmo_di(s)
        xm = np.cross(punta - po, palmo); osso(f'mano.{s}', f'avambraccio.{s}', po, punta, xm, g)
        for n, p in d.items():
            f = f'{n}{{}}.{s}'; pp = [f'mano.{s}', f.format(1), f.format(2)]
            # la cerniera di ogni dito: perpendicolare al dito e al palmo, tutte con lo stesso verso (positivo = si chiude)
            for i in range(3):
                b = p[i + 1] if i < 2 else p[4]; piano = np.cross(p[2] - p[0], p[4] - p[2]); y = p[i + 1] - p[i]
                xd = unit(piano) if np.linalg.norm(piano) > 1e-4 else xm
                if xd @ np.cross(y, palmo) < 0: xd = -xd
                L.append((f.format(i + 1), pp[i], p[i], b, _asse(p[i + 1] - p[i], xd), f'mano {s}'))
        # aiuti: il deltoide sulla spalla, il gomito
        osso(f'deltoide.{s}', f'clavicola.{s}', sp, sp + (go - sp) * .35, xg, g); osso(f'gomito.{s}', f'braccio.{s}', go, go + unit(unit(go - sp) - unit(po - go)) * .13, xg, g)
    # gambe
    for s in 'LR':
        an, gi, ca, pi = (G[f'{n}.{s}'] for n in ('anca', 'ginocchio', 'caviglia', 'pianta')); xg = unit(np.cross(ca - gi, gi - an)); g = f'gamba {s}'
        if xg[0] < 0: xg = -xg
        osso(f'coscia.{s}', 'bacino', an, gi, xg, g); osso(f'coscia_torce.{s}', f'coscia.{s}', an + (gi - an) * .12, an + (gi - an) * .55, xg, g)
        osso(f'stinco.{s}', f'coscia.{s}', gi, ca, xg, g); osso(f'stinco_torce.{s}', f'stinco.{s}', gi + (ca - gi) * .55, ca, xg, g)
        osso(f'piede.{s}', f'stinco.{s}', ca, pi, xg * V(1, 1, 0), g); osso(f'dita.{s}', f'piede.{s}', pi, f'dita_fine.{s}', xg * V(1, 1, 0), g)
        for n, p in DITA_PIEDE.items():
            if n.endswith(s):
                p = np.array(p); y = p[1] - p[0]; osso(n, f'dita.{s}' if n[4] in '1234' and not (s == 'R' and n[4] == '4') else f'piede.{s}', p[0], p[2], np.cross(y, V(0, 0, -1)), f'piede {s}', _asse(y, np.cross(y, V(0, 0, -1))))
        osso(f'caviglia.{s}', f'stinco.{s}', ca, ca + unit(ca - gi) * .06, xg * V(1, 1, 0), g)
        osso(f'ginocchio.{s}', f'coscia.{s}', gi, gi + unit(unit(gi - an) - unit(ca - gi)) * .13, xg, g)
        osso(f'gluteo.{s}', 'bacino', an, an + V(.10 * (1 if s == 'L' else -1), .16, .02), gruppo=g)
    _muso(L, osso); _molli(L, osso)
    return L


C_MUSO = V(.147, -.80, 1.60)            # il centro del muso (lo stesso di bocca.C)
t2m = lambda x, y, z: C_MUSO + x * TESTA_X + y * TESTA_Y + z * TESTA_Z          # dalle coordinate della testa (di lato, indietro, su) a quelle del modello
# i solchi delle branchie (il taglio vero e proprio), dal muso verso la spalla: punti sulla pelle, dall'alto in basso
SOLCHI = {
    'R': [[(-.141, -.732, 1.697), (-.153, -.732, 1.653), (-.160, -.732, 1.594), (-.159, -.735, 1.554), (-.155, -.739, 1.518)],
          [(-.149, -.693, 1.703), (-.163, -.694, 1.653), (-.172, -.695, 1.594), (-.175, -.694, 1.536), (-.176, -.693, 1.498)],
          [(-.160, -.652, 1.703), (-.169, -.657, 1.653), (-.175, -.657, 1.594), (-.172, -.655, 1.527), (-.176, -.646, 1.478)],
          [(-.168, -.607, 1.711), (-.179, -.612, 1.647), (-.180, -.616, 1.580), (-.180, -.617, 1.518), (-.183, -.605, 1.451)],
          [(-.188, -.560, 1.691), (-.192, -.577, 1.630), (-.191, -.585, 1.565), (-.188, -.583, 1.513), (-.194, -.564, 1.454)]],
    'L': [[(.429, -.749, 1.636), (.427, -.739, 1.585), (.410, -.740, 1.539), (.387, -.750, 1.499), (.366, -.770, 1.466)],
          [(.436, -.698, 1.660), (.434, -.699, 1.596), (.402, -.701, 1.523), (.373, -.721, 1.470), (.343, -.752, 1.425)],
          [(.450, -.667, 1.615), (.432, -.662, 1.559), (.407, -.667, 1.502), (.373, -.690, 1.446), (.324, -.733, 1.392)],
          [(.450, -.642, 1.649), (.442, -.636, 1.579), (.417, -.637, 1.502), (.383, -.647, 1.446), (.368, -.666, 1.411)],
          [(.460, -.601, 1.615), (.442, -.600, 1.552), (.420, -.605, 1.485), (.394, -.615, 1.435), (.364, -.637, 1.391)]]}
LEMBO = .030                            # quanto è largo il lembo davanti a ogni solco (m): dalla cerniera al bordo libero


def lembo(s, i):
    """la cerniera del lembo i: la linea del solco spostata in avanti di LEMBO e un poco dentro la carne; (cima, fondo)"""
    p = np.array(SOLCHI[s][i]); k = 1 if s == 'L' else -1; q = p - TESTA_Y * LEMBO - TESTA_X * k * .010; return q[0], q[-1]


LINGUA_OSSA = [(.030, -.082), (-.020, -.079), (-.062, -.0765), (-.103, -.074), (-.143, -.072)]        # (indietro, su) in coordinate della testa


def _muso(L, osso):
    """le ossa del muso: mascella, mascella di sopra, gengiva, labbra, angoli, guance, narici, occhi, palpebre, lingua, gola, branchie"""
    m = 'muso'; X = TESTA_X
    osso('mascella', 'testa', CERNIERA, 'mento_osso', X, m)
    osso('mascella_sopra', 'testa', t2m(0, -.015, .005), t2m(0, -.270, -.025), X, m)
    osso('gengiva', 'testa', t2m(0, -.250, -.012), t2m(0, -.300, -.035), X, m)
    osso('muso', 'testa', t2m(.01, -.115, .075), t2m(.012, -.365, .045), X, m)
    osso('bocca', 'testa', 'bocca', 'bocca_avanti', V(1, 0, 0), m); osso('mento_punta', 'mascella', 'mento', 'mento_avanti', V(1, 0, 0), m)
    for n, x, y, z in (('C', 0, -.325, -.022), ('L', .118, -.265, -.012), ('R', -.112, -.262, -.006)): osso(f'labbro_su.{n}', 'muso', t2m(x, y, z), t2m(x * 1.25, y - .035, z), X, m)
    for n, x, y, z in (('C', -.005, -.272, -.158), ('L', .125, -.205, -.100), ('R', -.135, -.200, -.105)): osso(f'labbro_giu.{n}', 'mascella', t2m(x, y, z), t2m(x * 1.25, y - .035, z), X, m)
    for s in 'LR':
        k = 1 if s == 'L' else -1; a = ANGOLO_BOCCA[s]; c, R = OCCHIO[s]
        osso(f'angolo.{s}', 'testa', a, a + TESTA_Y * .04 + TESTA_X * k * .02, X, m); g = a + TESTA_Y * .055 + TESTA_X * k * .012 - TESTA_Z * .035; osso(f'guancia.{s}', 'testa', g, g + TESTA_Y * .04 - TESTA_Z * .03, X, m)
        n = V(.274, -1.035, 1.690) if s == 'L' else V(.043, -1.040, 1.716); osso(f'narice.{s}', 'muso', n, n + TESTA_X * k * .02 - TESTA_Y * .012, TESTA_Z, m)
        # l'occhio: Y verso dove guarda, X in avanti (verso il muso): un giro attorno a X lo alza o lo abbassa, attorno a Z lo gira
        y = ASSE_OCCHIO[s]; osso(f'occhio.{s}', 'testa', c, c + y * R, -TESTA_Y, m)
        osso(f'palpebra_su.{s}', 'testa', c, c + unit(y + TESTA_Z * .8) * R * 1.15, -TESTA_Y, m); osso(f'palpebra_giu.{s}', 'testa', c, c + unit(y - TESTA_Z * .8) * R * 1.15, -TESTA_Y, m)
    # la lingua: quattro ossa dalla cerniera alla punta, figlie della mascella (la radice, dietro, sta attaccata al pavimento della bocca)
    p = [t2m(0, y, z) for y, z in LINGUA_OSSA]
    for i in range(4): osso(f'lingua{i + 1}', 'mascella' if i == 0 else f'lingua{i}', p[i], p[i + 1], X, m)
    osso('gola', 'testa', t2m(-.02, .055, -.215), t2m(-.02, -.030, -.235), X, m)
    for s in 'LR':
        for i in range(5): su, gi = lembo(s, i); osso(f'branchia{i + 1}.{s}', 'collo2', su, gi, TESTA_Y, 'branchie')


def _molli(L, osso):
    """le masse che ballano: pancia, petto, fianchi, gorgia, cosce"""
    g = 'molli'; osso('pancia', 'lombare2', V(.05, .08, 1.02), V(.05, -.02, .93), gruppo=g); osso('pancia_giu', 'bacino', V(.03, .27, .66), V(.03, .27, .54), gruppo=g); osso('petto_molle', 'petto', V(.08, -.27, 1.28), V(.08, -.30, 1.18), gruppo=g); osso('gorgia', 'collo', V(.10, -.52, 1.32), V(.10, -.56, 1.24), gruppo=g)
    for s, x in (('L', 1), ('R', -1)):
        osso(f'fianco.{s}', 'lombare2', V(.05 + x * .30, .16, 1.33), V(.05 + x * .40, .16, 1.25), gruppo=g)
        a = G[f'anca.{s}'] * .55 + G[f'ginocchio.{s}'] * .45 + V(x * .06, -.02, 0); osso(f'coscia_molle.{s}', f'coscia.{s}', a, a + V(x * .06, -.03, -.03), gruppo=g)


def palmo_di(s):
    """la normale del palmo (verso dove si chiudono le dita)"""
    d = {n.split('.')[0]: np.array(p, float) for n, p in DITA.items() if n.endswith(s)}; po = G[f'polso.{s}']
    if s == 'R': n = np.cross(d['indice'][0] - d['mignolo'][0], d['medio'][0] - po)
    else: n = np.cross(d['indice'][0] - d['anulare'][0], d['medio'][0] - po)
    n = unit(n); verso = sum(p[4] - p[1] for p in d.values()); return n if n @ verso > 0 else -n


if __name__ == '__main__':
    L = _costruisci(); print(len(L), 'ossa')
    for n, p, a, b, R, g in L: print(f'{n:22s} {str(p):20s} {g:12s} testa {a.round(3)} lungo {np.linalg.norm(b - a):.3f}')
