"""I gesti di lei (libreria «gesti»: godot/assets/models/medusa/medusa_gesti.res), sulla macchina di medusa_inseguimento.py.

Ogni gesto è una fila di pose chiave (corpo, testa, polsi o polpastrello, mani, dita) con i suoi tempi; fra una e l'altra si va in curva,
e le parti non arrivano insieme: prima la testa, poi la destra, la sinistra 0,12 s dopo. Oltre alle ossa escono le curve di
palpebra e sorriso (le legge CorpoLei) e i segni coi tempi, che finiscono anche in godot/assets/lei/gesti.json.

Famiglia BORDO: la posa «affacciata». Origine del modello come quella; pelo dell'acqua a 0,88, bordo a 0,93, fra 1,95 e 2,30 m davanti.
Famiglia PRESA: dritta davanti a te; dove sta la tua testa lo dice «occhi» in gesti.json (spazio di Godot: y in alto, z davanti a lei).
Il busto è sempre coperto da braccia, acqua o nastri: è una bambola, e tenera; mai in posa.

Uso: flock -o /home/user/tools/render.lock /home/user/tools/blender-venv/bin/python tools/blender/medusa_gesti.py [--solo nome,nome]
poi: godot --headless --path godot --script res://tools/medusa_inseguimento_libreria.gd -- gesti.json res://assets/models/medusa/medusa_gesti.res
"""
import json
import math
import os
import sys

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import medusa_inseguimento as M  # noqa: E402
from medusa_inseguimento import Matrix, Quaternion, Vector, applica, busto, campiona, gira_mano, ruota, sposta, testa  # noqa: E402

M.USCITA = os.path.join(M.BUILD, 'gesti.json')
SEGNI = os.path.join(M.RADICE, 'godot', 'assets', 'lei', 'gesti.json')
DITA = ('pollice', 'indice', 'medio', 'anulare', 'mignolo')

# quanto si piega ogni falange oltre il riposo (il riposo ha già 28 gradi): pollice, indice, medio, anulare, mignolo
MANI = {
    'tesa': (-14, -27, -27, -27, -27),
    'morbida': (-6, -20, -17, -14, -11),
    'posata': (-10, -24, -23, -22, -21),
    'raccolta': (4, 2, 6, 9, 12),
    'pugno': (26, 34, 38, 40, 42),
    'indice': (22, -27, 34, 38, 40),
    'due_dita': (24, -26, -26, 36, 40),
    'pizzico': (6, 0, 4, 14, 20),
    'conca': (-4, -8, -8, -8, -6),
}


def su(k):
    """Parte e arriva piano."""
    k = min(max(k, 0.0), 1.0)
    return k * k * (3 - 2 * k)


def scatto(k):
    """Un gesto solo: subito, e si posa."""
    k = min(max(k, 0.0), 1.0)
    return 1 - (1 - k) ** 3


def cade(k):
    k = min(max(k, 0.0), 1.0)
    return k ** 2.4


def oltre(k):
    """Arriva, passa di poco e torna: il peso."""
    k = min(max(k, 0.0), 1.0)
    return 1 + 1.9 * (k - 1) ** 3 + 0.9 * (k - 1) ** 2


CURVE = {'su': su, 'scatto': scatto, 'cade': cade, 'oltre': oltre, 'dritto': lambda k: min(max(k, 0.0), 1.0)}


def traccia(t, punti):
    """[(tempo, valore, curva)]: numeri o tuple; la curva è quella con cui si ARRIVA a quel punto."""
    if t <= punti[0][0]:
        return punti[0][1]
    for a, b in zip(punti, punti[1:]):
        if t <= b[0]:
            k = CURVE[b[2] if len(b) > 2 else 'su']((t - a[0]) / max(b[0] - a[0], 1e-6))
            if isinstance(a[1], tuple):
                return tuple(x + (y - x) * k for x, y in zip(a[1], b[1]))
            return a[1] + (b[1] - a[1]) * k
    return punti[-1][1]


def tratto(t, punti):
    """Come traccia, ma ritorna i due valori e quanto si è fra l'uno e l'altro (per le mani: si gira, non si mescola)."""
    if t <= punti[0][0]:
        return punti[0][1], punti[0][1], 0.0
    for a, b in zip(punti, punti[1:]):
        if t <= b[0]:
            return a[1], b[1], CURVE[b[2] if len(b) > 2 else 'su']((t - a[0]) / max(b[0] - a[0], 1e-6))
    return punti[-1][1], punti[-1][1], 0.0


def dita_base(arm, come, suf, posa_dita):
    """Le rotazioni delle quindici falangi per una mano di MANI, una tupla di cinque, o 'base' (quelle della posa di partenza)."""
    if come == 'base':
        return {f'{d}_{f}{suf}': posa_dita[f'{d}_{f}{suf}'].to_quaternion() for d in DITA for f in (1, 2, 3)}
    g = MANI[come] if isinstance(come, str) else come
    return {f'{d}_{f}{suf}': Quaternion((1, 0, 0), -math.radians(g[i] * (0.8 if f == 1 and g[i] > 0 else 1.0)))
            for i, d in enumerate(DITA) for f in (1, 2, 3)}


def metti_dita(arm, suf, a, b, k, posa_dita, onda=0.0):
    A, B = dita_base(arm, a, suf, posa_dita), dita_base(arm, b, suf, posa_dita)
    for i, d in enumerate(DITA):
        kk = su(min(max(k * 1.25 - 0.06 * i, 0.0), 1.0))         # le dita arrivano una dopo l'altra
        for f in (1, 2, 3):
            n = f'{d}_{f}{suf}'
            q0, q1 = A[n], B[n]
            if q0.dot(q1) < 0:
                q1 = -q1
            q = q0.slerp(q1, kk) @ Quaternion((1, 0, 0), math.radians(onda * math.sin(i * 1.3)))
            arm.pose.bones[n].matrix_basis = q.to_matrix().to_4x4()


def mano(arm, suf, spec, t, posa_dita):
    """spec: polso [(t, (x, y, z), curva)] nel mondo (Blender: -y davanti) oppure punta (il polpastrello dell'indice), verso [(t, (dita, dorso))],
    dita [(t, nome)], gomito (dalla spalla)."""
    s = 1 if suf == '.L' else -1
    (d0, z0), (d1, z1), k = tratto(t, spec['verso'])
    d, z = gira_mano(d0, z0, d1, z1, k)
    gom = traccia(t, spec['gomito']) if isinstance(spec['gomito'], list) else spec['gomito']
    a, b, kd = tratto(t, spec['dita'])
    spalla = arm.pose.bones['braccio' + suf].head.copy()
    polo = spalla + Vector((s * gom[0], gom[1], gom[2]))
    inv = arm.matrix_world.inverted()
    metti_dita(arm, suf, a, b, kd, posa_dita, spec.get('onda', lambda t: 0.0)(t))
    if 'segue' in spec:
        # il polso va da solo, ma fra «fra» il polpastrello segue un percorso: si trova il polso che ce lo porta
        def verso_punta(tt):
            p = Vector(spec['segue'](tt))
            w = p - d * 0.34
            for _ in range(3):
                M.POSE.posa_braccio(arm, suf, inv @ w, polo, d, z)
                w += p - arm.matrix_world @ arm.pose.bones[f'indice_3{suf}'].tail
            return w
        puliti = [q for q in spec['polso'] if q[1] is not None]
        t0, t1 = [q[0] for q in spec['polso'] if q[1] is None][0], [q[0] for q in spec['polso'] if q[1] is None][-1]
        if t0 <= t <= t1:
            w = verso_punta(t)
        elif spec['fra'][0] < t < t0:
            w = Vector(traccia(spec['fra'][0], puliti)).lerp(verso_punta(t0), su((t - spec['fra'][0]) / (t0 - spec['fra'][0])))
        elif t1 < t < spec['fra'][1]:
            w = verso_punta(t1).lerp(Vector([q for q in puliti if q[0] >= spec['fra'][1]][0][1]), su((t - t1) / ([q for q in puliti if q[0] >= spec['fra'][1]][0][0] - t1)))
        elif t >= spec['fra'][1] and t < [q for q in puliti if q[0] >= spec['fra'][1]][0][0]:
            b = [q for q in puliti if q[0] >= spec['fra'][1]][0]
            w = verso_punta(t1).lerp(Vector(b[1]), su((t - t1) / (b[0] - t1)))
        else:
            w = Vector(traccia(t, puliti))
        M.POSE.posa_braccio(arm, suf, inv @ w, polo, d, z)
    elif 'punta' in spec:
        p = spec['punta'](t) if callable(spec['punta']) else traccia(t, spec['punta'])
        w = Vector(p) - d * 0.34
        for _ in range(3):
            M.POSE.posa_braccio(arm, suf, inv @ w, polo, d, z)
            e = Vector(p) - arm.matrix_world @ arm.pose.bones[f'indice_3{suf}'].tail
            w += e
        M.POSE.posa_braccio(arm, suf, inv @ w, polo, d, z)
    else:
        w = spec['polso'](t) if callable(spec['polso']) else traccia(t, spec['polso'])
        M.POSE.posa_braccio(arm, suf, inv @ Vector(w), polo, d, z)


# due tentacoli grossi (nella posa «affacciata» stavano dietro, sott'acqua) la avvolgono sotto le braccia, uno sopra l'altro, come un bambino
# nell'asciugamano: il busto è coperto in tutte le pose del bordo. Punti nello spazio dell'osso del petto (x di lato, y in su, z davanti).
NASTRI = (('tentacolo_03', 1.0, ((0.40, -0.62, -0.02), (0.37, -0.30, 0.02), (0.31, -0.08, 0.17), (0.19, -0.01, 0.262), (-0.19, 0.02, 0.262), (-0.32, 0.03, 0.14), (-0.36, 0.04, -0.02),
                                (-0.22, 0.05, -0.22), (0.18, 0.07, -0.23), (0.36, 0.08, -0.04), (0.33, 0.07, 0.14), (0.20, 0.05, 0.30), (0.0, 0.0, 0.33), (-0.1, -0.12, 0.33), (-0.12, -0.9, 0.30))),
          ('tentacolo_04', -1.0, ((0.42, -0.55, -0.04), (0.39, -0.20, 0.00), (0.33, 0.06, 0.13), (0.19, 0.145, 0.235), (-0.19, 0.165, 0.230), (-0.32, 0.17, 0.11), (-0.35, 0.18, -0.03),
                                 (-0.20, 0.19, -0.19), (0.18, 0.18, -0.20), (0.36, 0.16, -0.04), (0.34, 0.14, 0.12), (0.22, 0.12, 0.27), (0.05, 0.06, 0.31), (0.0, -0.10, 0.33), (0.0, -0.9, 0.30))))


def nastri_sul_petto(arm):
    B = arm.pose.bones['petto'].matrix
    asse = B.to_3x3()
    # quale lato del petto è +x: la spalla sinistra
    verso = 1.0 if (B.inverted() @ arm.pose.bones['braccio.L'].head).x > 0 else -1.0
    for radice, lato, punti in NASTRI:
        ossa = M._catena(arm, radice)
        testa_ = arm.pose.bones[ossa[0]].head.copy()
        pista = [testa_]
        for x, y, z in punti:
            alto = 0.075 if -0.2 < y < 0.25 else 0.0        # fin sotto le clavicole
            pista.append(B @ Vector((x * lato * verso, y + alto, z * (1.16 if z > 0.1 else 1.0) + (0.012 if z > 0.1 else 0.0))))
        P, S = M._polilinea(pista)
        da, h = 0, testa_
        for n in ossa:
            pb = arm.pose.bones[n]
            L = arm.data.bones[n].length
            q, i, _ = M._sulla_polilinea([h] + P[da + 1:], [0.0] + S[da + 1:], 0, L)
            if q is None:
                q = h + Vector((0, 0, -L))
                i = 0
            d = (q - h).normalized()
            R = (arm.pose.bones[n].parent.matrix @ arm.data.bones[n].parent.matrix_local.inverted() @ arm.data.bones[n].matrix_local).to_3x3().normalized()
            m = (R.col[1].normalized().rotation_difference(d).to_matrix() @ R).to_4x4()
            m.translation = h
            pb.matrix = m
            M.aggiorna()
            da, h = da + i, pb.tail.copy()


class Gesto:
    def __init__(self, durata, ciclo=False, famiglia='bordo', corpo=None, viso=None, sposta=None, destra=None, sinistra=None, palpebra=None,
                 sorriso=None, segni=None, occhi=None, occhio_a=None):
        self.occhio_a = occhio_a             # [(t, punto)]: dove va l'occhio di lei; il corpo si sposta quanto serve
        self.durata, self.ciclo, self.famiglia = durata, ciclo, famiglia
        self.corpo, self.viso, self.sposta = corpo or [(0, (0.0, 0.0, 0.0))], viso or [(0, (0.0, 0.0, 0.0))], sposta or [(0, (0.0, 0.0, 0.0))]
        self.mani = {'.R': destra, '.L': sinistra}
        self.palpebra, self.sorriso, self.segni, self.occhi = palpebra, sorriso, segni or {}, occhi

    def posa(self, arm, C, Z, t):
        if self.famiglia == 'bordo':
            p = campiona(C, 'affacciata', t)
            applica(arm, p)
        else:
            p = M.base(C, campiona(C, 'insegue', 0.0), campiona(C, 'fluttua', t), campiona(C, 'insegue', 0.0))
            applica(arm, p)
            Z.leggi()
        polsi = {s: arm.matrix_world @ arm.pose.bones['mano' + s].matrix for s in ('.L', '.R')}
        gomiti = {s: arm.pose.bones['avambraccio' + s].head - arm.pose.bones['braccio' + s].head for s in ('.L', '.R')}
        sposta(arm, traccia(t, self.sposta))
        busto(arm, *traccia(t, self.corpo))
        v = traccia(t, self.viso)
        testa(arm, su=v[0], giro=v[1], piega=v[2])
        if self.occhio_a:
            sposta(arm, Vector(traccia(t, self.occhio_a)) - arm.matrix_world @ arm.pose.bones['occhio'].head)
        for s, spec in self.mani.items():
            if spec is None:                 # la mano resta dov'era (sul bordo), il braccio la segue
                m = polsi[s]
                M.POSE.posa_braccio(arm, s, arm.matrix_world.inverted() @ m.translation, arm.pose.bones['braccio' + s].head + gomiti[s],
                                    m.to_3x3().col[1], m.to_3x3().col[2])
            else:
                mano(arm, s, spec, t, p)
        if self.famiglia == 'bordo':
            nastri_sul_petto(arm)
        else:
            Z.segui()


# ------------------------------------------------------------------------------------------------ dove stanno le cose (famiglia BORDO)
PELO, BORDO = 0.88, 0.93
GRIP = {'.R': ((-0.10, -0.995, 0.0), (0.0, 0.0, 1.0)), '.L': ((0.10, -0.995, 0.0), (0.0, 0.0, 1.0))}
POLSO = {'.R': (-0.60, -1.80, 1.036), '.L': (0.60, -1.80, 1.036)}
GOM = (0.62, 0.12, -0.05)                       # il gomito largo, com'è nella posa affacciata


def sp(s, x, y, z):
    """Un punto o una direzione dalla parte della mano s (x verso l'esterno)."""
    return ((1 if s == '.L' else -1) * x, y, z)


def sul_viso(s, dentro=0.0):
    return sp(s, 0.115 - dentro, -1.935, 1.385), (sp(s, -0.20, -0.02, 1.0), (0.0, -1.0, 0.12))


def copre(s, a, b, via=None, t_via=None):
    """La mano va dal bordo all'occhio fra a e b (passa davanti al petto); via: dove va dopo."""
    p, v = sul_viso(s)
    m = (a + b) / 2
    polso = [(0, POLSO[s]), (a, POLSO[s]), (m, sp(s, 0.36, -1.88, 1.22), 'su'), (b, p, 'scatto')]
    verso = [(0, GRIP[s]), (a, GRIP[s]), (b, v, 'su')]
    dita = [(0, 'base'), (a, 'base'), (m, 'morbida'), (b, 'posata')]
    return {'polso': polso, 'verso': verso, 'dita': dita, 'gomito': [(0, GOM), (a, GOM), (b, (0.16, -0.30, -0.75))]}


# ------------------------------------------------------------------------------------------------ i gesti
GESTI = {}

# --- la posa di sempre alla vasca, coi nastri incrociati sul petto (MedusaAffacciata la mette al posto di quella del GLB)
GESTI['affacciata'] = Gesto(4.0, True)

# --- esce fino alle spalle: prima i capelli, poi una mano, poi l'altra; il viso resta basso, e l'occhio è l'ultima cosa che sale
def _esce(s, a, b):
    sotto = sp(s, 0.42, -1.52, 0.50)
    return {'polso': [(0, sotto), (a, sotto), ((a + b) / 2, sp(s, 0.58, -1.62, 1.30), 'su'), (b, POLSO[s], 'cade')],
            'verso': [(0, (sp(s, 0.1, -0.4, 0.9), (0, 0.9, 0.4))), (a, (sp(s, 0.1, -0.4, 0.9), (0, 0.9, 0.4))), ((a + b) / 2, (sp(s, 0.0, -0.75, 0.65), (0, 0.65, 0.75))), (b, GRIP[s], 'cade')],
            'dita': [(0, 'raccolta'), (a, 'raccolta'), ((a + b) / 2, 'tesa'), (b, 'posata'), (b + 0.28, 'base')], 'gomito': GOM}


GESTI['affiora'] = Gesto(2.0, viso=[(0, (-34.0, 0.0, 0.0)), (0.95, (-31.0, 0.0, 0.0)), (1.50, (3.0, 0.0, 0.0)), (1.95, (0.0, 0.0, 0.0))],
                         corpo=[(0, (9.0, 0.0, 0.0)), (0.62, (9.0, 3.0, 0.0)), (0.80, (5.0, 3.0, 0.0)), (1.3, (0.0, 0.0, 0.0))],
                         sposta=[(0, (0.0, 0.10, -0.14)), (0.9, (0.0, 0.06, -0.10)), (1.6, (0.0, 0.0, 0.0))],
                         destra=_esce('.R', 0.28, 0.72), sinistra=_esce('.L', 0.42, 0.88),
                         palpebra=[(0, 0.75), (1.05, 0.75), (1.5, 0.0)], segni={'mano_destra': 0.72, 'mano_sinistra': 0.88, 'occhio': 1.30})

# --- si copre l'occhio (conta), sbircia fra le dita, scivola sotto
GESTI['si_copre'] = Gesto(1.0, viso=[(0, (0.0, 0.0, 0.0)), (0.30, (3.0, 0.0, 0.0)), (0.80, (-10.0, 0.0, 0.0))],
                          corpo=[(0, (0.0, 0.0, 0.0)), (0.80, (-5.0, 0.0, 0.0))], destra=copre('.R', 0.12, 0.56), sinistra=copre('.L', 0.24, 0.70),
                          palpebra=[(0, 0.0), (0.40, 0.0), (0.62, 1.0)], segni={'coperto': 0.70})


def _coperta(s, dentro=0.0, sbircia=0.0):
    p, v = sul_viso(s, dentro)
    q = sp(s, 0.115 + sbircia, -1.935, 1.385)
    return p, v, q


def _tiene(s, fase):
    p, v = sul_viso(s)
    return {'polso': [(0, p), (1.2, (p[0], p[1], p[2] - 0.008)), (2.4, p)], 'verso': [(0, v)], 'dita': [(0, 'posata')], 'gomito': (0.16, -0.30, -0.75),
            'onda': lambda t: 1.6 * math.sin(2 * math.pi * t / 2.4 + fase)}


GESTI['coperta'] = Gesto(2.4, True, viso=[(0, (-10.0, 0.0, 0.0)), (1.2, (-11.5, 0.0, 0.0)), (2.4, (-10.0, 0.0, 0.0))], corpo=[(0, (-5.0, 0.0, 0.0))],
                         destra=_tiene('.R', 0.0), sinistra=_tiene('.L', 1.0), palpebra=[(0, 1.0)], segni={})


def _scivola(s, ritardo):
    p, v = sul_viso(s)
    return {'polso': [(0, p), (0.05 + ritardo, p), (1.3, (p[0], p[1] + 0.12, p[2] - 1.55), 'su')], 'verso': [(0, v)], 'dita': [(0, 'posata')], 'gomito': (0.16, -0.30, -0.75)}


GESTI['scivola_sotto'] = Gesto(1.3, viso=[(0, (-10.0, 0.0, 0.0)), (1.3, (-24.0, 0.0, 0.0))], corpo=[(0, (-5.0, 0.0, 0.0)), (1.3, (4.0, 0.0, 0.0))],
                               sposta=[(0, (0.0, 0.0, 0.0)), (1.3, (0.0, 0.12, -1.55), 'su')], destra=_scivola('.R', 0.0), sinistra=_scivola('.L', 0.0),
                               palpebra=[(0, 1.0)], segni={'sotto': 0.95})


def _sbircia(s, apre):
    p, v = sul_viso(s)
    q = sp(s, 0.21, -1.93, 1.36)
    w = (sp(s, -0.02, -0.05, 1.0), sp(s, 0.35, -0.93, 0.1))
    if not apre:
        return {'polso': [(0, p)], 'verso': [(0, v)], 'dita': [(0, 'posata')], 'gomito': (0.16, -0.30, -0.75)}
    return {'polso': [(0, p), (0.30, p), (0.46, q, 'scatto'), (1.35, q), (1.75, POLSO[s], 'su')], 'verso': [(0, v), (0.30, v), (0.46, w, 'scatto'), (1.35, w), (1.75, GRIP[s])],
            'dita': [(0, 'posata'), (1.35, 'posata'), (1.75, 'base')], 'gomito': [(0, (0.16, -0.30, -0.75)), (1.35, (0.20, -0.30, -0.70)), (1.75, GOM)]}


def _dopo(s):
    p, v = sul_viso(s)
    return {'polso': [(0, p), (1.45, p), (1.90, POLSO[s], 'su')], 'verso': [(0, v), (1.45, v), (1.90, GRIP[s])], 'dita': [(0, 'posata'), (1.45, 'posata'), (1.90, 'base')],
            'gomito': [(0, (0.16, -0.30, -0.75)), (1.45, (0.16, -0.30, -0.75)), (1.90, GOM)]}


# cucù: scosta la mano destra di quattro dita, ti trova, e scopre tutto
GESTI['cucu'] = Gesto(2.0, viso=[(0, (-10.0, 0.0, 0.0)), (0.30, (-10.0, 0.0, 0.0)), (0.46, (-6.0, 6.0, -10.0), 'scatto'), (1.35, (-6.0, 6.0, -10.0)), (1.85, (0.0, 0.0, 0.0))],
                      corpo=[(0, (-5.0, 0.0, 0.0)), (1.4, (-5.0, 0.0, 0.0)), (1.9, (0.0, 0.0, 0.0))], destra=_sbircia('.R', True), sinistra=_dopo('.L'),
                      palpebra=[(0, 1.0), (0.34, 1.0), (0.48, 0.0)], segni={'sbircia': 0.46, 'scopre': 1.45})

# --- una manata piatta sull'acqua, col peso della spalla
_alto = (sp('.R', 0.25, -0.10, 1.0), (0.0, 0.95, 0.1))
_giu = (sp('.R', 0.28, -0.96, -0.02), (0.0, 0.0, 1.0))
GESTI['manata'] = Gesto(1.5, viso=[(0, (0.0, 0.0, 0.0)), (0.34, (5.0, 6.0, 8.0)), (0.46, (-9.0, -8.0, -4.0), 'cade'), (0.95, (-7.0, -6.0, -2.0)), (1.5, (0.0, 0.0, 0.0))],
                        corpo=[(0, (0.0, 0.0, 0.0)), (0.34, (-6.0, 7.0, -7.0)), (0.46, (8.0, -6.0, 5.0), 'cade'), (0.62, (6.0, -4.0, 4.0)), (1.5, (0.0, 0.0, 0.0))],
                        destra={'polso': [(0, POLSO['.R']), (0.34, (-0.66, -1.52, 1.92), 'su'), (0.46, (-0.62, -1.62, 0.93), 'cade'), (0.54, (-0.62, -1.62, 0.95)), (0.90, (-0.62, -1.62, 0.92)), (1.42, POLSO['.R'])],
                                'verso': [(0, GRIP['.R']), (0.34, _alto), (0.46, _giu, 'cade'), (0.90, _giu), (1.42, GRIP['.R'])],
                                'dita': [(0, 'base'), (0.30, 'tesa'), (0.90, 'tesa'), (1.42, 'base')], 'gomito': [(0, GOM), (0.34, (0.75, 0.25, 0.10)), (0.90, GOM)]},
                        segni={'colpo': 0.46})

# --- offre: posa una cosa sul bordo, la spinge con un dito, si tira indietro e guarda altrove (come si fa coi gatti)
_porta = (sp('.R', -0.10, -0.92, -0.10), (0.0, 0.10, 1.0))
_dito = (sp('.R', -0.12, -0.95, -0.28), (0.0, -0.28, 0.95))
_via = (0.0, 0.20, -0.05)
GESTI['offre'] = Gesto(5.2, viso=[(0, (0.0, 0.0, 0.0)), (0.9, (-14.0, -5.0, 0.0)), (1.6, (-20.0, -8.0, 0.0)), (2.9, (-17.0, -7.0, 0.0)), (3.4, (0.0, 0.0, 0.0)), (3.95, (0.0, 0.0, 0.0)), (4.15, (4.0, 48.0, 4.0), 'scatto'), (5.2, (5.0, 50.0, 4.0))],
                       corpo=[(0, (0.0, 0.0, 0.0)), (1.6, (5.0, -3.0, 0.0)), (2.9, (7.0, -3.0, 0.0)), (3.8, (-6.0, 0.0, 0.0)), (5.2, (-6.0, 0.0, 4.0))],
                       sposta=[(0, (0.0, 0.0, 0.0)), (2.95, (0.0, 0.0, 0.0)), (3.8, _via)],
                       destra={'polso': [(0, POLSO['.R']), (0.45, (-0.46, -1.55, 0.55)), (0.75, (-0.40, -1.52, 0.55)), (1.25, (-0.24, -1.70, 1.22)), (1.60, (-0.20, -1.80, 1.02), 'su'), (1.95, (-0.22, -1.70, 1.06)), (2.25, (-0.21, -1.715, 1.045)), (2.85, (-0.21, -1.87, 1.045), 'su'), (3.1, (-0.24, -1.76, 1.10)), (3.8, (-0.30, -1.48, 0.60))],
                               'verso': [(0, GRIP['.R']), (0.45, _porta), (1.85, _porta), (2.2, _dito), (2.9, _dito), (3.4, _porta)],
                               'dita': [(0, 'base'), (0.6, 'raccolta'), (1.60, 'raccolta'), (1.90, 'tesa'), (2.2, 'indice'), (2.95, 'indice'), (3.4, 'morbida')], 'gomito': GOM},
                       sinistra={'polso': [(0, POLSO['.L']), (2.95, POLSO['.L']), (3.25, (0.58, -1.62, 1.16)), (3.8, (0.34, -1.48, 0.60))], 'verso': [(0, GRIP['.L']), (3.0, GRIP['.L']), (3.6, (sp('.L', -0.1, -0.9, -0.1), (0.0, 0.1, 1.0)))],
                                 'dita': [(0, 'base'), (2.95, 'base'), (3.3, 'morbida')], 'gomito': GOM},
                       segni={'prende': 0.60, 'posa': 1.60, 'lascia': 1.80, 'spinge': 2.25, 'spinto': 2.85, 'guarda_altrove': 4.10})
GESTI['offre_attesa'] = Gesto(4.0, True, viso=[(0, (5.0, 50.0, 4.0)), (2.0, (4.0, 51.0, 3.0)), (4.0, (5.0, 50.0, 4.0))], corpo=[(0, (-6.0, 0.0, 4.0))], sposta=[(0, _via)],
                              destra={'polso': [(0, (-0.30, -1.48, 0.60))], 'verso': [(0, _porta)], 'dita': [(0, 'morbida')], 'gomito': GOM},
                              sinistra={'polso': [(0, (0.34, -1.48, 0.60))], 'verso': [(0, (sp('.L', -0.1, -0.9, -0.1), (0.0, 0.1, 1.0)))], 'dita': [(0, 'morbida')], 'gomito': GOM})

# --- ripassa col polpastrello un'orma piccola (19 cm) sul bordo; poi ci posa sopra la mano, piano
ORMA = (-0.12, -2.12)


def orma(k):
    """Il contorno di un piede sinistro di bambino, dal tallone: k 0..1 il giro, poi le cinque dita."""
    if k < 0.74:
        a = -math.pi / 2 - 2 * math.pi * k / 0.74 * 0.97
        x, y = math.cos(a), math.sin(a)
        largo = 0.026 + 0.010 * (y * 0.5 + 0.5) - 0.007 * math.exp(-((y + 0.05) / 0.35) ** 2) * (1 if x > 0 else 0)
        return ORMA[0] + x * largo, ORMA[1] - y * 0.074
    i = min(int((k - 0.74) / 0.052), 4)
    return ORMA[0] + 0.026 - 0.0135 * i, ORMA[1] - 0.088 - 0.010 * math.sin((i + 0.6) / 5 * math.pi) + 0.004 * i


T_ORMA = (0.95, 4.30)


def _punta_orma(t):
    a, b = T_ORMA
    if t < a:
        x, y = orma(0.0)
        k = su((t - 0.25) / (a - 0.25))
        return (-0.50 + (x + 0.50) * k, -2.06 + (y + 2.06) * k, BORDO + 0.115 * math.sin(math.pi * k) * (1 - 0.3 * k) + 0.06 * (1 - k) + 0.004)
    k = min((t - a) / (b - a), 1.0)
    x, y = orma(k)
    alza = 0.0
    if k >= 0.74:
        alza = 0.012 * abs(math.sin((k - 0.74) / 0.052 * math.pi))
    return x, y, BORDO + 0.004 + alza


_ripassa = (sp('.R', -0.16, -0.86, -0.50), (0.0, -0.50, 0.86))
GESTI['ripassa_orma'] = Gesto(4.5, viso=[(0, (0.0, 0.0, 0.0)), (0.9, (-22.0, -3.0, -6.0)), (2.6, (-25.0, -5.0, -8.0)), (4.5, (-23.0, -3.0, -6.0))],
                              corpo=[(0, (0.0, 0.0, 0.0)), (0.9, (7.0, -4.0, 3.0)), (4.5, (7.0, -4.0, 3.0))],
                              destra={'punta': _punta_orma, 'verso': [(0, GRIP['.R']), (0.8, _ripassa)], 'dita': [(0, 'base'), (0.6, 'indice')], 'gomito': GOM},
                              segni={'tocca': T_ORMA[0], 'finisce': T_ORMA[1]})
_posa_palmo = (-0.12, -1.93, 0.985)
_piano = ((0.0, -1.0, 0.0), (0.0, 0.0, 1.0))
GESTI['ripassa_orma_palmo'] = Gesto(3.0, viso=[(0, (-23.0, -3.0, -6.0)), (1.8, (-21.0, -3.0, -10.0)), (2.9, (0.0, 0.0, 0.0))], corpo=[(0, (7.0, -4.0, 3.0)), (1.8, (7.0, -4.0, 3.0)), (2.9, (0.0, 0.0, 0.0))],
                                    destra={'polso': [(0, None), (0.55, (-0.12, -1.90, 1.09)), (0.95, _posa_palmo, 'su'), (1.9, _posa_palmo), (2.8, POLSO['.R'])],
                                            'verso': [(0, _ripassa), (0.60, _piano), (1.9, _piano), (2.8, GRIP['.R'])], 'dita': [(0, 'indice'), (0.6, 'tesa'), (1.9, 'posata'), (2.8, 'base')], 'gomito': GOM},
                                    segni={'palmo': 0.95, 'lascia': 1.9})


# --- quando crede di essere sola: prova il sorriso nello specchio dell'acqua (tre volte), poi prova anche il saluto
_giu_guarda = (-30.0, 0.0, -4.0)


def _tira(s, alto):
    """Due dita sotto l'occhio: il polso basso, la mano che sale lungo la guancia; alto: quanto tira su la palpebra."""
    return sp(s, 0.17, -1.94 + 0.02, 1.235 + 0.035 * alto), (sp(s, -0.30, -0.10, 0.95), sp(s, 0.30, -0.93, 0.05))


def _sorride(s):
    g, v = _tira(s, 0.0)
    q, _ = _tira(s, 1.0)
    r, _ = _tira(s, 1.6)
    via = sp(s, 0.30, -1.80, 1.02)
    pv = [(0, POLSO[s]), (1.6, POLSO[s]), (2.3, g), (2.6, g), (3.2, q, 'oltre'), (4.3, q), (4.6, g, 'scatto'), (5.4, g), (5.75, r, 'scatto'), (6.6, r), (6.9, g, 'scatto'), (7.4, g), (8.0, via)]
    if s == '.L':
        pv += [(11.5, via), (12.6, POLSO[s])]
        return {'polso': pv, 'verso': [(0, GRIP[s]), (1.6, GRIP[s]), (2.3, v), (7.4, v), (8.0, GRIP[s])], 'dita': [(0, 'base'), (1.6, 'base'), (2.3, 'due_dita'), (7.5, 'due_dita'), (8.1, 'morbida'), (12.6, 'base')],
                'gomito': [(0, GOM), (1.6, GOM), (2.3, (0.30, -0.25, -0.70)), (7.4, (0.30, -0.25, -0.70)), (8.2, GOM)]}
    su_ = (-0.44, -1.86, 1.42)
    ciao = (sp(s, 0.08, -0.10, 1.0), (0.0, 0.97, 0.1))
    return {'polso': pv + [(9.6, via), (10.2, su_), (12.0, su_), (12.7, POLSO[s])],
            'verso': [(0, GRIP[s]), (1.6, GRIP[s]), (2.3, v), (7.4, v), (8.0, GRIP[s]), (9.6, GRIP[s]), (10.2, ciao), (12.0, ciao), (12.7, GRIP[s])],
            'dita': [(0, 'base'), (1.6, 'base'), (2.3, 'due_dita'), (7.5, 'due_dita'), (8.1, 'morbida'), (9.6, 'morbida'), (10.2, 'tesa'), (10.45, 'tesa'), (10.7, 'pugno'), (10.95, 'tesa'), (11.25, 'pugno'), (11.5, 'tesa'), (12.0, 'morbida'), (12.7, 'base')],
            'gomito': [(0, GOM), (1.6, GOM), (2.3, (0.30, -0.25, -0.70)), (7.4, (0.30, -0.25, -0.70)), (8.2, GOM), (9.6, GOM), (10.2, (0.45, -0.1, -0.7)), (12.0, (0.45, -0.1, -0.7)), (12.7, GOM)]}


GESTI['prova_sorriso'] = Gesto(14.0, viso=[(0, (0.0, 0.0, 0.0)), (1.2, _giu_guarda), (4.4, _giu_guarda), (4.9, (-27.0, 0.0, 6.0)), (7.2, (-29.0, 0.0, 3.0)), (8.6, (-26.0, 0.0, -9.0), 'scatto'), (9.6, (-26.0, 0.0, -9.0)), (10.3, (-22.0, 0.0, -11.0)), (12.0, (-22.0, 0.0, -11.0)), (13.6, (0.0, 0.0, 0.0))],
                               corpo=[(0, (0.0, 0.0, 0.0)), (1.2, (7.0, 0.0, 0.0)), (12.4, (7.0, 0.0, 0.0)), (13.7, (0.0, 0.0, 0.0))], destra=_sorride('.R'), sinistra=_sorride('.L'),
                               sorriso=[(0, 0.0), (2.6, 0.0), (3.2, 0.75, 'oltre'), (4.3, 0.75), (4.6, 0.0, 'scatto'), (5.4, 0.0), (5.75, 1.35, 'scatto'), (6.6, 1.35), (6.9, 0.0, 'scatto'), (8.4, 0.0), (9.0, 0.85), (12.4, 0.85), (13.4, 0.0)],
                               segni={'primo': 3.2, 'lascia': 4.6, 'troppo': 5.75, 'da_sola': 9.0, 'saluta': 10.2})

# --- colta sul fatto: il giocattolo sparisce dietro la schiena in un gesto solo; tutto fermo
_dietro = (-0.16, -1.08, 0.98)
GESTI['nasconde_dietro'] = Gesto(1.6, viso=[(0, (-20.0, -6.0, 0.0)), (0.05, (-20.0, -6.0, 0.0)), (0.21, (2.0, 0.0, 0.0), 'scatto'), (1.6, (2.0, 0.0, 0.0))], corpo=[(0, (5.0, 0.0, 0.0)), (0.24, (-7.0, 0.0, 0.0), 'scatto')],
                                 destra={'polso': [(0, (-0.22, -1.74, 1.05)), (0.04, (-0.22, -1.74, 1.05)), (0.13, (-0.60, -1.50, 1.05), 'dritto'), (0.23, (-0.46, -1.06, 1.00), 'scatto')], 'verso': [(0, _porta), (0.23, (sp('.R', -0.8, 0.45, 0.1), (0.2, 0.9, 0.2)))],
                                         'dita': [(0, 'raccolta')], 'gomito': [(0, GOM), (0.23, (0.70, 0.30, -0.30))]},
                                 sinistra={'polso': [(0, POLSO['.L']), (0.07, POLSO['.L']), (0.18, (0.62, -1.50, 1.08), 'dritto'), (0.30, (0.46, -1.06, 1.00), 'scatto')], 'verso': [(0, GRIP['.L']), (0.30, (sp('.L', -0.8, 0.45, 0.1), (-0.2, 0.9, 0.2)))],
                                           'dita': [(0, 'base'), (0.3, 'raccolta')], 'gomito': [(0, GOM), (0.30, (0.70, 0.30, -0.30))]}, segni={'sparito': 0.23})

# --- io e te: la paperella col filo arancione cammina a saltini sul bordo (mano destra), una bambolina di lei sale dall'acqua (sinistra),
#     si abbracciano, vanno sotto insieme; la paperella torna sul bordo, asciugata con un dito
def _saltini(t):
    if t < 1.6:
        k = su((t - 0.6) / 1.0)
        return (-0.45 - 0.13 * k, -1.62 - 0.14 * k, 0.60 + 0.50 * k)
    if t < 6.4:
        u = min((t - 1.6) / 4.8, 1.0) * 6
        n = min(int(u), 5)
        f = su((u - n) * 1.25)
        return (-0.58 + 0.42 * (n + f) / 6, -1.76, 1.10 + 0.075 * math.sin(math.pi * min((u - n) * 1.25, 1.0)))
    return (-0.16, -1.76, 1.10)


def _io(t):
    return traccia(t, [(0, POLSO['.R']), (0.6, (-0.45, -1.62, 0.60))]) if t < 0.6 else _saltini(t) if t < 9.6 else traccia(
        t, [(9.6, (-0.16, -1.76, 1.10)), (10.2, (-0.12, -1.76, 1.13)), (12.4, (-0.13, -1.60, 0.52)), (13.6, (-0.13, -1.60, 0.52)), (14.8, (-0.30, -1.76, 1.10)), (15.4, (-0.44, -1.70, 1.14)), (19.2, (-0.44, -1.70, 1.14)), (20.0, POLSO['.R'])])


GESTI['io_e_te'] = Gesto(20.0, viso=[(0, (0.0, 0.0, 0.0)), (1.6, (-18.0, -14.0, -5.0)), (6.4, (-21.0, -4.0, -5.0)), (8.0, (-19.0, 5.0, 6.0)), (9.8, (-21.0, 0.0, -10.0)), (12.4, (-27.0, 0.0, -8.0)), (15.0, (-22.0, -7.0, 0.0)), (18.8, (-22.0, -7.0, 0.0)), (20.0, (0.0, 0.0, 0.0))],
                         corpo=[(0, (0.0, 0.0, 0.0)), (1.6, (6.0, -3.0, 0.0)), (12.4, (9.0, 0.0, 0.0)), (18.8, (6.0, -3.0, 0.0)), (20.0, (0.0, 0.0, 0.0))],
                         destra={'polso': _io, 'verso': [(0, GRIP['.R']), (0.6, _porta), (19.2, _porta), (20.0, GRIP['.R'])], 'dita': [(0, 'base'), (0.6, 'raccolta'), (14.9, 'raccolta'), (15.3, 'morbida'), (19.2, 'morbida'), (20.0, 'base')], 'gomito': GOM},
                         sinistra={'polso': [(0, POLSO['.L']), (5.0, POLSO['.L']), (5.8, (0.40, -1.55, 0.55)), (6.6, (0.36, -1.55, 0.55)), (7.8, (0.30, -1.76, 1.12)), (9.0, (0.17, -1.76, 1.10)), (9.6, (0.12, -1.76, 1.10), 'oltre'), (10.2, (0.10, -1.76, 1.13)), (12.4, (0.11, -1.60, 0.52)), (14.0, (0.30, -1.58, 0.55)),
                                             (15.2, (0.10, -1.66, 1.20)), (15.9, (-0.02, -1.74, 1.17)), (16.5, (-0.05, -1.70, 1.20)), (17.1, (-0.01, -1.75, 1.16)), (17.7, (-0.05, -1.70, 1.20)), (18.3, (-0.01, -1.74, 1.17)), (19.0, (0.30, -1.68, 1.18)), (19.9, POLSO['.L'])],
                                   'verso': [(0, GRIP['.L']), (5.0, GRIP['.L']), (6.0, (sp('.L', -0.10, -0.92, -0.10), (0.0, 0.10, 1.0))), (14.2, (sp('.L', -0.10, -0.92, -0.10), (0.0, 0.10, 1.0))), (15.4, (sp('.L', -0.75, -0.62, -0.20), (0.0, -0.25, 0.95))), (18.6, (sp('.L', -0.75, -0.62, -0.20), (0.0, -0.25, 0.95))), (19.9, GRIP['.L'])],
                                   'dita': [(0, 'base'), (5.0, 'base'), (5.8, 'raccolta'), (13.8, 'raccolta'), (15.0, 'indice'), (18.6, 'indice'), (19.9, 'base')], 'gomito': GOM},
                         segni={'paperella_su': 1.6, 'bambolina_su': 7.6, 'abbraccio': 9.6, 'sotto': 12.0, 'paperella_lascia': 15.2, 'asciuga': 15.9, 'fine': 19.0})

# ------------------------------------------------------------------------------------------------ le prese (famiglia PRESA)
# Dritta, col busto coperto dalle zampe di «insegue». OC: dove sta la tua testa (Blender: -y davanti a lei).
OC = (0.0, -1.62, 4.30)


def _dritta(x, y, z):
    return (OC[0] + x, OC[1] + y, OC[2] + z)


def _guancia(s, lontano):
    """Una mano sulla guancia: entra di lato, le dita passano accanto alle tue tempie, il pollice in su, fuori dagli occhi."""
    return _dritta(*sp(s, 0.215 + 0.30 * lontano, 0.34 + 0.20 * lontano, -0.13 - 0.25 * lontano)), (sp(s, -0.10, -0.97, 0.22), sp(s, 0.97, -0.05, -0.22))


def _tieni_viso(s, r):
    lon, v = _guancia(s, 1.0)
    vic, w = _guancia(s, 0.0)
    via = _dritta(*sp(s, 0.62, 0.62, -0.75))
    return {'polso': [(0, via), (0.12 + r, lon), (0.38 + r, vic, 'scatto'), (1.2, vic), (2.8, (vic[0], vic[1] + 0.02, vic[2] + 0.01))], 'verso': [(0, (sp(s, 0.15, -0.95, 0.2), sp(s, 0.7, 0.2, 0.6))), (0.12 + r, v), (0.38 + r, w)],
            'dita': [(0, 'tesa'), (0.20 + r, 'tesa'), (0.45 + r, (14, -20, -20, -18, -14))], 'gomito': (0.55, 0.20, -0.55), 'onda': lambda t: 1.2 * math.sin(2.1 * t + (0 if s == '.R' else 1))}


GESTI['prende_viso'] = Gesto(2.8, famiglia='presa', occhio_a=[(0, _dritta(0.0, 1.45, -0.05)), (0.35, _dritta(0.0, 1.08, 0.0), 'scatto'), (1.2, _dritta(0.0, 1.02, 0.02)), (2.4, _dritta(0.0, 0.62, 0.03))], corpo=[(0, (2.0, 0.0, 0.0)), (0.4, (8.0, 0.0, 0.0)), (2.4, (12.0, 0.0, 0.0))],
                             viso=[(0, (0.0, 0.0, 0.0)), (0.5, (4.0, 0.0, 0.0)), (0.9, (4.0, 0.0, -12.0), 'scatto'), (2.4, (8.0, 0.0, -9.0))], destra=_tieni_viso('.R', 0.0), sinistra=_tieni_viso('.L', 0.12),
                             palpebra=[(0, 0.0), (2.42, 0.0), (2.54, 1.0), (2.8, 1.0)], segni={'tiene': 0.42, 'pupilla': 1.2, 'palpebra': 2.42}, occhi=OC)


# L'abbraccio: sei di spalle (guardi dalla stessa parte sua); le mani si chiudono sugli spallacci, ti dondola due volte (a sollevare
# te e lei di 40 cm ci pensa chi conduce la scena, dal segno «solleva»), la tempia sulla tua
def _stringe(s, r):
    q = _dritta(*sp(s, 0.115, -0.27, -0.27))
    v = (sp(s, -0.86, -0.12, -0.48), sp(s, 0.10, -0.97, 0.10))
    return {'polso': [(0, _dritta(*sp(s, 0.62, 0.05, -0.40))), (0.14 + r, _dritta(*sp(s, 0.46, -0.36, -0.20)), 'su'), (0.36 + r, q, 'scatto'), (3.2, q)],
            'verso': [(0, (sp(s, 0.1, -0.95, 0.1), sp(s, 0.8, 0.0, 0.6))), (0.36 + r, v)], 'dita': [(0, 'tesa'), (0.18 + r, 'tesa'), (0.44 + r, 'conca')], 'gomito': (0.70, -0.10, -0.55),
            'onda': lambda t: 1.5 * math.sin(2.0 * t)}


GESTI['abbraccia'] = Gesto(3.2, famiglia='presa', occhio_a=[(0, _dritta(0.0, 0.62, 0.02)), (0.36, _dritta(0.0, 0.44, 0.0), 'scatto'), (1.55, _dritta(0.0, 0.44, 0.0)), (2.0, _dritta(-0.46, -0.30, -0.02)), (3.2, _dritta(-0.44, -0.36, -0.03))],
                           corpo=[(0, (0.0, 0.0, 0.0)), (0.5, (6.0, 0.0, 0.0)), (0.95, (6.0, 6.0, 0.0)), (1.40, (6.0, -6.0, 0.0)), (1.85, (6.0, 6.0, 0.0)), (2.3, (6.0, -4.0, 0.0)), (3.0, (7.0, 0.0, 0.0))],
                           viso=[(0, (0.0, 0.0, 0.0)), (0.6, (-6.0, 0.0, 0.0)), (1.5, (-6.0, 0.0, 0.0)), (2.0, (-2.0, 34.0, -12.0)), (3.2, (-2.0, 44.0, -13.0))], destra=_stringe('.R', 0.0), sinistra=_stringe('.L', 0.12),
                           segni={'stringe': 0.38, 'solleva': 0.5, 'dondola': 0.95, 'tempia': 2.0, 'acqua': 2.6}, occhi=OC)

# Ce l'hai: dal bordo, la mano si chiude sullo stivale, due colpetti, poi il dito sale e segue i puntini sul tuo polso
STIVALE = (-0.10, -2.30, 1.06)
SEGNO = (-0.06, -2.02, 1.66)


def _dito_segno(t):
    if t < 1.0:
        return None
    k = min(max((t - 2.35) / 0.80, 0.0), 1.0)
    i = min(int(k * 7), 6)
    f = su((k * 7 - i) * 1.6)
    x = SEGNO[0] - 0.045 + 0.09 * (i + f) / 7
    arr = su((t - 1.95) / 0.40)
    return x, SEGNO[1] + 0.05 * (1 - arr), SEGNO[2] + 0.012 * math.sin(math.pi * min((k * 7 - i) * 1.6, 1.0))


_afferra = (sp('.R', -0.62, -0.78, 0.05), (sp('.R', 0.45, -0.35, 0.82)))
_punta_su = (sp('.R', -0.30, -0.62, 0.72), (0.0, 0.76, 0.65))
GESTI['tocca_segno'] = Gesto(4.2, viso=[(0, (-4.0, 0.0, 0.0)), (1.2, (-4.0, 0.0, 0.0)), (1.36, (2.0, 0.0, -14.0), 'scatto'), (2.2, (10.0, -3.0, -12.0)), (3.3, (12.0, 0.0, -10.0)), (4.2, (0.0, 0.0, 0.0))], corpo=[(0, (6.0, 0.0, 0.0)), (3.3, (4.0, 0.0, 0.0)), (4.2, (0.0, 0.0, 0.0))],
                             destra={'polso': [(0, (-0.40, -1.72, 0.80)), (0.16, (-0.32, -2.02, 1.08), 'scatto'), (1.36, (-0.32, -2.02, 1.08)), (1.44, (-0.35, -1.99, 1.12)), (1.52, (-0.32, -2.02, 1.08), 'cade'), (1.66, (-0.35, -1.99, 1.12)), (1.75, (-0.32, -2.02, 1.08), 'cade'), (1.95, (-0.32, -2.00, 1.10)), (2.35, None), (3.2, None), (3.7, (-0.44, -1.80, 1.25)), (4.15, POLSO['.R'])],
                                     'verso': [(0, _porta), (0.16, _afferra), (1.95, _afferra), (2.35, _punta_su), (3.25, _punta_su), (4.1, GRIP['.R'])], 'dita': [(0, 'tesa'), (0.10, 'tesa'), (0.24, 'conca'), (1.36, 'conca'), (1.44, 'morbida'), (1.95, 'conca'), (2.30, 'indice'), (3.25, 'indice'), (3.7, 'morbida'), (4.15, 'base')],
                                     'gomito': [(0, GOM), (1.95, GOM), (2.4, (0.55, -0.15, -0.45)), (3.25, (0.55, -0.15, -0.45)), (4.1, GOM)], 'segue': _dito_segno, 'fra': (1.95, 3.6)},
                             segni={'stringe': 0.18, 'colpetto_1': 1.52, 'colpetto_2': 1.75, 'segno': 2.35, 'segno_fine': 3.15, 'lascia': 3.25}, occhi=(-0.05, -2.55, 2.45))


# ------------------------------------------------------------------------------------------------ uscita
def curva(punti, durata, ciclo):
    n = int(round(durata * M.FPS))
    return [round(traccia(0.0 if ciclo and i == n else i / M.FPS, punti), 4) for i in range(n + 1)]


def main():
    arm = M.carica()
    tutte = [b.name for b in arm.data.bones]
    M.TENTACOLI = [n for n in tutte if n.startswith('tentacolo') and not n.startswith(M.ZAMPE)]
    M.DITA_OSSA = [n for n in tutte if n.startswith(DITA)]
    M.CORPO = [n for n in tutte if n not in M.TENTACOLI and n not in M.DITA_OSSA]
    M.mesh_attive(False)
    C = M.campioni(arm)
    reg = M.Registro(arm)
    Z = M.Zampe(arm)
    solo = sys.argv[sys.argv.index('--solo') + 1].split(',') if '--solo' in sys.argv else None
    out = {'fps': M.FPS, 'ossa': reg.giunti, 'animazioni': {}}
    if solo and os.path.exists(M.USCITA):
        out['animazioni'] = json.load(open(M.USCITA))['animazioni']
    # il palmo parte da dove finisce il polpastrello
    if 'ripassa_orma_palmo' in GESTI:
        GESTI['ripassa_orma'].posa(arm, C, Z, GESTI['ripassa_orma'].durata)
        w = arm.matrix_world @ arm.pose.bones['mano.R'].head
        GESTI['ripassa_orma_palmo'].mani['.R']['polso'][0] = (0, tuple(w))
    for nome, g in GESTI.items():
        if solo and nome not in solo:
            continue
        n = int(round(g.durata * M.FPS))
        chiavi = []
        for i in range(n + 1):
            g.posa(arm, C, Z, 0.0 if g.ciclo and i == n else i / M.FPS)
            chiavi.append(reg.chiave())
        a = {'durata': g.durata, 'ciclo': g.ciclo, 'chiavi': chiavi, 'famiglia': g.famiglia, 'segni': g.segni}
        if g.palpebra:
            a['palpebra'] = curva(g.palpebra, g.durata, g.ciclo)
        if g.sorriso:
            a['sorriso'] = curva(g.sorriso, g.durata, g.ciclo)
        if g.occhi:
            a['occhi'] = [g.occhi[0], g.occhi[2], -g.occhi[1]]
        out['animazioni'][nome] = a
        print(f'GESTO {nome}: {n + 1} fotogrammi', flush=True)
    with open(M.USCITA, 'w') as f:
        json.dump(out, f, separators=(',', ':'))
    segni = {'_nota': 'Fatto da tools/blender/medusa_gesti.py: durata, segni (s), dove sta la tua testa (occhi) nello spazio del modello.'}
    for k, a in out['animazioni'].items():
        segni[k] = {q: a[q] for q in ('durata', 'ciclo', 'famiglia', 'segni', 'occhi') if q in a}
    os.makedirs(os.path.dirname(SEGNI), exist_ok=True)
    json.dump(segni, open(SEGNI, 'w'), indent=1, ensure_ascii=False)
    print('SCRITTO', M.USCITA, os.path.getsize(M.USCITA) // 1024, 'KB')


if __name__ == '__main__':
    main()
