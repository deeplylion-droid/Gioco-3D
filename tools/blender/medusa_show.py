"""Le animazioni di Jilly per la vasca dello show (docs/visione/reparti/show_vasca.md, interventi 3, 4, 5 e sezione 4).

La macchina è quella di medusa_inseguimento.py e medusa_spot.py (medusa.glb non cambia): il busto della statua sveglia, i
tentacoli che pendono di fluttua (sta nell'acqua, non su un piedistallo), le due zampe incrociate sul petto sempre al loro
posto (regola del GDD). La riverenza è un inchino da bambola: il busto composto, la campana sollevata fra due dita.

Animazioni (30 fps), libreria res://assets/show/medusa_show.res, "show/<nome>":
  entra (3,2 s)            esce raccolta, le braccia lungo i fianchi, alza la testa
  giravolta (3,0 s)        le braccia in alto a cerchio (il giro lo fa LeiShow)
  riverenza (3,0 s)        prende la campana ai lati, si piega, la testa giù, resta un attimo, torna su
  aspetta_applauso (2 s)   ciclo: le braccia aperte, il mento su
  ascolta (2 s)            ciclo: una mano all'orecchio, la testa inclinata
  dirige (0,9 s)           il braccio destro indica in alto, verso le campane dietro di lei, e torna
  culla (4 s)              ciclo: le braccia attorno al gommone, lo dondola
  abbraccia (2 s)          ciclo: lo stringe, la guancia appoggiata
  mento (4 s)              ciclo: i gomiti sul gradino, il mento sulle mani
  applaude (1,6 s)         ciclo: applaude piano
  supina (2 s)             ciclo: nuota sul dorso, le braccia lungo il corpo che aprono l'acqua

Uso: flock /home/user/tools/render.lock /home/user/tools/blender-venv/bin/python tools/blender/medusa_show.py [--solo a,b]
poi, da godot/: godot --headless --path . --script res://tools/medusa_inseguimento_libreria.gd -- show.json \
     res://assets/show/medusa_show.res
"""
import math
import os
import sys

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import medusa_inseguimento as M  # noqa: E402
from medusa_inseguimento import applica, base, braccio, busto, campiona, chiavi, liscio, testa  # noqa: E402

M.USCITA = os.path.join(M.BUILD, 'show.json')
M.CARTELLA_ANTEPRIME = 'show_anteprime'

FIANCO = (0.13, -0.08, -0.42)
DUE_PI = 2 * math.pi


def _posa(arm, C, Z, u):
    """Il busto sveglio, i tentacoli di fluttua a u (0-1 del loro ciclo di 2 s)."""
    statua = campiona(C, 'statua', 0.0, False)
    insegue = campiona(C, 'insegue', 0.0)
    fl = campiona(C, 'fluttua', (u % 1.0) * 2.0)
    applica(arm, base(C, insegue, fl, statua))
    Z.leggi()
    for n in ('radice', 'campana', 'colonna_1', 'colonna_2', 'petto', 'collo', 'testa', 'mascella'):
        arm.pose.bones[n].matrix_basis = statua[n]
    M.aggiorna()


def _tra(a, b, k):
    return tuple(x + (y - x) * k for x, y in zip(a, b))


def _due(arm, polso, polo, dita, dorso, suf=('.L', '.R')):
    for s in suf:
        braccio(arm, s, polso, polo, dita, dorso)


def _riposo(arm, k=1.0):
    _due(arm, FIANCO, (0.7, 0.45, -0.3), (0.10, -0.10, -1.0), (1.0, 0.0, 0.1))


def pose_entra(arm, C, Z, t, T=3.2):
    _posa(arm, C, Z, t / 2.0)
    k = liscio(0.0, 1.0, 0.6, 2.6, t)
    busto(arm, avanti=14.0 * (1 - k), lato=2.0 * math.sin(t * 2.0))
    testa(arm, su=-26.0 * (1 - k) + 4.0 * k)
    p = _tra((0.05, -0.16, -0.40), (0.24, -0.06, -0.40), k)
    _due(arm, p, (0.7, 0.4, -0.3), _tra((0.0, -0.3, -1.0), (0.45, -0.1, -0.9), k), (1.0, 0.0, 0.2))
    Z.segui()


def pose_giravolta(arm, C, Z, t, T=3.0):
    _posa(arm, C, Z, t / 2.0)
    k = liscio(0.0, 1.0, 0.0, 0.7, t) * (1.0 - liscio(0.0, 1.0, 2.3, 3.0, t))
    busto(arm, avanti=-5.0 * k, lato=3.0 * math.sin(DUE_PI * t / T))
    testa(arm, su=8.0 * k, piega=6.0 * math.sin(DUE_PI * t / T) * k)
    p = _tra(FIANCO, (0.02, -0.12, 0.60), k)
    p = (p[0] + 0.22 * math.sin(math.pi * k), p[1], p[2])
    _due(arm, p, (0.9, 0.1, 0.15 * k - 0.2), _tra((0.1, -0.1, -1.0), (-0.75, -0.1, 0.65), k), _tra((1.0, 0.0, 0.1), (0.6, 0.2, 0.75), k))
    Z.segui()


def pose_riverenza(arm, C, Z, t, T=3.0):
    _posa(arm, C, Z, t / 2.0)
    prende = liscio(0.0, 1.0, 0.0, 0.6, t) * (1.0 - liscio(0.0, 1.0, 2.55, 3.0, t))
    giu = liscio(0.0, 1.0, 0.55, 1.25, t) * (1.0 - liscio(0.0, 1.0, 1.95, 2.7, t))
    M.sposta(arm, (0.0, 0.0, -0.16 * giu))
    busto(arm, avanti=34.0 * giu, lato=4.0 * giu)
    testa(arm, su=17.0 * giu, piega=13.0 * giu)      # si piega, ma l'occhio resta sul pubblico
    # le mani ai lati della campana: la sollevano come un tutù
    p = _tra(FIANCO, (0.31, -0.04 - 0.12 * giu, -0.64 + 0.22 * giu), prende)
    _due(arm, p, (0.75, 0.55, 0.1), _tra((0.1, -0.1, -1.0), (0.62, -0.25, -0.74), prende), _tra((1.0, 0.0, 0.1), (0.55, 0.0, 0.8), prende))
    for s in ('.L', '.R'):
        M.POSE.piega_dita(arm, s, 14.0 * prende, pollice=16.0 * prende)
    Z.segui()


def pose_aspetta(arm, C, Z, t, T=2.0):
    _posa(arm, C, Z, t / T)
    o = math.sin(DUE_PI * t / T)
    busto(arm, avanti=-7.0 + 1.0 * o)
    testa(arm, su=11.0 + 1.0 * o, piega=3.0 * o)
    _due(arm, (0.52, -0.16, 0.10 + 0.02 * o), (0.5, 0.5, -0.6), (0.86, -0.32, 0.38), (0.05, 0.45, -0.88))
    for s in ('.L', '.R'):
        M.POSE.piega_dita(arm, s, -18.0, pollice=-8.0)
    Z.segui()


def pose_ascolta(arm, C, Z, t, T=2.0):
    _posa(arm, C, Z, t / T)
    o = math.sin(DUE_PI * t / T)
    busto(arm, avanti=5.0, lato=5.0 + 1.2 * o)
    testa(arm, su=3.0, piega=15.0 + 2.0 * o, giro=-6.0)
    braccio(arm, '.L', (0.12, -0.17, 0.27 + 0.01 * o), (0.9, -0.1, -0.5), (0.05, 0.15, 1.0), (0.95, -0.25, 0.0))
    braccio(arm, '.R', (0.06, -0.24, -0.26), (0.8, 0.3, -0.4), (-0.7, -0.6, 0.2), (0.3, -0.5, 0.8))
    Z.segui()


def pose_dirige(arm, C, Z, t, T=0.9):
    _posa(arm, C, Z, t / 2.0)
    k = liscio(0.0, 1.0, 0.0, 0.28, t) * (1.0 - liscio(0.0, 1.0, 0.62, 0.9, t))
    busto(arm, avanti=-3.0 * k, giro=-7.0 * k, lato=-3.0 * k)
    testa(arm, su=9.0 * k, piega=-7.0 * k)
    braccio(arm, '.R', _tra((0.10, -0.20, -0.28), (0.34, 0.06, 0.50), k), (0.8, 0.1, -0.5),
            _tra((-0.2, -0.5, -0.8), (0.35, 0.35, 0.87), k), _tra((0.8, -0.3, 0.3), (0.5, 0.75, -0.4), k))
    braccio(arm, '.L', (0.12, -0.20, -0.30), (0.8, 0.35, -0.4), (-0.5, -0.6, -0.5), (0.5, -0.4, 0.7))
    Z.segui()


def pose_culla(arm, C, Z, t, T=4.0):
    _posa(arm, C, Z, t / 2.0)
    o = math.sin(DUE_PI * t / T)
    busto(arm, avanti=17.0, lato=6.0 * o, giro=4.0 * o)
    testa(arm, su=-12.0, piega=-9.0 * o, giro=4.0 * o)
    _due(arm, (0.26, -0.42, -0.20), (0.9, 0.0, -0.3), (-0.45, -0.88, -0.05), (0.75, -0.35, 0.55))
    Z.segui()


def pose_abbraccia(arm, C, Z, t, T=2.0):
    _posa(arm, C, Z, t / T)
    o = math.sin(DUE_PI * t / T)
    busto(arm, avanti=24.0 + 1.0 * o, lato=4.0)
    testa(arm, su=-6.0, piega=24.0 + 1.5 * o, giro=9.0)
    _due(arm, (0.10, -0.44, -0.12 + 0.01 * o), (1.0, -0.15, -0.15), (-0.85, -0.50, 0.0), (0.45, -0.80, 0.35))
    for s in ('.L', '.R'):
        M.POSE.piega_dita(arm, s, 20.0, pollice=10.0)
    Z.segui()


def pose_mento(arm, C, Z, t, T=4.0):
    _posa(arm, C, Z, t / 2.0)
    o = math.sin(DUE_PI * t / T)
    busto(arm, avanti=20.0 + 0.8 * o)
    testa(arm, su=9.0, piega=7.0 * o)
    # i gomiti larghi davanti, le mani sotto il mento
    _due(arm, (-0.06, -0.24, 0.20), (0.55, -0.75, -0.75), (-0.15, 0.10, 1.0), (0.25, -0.95, 0.1))
    for s in ('.L', '.R'):
        M.POSE.piega_dita(arm, s, 24.0, pollice=8.0)
    Z.segui()


def pose_applaude(arm, C, Z, t, T=1.6):
    _posa(arm, C, Z, t / T)
    # due battiti per ciclo, lenti: le mani si staccano di 25 cm e si chiudono in fretta
    u = (2.0 * t / T) % 1.0
    ap = liscio(0.0, 1.0, 0.05, 0.60, u) * (1.0 - liscio(0.0, 1.0, 0.78, 0.98, u))
    busto(arm, avanti=5.0, lato=2.0 * math.sin(DUE_PI * t / T))
    testa(arm, su=3.0, piega=12.0 + 2.0 * math.sin(DUE_PI * t / T))
    _due(arm, (-0.15 + 0.17 * ap, -0.36, 0.02 + 0.02 * ap), (0.8, 0.1, -0.7), (-0.10, -0.55, 0.83), (0.98, -0.1, 0.1))
    for s in ('.L', '.R'):
        M.POSE.piega_dita(arm, s, -20.0, pollice=-6.0)
    Z.segui()


def pose_supina(arm, C, Z, t, T=2.0):
    statua = campiona(C, 'statua', 0.0, False)
    insegue = campiona(C, 'insegue', 0.0)
    u = t / T
    tent = M.mix(campiona(C, 'fluttua', u * 2.0), campiona(C, 'insegue', u % 1.0), 0.6, M.TENTACOLI)
    applica(arm, base(C, insegue, tent, statua))
    Z.leggi()
    for n in ('radice', 'campana', 'colonna_1', 'colonna_2', 'petto', 'collo', 'testa', 'mascella'):
        arm.pose.bones[n].matrix_basis = statua[n]
    M.aggiorna()
    o = math.sin(DUE_PI * u)
    busto(arm, avanti=-6.0, lato=3.0 * o)
    testa(arm, su=6.0, piega=3.0 * o)
    ap = 0.5 - 0.5 * math.cos(DUE_PI * u)
    _due(arm, _tra((0.16, -0.02, -0.42), (0.46, 0.02, -0.10), ap), (0.6, 0.6, -0.2), _tra((0.15, 0.0, -1.0), (0.85, 0.05, -0.5), ap), (0.2, 0.95, 0.1))
    Z.segui()


M.ANIMAZIONI = {
    'entra': (3.2, False, pose_entra),
    'giravolta': (3.0, False, pose_giravolta),
    'riverenza': (3.0, False, pose_riverenza),
    'aspetta_applauso': (2.0, True, pose_aspetta),
    'ascolta': (2.0, True, pose_ascolta),
    'dirige': (0.9, False, pose_dirige),
    'culla': (4.0, True, pose_culla),
    'abbraccia': (2.0, True, pose_abbraccia),
    'mento': (4.0, True, pose_mento),
    'applaude': (1.6, True, pose_applaude),
    'supina': (2.0, True, pose_supina),
}
M.FAUCE = {}


if __name__ == '__main__':
    M.main()
