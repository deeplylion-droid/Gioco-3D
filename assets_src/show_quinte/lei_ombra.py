"""Le animazioni di lei come ombra dietro il telo del teatro (docs/visione/reparti/show_quinte.md, sezione 3).
Usa la macchina di tools/blender/medusa_inseguimento.py (pose fotogramma per fotogramma sullo scheletro di
assets_src/medusa/medusa.glb, che non cambia; le due zampe sul petto seguono il busto). Si leggono di sagoma: tutto
succede di lato, nel piano del telo. L'ombra del giocatore è sempre alla sua sinistra (mano .L).

  attesa (ciclo 4 s)      la testa inclinata verso l'altra ombra, la mano sulla sua spalla
  carezza (ciclo 3 s)     la mano sale alla guancia e scende, la testa si appoggia
  per_mano (ciclo 4 s)    cammina tenendo per mano, piano, dondolando
  cerca (ciclo 3 s)       il telo è vuoto: la mano resta tesa, la testa si gira
  abbraccio (ciclo 4 s)   le braccia aperte sui sei cartoni
  tirata (1,6 s)          la mano piccola le tira un nastro: si piega di lato e resta, poi si volta

Uso (dalla radice): flock /home/user/tools/render.lock /home/user/tools/blender-venv/bin/python \\
        assets_src/show_quinte/lei_ombra.py [--anteprime] [--solo nome,nome]
poi, da godot/: godot --headless --path . --script res://tools/medusa_inseguimento_libreria.gd -- lei_ombra.json \\
        res://assets/show_quinte/lei_ombra.res
"""
import math
import os
import sys

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(QUI, '..', '..', 'tools', 'blender'))
import medusa_inseguimento as M  # noqa: E402
import medusa_spot as S  # noqa: E402
from medusa_inseguimento import applica, base, braccio, busto, campiona, liscio, testa  # noqa: E402

M.USCITA = os.path.join(M.BUILD, 'lei_ombra.json')
M.CARTELLA_ANTEPRIME = 'lei_ombra_anteprime'
TAU = 2 * math.pi
LUNGO = (0.13, -0.10, -0.44)


def posa(arm, C, Z, u):
    """In piedi, sveglia, coi tentacoli che pendono e ondeggiano (u 0-1 nel ciclo)."""
    statua = campiona(C, 'statua', 0.0, False)
    applica(arm, base(C, campiona(C, 'insegue', 0.0), campiona(C, 'fluttua', (u % 1.0) * 2.0), statua))
    Z.leggi()
    for n in ('colonna_1', 'colonna_2', 'petto', 'collo', 'testa', 'mascella'):
        arm.pose.bones[n].matrix_basis = statua[n]
    M.aggiorna()


def mano_giu(arm, suf, w=0.0):
    braccio(arm, suf, (LUNGO[0] + 0.05 + 0.04 * w, LUNGO[1] - 0.05 * w, LUNGO[2]), (0.8, 0.4, -0.3), (0.25, -0.1, -1.0), (1.0, 0.1, 0.0))


def pose_attesa(arm, C, Z, t, T=4.0):
    u = t / T
    w = math.sin(TAU * u)
    posa(arm, C, Z, u)
    busto(arm, avanti=-2, lato=6 + 1.5 * w)
    testa(arm, su=2, piega=15 + 2.5 * w)
    braccio(arm, '.L', (0.62, -0.20, -0.02 + 0.015 * w), (0.5, -0.1, -0.7), (0.9, -0.35, 0.25), (0.1, 0.5, 1.0))
    mano_giu(arm, '.R', w)
    Z.segui()


def pose_carezza(arm, C, Z, t, T=3.0):
    u = t / T
    k = 0.5 - 0.5 * math.cos(TAU * u)
    posa(arm, C, Z, u)
    busto(arm, avanti=-2, lato=7 + 2 * k)
    testa(arm, su=1, piega=17 + 5 * k)
    braccio(arm, '.L', (0.60 + 0.04 * k, -0.18, 0.05 + 0.20 * k), (0.55, -0.1, -0.7), (0.55, -0.35, 0.75), (-0.5, 0.6, 0.6))
    mano_giu(arm, '.R', math.sin(TAU * u))
    Z.segui()


def pose_per_mano(arm, C, Z, t, T=4.0):
    u = t / T
    w = math.sin(TAU * u * 2)
    posa(arm, C, Z, u)
    M.sposta(arm, (0.0, 0.0, 0.035 * abs(math.sin(TAU * u * 2))))
    busto(arm, avanti=-2, lato=-3 + 3.5 * w, giro=-6)
    testa(arm, su=3, giro=8, piega=9 - 4 * w)
    braccio(arm, '.L', (0.52, -0.10 - 0.05 * w, -0.36 + 0.03 * w), (0.6, 0.3, -0.5), (0.75, -0.15, -0.75), (0.5, 0.6, 0.5))
    braccio(arm, '.R', (0.22 + 0.04 * w, -0.10 - 0.22 * w, -0.40), (0.7, 0.4, -0.3), (0.3, -0.3 * w, -1.0), (1.0, 0.1, 0.0))
    Z.segui()


def pose_cerca(arm, C, Z, t, T=3.0):
    u = t / T
    w = math.sin(TAU * u)
    posa(arm, C, Z, u)
    busto(arm, avanti=2, lato=3 * w, giro=16 * w)
    testa(arm, su=-6, giro=38 * w, piega=0)
    braccio(arm, '.L', (0.58, -0.22, -0.12), (0.5, -0.1, -0.7), (0.9, -0.35, 0.0), (0.1, 0.5, 1.0))
    M.POSE.piega_dita(arm, '.L', 34.0 + 10 * w, pollice=12.0)
    mano_giu(arm, '.R')
    Z.segui()


def pose_abbraccio(arm, C, Z, t, T=4.0):
    u = t / T
    w = math.sin(TAU * u)
    posa(arm, C, Z, u)
    busto(arm, avanti=-3 + w, lato=2 * math.sin(TAU * u + 1.0))
    testa(arm, su=-10, piega=6 * math.sin(TAU * u + 1.0))
    for suf, s in (('.L', 1.0), ('.R', -1.0)):
        braccio(arm, suf, (0.66, -0.12, -0.16 + 0.05 * math.sin(TAU * u + s)), (0.45, 0.1, 0.7), (0.75, -0.2, -0.65), (0.65, 0.2, 0.75))
    Z.segui()


def pose_tirata(arm, C, Z, t, T=1.6):
    u = t / T
    k = liscio(0.0, 1.0, 0.0, 0.35, u)
    g = liscio(0.0, 1.0, 0.62, 1.0, u)
    posa(arm, C, Z, u)
    busto(arm, avanti=-3 * (1 - g), lato=-13 * k + 13 * g)
    testa(arm, su=-10 + 8 * g, piega=-14 * k + 14 * g + 20 * g)
    for suf in ('.L', '.R'):
        braccio(arm, suf, (0.66 - 0.35 * g, -0.12, -0.16 - 0.22 * g), (0.45, 0.1, 0.7 - 1.0 * g), (0.75 - 0.5 * g, -0.2, -0.65), (0.65, 0.2, 0.75))
    Z.segui()


M.ANIMAZIONI = {
    'attesa': (4.0, True, pose_attesa),
    'carezza': (3.0, True, pose_carezza),
    'per_mano': (4.0, True, pose_per_mano),
    'cerca': (3.0, True, pose_cerca),
    'abbraccio': (4.0, True, pose_abbraccio),
    'tirata': (1.6, False, pose_tirata),
}
M.FAUCE = {}
M.anteprime = S.anteprime_spot

if __name__ == '__main__':
    M.main()
