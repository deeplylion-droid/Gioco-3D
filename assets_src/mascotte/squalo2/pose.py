"""Le pose estreme per provare ossa e pesi (il foglio delle pose): ognuna spinge al limite una parte del corpo."""
from posa import Posa

SU, GIU, AVANTI, INDIETRO = (0, 0, 1), (0, 0, -1), (0, -1, 0), (0, 1, 0)


def quattro_zampe():
    p = Posa(bacino=(0, .12, -.30), bacino_rot=(24, 0, 0), busto=(10, 0, 0), testa=(-34, 0, 0), testa_dritta=1, clavicole={'L': (8, 6, 0), 'R': (8, 6, 0)}, bocca=16, ringhio=.5, coda=[(4, 6)] * 6)
    p.mano('L', (.50, -.98, .135), gomito=(.6, 1, .1), dita=(.12, -1, -.12), palmo=GIU).mano('R', (-.44, -.80, .135), gomito=(-.6, 1, .1), dita=(-.12, -1, -.12), palmo=GIU)
    p.chiudi('L', 8, 24, 34).chiudi('R', 5, 26, 36, pollice=(0, 14, 20)); p.a_terra = {'L': (0, .004), 'R': (0, .004)}; p.apre = {'L': 10, 'R': 12}; p.piede('L', (.40, .28, 0), 18, 6).piede('R', (-.34, .56, 0), -18, 16); return p


def spalancato():
    p = Posa(bacino=(0, .02, .02), bacino_rot=(-14, 0, 0), busto=(-26, 0, 0), testa=(6, 0, 0), testa_dritta=1, clavicole={'L': (-6, 16, 0), 'R': (-6, 16, 0)}, bocca=52, protende=.35, muso_su=.7, ringhio=1, gola=.5, branchie=[1.] * 5, coda=[(0, 5)] * 6)
    p.mano('L', (1.20, -.52, 1.76), gomito=(.2, .8, -.6), dita=(.6, -.35, .7), palmo=(-.1, -1, -.15)).mano('R', (-1.06, -.50, 1.90), gomito=(-.2, .8, -.6), dita=(-.6, -.35, .7), palmo=(.1, -1, -.15))
    p.chiudi('L', 5, 22, 38).chiudi('R', 5, 22, 38); p.apre = {'L': 14, 'R': 16}; p.piede('L', (.42, .36, 0), 22).piede('R', (-.34, .50, 0), -22); return p


def torsione():
    p = Posa(bacino=(0, .0, -.06), busto=(4, 0, -60), testa=(0, 0, -14), testa_dritta=.6, bocca=20, coda=[(7, 2)] * 6)
    p.mano('L', (.28, -.95, 1.22), gomito=(.8, .4, -.5), relativa=(10, 0, 0)).mano('R', (-.95, .10, 1.15), gomito=(-.4, .9, -.4), relativa=(10, 0, 0)); p.chiudi('L', 10, 25, 35).chiudi('R', 10, 25, 35); p.piede('L', (.36, .32, 0), 8).piede('R', (-.30, .52, 0), -14); return p


def testa_girata():
    p = Posa(busto=(4, 0, 18), testa=(4, 0, 62), testa_dritta=.8, bocca=24, ringhio=.4, occhi=(18, 0)); p.piede('L', (.36, .34, 0), 8).piede('R', (-.30, .50, 0), -14)
    p.mano('L', (.62, -.92, .92), gomito=(.6, .8, -.3), relativa=(8, 0, 0)).mano('R', (-.60, -.86, 1.12), gomito=(-.6, .8, -.3), relativa=(8, 0, 0)); p.chiudi('L', 10, 25, 35).chiudi('R', 10, 25, 35); return p


def bocca_aperta():
    p = Posa(testa=(-10, 0, 0), testa_dritta=1, bocca=60, protende=.15, muso_su=.9, ringhio=.9, gola=.7, narici=1, lingua=(6, 6, 4), branchie=[1., .9, .8, .6, .5]); p.piede('L', (.36, .32, 0), 8).piede('R', (-.30, .50, 0), -14); return p


def morso():
    p = Posa(busto=(6, 0, 0), testa=(-6, 0, 0), testa_dritta=1, bocca=34, protende=1, muso_su=1, ringhio=.8, rovescia=1, palpebre=.15, narici=.6, gola=.2, branchie=[.3] * 5); p.piede('L', (.36, .20, 0), 8).piede('R', (-.30, .56, 0), -14, 10); return p


def pugno():
    p = Posa(testa_dritta=.5, bocca=8); p.mano('L', (.62, -.80, 1.12), gomito=(.5, .7, -.7), dita=(-.1, -.7, .7), palmo=(-.35, -.6, -.6)).mano('R', (-.62, -.82, 1.20), gomito=(-.5, .7, -.7), dita=(.1, -.7, .7), palmo=(.35, -.6, -.6))
    p.chiudi('L', 74, 86, 50, moncone=(60, 70, 40)).chiudi('R', 66, 80, 44, pollice=(34, 34, 34)); p.apre = {'L': -4, 'R': -6}; p.piede('L', (.36, .32, 0), 8).piede('R', (-.30, .50, 0), -14); return p


def mano_aperta():
    p = Posa(testa_dritta=.5, bocca=8); p.mano('L', (.66, -.80, 1.16), gomito=(.5, .7, -.7), dita=(.1, -.45, .9), palmo=(-.1, -1, -.45)).mano('R', (-.66, -.82, 1.24), gomito=(-.5, .7, -.7), dita=(-.1, -.45, .9), palmo=(.1, -1, -.45))
    p.chiudi('L', -8, 2, 4).chiudi('R', -8, 2, 4, pollice=(-6, 4, 6)); p.pollice = 48; p.apre = {'L': 18, 'R': 20}; p.piede('L', (.36, .32, 0), 8).piede('R', (-.30, .50, 0), -14); return p


def artigli_a_terra():
    p = Posa(bacino=(0, .02, -.36), bacino_rot=(28, 0, 0), busto=(14, 0, -6), testa=(-26, 0, 8), testa_dritta=1, clavicole={'L': (14, 2, 0), 'R': (4, 8, 0)}, bocca=30, ringhio=1, muso_su=.4, coda=[(-5, 8)] * 6)
    p.mano('L', (.44, -1.12, .285), gomito=(.7, .8, .5), dita=(.08, -.86, -.50), palmo=(0, .45, -.9)).mano('R', (-.50, -.82, .30), gomito=(-.7, .8, .5), dita=(-.08, -.86, -.50), palmo=(0, .45, -.9))
    p.chiudi('L', 14, 38, 56).chiudi('R', 12, 40, 58, pollice=(-14, 4, 6)); p.a_terra = {'L': (0, .010), 'R': (0, .010)}; p.apre = {'L': 14, 'R': 16}; p.dita_piede = {'L': 6, 'R': 6}; p.piede('L', (.42, .10, 0), 14, 4).piede('R', (-.36, .66, 0), -14, 34); return p


def corsa():
    p = Posa(bacino=(0, .0, -.20), bacino_rot=(16, 0, 7), busto=(12, 0, -16), testa=(-22, 0, 9), testa_dritta=1, clavicole={'L': (-14, 4, 0), 'R': (18, 2, 0)}, bocca=22, ringhio=.4, coda=[(6, 7), (5, 5), (4, 3), (3, 2), (2, 0), (2, 0)])
    p.mano('L', (.66, .06, .98), gomito=(.5, 1, .5), relativa=(20, 0, 0)).mano('R', (-.52, -1.12, .98), gomito=(-.6, .6, -.8), relativa=(-10, 0, 0)); p.chiudi('L', 25, 40, 40).chiudi('R', 5, 20, 32)
    p.piede('L', (.26, -.10, .0), 6, -12).piede('R', (-.20, 1.04, .02), -8, 58); return p


TUTTE = [('quattro zampe', quattro_zampe), ('eretto, braccia spalancate', spalancato), ('busto girato di 60', torsione), ('testa girata di 80', testa_girata), ('bocca spalancata', bocca_aperta), ('morso proteso, occhi bianchi', morso),
         ('pugno', pugno), ('mano aperta', mano_aperta), ('artigli piantati a terra', artigli_a_terra), ('corsa, falcata lunga', corsa)]
