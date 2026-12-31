"""La bocca del mostro-squalo A, per lo scheletro nuovo. Il modello non cambia: a riposo la pelle, i denti e la gengiva scolpita sono al
loro posto di prima, al decimo di millimetro. Qui si aggiunge quello che serve perché la bocca reciti davvero:
1. il taglio A lungo il solco fra il palato e il pavimento della bocca, da un angolo all'altro (la mascella si apre);
2. il taglio B lungo la gengiva di sopra, davanti ai denti: la mascella di sopra (denti, gengiva, palato) può uscire in avanti e in
   giù come negli squali veri, e fra il labbro e i denti si stende una gengiva nuova, che a riposo è chiusa nel taglio;
3. la cavità: palato con le pieghe, guance, pavimento, gola che scende; la lingua; i cinque file di denti già approvate (sono la
   stessa funzione di mostro_bocca.py, rimesse sulla superficie nuova).
Le linee dei tagli sono state scelte a occhio sul modello (punti in coordinate cilindriche attorno al muso, assi della testa)."""
import numpy as np
import base as B, ossa as O, carne
from taglio import Mesh, affetta, infittisci

C = np.array((.147, -.80, 1.60))                      # il centro del muso: attorno a questo asse (O.TESTA_Z) si misurano gli angoli
# il solco (taglio A): angolo attorno al muso (gradi, - la sua destra), altezza
SOLCO = np.array([(-72.3, .0076), (-70.9, .0063), (-68.6, .0005), (-66.5, -.0035), (-64.3, -.0062), (-61.9, -.0133), (-59.1, -.0212), (-54.9, -.0310), (-48.7, -.0470), (-43.2, -.0567), (-38.9, -.0636),
                  (-27.2, -.0745), (-11.6, -.0722), (-1., -.0709), (10.5, -.0668), (24.8, -.0593), (30.9, -.0522), (37.4, -.0453), (45.3, -.0371), (48.8, -.0317), (51.2, -.0254), (54.3, -.0191), (57.3, -.0155),
                  (60., -.0095), (61.9, -.0030), (62.9, .0010), (65.7, .0080), (67.5, .0128), (70., .0157)])
# la gengiva di sopra, davanti ai denti (taglio B): angolo, raggio, altezza
GENGIVA = np.array([(-50., .2165, .0086), (-46.4, .2207, .0052), (-43.5, .2230, .0018), (-40.2, .2261, -.0043), (-36.8, .2285, -.0115), (-33.3, .2345, -.0140), (-28.3, .2458, -.0200), (-24.3, .2548, -.0254),
                    (-19.9, .2619, -.0260), (-12.6, .2716, -.0258), (-8.3, .2783, -.0249), (-4.4, .2813, -.0238), (.1, .2813, -.0229), (5., .2812, -.0239), (9.4, .2775, -.0240), (14.1, .2715, -.0244), (20.1, .2600, -.0243),
                    (24.2, .2560, -.0231), (27.2, .2500, -.0230), (31., .2440, -.0214), (34.4, .2398, -.0168), (38., .2344, -.0130), (41., .2295, -.0099), (43.4, .2260, -.0080), (46.8, .2190, -.0051), (49.8, .2140, -.0017), (53.2, .2115, .0023)])


def cilindro(P):
    """(angolo in gradi, raggio, altezza) attorno all'asse del muso"""
    q = np.asarray(P, float) - C; x, y, z = q @ O.TESTA_X, q @ O.TESTA_Y, q @ O.TESTA_Z; return np.degrees(np.arctan2(x, -y)), np.hypot(x, y), z


def dal_cilindro(a, r, z):
    a = np.radians(np.asarray(a, float)); r, z = np.asarray(r, float), np.asarray(z, float); return C + (r * np.sin(a))[..., None] * O.TESTA_X - (r * np.cos(a))[..., None] * O.TESTA_Y + z[..., None] * O.TESTA_Z


def carica():
    g = B.Glb(B.SORGENTE); p = g.j['meshes'][0]['primitives'][0]; a = p['attributes']; P = B.in_blender(g.acc(a['POSITION']).astype(float)); UV = np.c_[g.acc(a['TEXCOORD_0']).astype(float), B.in_blender(g.acc(a['NORMAL']).astype(float))]; F = g.acc(p['indices']).reshape(-1, 3).astype(np.int32)
    l, Q, G, ok = B.salda(P, F); m = Mesh(Q, G[ok].astype(np.int32), UV[F[ok]], np.zeros(ok.sum(), np.int16), ['mostro_squalo_A']); fessure(m); return m


def fessure(m):
    """Il modello ha 81 fessure di spessore zero (un vertice appoggiato in mezzo al lato lungo del triangolo accanto): da fermo non si vedono, ma sotto la
    deformazione si aprirebbero in crepe nere. Il vertice entra nel lato: il triangolo accanto si divide lì, con le sue UV, e la rete torna intera."""
    e, n = B.lati(m.F); vic = {}
    for i, j in e[n == 1]: vic.setdefault(int(i), []).append(int(j)); vic.setdefault(int(j), []).append(int(i))
    F, U, M_ = [tuple(int(x) for x in f) for f in m.F], [np.array(u) for u in m.UV], [int(x) for x in m.mat]; di = {}
    for f in range(len(F)):
        for k in range(3):
            if F[f][k] in vic and F[f][(k + 1) % 3] in vic: di[(F[f][k], F[f][(k + 1) % 3])] = f
    def inserisci(p, q, dentro):
        """i vertici [dentro] (in ordine da p a q) entrano nel lato p -> q della faccia che ce l'ha"""
        f = di.pop((p, q)); k = F[f].index(p); d = F[f][(k + 2) % 3]; up, uq, ud = U[f][k], U[f][(k + 1) % 3], U[f][(k + 2) % 3]; l = m.P[q] - m.P[p]; c = [p] + dentro + [q]; t = [np.clip((m.P[x] - m.P[p]) @ l / max(l @ l, 1e-12), 0, 1) for x in c]; t[0], t[-1] = 0., 1.; uv = [up * (1 - x) + uq * x for x in t]
        for i in range(len(c) - 1):
            nf, nu = (c[i], c[i + 1], d), np.stack([uv[i], uv[i + 1], ud])
            if i == 0: F[f], U[f] = nf, nu; g = f
            else: g = len(F); F.append(nf); U.append(nu); M_.append(M_[f])
            for x, y in ((nf[0], nf[1]), (nf[1], nf[2]), (nf[2], nf[0])):
                if x in vic and y in vic: di[(x, y)] = g
    fatti = set(); quante = 0
    for v in vic:
        if v in fatti: continue
        c = [v]; fatti.add(v)
        while True:
            su = [x for x in vic[c[-1]] if x not in fatti]
            if not su: break
            c.append(su[0]); fatti.add(su[0])
        if not 3 <= len(c) <= 4: continue
        if (c[0], c[1]) not in di: c = c[::-1]                  # il verso delle facce accanto
        D_ = np.linalg.norm(m.P[c][:, None] - m.P[c][None], axis=2); i, j = np.unravel_index(np.argmax(D_), D_.shape); c = c[i:] + c[:i]; j = (j - i) % len(c); ab = m.P[c[j]] - m.P[c[0]]; t = {x: (m.P[x] - m.P[c[0]]) @ ab / (ab @ ab) for x in c}; t[c[0]], t[c[j]] = -1., 2.
        # le due strade fra i due capi: ognuna riceve i vertici dell'altra
        una, altra = c[:j + 1], c[j:] + [c[0]]
        for strada, ospiti in ((una, altra[1:-1]), (altra, una[1:-1])):
            for p, q in zip(strada, strada[1:]):
                dentro = sorted([x for x in ospiti if min(t[p], t[q]) < t[x] < max(t[p], t[q])], key=lambda x: t[x], reverse=t[p] > t[q])
                if dentro: inserisci(p, q, dentro)
        quante += 1
    m.F = np.array(F, np.int32); m.UV = np.array(U, float); m.mat = np.array(M_, m.mat.dtype); e, n = B.lati(m.F); print('FESSURE chiuse:', quante, '; bordi aperti rimasti', int((n == 1).sum()), '; lati con più di due facce', int((n > 2).sum()))


def tagli(m):
    """i due tagli; restituisce (catena del solco, catena della gengiva), ognuna (vertici di sopra, vertici di sotto) da destra a sinistra (-x -> +x)"""
    a, r, z = cilindro(m.P); s = z - np.interp(a, SOLCO[:, 0], SOLCO[:, 1]); dentro = (a > SOLCO[0, 0]) & (a < SOLCO[-1, 0]) & (r > .05) & (r < .30) & (np.abs(s) < .05)
    N = B.normali(m.P, m.F); fuori = np.cross(m.P[m.F[:, 1]] - m.P[m.F[:, 0]], m.P[m.F[:, 2]] - m.P[m.F[:, 0]]); cen = m.P[m.F].mean(1); rad = cen - C; rad = rad - np.outer(rad @ O.TESTA_Z, O.TESTA_Z)
    ra, rr, rz = cilindro(cen); cand = dentro[m.F].all(1)
    A = affetta(m, s, cand); print('TAGLIO A (solco):', [(len(c[0]), 'chiusa' if c[2] else 'aperta') for c in A])
    a, r, z = cilindro(m.P); s = np.interp(a, GENGIVA[:, 0], GENGIVA[:, 1]) - r; zz = z - np.interp(a, GENGIVA[:, 0], GENGIVA[:, 2]); dentro = (a > GENGIVA[0, 0]) & (a < GENGIVA[-1, 0]) & (np.abs(s) < .06) & (np.abs(zz) < .035)
    n = np.cross(m.P[m.F[:, 1]] - m.P[m.F[:, 0]], m.P[m.F[:, 2]] - m.P[m.F[:, 0]]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12); cen = m.P[m.F].mean(1); ca, cr, cz = cilindro(cen)
    cand = dentro[m.F].all(1) & (np.abs(cz - np.interp(ca, GENGIVA[:, 0], GENGIVA[:, 2])) < .018) & (n @ O.TESTA_Z < .15)
    Bb = affetta(m, s, cand); print('TAGLIO B (gengiva):', [(len(c[0]), 'chiusa' if c[2] else 'aperta') for c in Bb]); return A, Bb


def testa_a_mondo(p):
    """dalle coordinate della testa (di lato, indietro, su; origine in C) a quelle del modello"""
    p = np.asarray(p, float); return C + p[..., :1] * O.TESTA_X + p[..., 1:2] * O.TESTA_Y + p[..., 2:3] * O.TESTA_Z


def mondo_a_testa(p):
    q = np.asarray(p, float) - C; return np.stack([q @ O.TESTA_X, q @ O.TESTA_Y, q @ O.TESTA_Z], -1)


def lungo(P):
    l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; return l / max(l[-1], 1e-12)


def ricampiona(P, n):
    """n punti a passo uguale lungo la polilinea P (capi compresi)"""
    t = lungo(P); u = np.linspace(0, 1, n); return np.stack([np.interp(u, t, P[:, k]) for k in range(P.shape[1])], 1)


def lampo(m, a, b, uva, uvb, mat, verso):
    """cuce due file di vertici (indici a e b, tutte e due nello stesso verso) con una striscia di triangoli; [verso]: da che parte
    deve guardare la faccia (direzione per ogni punto della fila a, oppure una sola)"""
    ta, tb = lungo(m.P[a]), lungo(m.P[b]); i = j = 0; F, U = [], []
    while i < len(a) - 1 or j < len(b) - 1:
        if j == len(b) - 1 or (i < len(a) - 1 and ta[i + 1] <= tb[j + 1]): F.append((a[i], a[i + 1], b[j])); U.append((uva[i], uva[i + 1], uvb[j])); i += 1
        else: F.append((a[i], b[j + 1], b[j])); U.append((uva[i], uvb[j + 1], uvb[j])); j += 1
    gira_e_metti(m, F, U, mat, verso, len(a))


def gira_e_metti(m, F, U, mat, verso, n=None):
    F = np.array(F, np.int32); U = np.array(U, float); ok = B.buone(F); F, U = F[ok], U[ok]; p = m.P[F]; nn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); v = np.asarray(verso, float)
    v = v if v.ndim == 1 else None
    if v is None: raise ValueError
    # il verso si decide tutto insieme (la striscia è orientata sempre uguale): così non si girano i triangoli quasi vuoti
    if (nn @ v).sum() < 0: F = F[:, ::-1]; U = U[:, ::-1]
    m.facce(F, U, mat)


def cavita(m, su, giu):
    """La cavità della bocca, attaccata ai due bordi del taglio A. Modellata a riposo, in coordinate della testa: dal solco si apre in un
    palato con le pieghe di traverso e in un pavimento che scende dietro le gengive di sotto, poi si stringe nella gola e scende."""
    M = 34; Esu, Egiu = mondo_a_testa(ricampiona(m.P[su], M)), mondo_a_testa(ricampiona(m.P[giu], M))
    # gli anelli: sopra da destra a sinistra, poi sotto da sinistra a destra
    E = np.r_[Esu, Egiu[::-1]]; n = len(E); lato = np.r_[np.ones(M), -np.ones(M)]; u = np.r_[np.linspace(0, 1, M), np.linspace(1, 0, M)]        # u: da destra a sinistra
    ang = np.pi * (1 - u); arco = np.sin(np.pi * u)
    # dove passa ogni anello: (quanto dietro, mezza larghezza, altezza del soffitto, altezza del pavimento, centro in altezza)
    gola = lambda y, a, z1, z0, zc: np.stack([a * np.cos(ang), np.full(n, y), np.where(lato > 0, zc + (z1 - zc) * np.sin(ang) ** .8, zc - (zc - z0) * np.sin(ang) ** .8)], 1)
    chiave = [(.0, None), (.30, gola(-.035, .185, .004, -.108, -.040)), (.52, gola(.045, .140, .012, -.105, -.040)), (.70, gola(.115, .098, .006, -.092, -.042)), (.84, gola(.185, .066, -.012, -.088, -.048)), (1., gola(.265, .046, -.045, -.108, -.074))]
    anelli = [E]; T = [0.]; K = 15
    for k in range(1, K + 1):
        t = k / K; i = max(j for j in range(len(chiave)) if chiave[j][0] <= t); i = min(i, len(chiave) - 2); a = E if chiave[i][1] is None else chiave[i][1]; f = (t - chiave[i][0]) / (chiave[i + 1][0] - chiave[i][0]); f = f if i else f ** .85
        R = a * (1 - f) + chiave[i + 1][1] * f
        # il soffitto e il pavimento si staccano subito dal solco (se no a bocca chiusa si toccano), le pieghe del palato
        stacco = np.sin(np.pi * min(t * 2.2, 1)) * arco; R[:, 2] += np.where(lato > 0, .010, -.018) * stacco
        piega = .0035 * np.sin(k * np.pi) + (.0040 * (1 if k % 2 else -1) * np.where(lato > 0, 1, .35) * arco * (t < .75)); R[:, 2] += piega
        anelli.append(R); T.append(t)
    idx = []; vv = np.array(T)
    for k in range(1, K + 1):
        P = testa_a_mondo(anelli[k]); UV = np.stack([np.arange(n) / n, np.full(n, vv[k])], 1); idx.append(m.aggiungi(P, np.zeros((0, 3)), np.zeros((0, 3, 2)), 'bocca_interno', pezzo=PEZZI['cavita_su']))
        m.extra['pezzo'][idx[-1][M:]] = PEZZI['cavita_giu']; m.extra['prof'][idx[-1]] = vv[k]; m.extra['giro'][idx[-1]] = u
    # le facce fra gli anelli: guardano dentro la bocca
    asse = [testa_a_mondo(a.mean(0)) for a in anelli]
    for k in range(K - 1):
        a, b = idx[k], idx[k + 1]; F, U = [], []
        for i in range(n):
            j = (i + 1) % n; ui, uj = i / n, (i + 1) / n; F += [(a[i], a[j], b[j]), (a[i], b[j], b[i])]; U += [((ui, vv[k + 1]), (uj, vv[k + 1]), (uj, vv[k + 2])), ((ui, vv[k + 1]), (uj, vv[k + 2]), (ui, vv[k + 2]))]
        F = np.array(F); p = m.P[F]; nn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); dentro = (asse[k + 1] + asse[k + 2]) / 2 - p.mean(1)
        if ((nn * dentro).sum(1)).sum() < 0: F = F[:, ::-1]; U = [x[::-1] for x in U]
        m.facce(F, U, 'bocca_interno')
    # il fondo della gola
    fondo = m.aggiungi([m.P[idx[-1]].mean(0) + O.TESTA_Y * .02], np.zeros((0, 3)), np.zeros((0, 3, 2)), 'bocca_interno', pezzo=PEZZI['cavita_su'], prof=1., giro=.5)[0]
    F = [(idx[-1][i], idx[-1][(i + 1) % n], fondo) for i in range(n)]; gira_e_metti(m, F, [((i / n, 1), ((i + 1) / n, 1), (.5, 1)) for i in range(n)], 'bocca_interno', -O.TESTA_Y)
    # il primo anello cucito ai bordi veri del taglio
    a = idx[0]; uvs = lambda ii, y, da, a_: np.stack([np.linspace(da, a_, len(ii)), np.full(len(ii), y)], 1); du, dg = (0, (M - 1) / n), ((n - 1) / n, M / n)
    lampo(m, su, a[:M], uvs(su, 0, *du), uvs(a[:M], vv[1], *du), 'bocca_interno', -O.TESTA_Z); lampo(m, giu, a[M:][::-1], uvs(giu, 0, *dg), uvs(a[:M], vv[1], *dg), 'bocca_interno', O.TESTA_Z)
    # gli angoli: il capo del taglio con i due capi dell'anello
    for v, i, j, d, x in ((su[0], a[0], a[-1], O.TESTA_X, 0.), (su[-1], a[M - 1], a[M], -O.TESTA_X, (M - .5) / n)): gira_e_metti(m, [(v, i, j)], [((x, 0), (x - (.5 / n if x else 0), vv[1]), (x + (.5 if x else -1) / n, vv[1]))], 'bocca_interno', d)
    return idx, M


def pelle_chiusa(mat, nomi, F, pz):
    """le facce della superficie chiusa del corpo: pelle, bordi, cavità della bocca e gengiva che si stende (senza lingua, denti e occhi)"""
    return np.isin(mat, [i for i, n in enumerate(nomi) if n in ('mostro_squalo_A', 'bocca_interno', CARNE)]) & (pz[F[:, 0]] != PEZZI['lingua'])


PEZZI = {'pelle': 0, 'cavita_su': 1, 'cavita_giu': 2, 'striscia': 3, 'lingua': 4, 'denti_su': 5, 'denti_giu': 6, 'occhio.L': 7, 'occhio.R': 8, 'tappo_su': 9, 'tappo_giu': 10}


# dove stanno i denti davanti di sopra (angolo attorno al muso): sopra ognuno la gengiva fa un rigonfio
RADICI = np.array([-46., -39.5, -31.5, -22.5, -13.2, -4.6, 5.4, 14.6, 22.8, 29.2, 36.0, 41.5, 47.5])


CARNE = 'carne_bocca'             # il materiale della gengiva che si stende e della lingua (texture in carne.py)


def striscia(m, lab, den, righe=9):
    """la gengiva nuova nel taglio B: a riposo è chiusa (una piega sottile che va in su, dentro la carne), quando i denti escono si stende. Quanto si gonfia sulle
    radici dei denti (bozzo) lo dicono i pesi dell'osso gengiva: a riposo non sporge niente"""
    n = 105; Pl = ricampiona(m.P[lab], n); Pd = ricampiona(m.P[den], n); file = []; a, _, _ = cilindro(Pd); bozzo = np.exp(-((a[:, None] - RADICI[None]) / 2.6) ** 2).sum(1).clip(0, 1); u = np.linspace(0, 1, n); rad = np.sin(np.radians(a))[:, None] * O.TESTA_X - np.cos(np.radians(a))[:, None] * O.TESTA_Y
    for k in range(1, righe):
        t = k / righe; s = np.sin(np.pi * t); chiude = np.sin(np.pi * u) ** .35; P = Pl * (1 - t) + Pd * t + (O.TESTA_Z[None] * .007 - rad * .0055) * (s * chiude)[:, None]
        # (i capi sono i due vertici dove il taglio finisce)
        i = m.aggiungi(P[1:-1], np.zeros((0, 3)), np.zeros((0, 3, 2)), CARNE, pezzo=PEZZI['striscia'], prof=t); m.extra['giro'][i] = u[1:-1]; m.extra['striscia_t'][i] = t; m.extra['bozzo'][i] = bozzo[1:-1]; file.append(np.r_[lab[0], i, lab[-1]])
    m.extra['striscia_t'][den] = 1; uv = lambda ii, t: carne.UV_GENGIVA(lungo(m.P[ii]) if len(ii) != n else u, np.full(len(ii), t)); tutte = [lab] + file + [den]; avanti = PROTENDE[0] * O.TESTA_X + PROTENDE[1] * O.TESTA_Y + PROTENDE[2] * O.TESTA_Z
    for k in range(righe):
        prima = len(m.F); lampo(m, tutte[k], tutte[k + 1], uv(tutte[k], k / righe), uv(tutte[k + 1], (k + 1) / righe), CARNE, -O.TESTA_Y)
        # a riposo la striscia è schiacciata: il verso delle facce si decide riga per riga con la mascella protesa
        F = m.F[prima:]; Q = m.P[F] + m.extra['striscia_t'][F][..., None] * avanti; nn = np.cross(Q[:, 1] - Q[:, 0], Q[:, 2] - Q[:, 0]); rad = Q.mean(1) - C; rad -= np.outer(rad @ O.TESTA_Z, O.TESTA_Z)
        if (nn * rad).sum() < 0: m.F[prima:] = F[:, ::-1].copy(); m.UV[prima:] = m.UV[prima:, ::-1].copy()
    m.labbra_bozzo = bozzo; return file


def tappi(m, catene):
    """i buchi piccoli lasciati dal taglio (il filo di carne all'angolo sinistro, che univa le due labbra)"""
    for su, giu, chiusa in catene:
        if not chiusa: continue
        for c, pez, v in ((su, 'tappo_su', -O.TESTA_Z), (giu, 'tappo_giu', O.TESTA_Z)):
            q = m.aggiungi([m.P[c].mean(0) + np.asarray(v) * .002], np.zeros((0, 3)), np.zeros((0, 3, 2)), 'bocca_interno', pezzo=PEZZI[pez])[0]; n = len(c); gira_e_metti(m, [(c[i], c[(i + 1) % n], q) for i in range(n)], [((i / n, 0), ((i + 1) / n, 0), (.5, 0)) for i in range(n)], 'bocca_interno', v)


# la lingua, in coordinate della testa, dalla radice alla punta: (indietro, dorso, mezza larghezza, quanto scende sotto il dorso). La parte di
# sotto affonda nel pavimento della bocca: quando la lingua si alza non si vede mai il vuoto sotto
LINGUA = np.array([(.105, -.078, .046, .060), (.060, -.066, .058, .062), (.015, -.060, .064, .058), (-.030, -.057, .064, .050), (-.070, -.0565, .058, .036), (-.103, -.0590, .047, .021), (-.128, -.0635, .031, .011), (-.143, -.0690, .013, .005)])


def lingua(m):
    """una lingua corta, larga e spessa (gli squali ne hanno una appena accennata; questa è più carnosa), con il solco in mezzo e il bordo tondo"""
    N = 20; t = np.linspace(0, 1, len(LINGUA)); tt = np.linspace(0, 1, 17); y, z, a, g = (np.interp(tt, t, LINGUA[:, k]) for k in range(4)); idx = []
    for k in range(len(tt)):
        w = 2 * np.pi * np.arange(N) / N; c, q = np.cos(w), np.sin(w); x = a[k] * np.sign(c) * np.abs(c) ** .80; su = np.maximum(q, 0) ** .65; giu = np.maximum(-q, 0) ** .75; alto = .30 * g[k] + .004
        h = -alto * (1 - su) - (g[k] - alto) * giu - .0055 * np.exp(-(x / (.20 * a[k] + 1e-6)) ** 2) * su * np.sin(np.pi * np.clip(tt[k] * 1.05, 0, 1)) + .0015 * np.sin(k * 1.9) * su
        P = testa_a_mondo(np.stack([x, np.full(N, y[k]), z[k] + h], 1)); i = m.aggiungi(P, np.zeros((0, 3)), np.zeros((0, 3, 2)), CARNE, pezzo=PEZZI['lingua'], prof=tt[k]); m.extra['giro'][i] = x / .066; idx.append(i)
    F, U = [], []
    for k in range(len(tt) - 1):
        for i in range(N): j = (i + 1) % N; ui, uj, v0, v1 = i / N, (i + 1) / N, 1 - tt[k], 1 - tt[k + 1]; F += [(idx[k][i], idx[k][j], idx[k + 1][j]), (idx[k][i], idx[k + 1][j], idx[k + 1][i])]; U += [carne.UV_LINGUA(*np.array(x).T) for x in (((ui, v0), (uj, v0), (uj, v1)), ((ui, v0), (uj, v1), (ui, v1)))]
    F = np.array(F); p = m.P[F]; nn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); asse = np.stack([np.interp(p.mean(1) @ O.TESTA_Y, (testa_a_mondo(np.stack([0 * y, y, z - g / 2], 1)) @ O.TESTA_Y)[::-1], testa_a_mondo(np.stack([0 * y, y, z - g / 2], 1))[::-1, j]) for j in range(3)], 1)
    if ((nn * (p.mean(1) - asse)).sum(1)).sum() < 0: F = F[:, ::-1]; U = [x[::-1] for x in U]
    m.facce(F, U, CARNE)
    for i, v, d in ((idx[0], 1., O.TESTA_Y), (idx[-1], 0., -O.TESTA_Y)):
        q = m.aggiungi([m.P[i].mean(0) + d * .003], np.zeros((0, 3)), np.zeros((0, 3, 2)), CARNE, pezzo=PEZZI['lingua'], prof=0. if v else 1.)[0]; gira_e_metti(m, [(i[k], i[(k + 1) % N], q) for k in range(N)], [carne.UV_LINGUA(np.array((k, k + 1, k + .5)) / N, np.full(3, v)) for k in range(N)], CARNE, d)


def dente(m, base, d, h, r, lato, dentro, profondo, pezzo):
    """Il dente di squalo approvato (mostro_bocca._dente_squalo): lama triangolare seghettata con spessore, affondata per un quarto, piegata verso la gola."""
    u = O.unit; lato = u(lato - d * (lato @ d)); sp = u(np.cross(d, lato)); pie = dentro - d * (dentro @ d); pie = u(pie) if np.linalg.norm(pie) > 1e-6 else sp; i0 = base - d * h * .25; LIV = 9; P, UV = [], []
    for k in range(LIV):
        x = k / LIV; c = i0 + d * h * x + pie * h * .22 * x * x; w = r * (1 - x) ** .85 * (1 if k % 2 == 0 else .86); t = r * .38 * (1 - x) ** .9; P += [c - lato * w, c + sp * t, c + lato * w, c - sp * t]; UV += [(profondo, x)] * 4
    P.append(i0 + d * h + pie * h * .22); UV.append((profondo, 1.)); F = []
    for k in range(LIV - 1):
        for i in range(4): a, b = 4 * k + i, 4 * k + (i + 1) % 4; F += [(a, b, b + 4), (a, b + 4, a + 4)]
    for i in range(4): F.append((4 * (LIV - 1) + i, 4 * (LIV - 1) + (i + 1) % 4, 4 * LIV))
    P = np.array(P); F = np.array(F); p = P[F]; nn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); asse = i0 + np.outer((p.mean(1) - i0) @ d, d)
    if ((nn * (p.mean(1) - asse)).sum(1)).sum() < 0: F = F[:, ::-1]
    n = m.extra['dente'].max() + 1; i = m.aggiungi(P, F, np.array(UV), 'denti', pezzo=pezzo, dente=n); return i


def file_di_denti(m, idx, M):
    """tre file di sopra e due di sotto, dietro i denti del modello (scelta dell'utente del 23 ottobre)"""
    rng = np.random.default_rng(4); Z = O.TESTA_Z; quanti = []
    def fila(P, alto, profondo, scala, piega, sopra, largo_r, pezzo):
        l = np.linalg.norm(np.diff(P, axis=0), axis=1).sum(); t = lungo(P); q = max(int(l * .9 / (.034 * scala)), 3)
        for k in range(q):
            s = .05 + .9 * (k + .5) / q; b = np.array([np.interp(s, t, P[:, j]) for j in range(3)]); e = .01; g = np.array([np.interp(s + e, t, P[:, j]) - np.interp(s - e, t, P[:, j]) for j in range(3)]); g /= np.linalg.norm(g)
            dentro = testa_a_mondo(np.array([0., .10, -.045])) - b; dentro /= np.linalg.norm(dentro); d = (-Z * .85 + dentro * (.3 + piega)) if sopra else (Z * .7 + dentro * (.55 + piega)); d /= np.linalg.norm(d)
            lati_ = 1 - .35 * abs(s - .5) * 2; h = alto * scala * lati_ * rng.uniform(.88, 1.1); r = largo_r * scala * lati_ * rng.uniform(.92, 1.08); d = d + g * rng.uniform(-.06, .06); d /= np.linalg.norm(d); dente(m, b, d, h, r, g, dentro, profondo, pezzo)
        quanti.append(q)
    an = [m.P[i] for i in idx]
    for r, f, scala, piega, prof in ((0, .15, .95, 0., .15), (1, .55, .85, .2, .5), (3, .1, .72, .4, .85)):
        P = (an[r] * (1 - f) + an[r + 1] * f)[2:M - 2]; fila(P, .062, prof, scala, piega, True, .016, PEZZI['denti_su'])
    for r, f, scala, prof in ((0, .0, .8, .3), (0, .9, .7, .65)):
        P = (an[r] * (1 - f) + an[r + 1] * f)[M:][::-1][3:M - 3]; fila(P, .048, prof, scala, .1, False, .020, PEZZI['denti_giu'])
    print('FILE DI DENTI: sopra', quanti[:3], 'sotto', quanti[3:])


def bulbi(m):
    """Gli occhi veri: due bulbi al posto delle calotte scolpite (stesso centro, stesso raggio), così l'occhio guarda e nel morso si rovescia
    bianco. La calotta del modello rientra di mezzo centimetro, dietro il bulbo; la palpebra scolpita resta dov'è."""
    N = B.normali(m.P, m.F)
    for s, (c, R) in O.OCCHIO.items():
        ax = asse_occhio(s); q = m.P - c; r = np.linalg.norm(q, axis=1); an = np.degrees(np.arccos(np.clip(q @ ax / np.maximum(r, 1e-9), -1, 1))); cal = (m.extra['pezzo'] == 0) & (r < R * 1.16) & (r > R * .70) & (an < 54)
        k = 1 - B.liscio(an, 41, 50); giu = np.maximum(r[cal] - R, 0) + .0060; m.P[cal] = m.P[cal] - (q[cal] / r[cal, None]) * (giu * k[cal])[:, None]; m.extra['calotta'][cal & (an < 48)] = True
        nu, nv = 24, 16; e1 = np.cross(O.TESTA_Z, ax); e1 /= np.linalg.norm(e1); e2 = np.cross(ax, e1); P, UV = [], []
        for j in range(nv + 1):
            th = np.pi * j / nv
            for i in range(nu + 1): ph = 2 * np.pi * i / nu; P.append(c + R * (np.cos(th) * ax + np.sin(th) * (np.cos(ph) * e1 + np.sin(ph) * e2))); rr = .5 * j / nv; UV.append((.5 + rr * np.cos(ph) * .999, .5 - rr * np.sin(ph) * .999))
        # (UV a disco: la pupilla al centro, il dietro dell'occhio sul bordo)
        F = []; w = nu + 1
        for j in range(nv):
            for i in range(nu): a = j * w + i; F += [(a, a + 1, a + w + 1), (a, a + w + 1, a + w)]
        P = np.array(P); F = np.array(F); p = P[F]; nn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); buono = np.linalg.norm(nn, axis=1) > 1e-12; F, nn, p = F[buono], nn[buono], p[buono]
        if ((nn * (p.mean(1) - c)).sum(1)).sum() < 0: F = F[:, ::-1]
        # i vertici doppi (cucitura e poli) si saldano: le UV stanno sugli angoli
        U = np.array(UV)[F]; g = np.unique(np.round(P, 6), axis=0, return_inverse=True); m.aggiungi(g[0], g[1].ravel()[F], U, 'occhio', pezzo=PEZZI['occhio.' + s])


def asse_occhio(s): return O.ASSE_OCCHIO[s]


def fitto(P):
    """il lato più lungo che si accetta in ogni zona (m): 6 cm sul corpo, molto meno intorno agli occhi, agli angoli della bocca e alle branchie"""
    L = np.full(len(P), .062)
    for s in 'LR':
        c, R = O.OCCHIO[s]; d = np.linalg.norm(P - c, axis=1); L = np.minimum(L, .0085 + .0535 * B.liscio(d, R * 1.4, R * 2.8)); d = np.linalg.norm(P - O.ANGOLO_BOCCA[s], axis=1); L = np.minimum(L, .014 + .048 * B.liscio(d, .03, .12))
        for g in O.SOLCHI[s]:
            for a, b in zip(g, g[1:]): L = np.minimum(L, .022 + .040 * B.liscio(B.dist_segmento(P, np.array(a), np.array(b))[0], .015, .06))
        for a, x in (('spalla', .16), ('gomito', .13), ('anca', .16), ('ginocchio', .13), ('polso', .09), ('caviglia', .09)): d = np.linalg.norm(P - O.G[f'{a}.{s}'], axis=1); L = np.minimum(L, .036 + .026 * B.liscio(d, x, x * 1.6))
    return L


def texture_occhio(n=1024):
    """L'occhio, disegnato qui: nero come nel modello, con un'iride che si indovina solo da vicinissimo, e il bianco velato e venato di rosso che si vede quando si
    rovescia. Mappa a disco: il centro guarda avanti, il bordo è il dietro dell'occhio."""
    import cv2
    yy, xx = np.mgrid[0:n, 0:n]; x, y = (xx + .5) / n - .5, .5 - (yy + .5) / n; th = np.hypot(x, y) / .5 * 180; ph = np.arctan2(y, x); r = np.random.default_rng(8); rum = lambda k, s: cv2.resize(np.random.default_rng(s).random((k, k)).astype(np.float32), (n, n), interpolation=cv2.INTER_CUBIC)
    n1 = rum(10, 1) * .5 + rum(34, 2) * .3 + rum(120, 3) * .2; raggi = .5 + .5 * np.sin(ph * 64 + 5 * rum(16, 4)); nero = np.array([.0030, .0030, .0036]); iride = np.array([.0125, .0100, .0085]) * (.55 + .7 * raggi[..., None]) * (.7 + .6 * n1[..., None])
    c = nero + (iride - nero) * (B.liscio(th, 24, 40) * (1 - B.liscio(th, 46, 51)))[..., None]; bianco = np.array([.62, .595, .53]) * (.72 + .45 * n1[..., None]); bianco = bianco * (1 - (.05 + .30 * B.liscio(th, 90, 150))[..., None] * np.array([.12, .8, 1.]))
    # le vene: partono dal fondo, si dividono e si assottigliano verso l'iride (spesse un decimo di millimetro, qualcuna due)
    ven = np.zeros((n, n), np.float32); dove = lambda a, t: (int((.5 + .5 * t / 180 * np.cos(a)) * n * 16), int((.5 - .5 * t / 180 * np.sin(a)) * n * 16)); coda = [(r.uniform(0, 2 * np.pi), r.uniform(130, 178), r.uniform(.9, 2.2), r.uniform(.35, .9)) for _ in range(70)]
    while coda:
        a, t, w, f = coda.pop(); p0 = dove(a, t); fine = r.uniform(60, 100); v = r.normal(0, .02)
        while t > fine and w > .25:
            t -= r.uniform(1., 2.4); v = v * .8 + r.normal(0, .016); a += v; q = dove(a, t); cv2.line(ven, p0, q, float(f * min(w, 1)), max(int(round(w)), 1), cv2.LINE_AA, 4); p0 = q; w *= .986
            if r.random() < .035 and len(coda) < 400: coda.append((a + .01, t, w * .7, f * .8)); v -= .03
    ven = np.clip(cv2.GaussianBlur(ven, (0, 0), 1.6) * .55 + cv2.GaussianBlur(ven, (0, 0), .6) * .6, 0, 1)[..., None]; bianco = bianco * (1 - .62 * ven) + np.array([.30, .035, .03]) * .62 * ven; k = B.liscio(th, 50, 57)[..., None]; c = c * (1 - k) + bianco * k
    s = np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - .055); return (np.clip(s, 0, 1) * 255).astype(np.uint8)


PROTENDE = O.V(0, -.028, -.037)          # di quanto esce la mascella di sopra nel morso pieno (asse della testa: avanti, giù), m


def costruisci():
    m = carica(); m.extra['N'] = B.normali(m.P, m.F); prima = len(m.F); infittisci(m, fitto); print('RETE infittita dove si piega: da', prima, 'a', len(m.F), 'triangoli'); A, Bb = tagli(m)
    for n, t in (('pezzo', np.int16), ('dente', np.int32)): m.extra[n] = np.zeros(len(m.P), t)
    for n in ('prof', 'giro', 'striscia_t', 'bozzo'): m.extra[n] = np.zeros(len(m.P))
    m.extra['calotta'] = np.zeros(len(m.P), bool); m.extra['solco'] = np.zeros(len(m.P), np.int8); m.extra['taglio_b'] = np.zeros(len(m.P), np.int8)
    su, giu, _ = A[0]; m.extra['solco'][su] = 1; m.extra['solco'][giu] = -1; m.extra['solco'][[su[0], su[-1]]] = 2
    # (taglio B: s > 0 è la parte verso i denti)
    den, lab, _ = Bb[0]; m.extra['taglio_b'][den] = 1; m.extra['taglio_b'][lab] = -1; m.extra['taglio_b'][[den[0], den[-1]]] = 2; m.extra['lato_b'] = np.zeros(len(m.P), np.int8)
    if m.P[su[0], 0] > m.P[su[-1], 0]: su, giu = su[::-1], giu[::-1]
    if m.P[den[0], 0] > m.P[den[-1], 0]: den, lab = den[::-1], lab[::-1]
    striscia(m, lab, den)
    idx, M = cavita(m, su, giu); tappi(m, A[1:]); lingua(m); file_di_denti(m, idx, M); bulbi(m)
    m.labbra = dict(su=su, giu=giu, lab=lab, den=den, bozzo=m.labbra_bozzo); return m


def salva(m):
    """la mesh nella cartella di lavoro: UV e normali scolpite separate, x_ i numeri per vertice, l_ i bordi dei tagli"""
    np.savez_compressed(B.LAVORO + '/mesh.npz', P=m.P, F=m.F, UV=m.UV[..., :2], normali=m.UV[..., 2:], mat=m.mat, nomi=np.array(m.nomi), **{'x_' + k: v for k, v in m.extra.items()}, **{'l_' + k: v for k, v in m.labbra.items()})


if __name__ == '__main__':
    m = costruisci(); print('vertici', len(m.P), 'facce', len(m.F)); e, c = B.lati(m.F); print('lati di bordo', (c == 1).sum(), 'più di due facce', (c > 2).sum())
    for i, n in enumerate(m.nomi): print('  ', n, (m.mat == i).sum(), 'triangoli')
    salva(m)
