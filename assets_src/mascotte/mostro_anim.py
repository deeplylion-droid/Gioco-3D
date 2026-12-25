"""Mostro-squalo A: l'animazione dell'inizio del gioco, scritta come funzioni del tempo e cotta
fotogramma per fotogramma sullo scheletro di mostro_rig.py (le gambe con una IK a due ossa fatta qui,
così i piedi restano piantati a terra e non scivolano).

Lo spazio è quello del modello in Blender: lo squalo parte nell'origine e guarda verso -Y, dove c'è
il giocatore (la sua testa a Y = GIOCATORE_Y); la porta tagliafuoco è dietro di lui, verso +Y, a
Y = PORTA_Y. Il giro (Godot) mette questo spazio nel corridoio.

Le fasi (secondi), le stesse che usa scripts/interni/risveglio_squalo.gd (le legge dal .json):
- 0,0  addosso al giocatore che si sveglia: chino, la testa giù all'altezza della sua faccia, la bocca
       che si apre piano; le mani artigliate ai lati della faccia;
- MINACCIA: la bocca spalancata a pochi centimetri, il fiato, piccoli scatti in avanti;
- RICHIAMO: il verso lontano di Jilly dalla porta. Si blocca, la testa scatta verso il suono, dietro
       di sé, sopra la spalla;
- ARRETRA (scelta dell'utente del 23 ottobre, "C": il giro di prima, sul posto in mezzo secondo, era goffo):
       arretra verso la porta con quattro passi pesanti senza staccare gli occhi dal giocatore, la bocca
       mezza aperta, le braccia ancora alzate; a metà uno sguardo veloce alla porta;
- GIRO: a 2,4 m dal giocatore sbuffa e si gira verso la porta in 1,1 s con tre passi; il busto resta
       indietro e la testa resta sul giocatore fino agli ultimi gradi, poi si stacca;
- ESITA (= la fine del giro, il nome resta per il gioco): parte la corsa;
- CORSA: parte, corsa pesante e piegata in avanti, il corpo che ondeggia, la coda che fa da
       contrappeso, le braccia che pompano; alla porta si abbassa e passa;
- FINE: oltre la porta (Godot la chiude e lo nasconde).
"""
import json, math
import numpy as np
from mathutils import Vector, Matrix, Quaternion, Euler

FPS = 30
# spalle e mani nella posa di riposo (le stesse giunture di mostro_rig.G)
SPALLE = {'L': (0.45, -0.58, 1.45), 'R': (-0.42, -0.52, 1.42)}
MANI_RIPOSO = {'L': (0.71, -1.06, 0.86), 'R': (-0.58, -1.06, 1.44)}
GIOCATORE_Y = -1.55      # la faccia del giocatore, davanti allo squalo
PORTA_Y = 5.95           # la porta tagliafuoco, dietro di lui
# Arretra a passi (uno ogni PASSO_ARRETRA s; i piedi avanzano verso la porta di ARRETRA_PIEDI, uno alla volta:
# il bacino sta a metà tra i due), poi il giro di T_GIRO s, poi la corsa.
X0 = 0.22               # di lato, fino al giro (m, +x verso la sua sinistra = il nord del corridoio)
X_PORTA = -0.038        # di lato nella corsa: il centro del vano della porta tagliafuoco (x del modello, non girata)
ALTO_CAVIGLIA = 0.22     # l'altezza della caviglia piantata (0,20: stinchi e piede 1-2 cm nel pavimento)
# (collaudo del 23 ottobre: con quattro passi un piede faceva 1,6 m in un passo, la gamba non ci arrivava e il piede
# strisciava; ora sei passi, nessun piede fa più di 0,8 m)
PASSO_ARRETRA = 0.4
ARRETRA_PIEDI = (('L', 0.4), ('R', 0.8), ('L', 1.2), ('R', 1.6), ('L', 2.0), ('R', 2.0))
T_GIRO = 1.1
MANI_NORD = 1.02          # fin dove arrivano i polsi verso il muro nord (x del modello), vedi mostro_rig.cuoci
MANO_R_FUORI = 0.10      # di quanto la mano destra va più in fuori nella minaccia (m), vedi posa
MANO_R_POLSO = -30.0     # e di quanto gira il suo polso (gradi attorno a z)
MANO_MUSO = 0.42          # quanto i polsi restano lontani dalla bocca e dal muso dopo il richiamo, vedi mostro_rig.cuoci
# --- dalla 0.3.23 (le tre proposte per far più paura, sì dell'utente: GDD 29f78c94) la scena comincia ANTICIPO s prima:
# - IL BUIO (A): il corridoio al buio, lui che arriva dal fondo, verso la porta, a passi lenti; la luce sfarfalla tre
#   volte (LAMPI, Godot: risveglio_squalo.gd) e a ogni lampo è più vicino; a LUCE la luce resta accesa;
# - TI ANNUSA (C): da LUCE ad APRE è chino sul giocatore, la bocca chiusa, il muso basso che passa lento dalla sua
#   sinistra alla sua destra e sale verso la faccia mentre lui si tira su, a scatti di fiuto (FIUTI); a GOCCIA una
#   goccia di bava gli cade sulla faccia (sullo schermo, Godot);
# - APRE: la bocca si spalanca, e da MINACCIA i MORSI (B): non più tre a tempo, ma due svelti, una PAUSA lunga a bocca
#   spalancata e ferma, e uno scatto improvviso fin quasi alla faccia con la bocca chiusa 0,3 s.
# - IL BAGNINO (visione «bambini e squalo», intervento 3, 24 dicembre): fra LUCE e il fiuto gli preme sul petto tre volte (SPINTE), come
#   chi prova a far respirare uno tirato fuori dall'acqua; poi annusa, apre la bocca e gli soffia dentro (SOFFIO); nella pausa a
#   bocca spalancata la mano torna sul petto e trema: si trattiene. Tutto il resto è com'era, T_SPINTE secondi dopo.
T_SPINTE = 1.9
ANTICIPO = 3.0 + T_SPINTE
FASI = dict(MINACCIA=2.4 + ANTICIPO, RICHIAMO=5.4 + ANTICIPO, ARRETRA=6.05 + ANTICIPO)
LUCE = 2.4                                   # fine del buio: la luce resta accesa
LAMPI = ((0.55, 0.16), (1.30, 0.18), (2.00, 0.20))     # (inizio, durata) dei lampi nel buio
APRE = FASI['MINACCIA'] - 0.4                # la bocca chiusa si spalanca (spalancata a MINACCIA)
GOCCIA = APRE - 0.6                          # la goccia di bava sulla faccia (sullo schermo)
ANNUSA0 = LUCE + T_SPINTE                    # da qui annusa (prima dell'intervento 3 era LUCE)
FIUTI = (ANNUSA0 + 0.45, ANNUSA0 + 1.15, ANNUSA0 + 1.75, APRE - 0.35)   # i colpi di fiuto (0,35 s l'uno)
FIATI = ((0.10, 0.75), (0.85, 0.75), (1.60, 0.80))    # (inizio, durata) dei fiati nel buio: le branchie si accendono
SPINTE = (LUCE + 0.42, LUCE + 0.98, LUCE + 1.54)   # il fondo di ogni spinta sul petto
SOFFIO = (APRE + 0.10, FASI['MINACCIA'] + 0.35)     # gli soffia in bocca (la vista si appanna, Godot)
SUONO_MINACCIA = APRE                        # quando parte squalo_minaccia (il fiato a bocca aperta)
# i morsi: (dalla MINACCIA, quanto resta chiusa); la pausa ferma a bocca spalancata
MORSI = ((0.45, 0.08), (0.85, 0.08), (2.2, 0.30))
PAUSA = (1.25, 2.05)
# l'arrivo nel buio: dalla radice a Y_BUIO (verso la porta) a 0, a passi di 0,4 m (un piede fa al più 0,8 m)
Y_BUIO = 2.6
PASSO_AVVICINA = 0.27
AVVICINA_PIEDI = (('L', 2.2), ('R', 1.8), ('L', 1.4), ('R', 1.0), ('L', 0.6), ('R', 0.2), ('L', 0.0), ('R', 0.0))
FASI.update(GIRO=round(FASI['ARRETRA'] + PASSO_ARRETRA * len(ARRETRA_PIEDI) + 0.12, 3))
FASI.update(ESITA=round(FASI['GIRO'] + T_GIRO, 3))
FASI.update(CORSA=FASI['ESITA'], PORTA=None, FINE=None)
SBUFFO = round(FASI['GIRO'] - 0.2, 3)    # lo sbuffo prima di girarsi, ancora verso il giocatore
VEL_CORSA = 4.4          # m/s (era 2,8)
ACCEL = 0.8              # secondi per arrivare alla velocità di corsa (0,42: lo scatto da cartone animato)
CADENZA = 3.0            # passi al secondo (era 2,2)


def g_(a):
    """Un istante del giro (0..1 della sua durata)."""
    return FASI['GIRO'] + a * T_GIRO


def passi_arretra():
    """[(lato, inizio, fine, y del piede a fine passo)] dei passi all'indietro."""
    return [(lato, FASI['ARRETRA'] + k * PASSO_ARRETRA, FASI['ARRETRA'] + (k + 1) * PASSO_ARRETRA - 0.04, y)
            for k, (lato, y) in enumerate(ARRETRA_PIEDI)]


def passi_avvicina():
    """[(lato, inizio, fine, y del piede a fine passo)] dei passi nel buio, verso il giocatore."""
    return [(lato, 0.1 + k * PASSO_AVVICINA, 0.1 + (k + 1) * PASSO_AVVICINA - 0.03, y)
            for k, (lato, y) in enumerate(AVVICINA_PIEDI)]


def avvicinato(t):
    """Quanto manca all'arrivo (m, verso la porta): da Y_BUIO a 0, a metà tra i due piedi, liscio a ogni passo."""
    piedi = {'L': Y_BUIO, 'R': Y_BUIO}
    for lato, a, b, y in passi_avvicina():
        piedi[lato] = liscio(piedi[lato], y, a, b, t) if t < b else y
        if t < b:
            break
    return 0.5 * (piedi['L'] + piedi['R'])


def arretrato(t):
    """Di quanto il bacino è andato indietro verso la porta (m): a metà tra i due piedi, liscio a ogni passo."""
    piedi = {'L': 0.0, 'R': 0.0}
    for lato, a, b, y in passi_arretra():
        piedi[lato] = liscio(piedi[lato], y, a, b, t) if t < b else y
        if t < b:
            break
    return 0.5 * (piedi['L'] + piedi['R'])
FINE_Y = PORTA_Y + 1.6   # dove si ferma il conto (oltre la porta, ormai chiusa)
# dietro la porta: dove si ferma la radice (il muro di fondo del vano è a Y 8,68; il muso, 1,5 m davanti alla radice
# di corsa, fermo gira di lato, vedi TESTA_GIRA: così si ferma abbastanza avanti da avere la coda oltre la porta)
Y_FERMO = 7.42
CODA_SU = 15.0           # gradi per ogni osso della coda, alzata dietro la porta
TESTA_GIRA = 70.0        # dietro la porta, fermandosi, gira la testa di lato (gradi, collo e testa insieme)
PASSO_FINE = 2.3         # di quanto la radice è andata verso la porta, arretrando e girandosi, quando parte la corsa


def liscio(a, b, t0, t1, t):
    """Da a a b tra t0 e t1, con l'accelerazione e la frenata dolci."""
    if t <= t0:
        return a
    if t >= t1:
        return b
    x = (t - t0) / (t1 - t0)
    x = x * x * x * (x * (x * 6 - 15) + 10)
    return a + (b - a) * x


def chiavi(t, punti):
    """Curva per chiavi [(t, valore)], liscia tra una chiave e l'altra (valori scalari o tuple)."""
    if t <= punti[0][0]:
        return punti[0][1]
    for (ta, va), (tb, vb) in zip(punti, punti[1:]):
        if t <= tb:
            if isinstance(va, tuple):
                return tuple(liscio(x, y, ta, tb, t) for x, y in zip(va, vb))
            return liscio(va, vb, ta, tb, t)
    return punti[-1][1]


def rumore(t, f, seme):
    """Rumore liscio (somma di seni a frequenze non multiple), da -1 a 1 circa."""
    return (math.sin(t * f * 6.283 + seme) * 0.5 + math.sin(t * f * 2.71 * 6.283 + seme * 1.7) * 0.3
            + math.sin(t * f * 5.13 * 6.283 + seme * 2.3) * 0.2)


_RITARDO = {}


def ritardo_braccia(t):
    """Nel giro le braccia restano indietro rispetto al corpo che gira (l'inerzia) e alla fine vanno un poco
    oltre e tornano: un angolo (radianti, attorno alla verticale) fatto da una molla che insegue la velocità
    del giro. Calcolata una volta a passi di 1/240 s."""
    if not _RITARDO:
        dt, th, v, k = 1.0 / 240.0, 0.0, 0.0, 0
        t0, t1 = FASI['GIRO'] - 0.2, FASI['CORSA'] + 1.2
        while t0 + k * dt <= t1:
            tt = t0 + k * dt
            om = (radice(tt + dt)[2] - radice(tt - dt)[2]) / (2 * dt)
            v += (-90.0 * (th + 0.055 * om) - 7.0 * v) * dt
            th += v * dt
            _RITARDO[k] = th
            k += 1
        _RITARDO['t0'], _RITARDO['dt'], _RITARDO['n'] = t0, dt, k
    k = int(round((t - _RITARDO['t0']) / _RITARDO['dt']))
    if k < 0 or k >= _RITARDO['n']:
        return 0.0
    return _RITARDO[k]


# ---------------------------------------------------------------- moto della radice (corsa)
def posizione_corsa(t):
    """Distanza percorsa lungo +Y dopo il giro (ESITA ha mezzo passo), e velocità. Passata la porta frena e si
    ferma con la radice a Y_FERMO: dietro la porta c'è un vano chiuso di 3 m, e di corsa il muso entrava fino a
    1,3 m nel muro di fondo mentre la porta si chiudeva (ricontrollo del 30 ottobre; c'era già nella 0.3.16)."""
    s, v = _corsa_libera(t)
    s_frena = PORTA_Y - PASSO_FINE
    if s <= s_frena:
        return s, v
    d = Y_FERMO - PORTA_Y
    a = VEL_CORSA * VEL_CORSA / (2 * d)
    tt = t - (FASI['CORSA'] + ACCEL + (s_frena - VEL_CORSA * ACCEL * 0.5) / VEL_CORSA)
    if tt >= VEL_CORSA / a:
        return s_frena + d, 0.0
    return s_frena + VEL_CORSA * tt - 0.5 * a * tt * tt, VEL_CORSA - a * tt


def _corsa_libera(t):
    t0 = FASI['CORSA']
    if t < t0:
        return 0.0, 0.0
    dt = t - t0
    if dt < ACCEL:
        # accelerazione dolce: v = V * (x^2 (3 - 2x))
        x = dt / ACCEL
        v = VEL_CORSA * x * x * (3 - 2 * x)
        s = VEL_CORSA * ACCEL * (x ** 3 - 0.5 * x ** 4)
        return s, v
    s_acc = VEL_CORSA * ACCEL * 0.5
    return s_acc + VEL_CORSA * (dt - ACCEL), VEL_CORSA


def tempo_alla_porta():
    t = FASI['CORSA']
    while True:
        s, _ = posizione_corsa(t)
        if radice(t)[1] >= PORTA_Y:
            return t
        t += 1.0 / FPS


def _cicli_fiato():
    """Gli istanti del fiato del suono squalo_minaccia (assets_src/audio/genera_squalo.py: gli stessi cicli,
    con lo stesso seme), nel tempo della scena: [(inizio, durata, 'insp' | 'esp')]."""
    rng = np.random.default_rng(2110)
    inizio = SUONO_MINACCIA                 # MINACCIA_INIZIO del suono (dalla 0.3.23 parte quando apre la bocca)
    dur = FASI['RICHIAMO'] - inizio + 0.4
    out = []
    t = 0.05
    while t < dur - 0.6:
        lungo = 1.2 if t < 1.4 else 0.85
        out.append((inizio + t, lungo * 0.45, 'insp'))
        out.append((inizio + t + lungo * 0.45, lungo * 0.55, 'esp'))
        t += lungo + rng.uniform(0.02, 0.12)
    return out


CICLI_FIATO = _cicli_fiato()


def fiato_mascella(t):
    """Da -1 (inspira: la mascella si stringe) a 1 (espira: si apre), liscio."""
    for t0, d, tipo in CICLI_FIATO:
        if t0 <= t < t0 + d:
            u = (t - t0) / d
            return math.sin(math.pi * u) * (1.0 if tipo == 'esp' else -0.6)
    return 0.0


## L'apertura della mascella (gradi) quando un morso è chiuso. 0 è la posa del modello (il sorriso scolpito), che però
## davanti lascia ancora una fessura scura fra i denti di sopra e quelli di sotto; a -6 le punte si incastrano e il
## labbro di sotto arriva alle punte di sopra, senza fessura e senza denti che si compenetrano a vista (provato con
## render di prova da davanti e dal basso a 0, -3, -6, -8, -10, -12: da -8 il labbro di sotto copre i denti di sopra).
MORSO_CHIUSA = -6.0


def morso(dt, tieni=0.08):
    """Quanto è chiusa la mascella in un morso (0..1), dt secondi dallo scatto della testa: si chiude in 0,12 s
    (chiusa da + 0,06 a + 0,06 + tieni), si riapre in 0,4 s."""
    if dt < -0.06 or dt > 0.47 + tieni:
        return 0.0
    if dt < 0.06:
        return liscio(0.0, 1.0, -0.06, 0.06, dt)
    if dt < 0.06 + tieni:
        return 1.0
    return liscio(1.0, 0.0, 0.06 + tieni, 0.47 + tieni, dt)


def fermo_nella_pausa(t):
    """1 nella pausa a bocca spalancata (testa, mani e corpo fermi), 0 fuori; entra ed esce in 0,15 s."""
    a, b = FASI['MINACCIA'] + PAUSA[0], FASI['MINACCIA'] + PAUSA[1]
    return liscio(0.0, 1.0, a - 0.15, a, t) - liscio(0.0, 1.0, b, b + 0.15, t)


def annusa(t):
    """Quanto è chino a annusare (0..1): giù dalla luce, risale verso la faccia fino ad APRE. (Collaudo di grafica-2
    su 86ab11f9: la testa scendeva già da LUCE - 0,4, nel buio, sopra la camera ancora sdraiata, e la camera saltava
    indietro di mezzo metro per restare fuori dalla pelle; ora scende solo dalla luce, mentre la camera si tira su.)"""
    return chiavi(t, [(ANNUSA0 + 0.25, 0.0), (ANNUSA0 + 0.85, 1.0), (APRE - 1.0, 0.75), (APRE - 0.05, 0.0)])


def ritira(t):
    """(0.3.23) Quanto si è ritratto col corpo per annusare (0..1): prima si ritrae (all'arrivo la testa è sopra la
    camera sdraiata), poi la testa scende davanti al petto del giocatore (annusa); torna avanti con la bocca che si
    apre. Così il muso non passa mai dove sta la camera."""
    return chiavi(t, [(ANNUSA0 - 0.1, 0.0), (ANNUSA0 + 0.35, 1.0), (APRE - 1.0, 1.0), (APRE - 0.05, 0.0)])


OCCHIATA = (-46.0, 50.0)   # di quanto gira la testa di lato nel primo e nel terzo lampo (gradi)


def sul_petto(t):
    """Quanto la mano sinistra è sul petto del giocatore (0..1): ci arriva già nel buio, così la luce la trova lì."""
    return chiavi(t, [(LUCE - 0.30, 0.0), (LUCE + 0.12, 1.0), (ANNUSA0 - 0.12, 1.0), (ANNUSA0 + 0.35, 0.0)])


def spinta(t):
    """Il peso di ogni spinta (0..1): giù in 0,14 s, un attimo ferma, su in 0,24."""
    out = 0.0
    for c in SPINTE:
        out = max(out, liscio(0.0, 1.0, c - 0.14, c, t) - liscio(0.0, 1.0, c + 0.05, c + 0.29, t))
    return out


def si_trattiene(t):
    """Nella pausa a bocca spalancata la mano torna sul petto e trema (0..1)."""
    a, b = FASI['MINACCIA'] + PAUSA[0], FASI['MINACCIA'] + PAUSA[1]
    return liscio(0.0, 1.0, a - 0.30, a + 0.05, t) - liscio(0.0, 1.0, b - 0.02, b + 0.30, t)


# dove sta il polso sinistro quando preme (spazio della radice, m): sdraiato il petto è a 0,2 m da terra, e la mano ha dita
# lunghe; nella pausa il giocatore è in ginocchio e il petto è più su
PETTO_GIU = (0.08, GIOCATORE_Y + 0.60, 0.36)
PETTO_SU = (0.14, GIOCATORE_Y + 0.52, 0.66)


def fiuto(t):
    """Gli scatti di fiuto: tre-quattro colpi svelti del muso (7 al secondo) in 0,35 s, per ogni FIUTI."""
    out = 0.0
    for t0 in FIUTI:
        if t0 <= t < t0 + 0.35:
            u = (t - t0) / 0.35
            out += math.sin(u * math.pi) * math.sin((t - t0) * 7.0 * 2 * math.pi)
    return out


def yaw_annusa(t):
    """(0.3.23) Annusando gira tutto il corpo (gradi): il muso parte dalla sinistra del giocatore e passa alla sua
    destra. Non è il giro: busto e testa non lo compensano (vedi posa, yaw_g)."""
    return chiavi(t, [(ANNUSA0 + 0.2, 0.0), (ANNUSA0 + 1.0, -42.0), (APRE - 1.4, -18.0), (APRE - 0.6, 4.0), (APRE, 0.0)])


def radice(t):
    """(x, y, yaw) della radice: fermo, arretra a passi, il giro di 180°, la corsa."""
    yaw = chiavi(t, [(g_(0.0), 0.0), (g_(1.0), math.pi)])
    # (0.3.23) annusando gira il corpo: il muso parte dalla sinistra del giocatore e passa alla sua destra
    yaw += math.radians(yaw_annusa(t))
    # mentre minaccia si sporge in avanti e indietro di qualche centimetro
    avanti = 0.0
    M = FASI['MINACCIA']
    if t < FASI['RICHIAMO']:
        # (dalla 0.3.23) fermo nella pausa, poi lo scatto fin quasi alla faccia con l'ultimo morso
        ul = M + MORSI[2][0]
        avanti = chiavi(t, [(LUCE, 0.0), (APRE, -0.04), (M, -0.10), (M + 0.6, -0.05), (M + PAUSA[0], -0.10),
                            (M + PAUSA[1], -0.10), (ul - 0.02, -0.20), (ul + MORSI[2][1] + 0.06, -0.20),
                            (ul + MORSI[2][1] + 0.4, -0.10), (FASI['RICHIAMO'], -0.08)])
    else:
        avanti = chiavi(t, [(FASI['RICHIAMO'], -0.08), (FASI['ARRETRA'], 0.0)])
    passo = arretrato(t)
    # girandosi va ancora un poco verso la porta
    passo += chiavi(t, [(g_(0.1), 0.0), (g_(1.0), 0.3)])
    s, _ = posizione_corsa(t)
    # di lato: all'inizio X0 verso il nord (la gamba destra stava nel cartello del corridoio), nel giro torna al
    # centro e nella corsa va verso il centro del vano della porta
    # (arretrando 4 cm più a nord: al primo passo il fianco dietro entrava di qualche centimetro nel cartello del
    # corridoio, ricontrollo del 30 ottobre)
    # (0.3.23) annusando anche un poco di lato, verso la sinistra del giocatore (col corpo girato, vedi yaw_annusa)
    x0 = X0 - 0.14 * annusa(t)
    x = chiavi(t, [(FASI['ARRETRA'], x0), (FASI['ARRETRA'] + 0.3, X0 + 0.04), (g_(0.12), X0 + 0.04), (g_(0.75), 0.0),
                   (FASI['CORSA'] + 0.8, X_PORTA)])
    # (0.3.23) annusando sta un poco più indietro: chino, il muso arriva davanti al petto del giocatore, a 0,4-0,5 m
    # dalla camera (sporgendosi verso di lui il muso passava dove stava la camera, appena sotto, e la camera saltava
    # via per restare fuori dalla pelle)
    avanti += 0.25 * ritira(t)
    return x, avanti + passo + s + avvicinato(t), yaw


# ---------------------------------------------------------------- appoggi dei piedi
class Piedi:
    """Dove sta ogni caviglia in ogni istante (spazio del modello), e quanto è alzata: fermi da piantati,
    quattro passi all'indietro, tre passi per girarsi, poi la corsa a passi alternati con una fase di volo."""

    def __init__(self, caviglie_riposo):
        # caviglie nella posa di riposo, nello spazio della radice: +x avanti di 0,3 m, -x dietro
        self.riposo = {s: Vector(c) for s, c in caviglie_riposo.items()}
        # in piedi per minacciare: i piedi un po' più larghi e allineati
        # (collaudo del 23 ottobre: le caviglie 2 cm più su, da fermo stinchi e piede entravano nel pavimento; il destro
        # più verso il centro: stava dentro il cartello del corridoio)
        self.fermo = {'L': Vector((0.34, 0.30, ALTO_CAVIGLIA)), 'R': Vector((-0.12, 0.42, ALTO_CAVIGLIA))}
        self.appoggi = {'L': [], 'R': []}       # (t_inizio, t_fine, posizione caviglia, yaw)
        self._costruisci()

    def _mondo(self, locale, x, y, yaw):
        c, s = math.cos(yaw), math.sin(yaw)
        return Vector((x + locale.x * c - locale.y * s, y + locale.x * s + locale.y * c, locale.z))

    def _costruisci(self):
        # fermi fino al primo passo all'indietro; poi i passi: il piede si alza, va verso la porta e si pianta
        # (gli appoggi: dalla fine del passo fino all'inizio del passo dopo dello stesso piede)
        inizio = {'L': 0.0, 'R': 0.0}
        lato0 = Vector((X0, 0.0, 0.0))
        # (dalla 0.3.23) prima l'arrivo nel buio, da Y_BUIO verso il giocatore
        dove = {s: self.fermo[s] + lato0 + Vector((0.0, Y_BUIO, 0.0)) for s in 'LR'}
        for lato, a, b, y in passi_avvicina():
            self.appoggi[lato].append((inizio[lato], a, dove[lato].copy(), 0.0))
            dove[lato] = self.fermo[lato] + lato0 + Vector((0.0, y, 0.0))
            inizio[lato] = b
        for lato, a, b, y in passi_arretra():
            self.appoggi[lato].append((inizio[lato], a, dove[lato].copy(), 0.0))
            dove[lato] = self.fermo[lato] + lato0 + Vector((0.0, y, 0.0))
            inizio[lato] = b
        # il giro: tre passi (L, R, L) mentre la radice gira di 180°; il primo appoggio di ognuno finisce quando
        # il piede si alza per il giro
        alza = {'L': g_(0.12), 'R': g_(0.42)}
        for s in 'LR':
            self.appoggi[s].append((inizio[s], alza[s], dove[s].copy(), 0.0))
        for k, (s, t0, fine) in enumerate((('L', g_(0.33), g_(0.70)), ('R', g_(0.66), FASI['CORSA'] + 0.05),
                                           ('L', g_(0.98), FASI['CORSA'] - 0.02))):
            x, y, yaw = radice(min(t0 + 0.12, g_(1.0)))
            # nel giro un poco più su: lo stinco piegato entrava nel pavimento
            self.appoggi[s].append((t0, fine, self._mondo(self.fermo[s], x, y, yaw) + Vector((0, 0, 0.07)), yaw))
        # la corsa: passi alternati, ogni appoggio centrato sotto l'anca a metà appoggio
        t = FASI['CORSA'] + 0.12
        lato = 'L'
        while t < FASI['CORSA'] + 6.0:
            _, v = posizione_corsa(t)
            v = max(v, 0.9)
            appoggio = min(0.30, 0.70 / v)
            tm = t + appoggio / 2
            x, y, yaw = radice(tm)
            off = Vector((0.26 if lato == 'L' else -0.26, 0.0, ALTO_CAVIGLIA + 0.02))
            pos = self._mondo(off, x, y, yaw)
            self.appoggi[lato].append((t, t + appoggio, pos, yaw))
            t += 1.0 / CADENZA * (1.0 if v > 2.5 else 1.2)
            lato = 'R' if lato == 'L' else 'L'

    def caviglia(self, s, t):
        """(posizione, alzata 0-1, yaw del piede)."""
        ap = self.appoggi[s]
        for i, (a, b, p, yaw) in enumerate(ap):
            if a <= t <= b:
                return p, 0.0, yaw
            if i + 1 < len(ap) and b < t < ap[i + 1][0]:
                a2, _, p2, yaw2 = ap[i + 1]
                x = (t - b) / (a2 - b)
                # prima si alza, poi va avanti, e si posa solo alla fine (se no a inizio e fine del passo il
                # piede strisciava radente al pavimento)
                xm = min(max((x - 0.18) / 0.64, 0.0), 1.0)
                xs = xm * xm * (3 - 2 * xm)
                pos = p.lerp(p2, xs)
                alza = math.sin(math.pi * x) ** 0.6
                passo = (p2 - p).length
                pos.z += alza * min(0.22, 0.06 + passo * 0.12)
                return pos, alza, yaw + (yaw2 - yaw) * xs
        return ap[-1][2], 0.0, ap[-1][3]

    def in_volo(self, t):
        return all(self.caviglia(s, t)[1] > 0.0 for s in 'LR')

    def tempi_appoggio(self, s):
        return [(a, b) for a, b, _, _ in self.appoggi[s]]


# ---------------------------------------------------------------- posa del corpo (rotazioni nel mondo)
def posa(t, piedi):
    """Rotazioni (gradi, assi del mondo del modello a riposo: x di lato, y indietro, z su) di ogni osso
    rispetto alla posa di riposo, l'abbassamento del bacino, l'apertura della mascella."""
    M, R, G, E, C = FASI['MINACCIA'], FASI['RICHIAMO'], FASI['GIRO'], FASI['ESITA'], FASI['CORSA']
    tp = tempo_alla_porta()
    p = {}
    corsa = liscio(0.0, 1.0, C - 0.12, C + 0.3, t)
    _, v = posizione_corsa(t)
    fase = (t - C) * CADENZA * math.pi            # mezzo giro per passo
    # --- quanto è chino: addosso al giocatore (testa giù), poi si raddrizza al richiamo
    A = FASI['ARRETRA']
    # arretrando resta chino (mezzo), come una bestia che non ti perde di vista; si raddrizza nel giro
    # (nel giro meno chino e meno peso sui passi: lo stinco piegato entrava nel pavimento, collaudo del 23 ottobre)
    chino = chiavi(t, [(0.0, 1.0), (R + 0.05, 1.0), (R + 0.45, 0.25), (A + 0.3, 0.55), (G - 0.3, 0.45), (G, 0.3),
                       (g_(0.6), 0.2), (C, 0.35)])
    giu = annusa(t)
    ferma = fermo_nella_pausa(t)
    # (0.3.23) chino ad annusare: il bacino più giù
    sp, pr, tr = sul_petto(t), spinta(t), si_trattiene(t)
    abbassa = 0.14 * chino + 0.22 * giu + sp * (0.10 + 0.045 * pr)
    # il peso: a ogni piede che si pianta (arretra e giro) il bacino scende e risale
    for lato, a, b, y in passi_arretra():
        abbassa += 0.045 * math.exp(-((t - b - 0.06) / 0.11) ** 2)
    for tp_ in (g_(0.33), g_(0.66), g_(0.98)):
        abbassa += 0.015 * math.exp(-((t - tp_ - 0.1) / 0.1) ** 2)
    # alla porta: si abbassa ancora per passare sotto l'architrave
    abbassa += liscio(0.0, 0.16, tp - 0.32, tp - 0.10, t) - liscio(0.0, 0.16, tp + 0.16, tp + 0.38, t)
    # la corsa: il bacino scende a ogni appoggio e risale nel volo (poco: la corsa è fluida, non saltellata)
    if corsa > 0:
        abbassa += corsa * (0.03 + 0.022 * math.cos(2 * fase))
    p['_abbassa'] = abbassa
    # alla porta (il vano è largo 1,22 m, lui con le braccia 1,8): la coda ondeggia meno
    # (resta stretto anche dopo la porta, fino a quando sparisce: il vano dietro è largo 1,8 m, e fermo con le
    # braccia e la coda larghe entrava nel muro sud)
    sbieco = liscio(0.0, 1.0, tp - 0.6, tp - 0.3, t) - liscio(0.0, 1.0, tp + 1.0, tp + 1.3, t)
    # alla porta le braccia raccolte al petto (il vano è stretto)
    stretto = liscio(0.0, 1.0, tp - 0.95, tp - 0.45, t) - liscio(0.0, 1.0, tp + 1.0, tp + 1.3, t)
    # nel giro le braccia si muovono col corpo (riscontro dell'utente sulla 0.3.16: "quando si gira mette male una
    # pinna attaccata al braccio, anche il braccio stesso; animalo un po' di più"): prima le braccia raccolte al petto
    # si incrociavano in un nodo fermo e la pinna dell'avambraccio spuntava sotto. Ora il braccio alzato resta su,
    # di fianco alla testa come nella posa (lo spazio fra braccio e testa resta, scelta A dell'utente del 29 ottobre),
    # quello che pende si piega davanti al fianco; a ogni passo dondolano opposte alle gambe, restano indietro
    # mentre il corpo gira e alla fine vanno un poco oltre (ritardo_braccia). Senza allargarsi: nel giro la mano
    # sinistra entrava nel muro nord.
    nel_giro = liscio(0.0, 1.0, G - 0.25, G + 0.12, t) - liscio(0.0, 1.0, C - 0.1, C + 0.3, t)
    a_g = min(max((t - G) / T_GIRO, 0.0), 1.0)
    dondolo = math.sin(3.0 * math.pi * a_g) * (1.0 if 0.0 < a_g < 1.0 else 0.0)
    ritardo = ritardo_braccia(t)
    # --- respiro (sempre): il petto si gonfia
    resp = math.sin(t * 2 * math.pi * (0.55 if t < R else 0.9))
    # --- bacino e busto
    # nella corsa più piegato in avanti (deciso) e con meno rollio (fluido)
    dritto = 1.0 - 0.75 * (liscio(0.0, 1.0, tp - 0.6, tp - 0.3, t) - liscio(0.0, 1.0, tp + 1.0, tp + 1.3, t))
    p['bacino'] = [('x', 5 * chino + 9 * corsa), ('z', 4 * corsa * math.sin(fase) * dritto),
                   ('y', 2.5 * corsa * math.sin(fase) * dritto)]
    # nell'esitazione si volta indietro con tutto il busto, non solo con la testa: dietro di lui il
    # giocatore deve vedergli il muso e l'occhio
    # nel giro il busto resta indietro e la testa resta sul giocatore (girano al contrario della radice) finché
    # metà giro passato; poi si staccano piano (0,8 s: legati all'angolo della radice scattavano di 150° in 0,2 s)
    # e raggiungono il corpo nei primi passi della corsa. tiene: quanto lo tiene d'occhio
    yaw_g = math.degrees(radice(t)[2]) - yaw_annusa(t)
    tiene = 1.0 - liscio(0.0, 1.0, g_(0.55), C + 0.6, t)
    torsione = -yaw_g * tiene * 0.4 / 58.0
    p['spina'] = [('x', 5 * chino + 9 * corsa + 1.5 * resp + sp * (6 + 3.5 * pr)), ('z', -4 * corsa * math.sin(fase) * dritto + 26 * torsione)]
    p['petto'] = [('x', 4 * chino + 2 * corsa - 2 * resp + sp * (4 + 3 * pr)), ('z', -6 * corsa * math.sin(fase) * dritto + 32 * torsione)]
    # alla porta il busto si piega di più
    p['spina'].append(('x', liscio(0, 10, tp - 0.32, tp - 0.10, t) - liscio(0, 10, tp + 0.16, tp + 0.38, t)))
    # (girare le spalle di sbieco portava di lato anche la testa, che sta molto avanti, e la faceva entrare nello
    # stipite: nel vano invece le braccia raccolte, il corpo al centro e niente ondeggiare di lato, vedi dritto)
    # --- collo e testa: giù verso la faccia del giocatore, poi lo scatto verso il richiamo (dietro a
    # sinistra, sopra la spalla), il giro, lo sguardo indietro al giocatore nell'esitazione
    # (lo scatto dura mezzo secondo: più svelto la pelle della bocca si strappava tra un fotogramma e
    # l'altro e nel gioco sembrava un salto)
    # al richiamo la testa scatta verso il suono (dietro, a sinistra), poi torna sul giocatore e arretra; a
    # metà uno sguardo veloce alla porta; nel giro resta sul giocatore (al contrario della radice)
    guarda = chiavi(t, [(R + 0.08, 0.0), (R + 0.55, 75.0), (A - 0.1, 75.0), (A + 0.4, 0.0), (A + 0.95, 0.0),
                        (A + 1.15, 40.0), (A + 1.4, 40.0), (A + 1.65, 0.0)])
    guarda += -yaw_g * tiene * 0.6
    # (24 dicembre) nel buio, come fanno gli squali, ti guarda di lato, un occhio per volta: nel primo lampo quello azzurro
    # dipinto, da lontano; nel terzo, vicino, la vernice che si sfoglia intorno all'occhio vero
    guarda += chiavi(t, [(0.0, OCCHIATA[0]), (0.85, OCCHIATA[0]), (1.25, 0.0), (1.52, 0.0), (1.92, OCCHIATA[1]), (LUCE - 0.12, OCCHIATA[1]), (LUCE + 0.45, 0.0)])
    alza = chiavi(t, [(R + 0.08, 0.0), (R + 0.55, -18.0), (A + 0.4, -6.0), (G, -6.0), (C, 0.0)])
    scatti = 0.0
    tremito = rumore(t, 3.0, 1.0) * (1.0 if t < R else 0.4) * (1.0 - ferma)
    # (0.3.23) i morsi: piccoli scatti i primi due, l'ultimo uno scatto fin quasi alla faccia, tenuto finché è chiusa
    if M < t < R:
        scatti = 0.0
        for k, (dm, tieni) in enumerate(MORSI):
            tc = M + dm
            if k < 2:
                scatti += math.exp(-((t - tc) / 0.09) ** 2) * 7.0
            else:
                scatti += 11.0 * (liscio(0.0, 1.0, tc - 0.12, tc, t) - liscio(0.0, 1.0, tc + tieni + 0.06, tc + tieni + 0.4, t))
    # annusando: il muso giù verso il corpo, che passa dalla sua sinistra (-) alla sua destra (+) e sale verso la
    # faccia (vedi annusa), coi colpi di fiuto
    lato_muso = chiavi(t, [(ANNUSA0, -26.0), (APRE - 1.4, -8.0), (APRE - 0.6, 10.0), (APRE, 0.0)]) * min(1.0, giu * 3.0)
    fiu = fiuto(t)
    # dietro la porta, fermandosi, gira la testa di lato (il muso non arriva al muro di fondo del vano)
    gira_testa = liscio(0.0, TESTA_GIRA, tp + 0.05, tp + 0.4, t)
    p['collo'] = [('x', 6 * chino + 0.5 * tremito - 4 * corsa + 44 * giu - sp * 6), ('z', guarda * 0.45 + gira_testa * 0.45 + 0.45 * lato_muso),
                  ('x', alza * 0.5)]
    # con la bocca spalancata il muso si alza: l'apertura guarda in avanti, verso la faccia del giocatore
    muso_su = chiavi(t, [(0.0, 0.0), (APRE - 0.3, -4.0), (M, -24.0), (R + 0.05, -24.0), (R + 0.50, 0.0)])
    p['testa'] = [('x', 4 * chino + muso_su + scatti - 6 * corsa - 3 * corsa * math.cos(2 * fase) + 24 * giu - 2.0 * fiu),
                  ('z', guarda * 0.55 + 1.5 * tremito + gira_testa * 0.55 + 0.55 * lato_muso), ('x', alza * 0.5),
                  ('y', 6 * chino * math.sin(t * 0.9) * (1.0 - ferma))]
    # --- mascella: si apre piano al risveglio, spalancata nella minaccia, mezza chiusa al richiamo, sbuffo
    # nell'esitazione, ansima nella corsa
    # arretrando la bocca mezza aperta (ringhia); lo sbuffo prima del giro; nel giro si chiude
    # (0.3.23) nel buio la bocca socchiusa, annusando chiusa, ad APRE si spalanca di colpo
    apri = chiavi(t, [(0.0, 10.0), (LUCE - 0.2, 10.0), (LUCE + 0.3, MORSO_CHIUSA + 3.0), (APRE, MORSO_CHIUSA + 3.0),
                      (APRE + 0.15, 30.0), (M, 52.0), (R + 0.05, 55.0), (R + 0.50, 30.0), (A + 0.3, 24.0),
                      (SBUFFO - 0.12, 20.0), (SBUFFO + 0.05, 34.0), (SBUFFO + 0.35, 14.0), (g_(0.6), 10.0),
                      (C, 14.0)])
    # il respiro della mascella, a tempo con il fiato del suono (squalo_minaccia, dal suo inizio a 0,8 s): si
    # apre un poco nell'espirazione e si richiude nell'inspirazione
    if t < R + 0.3:
        apri += fiato_mascella(t) * (3.0 if t < M else 6.0) * (1.0 if t < R else (R + 0.3 - t) / 0.3)
    # i tre morsi (riscontro dell'utente del 23 ottobre: "gli animerei anche la bocca"): a ogni scatto della
    # testa la mascella si chiude di colpo, chiusa quando suonano i denti (squalo_denti a scatto + 0,08 s,
    # lo schiocco del suono a + 0,12 s), poi si riapre più piano
    # Dalla 0.3.22 la bocca si chiude del tutto (riscontro dell'utente sulla 0.3.21: "la bocca non la chiude
    # completamente, dovrebbe"): prima toglieva 46 gradi da 52-59 e restavano 1-13 gradi di fessura; ora va verso
    # MORSO_CHIUSA, la bocca chiusa davvero (le arcate di sopra e di sotto si toccano, i denti si incastrano).
    if M < t < R:
        chiusa = max(morso(t - M - dm, tieni) for dm, tieni in MORSI)
        apri += (MORSO_CHIUSA - apri) * chiusa
    if corsa > 0:
        apri += corsa * 6.0 * (0.5 + 0.5 * math.sin(2 * fase + 1.0))
    p['mascella'] = [('_apri', apri)]
    # --- braccia: nella minaccia aperte ai lati della faccia del giocatore, gli artigli in avanti; al
    # richiamo si fermano; nella corsa pompano (opposte alle gambe) con il gomito piegato
    # arretrando le braccia restano mezze alzate, gli artigli verso il giocatore; giù nel giro
    braccia = chiavi(t, [(0.0, 1.0), (R + 0.1, 1.0), (A + 0.5, 0.55), (G, 0.5), (g_(0.7), 0.0)])
    # le mani con una IK (in mostro_rig.cuoci): qui dove vanno, rispetto alla spalla, nello spazio della
    # radice prima del giro (lo squalo guarda -Y). A riposo come nel modello; nella minaccia ai lati della
    # faccia del giocatore, gli artigli aperti; nella corsa pompano davanti al petto, opposte alle gambe.
    oscilla = math.sin(fase) if corsa > 0 else 0.0
    # la mano destra nella minaccia un po' più in fuori e col polso girato: da quando la sua pelle segue solo il
    # braccio (mostro_rig.pesa) le dita lunghe arrivavano a 7 cm dagli occhi, e la camera, tenuta fuori dalla pelle, si
    # spostava indietro di 20 cm (la bocca del ruggito a 0,66 m invece di 0,49). Così stanno ad almeno 26 cm. Dal
    # richiamo all'arretrare torna com'era
    minaccia_r = chiavi(t, [(0.0, 1.0), (R + 0.1, 1.0), (A + 0.5, 0.0)])
    for s, segno in (('L', 1.0), ('R', -1.0)):
        spalla = Vector(SPALLE[s])
        riposo = Vector(MANI_RIPOSO[s]) - spalla
        minaccia = Vector((0.40 * segno, GIOCATORE_Y + 0.42, 1.12 + (0.08 if s == 'R' else 0.0))) - spalla
        minaccia += Vector((0.0, 0.03, 0.03)) * rumore(t, 1.7, 2.0 + segno) * (1.0 - ferma)
        # (0.3.23) annusando la sinistra giù, accanto al giocatore, gli artigli verso di lui; la destra (a sinistra del
        # giocatore) resta alzata come nella minaccia: col corpo girato scendeva dentro il cartello del pavimento
        # bagnato, alto 0,62 m, e gli artigli pendono mezzo metro sotto il polso (ricontrollo di grafica-2 su 8e481b9c)
        if s == 'L':
            basse = Vector((0.46 * segno, GIOCATORE_Y + 0.55, 0.62)) - spalla
            minaccia = minaccia.lerp(basse, giu)
            # le tre spinte sul petto, e la mano che trema nella pausa: punti fissi nel mondo (la spalla si muove col busto,
            # la mano no), li mette mostro_rig.cuoci
            fissi = []
            if sp > 0.0:
                fissi.append((sp, Vector(PETTO_GIU) - Vector((0.0, 0.0, 0.055 * pr))))
            if tr > 0.0:
                fissi.append((tr, Vector(PETTO_SU) + Vector((math.sin(t * 81.0), 0.0, math.sin(t * 67.0 + 1.0))) * 0.006))
            p['_fissa.L'] = fissi
        # nella corsa la mano che pende si tiene su, davanti al petto (non deve strisciare a terra)
        # (meno su e più avanti di prima: alzata a 42 cm, con l'avambraccio in su, gli artigli puntavano al mento)
        su = Vector((-0.05, -0.20, 0.30)) if s == 'L' else Vector((0.0, 0.0, -0.05))
        corsa_off = riposo + su + Vector((0.0, -0.18 * oscilla * segno, 0.07 * oscilla * segno))
        resto = max(0.0, 1.0 - braccia - corsa)
        mano = riposo * resto + minaccia * braccia + corsa_off * corsa
        # raccolte: davanti al petto, vicino al centro, i gomiti stretti
        # (alla porta, chino per passare, il mento scende: le mani raccolte più in basso e un poco più larghe, se no la
        # sinistra gli passava a 6 cm; terzo ricontrollo del 30 ottobre)
        raccolta = Vector((0.22 if s == 'L' else -0.20, -0.70, 0.80)) - spalla
        # nel giro (vedi nel_giro): la sinistra pende piegata davanti al fianco, la destra resta alzata accanto
        # al muso; dondolano opposte ai passi (L, R, L) e restano indietro rispetto al giro
        if s == 'L':
            giro = Vector((0.0, -0.26 + 0.13 * dondolo, -0.40 + 0.05 * abs(dondolo)))
        else:
            # (un poco più in fuori e più giù della posa: nel giro la testa passa sopra la spalla destra, e qui la mano
            # resta lontana dal mento senza bisogno di spinte, che davano scatti)
            giro = Vector((-0.22, -0.32 + 0.08 * abs(dondolo), -0.18 + 0.04 * abs(dondolo)))
        giro.rotate(Matrix.Rotation(ritardo, 3, 'Z'))
        mano = mano.lerp(giro, nel_giro)
        mano = mano.lerp(raccolta, stretto)
        if s == 'R':
            mano = mano + Vector((-MANO_R_FUORI * minaccia_r, 0.0, 0.0))
        p['_mano.' + s] = mano
    # (nel giro i polsi seguono il dondolo, in ritardo: le mani non restano rigide)
    # (nella corsa il polso sinistro piegato in giù: gli artigli verso terra, non verso il mento)
    p['mano.L'] = [('x', 22 * sp + 14 * tr - 10 * braccia + 4 * rumore(t, 2.0, 3.0) * braccia * (1.0 - ferma) + 14 * dondolo * nel_giro + 30 * corsa),
                   ('z', math.degrees(ritardo) * 0.6 * nel_giro)]
    p['mano.R'] = [('x', 4 * rumore(t, 2.2, 5.0) * braccia * (1.0 - ferma) - 12 * dondolo * nel_giro),
                   ('z', math.degrees(ritardo) * 0.6 * nel_giro + MANO_R_POLSO * minaccia_r)]
    # --- coda: ondeggia lenta, nella corsa fa da contrappeso (in ritardo sul bacino)
    amp = (6 + 14 * corsa) * (1.0 - 0.8 * sbieco)
    # nel vano il busto si stringe di lato (mostro_rig: la scala x della spina): è largo 1,4 m, il vano 1,22 m
    p['_stringi'] = 1.0 - 0.27 * sbieco
    for k, b in enumerate(('coda1', 'coda2', 'coda3')):
        # quando si volta indietro la coda va dall'altra parte (contrappeso; e non copre il muso)
        # passata la porta, fermo nel vano, la coda si alza e si raccoglie: la porta che si chiude dietro di lui
        # la toccava (ricontrollo del 30 ottobre)
        p[b] = [('z', amp * math.sin((fase if corsa > 0 else t * 1.3) - 0.9 * (k + 1)) * (1 + 0.3 * k)
                 + 25 * torsione),
                ('x', -4 * corsa + liscio(0.0, CODA_SU, tp + 0.0, tp + 0.4, t))]
    return p


def dati_per_godot(piedi):
    """I tempi che servono al giro in Godot (camera, suoni, porta), con la durata dell'animazione."""
    tp = tempo_alla_porta()
    passi = []
    for s in 'LR':
        for a, b in piedi.tempi_appoggio(s):
            # (dalla 0.3.23 i passi dell'arrivo nel buio non si sentono: solo il fiato e le gocce)
            if a > LUCE and a < tp + 0.8:
                passi.append(round(a, 3))
    return dict(fps=FPS, durata=round(tp + 0.9, 3), porta=round(tp, 3), passi=sorted(passi), sbuffo=SBUFFO,
                ringhio=round(FASI['ARRETRA'] + 0.1, 3),
                giocatore_y=GIOCATORE_Y, porta_y=PORTA_Y, luce=LUCE, lampi=[list(l) for l in LAMPI], apre=APRE,
                goccia=round(GOCCIA, 3), fiuti=[round(f, 3) for f in FIUTI], suono_minaccia=SUONO_MINACCIA,
                fiati=[list(f) for f in FIATI], spinte=[round(x, 3) for x in SPINTE], annusa_da=round(ANNUSA0, 3), soffio=[round(x, 3) for x in SOFFIO],
                morsi=[[round(FASI['MINACCIA'] + dm, 3), tieni] for dm, tieni in MORSI],
                pausa=[round(FASI['MINACCIA'] + PAUSA[0], 3), round(FASI['MINACCIA'] + PAUSA[1], 3)],
                **{k.lower(): v for k, v in FASI.items() if v is not None})
