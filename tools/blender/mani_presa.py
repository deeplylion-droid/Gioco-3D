# Chiude le dita su un oggetto vero: ogni falange si piega finché tocca. Niente dita dentro le cose.
# Da usare come modulo (class Mano, chiudi) o così, per la presa della lancia:
#   python tools/blender/mani_presa.py <mani_completo.blend> lancia <uscita.json> [scatto.png]
# Convenzioni di gioco (Godot): cornice della mano = polso nell'origine, -Z verso le dita, +Y il dorso.
# Una posa sono 21 numeri in gradi: per ogni dito [nocca, apertura, seconda, terza]; per il pollice [base, apertura, torsione, seconda, terza].
import bpy, sys, os, json, math
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

DITA = ('pollice', 'indice', 'medio', 'anulare', 'mignolo')
B2G = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0.0]])       # Blender -> Godot


def rx(a): c, s = math.cos(a), math.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(a): c, s = math.cos(a), math.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(a): c, s = math.cos(a), math.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


class Mano:
    def __init__(s, lato, passo=1):
        o = bpy.data.objects['ManoSinistra' if lato == 'sinistra' else 'GuantoDestro']; ao = o.parent
        s.segno = 1.0 if lato == 'sinistra' else -1.0; s.ogg = o
        s.V = np.array([v.co[:] for v in o.data.vertices]) @ B2G.T
        nomi = [g.name for g in o.vertex_groups]; s.nomi = nomi; s.W = np.zeros((len(s.V), len(nomi)))
        for i, v in enumerate(o.data.vertices):
            for g in v.groups: s.W[i, g.group] = g.weight
        s.W /= s.W.sum(1, keepdims=True); s.capo = s.W.argmax(1)
        G4 = np.eye(4); G4[:3, :3] = B2G
        s.rest = {b.name: G4 @ np.array(b.matrix_local) for b in ao.data.bones}; s.padre = {b.name: b.parent.name if b.parent else None for b in ao.data.bones}
        s.ordine = [b.name for b in ao.data.bones]

    def ossa(s, posa):
        """Matrici globali (nella cornice della mano) per una posa {dito: gradi}."""
        R = {}
        for n in s.ordine:
            if n in ('braccio', 'avambraccio', 'torsione', 'mano'): R[n] = s.rest[n].copy(); continue
            k, i = n.rsplit('_', 1); a = [math.radians(q) for q in posa.get(k, (0,) * 5)]; L = np.linalg.inv(s.rest[s.padre[n]]) @ s.rest[n]; m = np.eye(4)
            if k == 'pollice': r = {'1': rz(a[1] * s.segno) @ ry(a[2] * s.segno) @ rx(-a[0]), '2': rx(-a[3]), '3': rx(-a[4])}[i]
            else: r = {'1': rz(a[1] * s.segno) @ rx(-a[0]), '2': rx(-a[2]), '3': rx(-a[3])}[i]
            m[:3, :3] = r; R[n] = R[s.padre[n]] @ L @ m
        return R

    def vertici(s, posa, quali=None):
        R = s.ossa(posa); idx = np.arange(len(s.V)) if quali is None else quali; V = np.c_[s.V[idx], np.ones(len(idx))]; out = np.zeros((len(idx), 3))
        for c, n in enumerate(s.nomi):
            w = s.W[idx, c]
            if w.any(): M = R[n] @ np.linalg.inv(s.rest[n]); out += w[:, None] * (V @ M[:3].T)
        return out


class Oggetto:
    def __init__(s, V, F): s.b = BVHTree.FromPolygons([Vector(v) for v in V], [list(f) for f in F])
    def dentro(s, P, lontano=0.03):
        """Profondità massima (m) dei punti dentro l'oggetto: positiva se entra."""
        m = -lontano
        for p in P:
            c, n, i, d = s.b.find_nearest(Vector(p), lontano)
            if c is None: continue
            k = (Vector(p) - c).dot(n); m = max(m, d if k < 0 else -d)
        return m


def chiudi(mano, ogg, M, partenza, limite=None, entra=0.0012, passo=2.0, dita=DITA, salto=3):
    """M: 4x4 dalla cornice della mano all'oggetto. Piega le falangi una alla volta finché toccano."""
    posa = {k: list(partenza.get(k, (0,) * (5 if k == 'pollice' else 4))) for k in DITA}; limite = limite or {}
    for k in dita:
        giunti = (0, 3, 4) if k == 'pollice' else (0, 2, 3); mass = limite.get(k, (60, 60, 70) if k == 'pollice' else (88, 105, 70))
        idx = [np.nonzero(mano.capo == mano.nomi.index('%s_%d' % (k, i + 1)))[0][::salto] for i in range(3)]
        for g in range(3):
            q = np.concatenate(idx[g:]) if g else np.concatenate(idx)
            while posa[k][giunti[g]] < mass[g]:
                posa[k][giunti[g]] += passo; P = mano.vertici(posa, q) @ M[:3, :3].T + M[:3, 3]
                if ogg.dentro(P) > entra: posa[k][giunti[g]] -= passo; break
    return posa


def lancia():
    D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../godot/assets/models/zaino/proposte_lance/lancia_c1_antincendio/')
    g = json.load(open(D + 'lancia_c1_antincendio.gltf')); b = open(D + 'lancia_c1_antincendio.bin', 'rb').read()
    def acc(i):
        a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); t = {5126: '<f4', 5125: '<u4', 5123: '<u2'}[a['componentType']]; n = {'VEC3': 3, 'VEC2': 2, 'SCALAR': 1}[a['type']]
        return np.frombuffer(b, t, a['count'] * n, o).reshape(-1, n)
    p = g['meshes'][0]['primitives'][0]; V = acc(p['attributes']['POSITION']).astype(float); F = acc(p['indices']).reshape(-1, 3)
    # saldata: i vertici doppi delle cuciture UV si uniscono
    _, k, inv = np.unique(np.round(V, 5), axis=0, return_index=True, return_inverse=True); return V[k], inv.ravel()[F]


def mostra(mano, posa, M, V, F, out, centro, viste, scala=0.34):
    import cv2
    sc = bpy.context.scene
    for o in sc.objects: o.hide_render = True
    G2B = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
    def ob(nome, P, F, col):
        me = bpy.data.meshes.new(nome); me.from_pydata([G2B @ Vector(p) for p in P], [], [list(map(int, f)) for f in F]); o = bpy.data.objects.new(nome, me); sc.collection.objects.link(o)
        for q in me.polygons: q.use_smooth = True
        m = bpy.data.materials.new(nome); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*col, 1); me.materials.append(m)
    ob('L', V, F, (.35, .03, .02)); P = mano.vertici(posa) @ M[:3, :3].T + M[:3, 3]; ob('H', P, [p.vertices for p in mano.ogg.data.polygons], (.6, .58, .52))
    c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = scala; co = bpy.data.objects.new('c', c); sc.collection.objects.link(co); sc.camera = co
    d = bpy.data.lights.new('l', 'AREA'); d.energy = 5; d.size = .3; q = bpy.data.objects.new('l', d); sc.collection.objects.link(q)
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[1].default_value = .35
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 8; sc.cycles.use_denoising = True; sc.render.resolution_x = sc.render.resolution_y = 520; T = []
    ctr = G2B @ Vector(centro)
    for v in viste:
        dr = (G2B @ Vector(v)).normalized(); co.location = ctr + dr; co.rotation_euler = dr.to_track_quat('Z', 'Y').to_euler(); q.location = ctr + dr * .6 + Vector((-.3, 0, .5)); q.rotation_euler = (q.location - ctr).to_track_quat('Z', 'Y').to_euler()
        sc.render.filepath = '/tmp/pr.png'; bpy.ops.render.render(write_still=True); T.append(cv2.imread('/tmp/pr.png'))
    cv2.imwrite(out, np.vstack([np.hstack(T[:len(T) // 2]), np.hstack(T[len(T) // 2:])]))


SCALA = 0.68        # la lancia in mano (Corpo.SCALA_LANCIA): stessa immagine, più piccola e più vicina

if __name__ == '__main__' and sys.argv[2] == 'lancia':
    bpy.ops.wm.open_mainfile(filepath=sys.argv[1]); mano = Mano('destra'); V, F = lancia(); V = V * SCALA; ogg = Oggetto(V, F)
    vivi = (V[:, 1] < -0.075) & (V[:, 2] > 0.21) & (V[:, 2] < 0.42); F2 = F[vivi[F].any(1)]; ogg = Oggetto(V, F2)
    palmo = np.nonzero(((mano.capo == mano.nomi.index('mano'))) & (mano.V[:, 2] > -0.10))[0]
    part = dict(pollice=(-14, -22, 10, 0, 0), indice=(0, 11, 0, 0), medio=(0, 4, 0, 0), anulare=(0, -5, 0, 0), mignolo=(0, -16, 0, 0))
    def prova(imb, inc, y0, z0, rol, salto):
        # dita in avanti, pollice in su, dorso a destra; l'imbardata porta il palmo dietro l'impugnatura
        R = np.stack([[0, -1, 0], [1, 0, 0], [0, 0, 1.0]], 1); R = ry(math.radians(-imb)) @ rx(math.radians(inc)) @ rz(math.radians(rol)) @ R; M = np.eye(4); M[:3, :3] = R
        q = mano.vertici(part, palmo[::salto * 2]); d = 0.10
        while d > 0:
            M[:3, 3] = np.array([0.0, y0, z0]) - R @ np.array([0, -d, -0.072])
            if ogg.dentro(q @ R.T + M[:3, 3]) > 0.0022: break
            d -= 0.0015
        return M, chiudi(mano, ogg, M, part, {'indice': (88, 95, 50), 'pollice': (50, 55, 60)}, passo=5.0 if salto > 3 else 1.5, salto=salto), d
    def pollice(M, posa, n=700, seme=1):
        # il pollice scavalca il dietro e si appoggia sul fianco sinistro, in alto: si cerca la posa che ci arriva senza entrare
        rng = np.random.default_rng(seme); idx = np.nonzero(np.isin(mano.capo, [mano.nomi.index('pollice_%d' % i) for i in (1, 2, 3)]))[0]; idx = idx[::max(1, len(idx) // 70)]
        bers = np.array([-0.036, -0.150, 0.505]) * SCALA; mig, mv = posa['pollice'], 1e9
        for g in range(n):
            c = [rng.uniform(-10, 60), rng.uniform(-45, 40), rng.uniform(-35, 45), rng.uniform(0, 55), rng.uniform(0, 60)] if g < n * 0.6 else [mig[i] + rng.normal() * 6 for i in range(5)]
            c = [min(max(c[0], -15), 62), min(max(c[1], -45), 42), min(max(c[2], -38), 48), min(max(c[3], 0), 58), min(max(c[4], 0), 65)]
            q = dict(posa, pollice=c); t = M[:3, :3] @ (mano.ossa(q)['pollice_3'] @ [0, 0.014, 0, 1])[:3] + M[:3, 3]; e = np.linalg.norm(t - bers) + 0.00004 * sum(abs(x) for x in c)
            if e < mv:
                e += 4.0 * max(0, ogg.dentro(mano.vertici(q, idx) @ M[:3, :3].T + M[:3, 3], 0.012) - 0.0012)
                if e < mv: mig, mv = c, e
        return mig, mv
    def voto(M, posa):
        T = {k: M[:3, :3] @ (mano.ossa(posa)[k + '_3'] @ [0, 0.02, 0, 1])[:3] + M[:3, 3] for k in DITA[1:]}
        return sum(min(posa[k][0] + posa[k][2] + posa[k][3], 170) for k in DITA[1:]) - 2500 * sum(max(0, T[k][0]) for k in T), T
    if 'PRESA' in os.environ: best = tuple(float(x) for x in os.environ['PRESA'].split(','))
    else:
        tutti = []
        for imb in (-5, 8, 20):
            for inc in (-8, 6):
                for y0 in (-0.250, -0.235):
                    for z0 in (0.47, 0.50, 0.53):
                        c = (imb, inc, y0 * SCALA, z0 * SCALA, 0); M, posa, d = prova(*c, 13); tutti.append((voto(M, posa)[0], c))
        tutti.sort(reverse=True); print([(round(v), c) for v, c in tutti[:4]]); fin = []
        for v, c in tutti[:5]:
            M, posa, d = prova(*c, 13); p_, e = pollice(M, posa, 160); fin.append((v - 5000 * e, c, round(e, 3)))
        fin.sort(reverse=True); print(fin); best = fin[0][1]
    M, posa, d = prova(*best, 3); posa['pollice'], e = pollice(M, posa); v, P = voto(M, posa); print('pollice', round(e, 3), 'scelta', best, round(v), 'd', round(d, 3), {k: [round(q) for q in w] for k, w in posa.items()}, {k: p.round(3).tolist() for k, p in P.items()})
    import collections
    seq = [x for k in DITA for x in posa[k]]
    f = sys.argv[3]; tutte = json.load(open(f)) if os.path.exists(f) else {}
    tutte['lancia'] = dict(posa=[round(float(x), 2) for x in seq], base=M[:3, :3].round(5).tolist(), origine=(M[:3, 3] / SCALA).round(5).tolist()); json.dump(tutte, open(f, 'w'), indent=1)
    if len(sys.argv) > 4: mostra(mano, posa, M, V, F, sys.argv[4], (0.01, -0.15, 0.34), [(1, .1, 0), (-1, .1, 0), (.4, .2, 1), (-.4, .1, -1)], 0.30)


if __name__ == '__main__' and sys.argv[2] == 'foto':
    # la Polaroid (8,8 x 10,7 cm, faccia verso +Y, alto verso -Z) fra il pollice davanti e le dita dietro, per l'angolo in basso a sinistra
    bpy.ops.wm.open_mainfile(filepath=sys.argv[1]); mano = Mano('sinistra'); w, h, t = 0.044, 0.0535, 0.0008
    V = np.array([[x, y, z] for x in (-w, w) for y in (-t, t) for z in (-h, h)]); F = [(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)]
    ogg = Oggetto(V, F); y = lambda v: v / np.linalg.norm(v)
    def base(d, dorso): z = -y(np.array(d, float)); x = y(np.cross(np.array(dorso, float), z)); return np.stack([x, np.cross(z, x), z], 1)
    M = np.eye(4); M[:3, :3] = base((0.62, -0.10, -0.78), (0.0, -1.0, 0.0)); M[:3, 3] = [-0.080, -0.030, 0.130]
    # le dita stanno dietro: si parte aperte all'indietro e ci si ferma a mezzo millimetro dal retro
    part = dict(pollice=(0, 0, 0, 0, 0), indice=(-24, 6, 2, 0), medio=(-24, 2, 2, 0), anulare=(-24, -4, 4, 0), mignolo=(-22, -10, 8, 2))
    posa = {k: list(v) for k, v in part.items()}
    for k in DITA[1:]:
        idx = np.nonzero(np.isin(mano.capo, [mano.nomi.index('%s_%d' % (k, i)) for i in (1, 2, 3)]))[0][::3]
        while posa[k][0] < 40:
            P = mano.vertici(posa, idx) @ M[:3, :3].T + M[:3, 3]; vic = P[(np.abs(P[:, 0]) < w + .004) & (np.abs(P[:, 2]) < h + .004)]
            if len(vic) and vic[:, 1].max() > -0.0012: break
            posa[k][0] += 1
    idx = np.nonzero(np.isin(mano.capo, [mano.nomi.index('pollice_%d' % i) for i in (1, 2, 3)]))[0][::6]; rng = np.random.default_rng(2); best, bv = None, 9e9
    for g in range(2600):
        c = [rng.uniform(-10, 62), rng.uniform(-45, 42), rng.uniform(-40, 48), rng.uniform(0, 58), rng.uniform(0, 65)] if g < 1500 else [best[i] + rng.normal() * 5 for i in range(5)]
        c = [min(max(a, lo), hi) for a, lo, hi in zip(c, (-12, -45, -40, 0, 0), (62, 42, 48, 58, 65))]; q = dict(posa, pollice=c); P = mano.vertici(q, idx) @ M[:3, :3].T + M[:3, 3]; T3 = M[:3, :3] @ (mano.ossa(q)['pollice_3'] @ [0, 0.012, 0, 1])[:3] + M[:3, 3]
        dentro = (np.abs(P[:, 0]) < w) & (np.abs(P[:, 2]) < h); sotto = np.maximum(0, 0.0010 - P[dentro, 1]).max() if dentro.any() else 0
        e = np.linalg.norm(T3 - [-0.020, 0.0095, 0.042]) + 3.0 * sotto + 0.00002 * sum(abs(a) for a in c)
        if e < bv: best, bv = c, e
    posa['pollice'] = best; print('foto', round(bv, 4), {k: [round(a) for a in v] for k, v in posa.items()})
    f = sys.argv[3]; tutte = json.load(open(f)) if os.path.exists(f) else {}; tutte['foto'] = dict(posa=[round(float(a), 2) for k in DITA for a in posa[k]], base=M[:3, :3].round(5).tolist(), origine=M[:3, 3].round(5).tolist()); json.dump(tutte, open(f, 'w'), indent=1)
    if len(sys.argv) > 4: mostra(mano, posa, M, V, F, sys.argv[4], (-0.02, 0, 0.03), [(0, 1, 0.01), (0, -1, 0.01), (-1, .2, .3), (-.5, .7, .8)], 0.26)


if __name__ == '__main__' and sys.argv[2] == 'piano':
    # la mano aperta su un piano (muro, vetro): ogni falange scende finché la pelle tocca. Il piano sta 2,4 cm sotto il polso
    bpy.ops.wm.open_mainfile(filepath=sys.argv[1]); f = sys.argv[3]; tutte = json.load(open(f)) if os.path.exists(f) else {}
    for nome, apre, quota in (('appoggio', (4, 1, -3, -8), -0.0240), ('aperta', (-2, 0, 0, 2), -0.0235)):
        mano = Mano('sinistra'); posa = dict(pollice=[-14, -6, 0, 0, 0], **{k: [-34, a, 0, 0] for k, a in zip(DITA[1:], apre)}); giu = lambda k, ii: mano.vertici(posa, np.nonzero(np.isin(mano.capo, [mano.nomi.index('%s_%d' % (k, i)) for i in ii]))[0][::2])[:, 1].min()
        palmo = mano.V[mano.capo == mano.nomi.index('mano')]; print('palmo piu basso', palmo[palmo[:, 2] < -0.03][:, 1].min().round(4))
        for k in DITA:
            g = (0, 3, 4) if k == 'pollice' else (0, 2, 3)
            for q in range(3):
                while posa[k][g[q]] < (30, 25, 25)[q] and giu(k, (1, 2, 3)[q:]) > quota + 0.0002: posa[k][g[q]] += 1
        print(nome, posa); tutte[nome] = dict(posa=[round(float(a), 2) for k in DITA for a in posa[k]])
    json.dump(tutte, open(f, 'w'), indent=1)
