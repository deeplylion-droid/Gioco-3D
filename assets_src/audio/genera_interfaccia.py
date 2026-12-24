"""Suoni dell'interfaccia (menu, cursori, pausa) dai pacchetti CC0 di Kenney (Interface Sounds),
appena ripuliti e normalizzati. Uscita: godot/audio/interfaccia/.
"""
import numpy as np

from comune import kenney, salva
from lib_audio import fade, lp, mix_into, n_of, pitch, trim_silence

CART = 'interfaccia'
FONTE = 'Kenney Interface Sounds (CC0)'


def pulito(nome, semitoni=0.0, taglio=12000):
    x = kenney(nome)
    if semitoni:
        x = pitch(x, semitoni)
    x = lp(x, taglio, 2)
    return fade(trim_silence(x, -55, 0.02), 0.0, 0.01)


def main():
    print('Interfaccia')
    salva(CART, 'ui_clic', pulito('click_001.ogg', -2), loudness=-22, corto=True, qualita=3, fonte=FONTE,
          nota='click_001')
    salva(CART, 'ui_scatto', pulito('toggle_002.ogg', -3, 9000), loudness=-23, corto=True, qualita=3, fonte=FONTE,
          nota='toggle_002')
    salva(CART, 'ui_cursore', pulito('tick_002.ogg', -4, 9000), loudness=-28, corto=True, qualita=3, fonte=FONTE,
          nota='tick_002')
    salva(CART, 'ui_apri', pulito('open_002.ogg', -5, 8000), loudness=-24, corto=True, qualita=3, fonte=FONTE,
          nota='open_002')
    salva(CART, 'ui_chiudi', pulito('close_002.ogg', -5, 8000), loudness=-24, corto=True, qualita=3, fonte=FONTE,
          nota='close_002')
    # pausa: lo scatto dell'interfaccia con un tonfo morbido sotto
    x = np.zeros(n_of(0.4))
    mix_into(x, pulito('switch_002.ogg', -6, 6000), 0)
    salva(CART, 'ui_pausa', fade(x, 0, 0.05), loudness=-24, corto=True, qualita=3, fonte=FONTE, nota='switch_002')
    rele()
    cera()


def rele():
    """La nave: la scelta che si sposta. Un relè dietro una lastra smaltata: la lamella (due rimbalzi) e lo smalto che
    risponde, corto e chiuso. Cinque, perché con le frecce si ripete spesso."""
    from lib_audio import bp, resonator_bank, white
    for k in range(5):
        rng = np.random.default_rng(810 + k)
        n = n_of(0.16)
        x = np.zeros(n)
        for t, g in ((0.0, 1.0), (0.011 + 0.003 * rng.random(), 0.38), (0.021 + 0.004 * rng.random(), 0.13)):
            i = n_of(t)
            m = n_of(0.0016)
            x[i:i + m] += white(m, rng) * np.hanning(m) * g
        f0 = 1180 * (1 + 0.05 * rng.uniform(-1, 1))
        corpo = resonator_bank(x, [f0, f0 * 1.71, f0 * 2.63, 410], [0.045, 0.028, 0.016, 0.03], [0.5, 0.35, 0.2, 0.8])
        y = lp(bp(x, 900, 5200, 1) * 0.5 + corpo, 5200, 2)
        salva(CART, f'ui_fuoco_{k + 1:02d}', fade(y, 0.0, 0.05), loudness=-31, corto=True, qualita=3, nota='relè e smalto')


def cera():
    """I bambini: il pastello a cera sulla carta. Fruscio granuloso con la forma di due o tre tratti."""
    from lib_audio import bp, env_points, smooth_noise, white
    for k in range(6):
        rng = np.random.default_rng(840 + k)
        dur = 0.34 + 0.12 * rng.random()
        n = n_of(dur)
        tratti = 2 + k % 2
        env = np.zeros(n)
        for j in range(tratti):
            a = dur * j / tratti + 0.012 * rng.random()
            b = min(dur - 0.01, a + dur / tratti * rng.uniform(0.62, 0.86))
            env += env_points([(0, 0), (a, 0), (a + 0.018, 1), (b - 0.03, rng.uniform(0.45, 0.8)), (b, 0), (dur, 0)], n)
        grana = np.clip(smooth_noise(n, 190, rng) * 1.6, 0, 1) ** 2 + 0.18     # i denti della carta
        x = white(n, rng) * grana * env
        y = bp(x, 700, 3400, 2) + 0.35 * bp(x, 260, 620, 2)
        salva(CART, f'cera_{k + 1:02d}', fade(y, 0.004, 0.02), loudness=-30, corto=True, qualita=3, nota='pastello a cera')


if __name__ == '__main__':
    main()
