"""I quattro del coro (visione «bambini e squalo», intervento 5): il corpo in muta del cubo e quattro teste fatte con le cose del
parco, come nel foglio che il cubo ti porge. Rosso: il secchiello rovesciato, con due buchi. Verde: il coccodrillo gonfiabile sgonfio
come cappuccio. Viola: la cuffia, la maschera da sub e un ombrello trasparente coi nastri, vestita da lei. Blu: la testa di
gommapiuma del delfino.
Scrive in godot/assets/models/bambini/coro/: corpo.glb (senza testa e senza texture: il gioco gli dà i materiali del cubo) e
testa_<colore>.glb (origine e assi dell'osso della testa a riposo, +Z del gioco davanti).
Uso: blender-venv/bin/python tools/blender/bambini_coro.py [corpo|teste|provino <foglio.jpg>]"""
import math, os, sys
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix, Quaternion
QUI = os.path.dirname(os.path.abspath(__file__)); R = os.path.abspath(os.path.join(QUI, '..', '..'))
OUT = os.path.join(R, 'godot/assets/models/bambini/coro'); os.makedirs(OUT, exist_ok=True)
CUBO = os.path.join(R, 'godot/assets/models/bambini/bambino_cubo_calmo.glb')
TIENI = ('fermo', 'fermo_vivo', 'inclina_testa', 'inclina_testa_viva', 'per_mano', 'si_gira', 'cammina', 'corsa', 'parte', 'seduto_dondola', 'manovella')
OSSO = Vector((.003, .0, .868))        # la base della testa nel modello del cubo (mondo di Blender), si rilegge dal GLB


def vuota(): bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.render.fps = 24
def importa(f):
    prima = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f); n = [o for o in bpy.data.objects if o not in prima]
    for o in list(n):
        if o.name.startswith('Icosphere'): n.remove(o); bpy.data.objects.remove(o)
    return n


def corpo():
    vuota(); n = importa(CUBO); arm = next(o for o in n if o.type == 'ARMATURE'); me = next(o for o in n if o.type == 'MESH' and 'cubo' in o.name)
    for o in n:
        if o.type == 'MESH' and o is not me: bpy.data.objects.remove(o)
    for a in list(bpy.data.actions):
        if a.name.split('_Scheletro')[0] not in TIENI: bpy.data.actions.remove(a)
    g = me.vertex_groups['Head'].index
    bm = bmesh.new(); bm.from_mesh(me.data); dl = bm.verts.layers.deform.active
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v[dl].get(g, 0) > .55], context='VERTS'); bm.to_mesh(me.data); bm.free()
    for m in me.data.materials:
        N = m.node_tree.nodes
        for t in [x for x in N if x.type == 'TEX_IMAGE']: N.remove(t)
    me.name = 'coro_corpo'
    bpy.ops.export_scene.gltf(filepath=OUT + '/corpo.glb', export_format='GLB', export_yup=True, export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True, export_skins=True)
    print('corpo', len(me.data.polygons), os.path.getsize(OUT + '/corpo.glb'), [a.name for a in bpy.data.actions])


def mat(nome, col, rug=.5, alpha=1.0, img=None):
    m = bpy.data.materials.new(nome); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*col, 1); b.inputs['Roughness'].default_value = rug
    b.inputs['Alpha'].default_value = alpha
    if alpha < 1: m.surface_render_method = 'BLENDED'
    m.use_backface_culling = False; return m


def mesh(nome, v, f, m, uv=None, liscio=True):
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(x) for x in v], [], f); me.materials.append(m)
    if uv:
        l = me.uv_layers.new(name='UVMap')
        for p in me.polygons:
            for li, vi in zip(p.loop_indices, p.vertices): l.data[li].uv = uv[vi]
    for p in me.polygons: p.use_smooth = liscio
    o = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(o); return o


def sfera(nome, c, r, m, n=28, k=18, taglia=None):
    v, f = [], []
    for j in range(k + 1):
        t = math.pi * j / k
        for i in range(n): a = 2 * math.pi * i / n; v.append(Vector((c[0] + r[0] * math.sin(t) * math.cos(a), c[1] + r[1] * math.sin(t) * math.sin(a), c[2] + r[2] * math.cos(t))))
    for j in range(k):
        for i in range(n): q, s = j * n + i, j * n + (i + 1) % n; f.append((q, q + n, s + n, s))
    if taglia is not None: f = [x for x in f if all(v[i].z > taglia for i in x)]
    return mesh(nome, v, f, m)


def tubo(nome, P, r, m, n=8):
    v, f = [], []
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); a = t.orthogonal().normalized(); b = t.cross(a); rr = r(i / (len(P) - 1)) if callable(r) else r
        for j in range(n): w = 2 * math.pi * j / n; v.append(p + (a * math.cos(w) + b * math.sin(w)) * rr)
    for i in range(len(P) - 1):
        for j in range(n): f.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j))
    return mesh(nome, v, f, m)


def meshy(f, tri, lato=1024, tinta=None):
    """un modello di Meshy alleggerito: triangoli e texture ridotti; la tinta moltiplica il colore"""
    o = [x for x in importa(f) if x.type == 'MESH'][0]; bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # (il glTF raddoppia i vertici sulle cuciture delle UV: si saldano, se no riducendo la mesh si apre)
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); bm.to_mesh(o.data); bm.free()
    if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
    o.data.shade_smooth()
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if n > tri: d = o.modifiers.new('d', 'DECIMATE'); d.ratio = tri / n; bpy.ops.object.modifier_apply(modifier='d')
    for m in o.data.materials:
        for t in m.node_tree.nodes:
            if t.type == 'TEX_IMAGE' and t.image:
                im = t.image
                if im.size[0] > lato: im.scale(lato, lato)
                if tinta and any(l.to_socket.name == 'Base Color' for l in t.outputs[0].links):
                    a = np.empty(len(im.pixels), np.float32); im.pixels.foreach_get(a); a = a.reshape(-1, 4); g = a[:, :3].mean(1, keepdims=True)
                    a[:, :3] = np.clip((g * tinta[3] + a[:, :3] * (1 - tinta[3])) * np.array(tinta[:3]), 0, 1); im.pixels.foreach_set(a.ravel()); im.update()
                im.pack()
    return o


def muovi(o, M):
    o.data.transform(M); o.data.update()


def _plastica_rossa():
    """la plastica del secchiello: rosso stinto dal sole, graffi chiari, sale in basso, la stella di mare gialla che si scrosta"""
    N = 1024; r = np.random.default_rng(6); import cv2
    def rum(n, s): return cv2.resize(np.random.default_rng(s).random((n, n)).astype(np.float32), (N, N), interpolation=cv2.INTER_CUBIC)
    yy, xx = np.mgrid[0:N, 0:N] / N; g = rum(5, 1) * .6 + rum(30, 2) * .4
    im = np.array([.56, .060, .045]) * (.70 + .55 * g[..., None]); graf = np.zeros((N, N), np.float32)
    for _ in range(170): x, y, a, l = r.uniform(0, N), r.uniform(0, N), r.uniform(0, 3.14), r.uniform(10, 120); cv2.line(graf, (int(x), int(y)), (int(x + l * math.cos(a)), int(y + l * math.sin(a))), float(r.uniform(.2, .8)), 1)
    im = im * (1 - graf[..., None] * .7) + np.array([.62, .30, .26]) * graf[..., None] * .7
    # la stella (dietro, a u = 0,75: davanti c'è la faccia)
    dx, dy = (xx - .75) * 2.6, (yy - .5); an = np.arctan2(dy, dx); ra = np.hypot(dx, dy); st = (ra < .17 * (1 + .45 * np.cos(5 * an + 1.57))) & (rum(40, 9) > .30)
    im[st] = (np.array([.70, .48, .08]) * (.7 + .5 * g[..., None]))[st]
    sale = np.clip((rum(14, 5) * .5 + (1 - yy) * .9 - .95) / .12, 0, 1)[..., None]; im = im * (1 - .75 * sale) + np.array([.50, .46, .40]) * .75 * sale
    im = np.clip(im, 0, 1) ** (1 / 2.2); f = os.path.join(bpy.app.tempdir, 'secchio.png'); cv2.imwrite(f, (im[::-1, :, ::-1] * 255).astype(np.uint8)); i = bpy.data.images.load(f); i.pack()
    m = mat('secchio', (1, 1, 1), .42); t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = i; m.node_tree.links.new(t.outputs[0], m.node_tree.nodes['Principled BSDF'].inputs['Base Color']); return m


def rosso():
    # rovesciato, calato fino al mento, un po' storto: il fondo in alto col bordo, l'orlo largo in basso, il manico sotto il mento
    ro = _plastica_rossa(); n = 48
    prof = [(.0, .372), (.108, .372), (.122, .368), (.126, .360), (.127, .345), (.132, .335), (.150, .215), (.166, .085), (.171, .040), (.183, .034), (.190, .024), (.189, .008), (.182, .000), (.172, .004), (.162, .040), (.140, .215), (.118, .345), (.0, .350)]
    st = Matrix.Rotation(math.radians(-7), 3, 'Y') @ Matrix.Rotation(math.radians(5), 3, 'X'); v, f, uv = [], [], []
    def su(u, z):
        """un punto sulla parete di fuori: u gradi da davanti (positivo verso la sua sinistra)"""
        rr = np.interp(z, [p[1] for p in prof[2:10]][::-1], [p[0] for p in prof[2:10]][::-1]); a = math.radians(u); return st @ Vector((rr * math.sin(a), -rr * math.cos(a), z)), st @ Vector((math.sin(a), -math.cos(a), .13)).normalized()
    for j, (r_, z) in enumerate(prof):
        for i in range(n + 1): a = 2 * math.pi * i / n; ov = 1 + .025 * math.cos(2 * a) * (1 - z / .37); v.append(st @ Vector((r_ * ov * math.sin(a), -r_ * ov * math.cos(a), z))); uv.append((i / n, z / .372))
    for j in range(len(prof) - 1):
        for i in range(n): q = j * (n + 1) + i; f.append((q, q + n + 1, q + n + 2, q + 1))
    out = [mesh('secchio', v, f, ro, uv)]; nero = mat('buco', (.003, .002, .002), .95); orlo = mat('orlo', (.50, .16, .12), .8); r = np.random.default_rng(3)
    for u0, z0, rr in ((-29, .205, .034), (28, .214, .041)):               # due buchi fatti a mano, uno più grande
        pr = [rr * (1 + .20 * r.uniform(-1, 1)) for _ in range(16)]; an = []
        for i in range(16):
            c, nn = su(u0 + math.degrees(pr[i] * math.cos(2 * math.pi * i / 16) / .152), z0 + pr[i] * math.sin(2 * math.pi * i / 16)); an.append(c + nn * .0025)
        c, nn = su(u0, z0); an.append(c + nn * .003); out.append(mesh('buco', an, [(i, (i + 1) % 16, 16) for i in range(16)], nero, liscio=False)); out.append(tubo('orlo', an[:16] + [an[0]], .0036, orlo, 6))
    cera = mat('cera', (.02, .02, .025), .7); P = [su(4 + 25 * w, .108 + .026 * w * w + .007 * w)[0] + su(4 + 25 * w, .11)[1] * .0015 for w in np.linspace(-1, 1, 19)]
    out.append(tubo('sorriso', P, lambda t: .0046 * (1 - .5 * abs(2 * t - 1)), cera, 6))
    # il manico di plastica bianca, sotto il mento
    ma = mat('manico', (.60, .56, .50), .4); out.append(tubo('manico', [st @ Vector((.186 * math.cos(a), -.05 * math.sin(a) - .01, .020 - .115 * math.sin(a))) for a in np.linspace(0, math.pi, 22)], .0062, ma, 8))
    for sx in (-1, 1): out.append(sfera('perno', tuple(st @ Vector((sx * .186, -.01, .020))), (.013, .013, .013), ma, 10, 8))
    return out


def verde():
    o = meshy(R + '/assets_src/tappa7_arredo/coccodrillo_sgonfio.glb', 6500, tinta=(.72, 1.05, .55, .35)); me = o.data
    # il modello è lungo 1,9 m lungo un asse orizzontale: lo si cerca, si scala e si piega sulla testa (muso avanti sulla fronte, il
    # resto giù per la schiena come un mantello)
    co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
    est = co.max(0) - co.min(0); L = int(np.argmax(est)); Zz = 2; W = 3 - L - Zz; k = 1.12 / est[L]; co = (co - (co.max(0) + co.min(0)) / 2) * k
    if os.environ.get('GIRA_COCCO'): co[:, L] *= -1; co[:, W] *= -1
    u = co[:, L] + .56; w = co[:, W] * .82; h = co[:, Zz] + .5 * est[Zz] * k           # u: 0 muso .. 1,12 coda
    RAG, CY, CZ = .205, .015, .185                                                    # il giro sulla testa
    out = np.empty_like(co); dritto = .30; arco = RAG * math.pi * .62
    for i in range(len(co)):
        s = u[i]
        if s < dritto: y, z, a = CY - (dritto - s), CZ + RAG, 0.0; y, z = y, z - .10 * ((dritto - s) / dritto) ** 2; a = -.25 * (dritto - s) / dritto
        elif s < dritto + arco: a = (s - dritto) / RAG; y, z = CY + RAG * math.sin(a), CZ + RAG * math.cos(a)
        else: a = arco / RAG; q = s - dritto - arco; y, z = CY + RAG * math.sin(a) + q * math.cos(a) * -.05 + .10 * min(q, .25), CZ + RAG * math.cos(a) - q
        # si affloscia ai lati della testa
        cad = .9 * max(0, abs(w[i]) - .085) ** 1.0; copre = 1.0 if s < dritto + arco else .5
        out[i] = (w[i] * (1.0 - .25 * copre * min(1, abs(w[i]) / .2)), y - h[i] * math.sin(-a) * (1 if s >= dritto else 1), z + h[i] * math.cos(a) - cad * copre)
    me.vertices.foreach_set('co', out.ravel()); me.update()
    gomma = mat('cappuccio', (.010, .012, .011), .55)
    return [o, sfera('testa_buia', (0, .0, .15), (.150, .150, .185), gomma), sfera('occhio', (-.052, -.137, .175), (.016, .010, .016), mat('vetro_occhio', (.02, .02, .02), .05), 12, 8), sfera('occhio', (.052, -.137, .175), (.016, .010, .016), bpy.data.materials['vetro_occhio'], 12, 8)]


def viola():
    out = []; gom = mat('cuffia', (.155, .045, .23), .42); out.append(sfera('cuffia', (0, .01, .165), (.160, .172, .195), gom, 32, 20))
    # le righe della cuffia di gomma e la striscia bianca
    for k in range(5):
        a0 = (k - 2) * .30; P = [Vector((.163 * math.sin(a0) * math.sin(t), .01 - .175 * math.cos(t) * math.cos(a0 * .6), .165 + .199 * math.sin(t) * math.cos(a0))) for t in np.linspace(.35, 2.9, 22)]
        out.append(tubo('riga', P, .0045, mat('riga%d' % k, (.55, .50, .52) if k == 2 else (.20, .07, .29), .5), 6))
    pelle = mat('mascherina', (.012, .012, .014), .6); vetro = mat('vetro_nero', (.012, .016, .020), .04); telaio = mat('telaio', (.30, .10, .42), .35)
    # la maschera da sub: un ovale di gomma, il vetro nero che riflette, il boccaglio
    def ovale(rx, rz, y, n=30, cz=.165): return [Vector((rx * math.copysign(abs(math.cos(a)) ** .7, math.cos(a)), y + .055 * (rx * math.cos(a) / .13) ** 2, cz + rz * math.copysign(abs(math.sin(a)) ** .7, math.sin(a)) - (.030 * math.exp(-(math.cos(a) / .22) ** 2) if math.sin(a) < 0 else 0) * -1)) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)]
    A, B, C = ovale(.128, .078, -.128), ovale(.118, .070, -.196), ovale(.104, .058, -.200); n = 30
    out.append(mesh('gomma', A + B, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], pelle))
    out.append(tubo('cerchio', B + [B[0], B[1]], .0095, telaio, 8)); cc = Vector((0, -.204, .165)); out.append(mesh('vetro', C + [cc], [(i, (i + 1) % n, n) for i in range(n)], vetro))
    out.append(tubo('elastico', [Vector((.166 * math.cos(a), .01 + .178 * math.sin(a), .165 + .01 * math.sin(a))) for a in np.linspace(-.62, math.pi + .62, 26)], lambda t: .010, pelle, 6))
    out.append(tubo('boccaglio', [Vector(p) for p in ((.0, -.175, .055), (.045, -.190, .035), (.105, -.160, .030), (.158, -.095, .075), (.178, -.030, .160), (.180, .0, .26), (.176, .012, .36), (.170, .018, .43))], .0125, mat('tubo', (.42, .15, .55), .3), 10))
    out.append(tubo('punta', [Vector((.170, .018, .415)), Vector((.169, .019, .445))], .0142, mat('punta', (.70, .24, .10), .4), 10))
    # l'ombrello trasparente: la sua campana. Otto spicchi, il bordo a festoni, sotto i nastri arricciati
    pl = mat('plastica', (.80, .55, .74), .12, .34); N, K = 48, 9; v, f = [], []; Cx = Vector((-.01, .03, .30)); RO, HO = .335, .215
    inc = Matrix.Rotation(math.radians(9), 3, 'Y') @ Matrix.Rotation(math.radians(6), 3, 'X')
    def cup(a, t):
        c = abs(math.cos(4 * a)); rr = RO * math.sin(t) * (1 - .05 * (1 - c) * t); return Cx + inc @ Vector((rr * math.cos(a), rr * math.sin(a), HO * math.cos(t) + .035 * (1 - c) * (t / 1.62) ** 3))
    for j in range(K + 1):
        for i in range(N): v.append(cup(2 * math.pi * i / N, .02 + 1.60 * j / K))
    for j in range(K):
        for i in range(N): q, s = j * N + i, j * N + (i + 1) % N; f.append((q, s, s + N, q + N))
    out.append(mesh('ombrello', v, f, pl)); st = mat('stecca', (.45, .43, .42), .3)
    for i in range(8): out.append(tubo('stecca', [cup(2 * math.pi * i / 8, .02 + 1.60 * j / 10) - Vector((0, 0, .003)) for j in range(11)], .0024, st, 5))
    out.append(tubo('puntale', [cup(0, 0) + Vector((0, 0, -.01)), cup(0, 0) + inc @ Vector((0, 0, .055))], lambda t: .008 * (1 - .7 * t), st, 8))
    r = np.random.default_rng(8); colori = [(.62, .10, .36), (.46, .14, .55), (.70, .42, .56)]; v3 = {}
    for i in range(14):
        a = 2 * math.pi * (i + .5) / 14; p0 = cup(a, 1.60); lun = r.uniform(.26, .46); fi, giri = r.uniform(0, 6), r.uniform(2.2, 3.6); lar = r.uniform(.009, .015); V, F = [], []; m = 26
        if -2.0 < a - 2 * math.pi < -1.15: lun *= .45       # davanti alla maschera più corti: la faccia si vede
        for k in range(m + 1):
            t = k / m; ang = fi + giri * 2 * math.pi * t; ric = .020 * t ** .6; c = p0 + Vector((ric * math.cos(ang) + .02 * t * math.cos(a), ric * math.sin(ang) + .02 * t * math.sin(a), -lun * t)); d = Vector((-math.sin(ang), math.cos(ang), .25)).normalized()
            V += [c - d * lar, c + d * lar]
        F = [(2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2) for k in range(m)]; c = i % 3; v3.setdefault(c, mat('nastro%d' % c, colori[c], .35)); out.append(mesh('nastro', V, F, v3[c]))
    return out


def blu():
    o = meshy(R + '/assets_src/tappa7_arredo/testa_mascotte.glb', 7000); me = o.data
    co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); print('delfino', co.min(0), co.max(0))
    k = .70 / (co[:, 1].max() - co[:, 1].min()); g = 180 if os.environ.get('GIRA_DELFINO') else 0
    muovi(o, Matrix.Translation((0, -.045, .185)) @ Matrix.Rotation(math.radians(-6), 4, 'Y') @ Matrix.Rotation(math.radians(g), 4, 'Z') @ Matrix.Scale(k, 4)); return [o]


TESTE = dict(rosso=rosso, verde=verde, viola=viola, blu=blu)


GIU = dict(rosso=-.075, verde=-.055, viola=-.050, blu=-.060)          # quanto calano sul collo (m)
def unisci(nome, pezzi):
    for o in pezzi: muovi(o, Matrix.Translation((0, 0, GIU[nome])))
    # il collo della muta: chiude lo scollo sotto ogni testa
    pr = [(.055, .10), (.066, .03), (.072, -.04), (.088, -.085), (.112, -.115)]; nn = 24
    pezzi.append(mesh('collo', [Vector((r * math.cos(2 * math.pi * i / nn), .012 + r * .92 * math.sin(2 * math.pi * i / nn), z)) for r, z in pr for i in range(nn)], [(j * nn + i, j * nn + (i + 1) % nn, (j + 1) * nn + (i + 1) % nn, (j + 1) * nn + i) for j in range(4) for i in range(nn)], mat('collo', (.018, .019, .021), .5)))
    bpy.ops.object.select_all(action='DESELECT')
    for o in pezzi: o.select_set(True)
    bpy.context.view_layer.objects.active = pezzi[0]
    if len(pezzi) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = o.data.name = 'testa_' + nome
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.object.mode_set(mode='OBJECT'); return o


def teste():
    for n, fn in TESTE.items():
        vuota(); o = unisci(n, fn()); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
        bpy.ops.export_scene.gltf(filepath=f'{OUT}/testa_{n}.glb', export_format='GLB', use_selection=True, export_yup=True, export_image_format='JPEG', export_jpeg_quality=88)
        print('testa', n, sum(len(p.vertices) - 2 for p in o.data.polygons), 'triangoli', os.path.getsize(f'{OUT}/testa_{n}.glb'), 'byte')


def provino(uscita):
    from PIL import Image
    g = Image.new('RGB', (1600, 1000))
    for i, (n, fn) in enumerate(TESTE.items()):
        vuota(); nn = importa(CUBO); arm = next(o for o in nn if o.type == 'ARMATURE'); me = next(o for o in nn if o.type == 'MESH' and 'cubo' in o.name)
        for o in nn:
            if o.type == 'MESH' and o is not me: bpy.data.objects.remove(o)
        g_ = me.vertex_groups['Head'].index; bm = bmesh.new(); bm.from_mesh(me.data); dl = bm.verts.layers.deform.active
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v[dl].get(g_, 0) > .55], context='VERTS'); bm.to_mesh(me.data); bm.free()
        sc = bpy.context.scene; arm.animation_data_create(); arm.animation_data.action = next(a for a in bpy.data.actions if a.name.startswith('per_mano')); sc.frame_set(0)
        pb = arm.pose.bones['Head']; o = unisci(n, fn()); base = arm.matrix_world @ pb.head; q = (arm.matrix_world @ pb.matrix @ (arm.matrix_world @ pb.bone.matrix_local).inverted()).to_3x3().normalized().to_4x4()
        o.matrix_world = Matrix.Translation(base) @ q
        sc.render.engine = 'CYCLES'; sc.cycles.samples = 16; sc.cycles.use_denoising = True; sc.render.resolution_x = 400; sc.render.resolution_y = 500; sc.world = bpy.data.worlds.new('w'); sc.world.use_nodes = True
        sc.world.node_tree.nodes['Background'].inputs[1].default_value = 1.6
        for loc, e in (((-1.5, -2, 2), 60), ((2, -1, 1.5), 25)): l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'POINT')); l.data.energy = e; l.data.shadow_soft_size = .3; l.location = loc; sc.collection.objects.link(l)
        cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 85
        for j, pos in enumerate(((.55, -3.4, 1.35), (-3.0, -1.6, 1.2))):
            cam.location = pos; cam.rotation_euler = (Vector((0, -.02, .72)) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = os.path.join(bpy.app.tempdir, 'q.png'); bpy.ops.render.render(write_still=True)
            g.paste(Image.open(sc.render.filepath).convert('RGB'), (400 * i, 500 * j))
    g.save(uscita, quality=90)


a = sys.argv[1:] or ['corpo', 'teste']
if 'corpo' in a: corpo()
if 'teste' in a: teste()
if 'provino' in a: provino(a[a.index('provino') + 1])
