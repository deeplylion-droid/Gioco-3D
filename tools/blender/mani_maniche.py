# La manica di tela cerata arancione: un tubo di stoffa più lungo del braccio, simulato mentre si accorcia, così le pieghe
# sono vere. Una sola simulazione per le due braccia; ognuna finisce dove deve (la sinistra lascia il polso scoperto).
# Cuoce anche la texture (consumo sulle creste, sporco nelle pieghe, occlusione) e scrive mani_vera.glb e mani_guanto.glb.
# Uso: python tools/blender/mani_maniche.py <mani.blend> <cartella uscita>
import bpy, sys, os, math
import numpy as np, cv2
BL, OUT = sys.argv[1:3]
bpy.ops.wm.open_mainfile(filepath=BL); sc = bpy.context.scene
AV, BR = 0.255, 0.28
NR, NT = 84, 64
LUNGO = 0.44; TESO = 1.105
R0, T0 = NR // 2, NT // 2        # la stoffa si simula larga (pieghe grandi, da tela cerata) e poi si suddivide


def tubo(nome, y0, seme):
    """Dal polsino (y0, vicino alla mano) verso la spalla."""
    rng = np.random.default_rng(seme)
    def anello(t):        # t 0 = polsino, 1 = spalla
        return 0.0510 + 0.017 * t ** 0.8, 0.0465 + 0.019 * t ** 0.8
    V, V2 = [], []
    for i in range(R0 + 1):
        t = i / R0; a, b = anello(t)
        for j in range(T0):
            th = 2 * math.pi * j / T0; k = 1 + 0.022 * math.sin(2 * th + 11 * t + seme) + 0.018 * math.sin(3 * th - 17 * t + 2 * seme) + 0.012 * math.sin(th + 31 * t)
            V.append((a * k * math.cos(th), y0 - LUNGO * TESO * t, b * k * math.sin(th))); V2.append((a * k * math.cos(th), y0 - LUNGO * t, b * k * math.sin(th)))
    F = [(i * T0 + j, i * T0 + (j + 1) % T0, (i + 1) * T0 + (j + 1) % T0, (i + 1) * T0 + j) for i in range(R0) for j in range(T0)]
    me = bpy.data.meshes.new(nome); me.from_pydata(V, [], F); o = bpy.data.objects.new(nome, me); sc.collection.objects.link(o)
    uv = me.uv_layers.new(name='UVMap')
    for p in me.polygons:
        i, j = divmod(p.index, T0)
        for l, (a, b) in zip(p.loop_indices, ((0, 0), (1, 0), (1, 1), (0, 1))): uv.data[l].uv = ((j + a) / T0, 1 - (i + b) / R0)
    # il braccio dentro: la stoffa ci si appoggia
    bpy.ops.mesh.primitive_cone_add(vertices=40, radius1=0.050, radius2=0.0385, depth=0.62, location=(0, y0 - 0.25, -0.002), rotation=(-math.pi / 2, 0, 0)); br = bpy.context.object
    br.modifiers.new('c', 'COLLISION'); br.collision.thickness_outer = 0.002; br.collision.cloth_friction = 12
    g = o.vertex_groups.new(name='fermi'); g.add(list(range(T0 * 3)) + list(range(R0 * T0 - T0, (R0 + 1) * T0)), 1.0, 'REPLACE')
    o.shape_key_add(name='Base'); k = o.shape_key_add(name='corta'); k.data.foreach_set('co', np.array(V2, np.float32).ravel())
    sc.frame_start = 1; sc.frame_end = 62
    k.value = 0; k.keyframe_insert('value', frame=2); k.value = 1; k.keyframe_insert('value', frame=44)
    c = o.modifiers.new('stoffa', 'CLOTH'); s = c.settings; s.quality = 7; s.mass = 0.25; s.tension_stiffness = 40; s.compression_stiffness = 40; s.shear_stiffness = 12; s.bending_stiffness = 9.0; s.bending_damping = 2.0; s.vertex_group_mass = 'fermi'; s.pin_stiffness = 1
    s.effector_weights.gravity = 0.25; c.collision_settings.use_collision = True; c.collision_settings.distance_min = 0.002; c.collision_settings.use_self_collision = True; c.collision_settings.self_distance_min = 0.002
    c.point_cache.frame_end = 62
    for f in range(1, 63): sc.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get(); P = np.zeros(len(V) * 3); o.evaluated_get(dg).data.vertices.foreach_get('co', P); P = P.reshape(-1, 3)
    bpy.data.objects.remove(o); bpy.data.objects.remove(br)
    # suddivisione liscia: spline periodica attorno al braccio, cubica per il lungo
    from scipy.interpolate import CubicSpline
    G = P.reshape(R0 + 1, T0, 3); G = np.concatenate([G, G[:, :1]], 1)
    G = CubicSpline(np.arange(T0 + 1), G, axis=1, bc_type='periodic')(np.arange(NT) * T0 / NT)
    G = CubicSpline(np.arange(R0 + 1), G, axis=0)(np.arange(NR + 1) * R0 / NR); P = G.reshape(-1, 3)
    # il polsino: orlo doppio, 2,6 cm, con la cucitura; poi si chiude dentro
    G = P.reshape(NR + 1, NT, 3).copy()
    def dentro(R, d, dy): c = R.mean(0); q = R - c; q[:, 1] = 0; n = np.linalg.norm(q, axis=1, keepdims=True); return R + q / n * d + [0, dy, 0]
    bordo = [dentro(G[0], -0.0045, -0.030), dentro(G[0], -0.0040, -0.012), dentro(G[0], -0.0034, -0.0010), dentro(G[0], -0.0016, 0.0010), dentro(G[0], 0.0004, -0.0004)]
    for i in range(1, 6): G[i] = dentro(G[i], 0.0007, 0)
    G = np.concatenate([np.array(bordo), G[1:]]); n = len(G)
    F = [(i * NT + j, i * NT + (j + 1) % NT, (i + 1) * NT + (j + 1) % NT, (i + 1) * NT + j) for i in range(n - 1) for j in range(NT)]
    me = bpy.data.meshes.new(nome); me.from_pydata(G.reshape(-1, 3).tolist(), [], F); uv = me.uv_layers.new(name='UVMap')
    s_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=2).mean(1))]); s_ = s_ / s_[-1]
    for p in me.polygons:
        i, j = divmod(p.index, NT)
        for l, (a, b) in zip(p.loop_indices, ((0, 0), (1, 0), (1, 1), (0, 1))): uv.data[l].uv = ((j + a) / NT, 1 - s_[i + b])
        p.use_smooth = True
    o = bpy.data.objects.new(nome, me); sc.collection.objects.link(o); me.update()
    if me.polygons[NT * 20 + 3].normal.dot(me.polygons[NT * 20 + 3].center - __import__('mathutils').Vector((0, me.polygons[NT * 20 + 3].center.y, 0))) < 0: me.flip_normals()
    return o


def pesa(o, ao):
    sm = lambda a, b, t: (lambda q: q * q * (3 - 2 * q))(np.clip((t - a) / (b - a), 0, 1))
    P = np.array([v.co[:] for v in o.data.vertices]); su = sm(-AV + 0.055, -AV - 0.055, P[:, 1]); tor = sm(-AV * 0.95, -0.05, P[:, 1]) * 0.75
    for nome, w in (('braccio', su), ('avambraccio', (1 - su) * (1 - tor)), ('torsione', (1 - su) * tor)):
        g = o.vertex_groups.new(name=nome)
        for v in np.nonzero(w > 0.004)[0]: g.add([int(v)], float(w[v]), 'REPLACE')
    m = o.modifiers.new('ossa', 'ARMATURE'); m.object = ao; o.parent = ao


def texture(o, nome, W=1024):
    """Occlusione e cavità dal modello, poi il colore."""
    m = bpy.data.materials.new('b'); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; em = n.new('ShaderNodeEmission'); l.new(em.outputs[0], n['Material Output'].inputs['Surface'])
    g = n.new('ShaderNodeNewGeometry'); a = n.new('ShaderNodeAmbientOcclusion'); a.inputs['Distance'].default_value = 0.03; co = n.new('ShaderNodeCombineColor')
    l.new(g.outputs['Pointiness'], co.inputs[0]); l.new(a.outputs['AO'], co.inputs[1]); l.new(co.outputs[0], em.inputs['Color'])
    im = n.new('ShaderNodeTexImage'); im.image = bpy.data.images.new('x', W, W, float_buffer=True); im.image.colorspace_settings.name = 'Non-Color'; n.active = im
    o.data.materials.clear(); o.data.materials.append(m)
    for q in sc.objects:
        q.select_set(False)
        if q.type == 'MESH': q.hide_render = q is not o
    o.select_set(True); bpy.context.view_layer.objects.active = o
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; bpy.ops.object.bake(type='EMIT')
    A = np.zeros(W * W * 4, np.float32); im.image.pixels.foreach_get(A); A = A.reshape(W, W, 4)[::-1]; cav, ao = A[..., 0], A[..., 1]
    cav = cav - cv2.GaussianBlur(cav, (0, 0), 60); cr = np.clip(cav / 0.03, 0, 1); so = np.clip(-cav / 0.03, 0, 1)
    rng = np.random.default_rng(4)
    def fb(s, f=5):      # rumore che si ripete in u
        z = np.zeros((W, W), np.float32)
        for k in range(f):
            q = s * 2 ** k; r = rng.normal(size=(q, q)).astype(np.float32); r = np.concatenate([r, r[:, :1]], 1); r = np.concatenate([r, r[:1]], 0)
            z += cv2.resize(r, (W, W), interpolation=cv2.INTER_CUBIC) * 0.5 ** k
        return z / z.std()
    n1, n2, n3 = fb(4), fb(12), fb(40, 3)
    col = np.ones((W, W, 3), np.float32) * [0.62, 0.150, 0.022]
    mx = lambda a, b, t: a + (np.array(b, np.float32) - a) * np.clip(t, 0, 1)[..., None]
    col *= (1 + 0.06 * n1 + 0.04 * n3)[..., None]
    col = mx(col, [0.70, 0.27, 0.085], cr * np.clip(0.5 + 0.4 * n2, 0, 1) * 0.65)      # le creste consumate
    col = mx(col, [0.20, 0.050, 0.014], so * 0.55); col = mx(col, [0.17, 0.085, 0.035], np.clip(n1 * 0.5 + n2 * 0.3 - 0.45, 0, 1) * 0.55)
    ry = 1 - (np.arange(W) + 0.5)[:, None] / W * 1.0; ry = 1 - ry        # 0 = dentro il polsino
    quota = np.repeat(ry, W, 1); d = np.array([v.co.y for v in o.data.vertices]).reshape(-1, NT).mean(1); s_ = np.linspace(0, 1, 9)
    # colatura chiara di sale vicino al polsino, e la cucitura dell'orlo
    G = np.array([v.co[:] for v in o.data.vertices]).reshape(-1, NT, 3); s_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=2).mean(1))]); L = s_[-1]
    q0 = s_[4]; m_ = quota * L - q0      # metri dal bordo
    col = mx(col, [0.55, 0.33, 0.20], np.exp(-((m_ - 0.075 - 0.012 * n2) / 0.012) ** 2) * 0.35)
    H = 0.10 * n3 * 0.0002 + np.where(m_ < 0.026, 0.0006, 0) ; H = cv2.GaussianBlur(H.astype(np.float32), (0, 0), 1.2)
    uu = np.tile(np.arange(W)[None] / W * 0.27, (W, 1))
    for riga in (0.0215, 0.0045):
        p = (np.abs(np.mod(uu / 0.0042, 1) - 0.5) < 0.30) * np.exp(-((m_ - riga) / 0.00075) ** 2); col = mx(col, [0.42, 0.36, 0.26], p * 0.9); H += 0.0005 * p - 0.0004 * np.exp(-((m_ - riga) / 0.0018) ** 2)
    fiss = np.abs(fb(7, 4)); H -= 0.00010 * np.exp(-(fiss / 0.05) ** 2); col = mx(col, [0.30, 0.080, 0.018], np.exp(-(fiss / 0.045) ** 2) * 0.35)      # screpolature della cerata
    col = np.where((m_ < -0.004)[..., None], col * 0.18, col)
    ru = np.clip(0.40 + 0.05 * n2 + 0.22 * so + 0.12 * cr, 0.2, 0.95)
    dy, dx = np.gradient(H.astype(np.float32)); px, py = 0.30 / W, L / W; N = np.stack([-dx / px, dy / py, np.ones_like(dx)], -1); N /= np.linalg.norm(N, axis=-1, keepdims=True); N = N * 0.5 + 0.5
    s2 = np.where(col <= 0.0031308, col * 12.92, 1.055 * np.maximum(col, 0) ** (1 / 2.4) - 0.055)
    wr = lambda f, A: cv2.imwrite(os.path.join(OUT, f), np.round(np.clip(A, 0, 1) * 255).astype(np.uint8)[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 92])
    wr(nome + '_colore.jpg', s2); wr(nome + '_orm.jpg', np.stack([0.25 + 0.75 * ao, ru, so], -1)); wr(nome + '_normali.png', N)


mS = tubo('ManicaSinistra', -0.108, 3); mD = tubo('ManicaDestra', -0.064, 8)
if 'prova' not in sys.argv: texture(mS, 'manica')      # la stessa texture per tutte e due: le pieghe grandi sono nel modello
P = np.array([v.co[:] for v in mD.data.vertices]); 
pesa(mS, bpy.data.objects['ScheletroSinistro']); pesa(mD, bpy.data.objects['ScheletroDestro'])
bpy.ops.wm.save_as_mainfile(filepath=os.path.splitext(BL)[0] + '_completo.blend')
for sk, meshes, f in (('ScheletroSinistro', ('ManoSinistra', 'ManicaSinistra'), 'mano_sinistra.glb'), ('ScheletroDestro', ('GuantoDestro', 'ManicaDestra'), 'mano_destra.glb')):
    for q in sc.objects: q.select_set(q.name in meshes or q.name == sk)
    for q in meshes:
        o = bpy.data.objects[q]; o.hide_render = False; o.data.materials.clear(); o.data.materials.append(bpy.data.materials.new({'Mano': 'pelle', 'Guan': 'guanto', 'Mani': 'manica'}[q[:4]]))
        for a in [a.name for a in o.data.attributes if a.name in ('insieme', 'ung', 'riposo')]: o.data.attributes.remove(o.data.attributes[a])
        for mo in o.modifiers: mo.show_viewport = mo.show_render = True
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f), use_selection=True, export_format='GLB', export_skins=True, export_animations=False, export_tangents=True, export_all_influences=False)
print('maniche fatte')
