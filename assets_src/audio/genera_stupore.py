"""I suoni nuovi della build di stupore: ricette in ricette.py, un seme per gruppo (rifarne uno non cambia gli altri).
Uso: genera_stupore.py [gruppo ...]     gruppi: firma lei testa acqua nave corpo bambini note
Dopo: catalogo.py, licenze.py, controllo.py. I suoni intonati finiscono anche in altezze.json, che il controllo verifica."""
import json
import os
import sys

import numpy as np

import ricette as R
from comune import QUI, salva
from lib_audio import SR, hp, lp, mono, n_of, normalize_lufs, reverb

ALTEZZE = {}


def intona(nome, m, da=.05, a=None):
    ALTEZZE[nome] = [[da, a, m]]


def firma():
    for k in range(6):
        rng = np.random.default_rng(5100 + k)
        x = R.firma(rng)
        c = R.scarti(x, [(i * .4, .4, m - 24) for i, (m, _) in enumerate(R.CODA[:5])] + [(1.93, .4, R.CODA[5][0] - 24)])
        assert max(map(abs, c)) < 40, ('firma stonata', k, c)
        print('   scarti (centesimi):', ' '.join('%+.0f' % q for q in c))
        for nome, y, l in zip(('lontano', 'vicino', 'orecchio'), R.tre_piani(rng, x, [0, .4, .8, 1.2, 1.6, 2.0]), (-32, -25, -31)):
            salva('lei', f'lei_firma_{nome}_{k + 1:02d}', y, loudness=l, picco=-3, qualita=6,
                  nota='la firma: mi re re si sol, e il si che muore; ' + {'lontano': 'nei tubi', 'vicino': 'nella stanza', 'orecchio': "all'orecchio, solo aria"}[nome])


def lei():
    rng = np.random.default_rng(5200)
    for k in range(3):
        salva('lei', f'lei_mm_{k + 1:02d}', R.mm(rng, k * 2), loudness=-26, corto=True, qualita=6)
    salva('lei', 'lei_contenta', R.umore(rng, [55, 59, 62]), loudness=-28, qualita=6)
    salva('lei', 'lei_delusa', R.umore(rng, [59]), loudness=-28, qualita=6)
    for k in range(6):
        salva('lei', f'lei_mano_{k + 1:02d}', R.mano_bagnata(rng), loudness=-14, corto=True, picco=-1.5, qualita=6)
    for k in range(5):
        salva('lei', f'lei_tentacolo_{k + 1:02d}', R.tentacolo(rng), loudness=-15, corto=True, picco=-1.5, qualita=6)
    for k in range(3):
        salva('lei', f'lei_dita_vetro_{k + 1:02d}', R.dita_vetro(rng, 1.3 + k * .3), loudness=-28, qualita=6)
    salva('lei', 'lei_strappo', R.strappo_vinile(rng), loudness=-13, corto=True, picco=-1.5, qualita=6)
    salva('lei', 'lei_applauso_due', R.applauso(rng, 1), loudness=-28, qualita=5)
    salva('lei', 'lei_applauso_molti', R.applauso(rng, 6, 5.0), loudness=-26, qualita=5)
    salva('lei', 'lei_tubo_corre_loop', R.tubo_corre_loop(rng), loudness=-22, qualita=5)
    # al portello: le sei note, chiare, senza niente sotto; la settima a parte, sbagliata e giusta
    r = np.random.default_rng(5250)
    salva('lei', 'lei_portello_sei', mono(reverb(R.firma(r, -24, .62), R.ir_sala(), wet=.08, dry=1, tail=False)), loudness=-24, qualita=6)
    for nome, m in (('sbagliata', 61), ('giusta', 60)):
        salva('lei', f'lei_settima_{nome}', R.in_testa(r, [(0, 1.9, R.hz(m), 'u')], .6), loudness=-27, qualita=6)
        intona(f'lei/lei_settima_{nome}', m, .5, 1.6)


def testa():
    rng = np.random.default_rng(5300)
    d = .62
    sei = [(k * d, d if k < 5 else 1.5, R.hz(m - 24), 'u') for k, (m, _) in enumerate(R.CODA)]
    salva('giocatore', 'testa_canticchia', R.in_testa(rng, sei), loudness=-28, picco=-6, qualita=6, nota='dentro la testa, a bocca chiusa: sei note')
    salva('giocatore', 'testa_settima', R.in_testa(np.random.default_rng(5300), [(0, 2.6, R.hz(60), 'u')], 1.0), loudness=-29, picco=-6, qualita=6,
          nota='la settima, nel nero alla fine: la stessa voce del risveglio')
    intona('giocatore/testa_settima', 60, .5, 2.2)
    for k in range(2):
        r = np.random.default_rng(5320 + k)
        m = [(0, .32, R.hz(64), 'u'), (.32, .32, R.hz(62), 'u'), (.64, .5, R.hz(62), 'u')]
        salva('giocatore', f'testa_nuca_{k + 1:02d}', R.in_testa(r, m, .2), loudness=-36, picco=-12, qualita=6, nota="l'acqua di lei nella tanica canticchia dietro la nuca")
    salva('giocatore', 'fischio_orecchie', R.fischio_orecchie(rng), loudness=-40, picco=-20, qualita=5)


def acqua():
    rng = np.random.default_rng(5400)
    for k in range(3):
        n = f'goccia_nota_{k + 1:02d}'
        salva('ambiente', n, R.goccia_intonata(rng), loudness=-22, corto=True, qualita=6, nota='goccia intonata su do6: il gioco la porta sulla nota (Spartito)')
        intona('ambiente/' + n, 84, .01, .12)
        salva('ambiente', f'goccia_contraria_{k + 1:02d}', R.goccia_contraria(rng), loudness=-25, corto=True, qualita=6)
    for k in range(4):
        salva('ambiente', f'goccia_sciabordio_{k + 1:02d}', R.sciabordio(rng, 2.2 + k * .3), loudness=-28, qualita=5)


def nave():
    rng = np.random.default_rng(5500)
    salva('ambiente', 'mare_ricade', R.mare_ricade(rng), loudness=-15, picco=-1.5, qualita=6)
    for k, f in enumerate((.35, .65, 1.0)):
        salva('ambiente', f'mare_colpo_{k + 1:02d}', R.mare_colpo(rng, f), loudness=-18, picco=-1.5, qualita=5)
    for k in range(4):
        salva('ambiente', f'nave_catena_{k + 1:02d}', R.catena(rng), loudness=-20, corto=True, qualita=5)
    for k in range(4):
        salva('effetti', f'rele_{k + 1:02d}', R.rele(rng), loudness=-20, corto=True, qualita=5)
    salva('ambiente', 'nave_nota_loop', R.nota_scafo_loop(rng), loudness=-26, qualita=6, nota='lo scafo su un sol (98 Hz): il gioco lo porta sulla nota')
    intona('ambiente/nave_nota_loop', 43)


def corpo():
    rng = np.random.default_rng(5600)
    for che, lu in (('metallo', -21), ('grata', -23), ('moquette', -27), ('legno', -22), ('vetroresina', -21), ('gomma', -25)):
        for k in range(8):
            salva('giocatore', f'pavimento_{che}_{k + 1:02d}', R.corpo_pavimento(rng, che), loudness=lu + rng.uniform(-.8, .8), corto=True, qualita=4)
    for k in range(8):
        salva('giocatore', f'suola_bagnata_{k + 1:02d}', R.suola_bagnata(rng), loudness=-25, corto=True, qualita=4)
    for k in range(6):
        for nome, dd, df, p, l in (('calmo', 1.55, 2.1, 0, -39), ('corsa', .55, .7, .35, -31), ('paura', .6, .8, 1.0, -35)):
            j = rng.uniform(.9, 1.1)
            salva('giocatore', f'fiato_{nome}_dentro_{k + 1:02d}', R.fiato(rng, True, dd * j, p), loudness=l - 2, corto=True, qualita=4)
            salva('giocatore', f'fiato_{nome}_fuori_{k + 1:02d}', R.fiato(rng, False, df * j, p), loudness=l, corto=True, qualita=4)
    for k in range(2):
        salva('giocatore', f'fiato_trattiene_{k + 1:02d}', R.fiato(rng, True, .4, .3), loudness=-35, corto=True, qualita=4)
        salva('giocatore', f'fiato_lascia_{k + 1:02d}', R.fiato(rng, False, 1.7, .5), loudness=-33, corto=True, qualita=4)
    salva('giocatore', 'fiato_boccata', R.boccata(rng), loudness=-25, corto=True, qualita=6)


def bambini():
    rng = np.random.default_rng(5700)
    for k in range(3):
        salva('bambini', f'bimbo_nocche_{k + 1:02d}', R.tre_nocche(rng), loudness=-22, corto=True, qualita=6, nota='tre nocche di mattonella: dicono sempre il vero')
    for k in range(6):
        salva('bambini', f'bimbo_risatina_{k + 1:02d}', R.risatina(rng), loudness=-30, corto=True, qualita=6)
    for k in range(5):
        salva('bambini', f'bimbo_pastello_{k + 1:02d}', R.pastello(rng, rng.uniform(1.1, 2.0)), loudness=-30, corto=True, qualita=5)
    coda = [(k * .52, .52 if k < 5 else 1.2, m - 12) for k, (m, _) in enumerate(R.CODA)]
    salva('bambini', 'bimbo_canticchia', R.bimbo_note(rng, [(a, d, R.hz(m, rng.normal(0, 14))) for a, d, m in coda]), loudness=-30, qualita=6, nota='il cubo: sei note a bocca chiusa')
    from lib_audio import mix_into, pan
    coro = np.zeros((n_of(5.4), 2))
    for k, (a, d, m) in enumerate(coda):
        r = np.random.default_rng(5750 + k)
        mix_into(coro, pan(R._norm(R.bimbo_note(r, [(0, d, R.hz(m, r.normal(0, 18)))], k == 0)), [-.8, -.5, -.15, .25, .55, .8][k]), n_of(.2 + a))
    salva('bambini', 'bimbi_coro_sei', coro, loudness=-32, qualita=6, nota='sei bambini, una nota per uno')


def note():
    rng = np.random.default_rng(5800)
    salva('enigmi', 'nota_vetro', R.nota_vetro(rng), loudness=-20, qualita=6, nota='vetro su do6: il gioco lo porta sulla nota')
    salva('enigmi', 'nota_vuota', R.nota_vetro(rng, vuota=True), loudness=-22, corto=True, qualita=6, nota='il rosa delle pozze: il do, muto')
    salva('enigmi', 'nota_campana', R.campana(rng), loudness=-17, qualita=6, nota="l'ottone dello show su do5")
    intona('enigmi/nota_vetro', 84)
    intona('enigmi/nota_campana', 72)


GRUPPI = {f.__name__: f for f in (firma, lei, testa, acqua, nave, corpo, bambini, note)}

if __name__ == '__main__':
    for g in sys.argv[1:] or GRUPPI:
        GRUPPI[g]()
    p = os.path.join(QUI, 'altezze.json')
    v = json.load(open(p, encoding='utf-8')) if os.path.exists(p) else {}
    v.update(ALTEZZE)
    json.dump(dict(sorted(v.items())), open(p, 'w', encoding='utf-8'), indent=1)
