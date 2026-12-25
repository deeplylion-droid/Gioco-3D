"""Animazioni di lei per il tunnel di vetro e il finale (squadra tunnel, build di stupore): lei nell'acqua vera, lei che si
mette in mezzo, il commiato dall'oblo' del portello.

Usa la macchina di medusa_inseguimento.py (come medusa_spot.py); medusa.glb e medusa_inseguimento.res non cambiano.
La libreria: res://assets/models/medusa/medusa_tunnel.res, animazioni "tunnel/<nome>".

  nuota (ciclo 2,2 s): distesa in avanti, le braccia lungo i fianchi, la campana e i tentacoli si chiudono (0-0,45), spingono,
      poi scivola. La velocita' della spinta la mette il gioco (MareFuori / LeiTunnel: spinta_nuota).
  in_mezzo (ciclo 5 s): dritta, le braccia spalancate con le palme in avanti e le dita larghe, i tentacoli larghi: fa da scudo.
      Un tremito piccolo nelle braccia.
  in_mezzo_apre (1,1 s): dalla scivolata di nuota alla posa di in_mezzo.
  commiato (ciclo 4 s): contro l'oblo' del portello: la fauce chiusa, la testa pende a sinistra, un palmo accanto al viso.
  saluta_loro (2,4 s): dal commiato, le quattro dita si piegano una dopo l'altra, due volte.

Uso: flock /home/user/tools/render.lock /home/user/tools/blender-venv/bin/python tools/blender/medusa_tunnel.py \
        [--anteprime] [--solo nome,nome]
poi, da godot/: godot --headless --path . --script res://tools/medusa_inseguimento_libreria.gd -- tunnel.json \
        res://assets/models/medusa/medusa_tunnel.res
"""
import math
import os
import sys

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import medusa_inseguimento as M  # noqa: E402
import medusa_spot as SPOT  # noqa: E402
from medusa_inseguimento import applica, base, braccio, busto, campiona, chiavi, liscio, mix, ruota, sposta, testa  # noqa: E402

M.USCITA = os.path.join(M.BUILD, 'tunnel.json')
M.CARTELLA_ANTEPRIME = 'tunnel_anteprime'
M.anteprime = SPOT.anteprime_spot
T_NUOTA = 2.2
T_MEZZO = 5.0
TAU = 2 * math.pi


def battito(u):
    """Quanto e' chiusa la campana: si chiude in fretta, spinge, si riapre piano."""
    return chiavi(u, [(0.0, 0.0), (0.20, 1.0), (0.34, 0.9), (0.80, 0.08), (1.0, 0.0)])


def pose_nuota(arm, C, Z, t, T=T_NUOTA, k=1.0):
    u = (t / T) % 1.0
    b = battito(u)
    onda = math.sin(TAU * u)
    tent = mix(campiona(C, 'insegue', u), campiona(C, 'fluttua', u), 0.45, M.TENTACOLI)
    dita = mix(campiona(C, 'statua', 0.0, False), campiona(C, 'insegue', 0.0), 0.5, M.DITA_OSSA)
    applica(arm, base(C, campiona(C, 'insegue', 0.0), tent, dita))
    Z.leggi()
    M.raccogli(arm, 0.12 + 0.78 * b)
    # il busto si allunga nella spinta e si riposa nella scivolata
    busto(arm, avanti=16.0 - 9.0 * b, lato=2.5 * math.sin(TAU * u + 0.6), giro=3.0 * math.sin(TAU * u))
    testa(arm, su=36.0 + 7.0 * b, giro=-2.0 * onda, piega=3.0 * math.sin(TAU * u + 1.2))
    for suf, s in (('.L', 0.0), ('.R', 0.06)):
        a = battito((u + s) % 1.0)
        # le braccia: si aprono piano mentre scivola, tornano lungo i fianchi nella spinta
        polso = (0.52 - 0.33 * a, 0.30 + 0.16 * a, -0.50 - 0.26 * a)
        braccio(arm, suf, polso, (0.75, 0.55, -0.15), (0.35 - 0.3 * a, 0.45, -1.0), (0.9, -0.35, 0.1))
    M.fauce_mascella(arm, C, 0.0)
    Z.segui()
    # tutta lei distesa: la testa avanti, i tentacoli dietro
    ruota(arm, 'radice', (1, 0, 0), 56.0 * k)
    sposta(arm, (0.0, 0.0, 0.10 * math.sin(TAU * (u - 0.1)) + 0.9 * k))


def pose_in_mezzo(arm, C, Z, t, T=T_MEZZO, k=1.0):
    u = (t / T) % 1.0
    tr = math.sin(TAU * u * 34.0) * 0.6 + math.sin(TAU * u * 47.0) * 0.4      # (interi: il ciclo si chiude)
    fiato = math.sin(TAU * u * 2.0)
    dita = campiona(C, 'fauce_apre', 1.0, False)
    applica(arm, base(C, campiona(C, 'fluttua', 0.0), campiona(C, 'fluttua', (2.0 * u) % 1.0), dita))
    Z.leggi()
    busto(arm, avanti=-7.0 * k + 1.0 * fiato, lato=1.2 * math.sin(TAU * u), giro=0.0)
    testa(arm, su=9.0 * k + 0.8 * fiato, piega=1.0 * math.sin(TAU * u + 1.0))
    SPOT.spalle(arm, 9.0 * k)
    for suf, s in (('.L', 1.0), ('.R', -1.0)):
        q = tr * 0.012 * k
        lungo = (0.98, -0.20 + 0.02 * fiato, 0.36 + q + 0.02 * fiato)
        giu = (0.24, 0.10, -0.62)
        polso = tuple(a + (b - a) * k for a, b in zip(giu, lungo))
        braccio(arm, suf, polso, (0.55, 0.55, -0.55), (1.0 * k + 0.1, -0.12, 0.42 * k - 1.0 * (1.0 - k)), (0.0, 1.0, 0.10))
        M.POSE.piega_dita(arm, suf, -16.0 * k + tr * 1.2, pollice=-14.0 * k)
    M.fauce_mascella(arm, C, 0.0)
    Z.segui()


def pose_in_mezzo_apre(arm, C, Z, t, T=1.1):
    """Dal nuoto allo scudo: si raddrizza e poi le braccia si aprono, tutte in un colpo, con un filo di troppo."""
    k = chiavi(t, [(0.0, 0.0), (0.30, 0.05), (0.72, 1.06), (T, 1.0)])
    pose_in_mezzo(arm, C, Z, 0.0, k=k)
    ruota(arm, 'radice', (1, 0, 0), 56.0 * (1.0 - liscio(0.0, 1.0, 0.0, 0.55, t)))
    sposta(arm, (0.0, 0.0, 0.9 * (1.0 - liscio(0.0, 1.0, 0.0, 0.6, t))))


def pose_commiato(arm, C, Z, t, T=4.0, dita=None):
    dd, hh = M.OBLO
    u = (t / T) % 1.0
    M._calma(arm, C, Z, t, avanti=10.0, su=-4.0, raccolta=True)
    testa(arm, piega=-13.0 - 2.5 * math.sin(TAU * u))
    M._occhio_in(arm, (0.02, -dd + M.VISO_DAVANTI - 0.004 + 0.004 * math.sin(TAU * u), hh + 0.045 + 0.008 * math.sin(TAU * u)))
    # il palmo piccolo nel vetro: le dita arrivano accanto al viso, dentro il cerchio di 20 cm
    M._palmo(arm, '.R', (-0.115, -dd + M.PALMO, hh - 0.225))
    M._palmo(arm, '.L', (0.60, -dd + M.PALMO + 0.02, hh - 0.35))
    if dita is not None:
        for i, f in enumerate(('indice', 'medio', 'anulare', 'mignolo')):
            for n in (1, 2, 3):
                nome = f'{f}_{n}.R'
                if nome in arm.pose.bones:
                    pm = arm.pose.bones['mano.R'].matrix.to_3x3()
                    ruota(arm, nome, tuple(pm.col[0].normalized()), dita[i] * (26.0 if n == 1 else 38.0))
    Z.segui()


def pose_saluta_loro(arm, C, Z, t, T=2.4):
    def quanto(i):
        x = 0.0
        for t0 in (0.35, 1.25):
            d = t - t0 - 0.09 * i
            x = max(x, chiavi(d, [(0.0, 0.0), (0.17, 1.0), (0.24, 1.0), (0.46, 0.0)]) if 0.0 <= d <= 0.46 else 0.0)
        return x
    pose_commiato(arm, C, Z, t * 4.0 / T, dita=[quanto(i) for i in range(4)])


M.ANIMAZIONI = {
    'nuota': (T_NUOTA, True, pose_nuota),
    'in_mezzo': (T_MEZZO, True, pose_in_mezzo),
    'in_mezzo_apre': (1.1, False, pose_in_mezzo_apre),
    'commiato': (4.0, True, pose_commiato),
    'saluta_loro': (2.4, False, pose_saluta_loro),
}
M.FAUCE = {}


if __name__ == '__main__':
    M.main()
