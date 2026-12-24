"""Il costume del bagnino addosso al mostro-squalo A (visione «bambini e squalo», intervento 3): quello che resta dei calzoncini
rossi della statua, il salvagente incastrato sulla spalla sinistra, il cordino del fischietto senza il fischietto, e la
palpebra bianca che copre gli occhi quando morde. Lo chiama mostro_rig.costruisci dopo i pesi: i pezzi prendono i pesi dal
corpo sotto di loro. Un materiale solo per stoffa, gomma e cordino ('costume', texture 1024 fatta qui) e uno per le palpebre."""
import math, os
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
QUI = os.path.dirname(os.path.abspath(__file__))
OCCHI = ((-.066, -.889, 1.763), (.408, -.880, 1.692))


def texture():
    """1024: in alto a sinistra la stoffa rossa (0-1, .5-1), sotto a sinistra la gomma a spicchi, sotto a destra il cordino."""
    import cv2
    r = np.random.default_rng(5); N = 1024
    def rum(n, s): return cv2.resize(np.random.default_rng(s).random((n, n)).astype(np.float32), (N, N), interpolation=cv2.INTER_CUBIC)
    n1 = rum(6, 1) * .55 + rum(24, 2) * .3 + rum(90, 3) * .15; n2 = rum(200, 4)
    im = np.zeros((N, N, 4), np.float32); im[..., 3] = 1
    yy, xx = np.mgrid[0:N, 0:N] / N
    # la stoffa: rosso stinto, il bordo di sotto più fradicio, la riga bianca in basso, sale e muffa; strappi e orlo sfrangiato
    st = yy < .5; v = 1 - yy / .5
    ros = np.array([.52, .055, .045]) * (.62 + .7 * n1[..., None]) * (.9 + .2 * n2[..., None])
    ros = ros * (1 - .55 * np.clip((.45 - v) / .45, 0, 1)[..., None])
    riga = ((v > .80) & (v < .86))[..., None]
    ros = np.where(riga, np.array([.55, .52, .46]) * (.6 + .6 * n1[..., None]), ros)
    ros = ros * (1 - .10 * ((np.sin(xx * N * 1.5) * np.sin(yy * N * 1.5)) > 0)[..., None])
    muf = np.clip((rum(18, 8) - .62) / .15, 0, 1)[..., None]; ros = ros * (1 - .7 * muf) + np.array([.07, .085, .04]) * .7 * muf
    fr = np.array([np.interp(x, np.linspace(0, 1, 41), r.random(41) ** 1.7 * .42) for x in xx[0]]) + .045 * r.random(N)
    buchi = np.clip((rum(9, 12) - .74) / .02, 0, 1)
    a = (v > fr[None, :]) & (buchi < .5)
    im[st, :3] = ros[st]; im[..., 3] = np.where(st, a, 1)
    # la gomma del salvagente: spicchi bianchi e rossi, stinti, crepe e sporco
    go = (yy >= .5) & (xx < .75); u = xx / .75
    sp = (np.floor(u * 8) % 2)[..., None]
    gom = np.where(sp > 0, np.array([.50, .075, .055]), np.array([.62, .60, .53])) * (.55 + .8 * n1[..., None])
    cr = np.clip(1 - np.abs(rum(40, 21) - .5) / .02, 0, 1)[..., None]; gom = gom * (1 - .6 * cr)
    sc = np.clip((rum(14, 30) - .60) / .12, 0, 1)[..., None]; gom = gom * (1 - .75 * sc) + np.array([.06, .06, .035]) * .75 * sc
    im[go, :3] = gom[go]
    co = (yy >= .5) & (xx >= .75)
    im[co, :3] = (np.array([.45, .42, .30]) * (.5 + .5 * ((np.sin((xx + yy) * N * .35) > 0)[..., None])) * (.6 + .6 * n1[..., None]))[co]
    im8 = (np.clip(np.where(im > 0, im, 0), 0, 1)); im8[..., :3] = np.where(im8[..., :3] <= .0031, im8[..., :3] * 12.92, 1.055 * im8[..., :3] ** (1 / 2.4) - .055)
    f = os.path.join(bpy.app.tempdir, 'costume.png'); cv2.imwrite(f, (im8[..., [2, 1, 0, 3]] * 255).astype(np.uint8))
    img = bpy.data.images.load(f); img.name = 'costume_colore'; img.pack(); return img


def materiale(nome, img=None, colore=(1, 1, 1, 1), rug=.6):
    m = bpy.data.materials.new(nome); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = rug
    b.inputs['Base Color'].default_value = colore; b.inputs['Metallic'].default_value = 0
    if img:
        t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = img; L = m.node_tree.links
        L.new(t.outputs['Color'], b.inputs['Base Color'])
        th = m.node_tree.nodes.new('ShaderNodeMath'); th.operation = 'GREATER_THAN'; th.inputs[1].default_value = .5
        L.new(t.outputs['Alpha'], th.inputs[0]); L.new(th.outputs[0], b.inputs['Alpha'])      # (il glTF lo legge come MASK)
        m.use_backface_culling = False
    return m


def _pesi_da(corpo, o, solo=None):
    """copia su [o] i pesi dal punto più vicino del corpo (al massimo 4 ossa)"""
    me = corpo.data; bvh = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices[:] for p in me.polygons])
    nomi = {g.index: g.name for g in corpo.vertex_groups}
    for v in o.data.vertices:
        if solo:
            w = solo(v.co)
        else:
            _p, _n, f, _d = bvh.find_nearest(v.co); w = {}
            for k in me.polygons[f].vertices:
                for g in me.vertices[k].groups: w[nomi[g.group]] = w.get(nomi[g.group], 0) + g.weight / 3
        w = dict(sorted(w.items(), key=lambda x: -x[1])[:4]); tot = sum(w.values()) or 1
        for n, x in w.items():
            (o.vertex_groups.get(n) or o.vertex_groups.new(name=n)).add([v.index], x / tot, 'REPLACE')


def _oggetto(nome, v, f, uv, mat):
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(x) for x in v], [], f); me.materials.append(mat)
    l = me.uv_layers.new(name='UVMap'); k = 0
    for p in me.polygons:
        p.use_smooth = True
        for li, vi in zip(p.loop_indices, p.vertices): l.data[li].uv = uv[vi]
    o = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(o); return o


def calzoncini(corpo, mat):
    """guaine a raggi intorno al bacino e alle due cosce, appoggiate al corpo (raggio trovato coi raggi) e scostate di 1,5-3 cm"""
    me = corpo.data; bvh = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices[:] for p in me.polygons]); pezzi = []
    def guaina(nome, assi, n, scosta, v_da, v_a):
        V, F, U = [], [], []; prima = None
        for j, (c, e1, e2, rmax) in enumerate(assi):
            rr = []
            for i in range(n):
                a = 2 * math.pi * i / n; d = (e1 * math.cos(a) + e2 * math.sin(a)).normalized()
                # da fuori verso l'asse: la pelle più esterna entro rmax
                h = bvh.ray_cast(c + d * rmax, -d, rmax); rr.append((h[0] - c).length if h[0] else None)
            buoni = [x for x in rr if x]; med = sorted(buoni)[len(buoni) // 2] if buoni else .2
            rr = [min(x if x else med, med * 1.45) for x in rr]
            rr = [max(rr[i], .5 * rr[i] + .25 * (rr[i - 1] + rr[(i + 1) % n])) for i in range(n)]
            for i in range(n + 1):
                a = 2 * math.pi * i / n; d = (e1 * math.cos(a) + e2 * math.sin(a)).normalized(); k = j / (len(assi) - 1)
                piega = .006 * math.sin(a * 9 + j * .7) * (.3 + k)
                V.append(c + d * (rr[i % n] + scosta(k) + piega)); U.append((i / n * .999, v_da + (v_a - v_da) * k))
        for j in range(len(assi) - 1):
            for i in range(n): q = j * (n + 1) + i; F.append((q, q + n + 1, q + n + 2, q + 1))
        o = _oggetto(nome, V, F, U, mat); _pesi_da(corpo, o); pezzi.append(o)
    X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
    # il busto è inclinato: l'asse va dal bacino (0, .42, 1.10) giù verso le cosce
    guaina('calz_vita', [(Vector((0, .36 + .02 * k, 1.13 - .055 * k)), X, (Y + Z * .25).normalized(), .62) for k in range(6)], 40, lambda k: .016 + .010 * k, .995, .66)
    for s, (a, b) in {'L': ((.23, .40, .92), (.335, .32, .56)), 'R': ((-.225, .42, .92), (-.255, .40, .55))}.items():
        a, b = Vector(a), Vector(b); d = (b - a).normalized(); e1 = X - d * X.dot(d); e1.normalize(); e2 = d.cross(e1)
        guaina('calz_' + s, [(a.lerp(b, k / 7), e1, e2, .30) for k in range(8)], 30, lambda k: .018 + .016 * k, .80, .505)
    return pezzi


def salvagente(corpo, mat):
    c = Vector((.37, -.44, 1.42)); asse = Vector((.80, -.42, .35)).normalized()      # infilato dal braccio, fermo sulla spalla
    e1 = asse.orthogonal().normalized(); e2 = asse.cross(e1); R, r, n, m = .305, .062, 44, 14; V, F, U = [], [], []
    for i in range(n + 1):
        a = 2 * math.pi * i / n; d = e1 * math.cos(a) + e2 * math.sin(a)
        rr = r * (1 - .22 * max(0, math.cos(a - 2.2)) ** 3)                            # mezzo sgonfio
        for j in range(m + 1):
            b = 2 * math.pi * j / m; V.append(c + d * (R + rr * math.cos(b)) + asse * rr * math.sin(b)); U.append((i / n * .745, j / m * .49 + .005))
    for i in range(n):
        for j in range(m): q = i * (m + 1) + j; F.append((q, q + m + 1, q + m + 2, q + 1))
    o = _oggetto('salvagente', V, F, U, mat); _pesi_da(corpo, o, lambda p: {'petto': .55, 'clavicola.L': .45}); return o


def cordino(corpo, mat):
    """intorno al collo e giù sul petto, fino al gancio vuoto"""
    me = corpo.data; bvh = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices[:] for p in me.polygons])
    c = Vector((.05, -.50, 1.50)); n = Vector((0, .80, -.55)).normalized(); e1 = Vector((1, 0, 0)); e2 = n.cross(e1); pt = []
    # dall'interno verso fuori (da fuori si prendevano le braccia); sulle spalle il raggio si ferma: lì il cordino segna la carne
    rr = []
    for i in range(48):
        a = 2 * math.pi * i / 48; d = e1 * math.cos(a) + e2 * math.sin(a); h = bvh.ray_cast(c, d, .9); rr.append(min((h[0] - c).length if h[0] else .3, .40))
    for _ in range(2): rr = [max(rr[i], .5 * rr[i] + .25 * (rr[i - 1] + rr[(i + 1) % 48])) for i in range(48)]
    for i in range(48):
        a = 2 * math.pi * i / 48; pt.append(c + (e1 * math.cos(a) + e2 * math.sin(a)) * (rr[i] + .006))
    basso = min(range(48), key=lambda i: pt[i].z); g = pt[basso]
    fili = [(pt, True)]
    giu = [g + Vector((0, -.004, 0)) + Vector((.004 * math.sin(k), 0, -.022 * k)) for k in range(7)]
    for k, q in enumerate(giu):
        h = bvh.find_nearest(q)
        if (q - h[0]).dot(h[1]) < .008: giu[k] = h[0] + h[1] * .008
    fili.append((giu, False))
    ce = giu[-1]; fili.append(([ce + Vector((.012 * math.cos(t * math.pi / 6), -.002, -.014 + .014 * math.sin(t * math.pi / 6))) for t in range(12)], True))
    V, F, U = [], [], []
    for P, chiuso in fili:
        k0 = len(V); N = len(P)
        for i, p in enumerate(P):
            t = (P[(i + 1) % N] - P[i - 1]) if chiuso or 0 < i < N - 1 else (P[min(i + 1, N - 1)] - P[max(i - 1, 0)]); t.normalize(); a = t.orthogonal().normalized(); b = t.cross(a)
            for j in range(6): w = 2 * math.pi * j / 6; V.append(p + (a * math.cos(w) + b * math.sin(w)) * .0042); U.append((.76 + .23 * (i / N), .02 + .45 * j / 6))
        for i in range(N if chiuso else N - 1):
            for j in range(6): q, s = k0 + i * 6, k0 + ((i + 1) % N) * 6; F.append((q + j, q + (j + 1) % 6, s + (j + 1) % 6, s + j))
    o = _oggetto('cordino', V, F, U, mat); _pesi_da(corpo, o); return o


def palpebre(corpo, mat):
    """una pellicola bianca davanti a ogni occhio; le UV vanno da 0 (sopra) a 1 (sotto): il gioco la fa scendere scartando v > quanto"""
    me = corpo.data; bvh = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices[:] for p in me.polygons]); out = []
    for c in OCCHI:
        c = Vector(c); _p, n, _f, _d = bvh.find_nearest(c); s = 1 if c.x > .15 else -1
        n = Vector((s * .93, -.25, .27)).normalized(); av = Vector((0, -1, 0)); av = (av - n * av.dot(n)).normalized(); su = av.cross(n) * s; su = su if su.z > 0 else -su
        V, F, U = [], [], []; K = 12
        for j in range(K + 1):
            for i in range(K + 1):
                x, y = (2 * i / K - 1), (2 * j / K - 1); k = math.sqrt(max(1 - y * y, 0)); q = c + av * (x * k * .034) - su * (y * .034)
                h = bvh.ray_cast(q + n * .10, -n, .2); V.append((h[0] if h[0] else q) + n * .0025); U.append((i / K, 1 - j / K))
        for j in range(K):
            for i in range(K): q = j * (K + 1) + i; F.append((q, q + 1, q + K + 2, q + K + 1))
        o = _oggetto('palpebra', V, F, U, mat); _pesi_da(corpo, o, lambda p: {'testa': 1.0}); out.append(o)
    return out


def metti(corpo, arm):
    mat = materiale('costume', texture(), rug=.55); pal = materiale('palpebra', colore=(.62, .58, .55, 1), rug=.22)
    pezzi = calzoncini(corpo, mat) + [salvagente(corpo, mat), cordino(corpo, mat)] + palpebre(corpo, pal)
    n = sum(len(p.vertices) - 2 for o in pezzi for p in o.data.polygons)
    # un oggetto a parte ('MostroSqualo_costume'): la pelle, con cui il gioco misura la distanza della camera, resta quella
    for o in bpy.context.scene.objects: o.select_set(o in pezzi)
    bpy.context.view_layer.objects.active = pezzi[0]; bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = o.data.name = 'MostroSqualo_costume'
    m = o.modifiers.new('Armature', 'ARMATURE'); m.object = arm; o.parent = arm
    print('COSTUME triangoli', n); return o


def vernicia(corpo):
    """la texture con la vernice che si sfoglia (squalo_vernice.py) al posto di quella di Meshy"""
    for m in corpo.data.materials:
        for t in (m.node_tree.nodes if m and m.use_nodes else []):
            if t.type == 'TEX_IMAGE' and t.image:
                for chiave in ('colore', 'rugosita'):
                    if chiave in t.image.name:
                        im = bpy.data.images.load(os.path.join(QUI, 'bagnino', f'squalo_{chiave}.jpg')); im.name = t.image.name
                        im.colorspace_settings.name = t.image.colorspace_settings.name; t.image = im
