# Il corpo del giocatore da fuori: giacca cerata arancione col cappuccio su, pantaloni, stivali, zaino-pompa. Senza volto.
# Serve per la sua ombra (e per tecnici, show, luce, torre, regista). Dallo stesso corpo CC0 delle mani.
# Uso: python tools/blender/mani_corpo_ombra.py assets_src/corpo/corpo_cc0.blend <uscita.glb> [scatto.png]
import bpy, bmesh, sys, math
import numpy as np
from mathutils import Vector, Matrix
SRC, OUT = sys.argv[1], sys.argv[2]
bpy.ops.wm.open_mainfile(filepath=SRC); sc = bpy.context.scene
o = [q for q in sc.objects if q.type == 'MESH'][0]; o.matrix_world = Matrix.Identity(4)
for m in o.modifiers:
    if m.type == 'MULTIRES': m.levels = m.render_levels = 1
dg = bpy.context.evaluated_depsgraph_get(); dg.update(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bpy.data.objects.remove(o)
P = np.array([v.co[:] for v in me.vertices]); N = np.array([v.normal[:] for v in me.vertices]); alto = P[:, 2].max(); print('alto', alto, 'min', P[:, 2].min())
K = 1.74 / alto                                # occhi del gioco a 1,60 m: una persona di 1,74
sm = lambda a, b, t: (lambda q: q * q * (3 - 2 * q))(np.clip((t - a) / (b - a), 0, 1))
z = P[:, 2] * K; ax = np.abs(P[:, 0]) * K
testa = sm(1.46, 1.52, z); gambe = sm(0.86, 0.78, z) * (ax < 0.30); piedi = sm(0.36, 0.28, z); braccia = sm(0.24, 0.30, ax) * (z > 0.8)
gonfia = 0.030 * (1 - gambe) + 0.016 * gambe + 0.012 * piedi; gonfia = np.where(z < 0.03, 0.020, gonfia)
# lisciare: la giacca non mostra i muscoli
E = np.array([e.vertices[:] for e in me.edges]); g = np.bincount(E.ravel(), minlength=len(P))[:, None]
Q = P.copy()
for _ in range(26):
    A = np.zeros_like(Q); np.add.at(A, E[:, 0], Q[E[:, 1]]); np.add.at(A, E[:, 1], Q[E[:, 0]]); Q = np.where((z < 0.05)[:, None], Q, 0.5 * Q + 0.5 * A / g)
Q = Q * K + N * gonfia[:, None]
# il cappuccio: la testa sparisce dentro una punta morbida che cade indietro
c = np.array([0, 0.005, 1.60]); t = testa[:, None]
r = Q - c; r[:, 0] *= 1.12; r[:, 1] = np.where(r[:, 1] > 0, r[:, 1] * 1.28, r[:, 1] * 0.98); r[:, 2] = np.where(r[:, 2] > 0, r[:, 2] * 1.02, r[:, 2])
Q = Q * (1 - t) + (c + r * 1.05) * t
# la giacca scende sui fianchi e si allarga
orlo = sm(1.02, 0.84, z) * (z > 0.80) * (ax < 0.24); Q[:, :2] *= (1 + 0.16 * orlo)[:, None]
me.vertices.foreach_set('co', Q.ravel()); me.update()
corpo = bpy.data.objects.new('corpo', me); sc.collection.objects.link(corpo)
pezzi = [corpo]


def forma(tipo, pos, scala, rot=(0, 0, 0), smusso=0.0, **k):
    getattr(bpy.ops.mesh, 'primitive_%s_add' % tipo)(location=pos, rotation=rot, **k); q = bpy.context.object; q.scale = scala; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if smusso: b = q.modifiers.new('b', 'BEVEL'); b.width = smusso; b.segments = 3; bpy.ops.object.modifier_apply(modifier='b')
    pezzi.append(q); return q


# lo zaino-pompa: telaio, tanica tonda, tappo, spallacci
forma('cube', (0, 0.215, 1.20), (0.150, 0.055, 0.215), smusso=0.03)
forma('cylinder', (0, 0.285, 1.19), (0.105, 0.105, 0.20), smusso=0.03, vertices=28)
forma('cylinder', (0.0, 0.285, 1.415), (0.035, 0.035, 0.03), vertices=16)
forma('cylinder', (0.125, 0.25, 1.09), (0.018, 0.018, 0.13), vertices=12)
# il cappuccio alzato: largo, con una punta che ricade, e il bavero sulle spalle
forma('uv_sphere', (0, 0.030, 1.615), (0.128, 0.150, 0.152), segments=32, ring_count=18)
forma('uv_sphere', (0, 0.125, 1.655), (0.070, 0.095, 0.075), rot=(-0.5, 0, 0), segments=20, ring_count=12)
forma('cone', (0, 0.020, 1.475), (1, 0.92, 1), vertices=32, radius1=0.165, radius2=0.105, depth=0.13)
# gli stivali: tondi davanti, con la suola
for s in (-1, 1):
    forma('uv_sphere', (s * 0.158, -0.085, 0.040), (0.056, 0.105, 0.052), rot=(0, 0, s * 0.16), segments=20, ring_count=10); forma('cylinder', (s * 0.137, 0.030, 0.30), (0.066, 0.070, 0.022), vertices=20)
for q in sc.objects: q.select_set(q in pezzi)
bpy.context.view_layer.objects.active = corpo; bpy.ops.object.join()
m = corpo.modifiers.new('r', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = 0.009; bpy.ops.object.modifier_apply(modifier='r')
m = corpo.modifiers.new('s', 'CORRECTIVE_SMOOTH'); m.iterations = 4; m.use_only_smooth = True; bpy.ops.object.modifier_apply(modifier='s')
m = corpo.modifiers.new('d', 'DECIMATE'); m.ratio = 6000 / sum(len(p.vertices) - 2 for p in corpo.data.polygons); m.use_collapse_triangulate = True; bpy.ops.object.modifier_apply(modifier='d')
# l'apertura del cappuccio: scavata, dentro c'è solo buio
me = corpo.data; P = np.array([v.co[:] for v in me.vertices]); f = np.array([0, -0.115, 1.595]); d = np.linalg.norm((P - f) / [0.080, 0.10, 0.105], axis=1); fuori_b = np.clip(1 - d ** 2, 0, 1); P[:, 1] += 0.105 * fuori_b ** 0.6 * (P[:, 1] < 0.0); P[:, 2] = np.where(P[:, 2] < 0.004, 0.0, P[:, 2]); me.vertices.foreach_set('co', P.ravel()); me.update()
me = corpo.data; print('triangoli', len(me.polygons)); P = np.array([v.co[:] for v in me.vertices])
# colori per vertice: cerata, pantaloni, stivali, zaino, guanto a destra
z, x, y_ = P[:, 2], P[:, 0], P[:, 1]; col = np.tile([0.62, 0.15, 0.022], (len(P), 1)); 
col[(z < 0.83) & (np.abs(x) < 0.30)] = [0.045, 0.05, 0.06]; col[z < 0.36] = [0.018, 0.018, 0.02]; col[(y_ > 0.165) & (np.abs(x) < 0.16) & (z > 0.95) & (z < 1.47)] = [0.30, 0.02, 0.012]
polso = np.array([0.3785, -0.0665, 0.8715]) * K; col[(x < -polso[0] + 0.02) & (z < polso[2] - 0.01) & (z > 0.6)] = [0.66, 0.63, 0.57]; col[(x > polso[0] - 0.02) & (z < polso[2] - 0.01) & (z > 0.6)] = [0.42, 0.27, 0.20]
vis = np.linalg.norm((P - [0, -0.115, 1.595]) / [0.074, 0.16, 0.098], axis=1) < 1; col[vis] = [0.003, 0.003, 0.004]      # sotto il cappuccio, il buio
a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', np.c_[col, np.ones(len(P))].astype(np.float32).ravel())
for p in me.polygons: p.use_smooth = True
mt = bpy.data.materials.new('corpo'); mt.use_nodes = True; n = mt.node_tree.nodes; at = n.new('ShaderNodeVertexColor'); at.layer_name = 'Col'; mt.node_tree.links.new(at.outputs[0], n['Principled BSDF'].inputs['Base Color']); n['Principled BSDF'].inputs['Roughness'].default_value = 0.5; me.materials.clear(); me.materials.append(mt)
# --- scheletro
arm = bpy.data.armatures.new('ScheletroCorpo'); ao = bpy.data.objects.new('ScheletroCorpo', arm); sc.collection.objects.link(ao); bpy.context.view_layer.objects.active = ao; bpy.ops.object.mode_set(mode='EDIT'); eb = arm.edit_bones
def osso(nome, a, b, padre=None, su=(0, -1, 0)):
    e = eb.new(nome); e.head = Vector(a); e.tail = Vector(b); e.parent = eb[padre] if padre else None; e.align_roll(Vector(su)); return e
osso('bacino', (0, 0.01, 0.95), (0, 0.01, 1.08)); osso('schiena', (0, 0.01, 1.08), (0, 0.02, 1.26), 'bacino'); osso('petto', (0, 0.02, 1.26), (0, 0.02, 1.46), 'schiena'); osso('testa', (0, 0.0, 1.50), (0, 0.0, 1.72), 'petto')
G, W = np.array([0.298, -0.003, 1.083]) * K, np.array([0.3785, -0.0665, 0.8715]) * K; SP = np.array([0.172, 0.012, 1.352]) * K
for s, n in ((1, 'S'), (-1, 'D')):
    f = lambda v: (v[0] * s, v[1], v[2])
    osso('braccio_' + n, f(SP), f(G), 'petto'); osso('avambraccio_' + n, f(G), f(W), 'braccio_' + n); osso('mano_' + n, f(W), f(W + (W - G) * 0.62), 'avambraccio_' + n)
    osso('coscia_' + n, (s * 0.095, 0.01, 0.92), (s * 0.115, 0.0, 0.50), 'bacino'); osso('gamba_' + n, (s * 0.115, 0.0, 0.50), (s * 0.135, 0.03, 0.09), 'coscia_' + n); osso('piede_' + n, (s * 0.135, 0.03, 0.09), (s * 0.155, -0.13, 0.03), 'gamba_' + n, (0, 0, 1))
bpy.ops.object.mode_set(mode='OBJECT')
# pesi per distanza dalle ossa, col passaggio morbido; lo zaino segue il petto
B = [(b.name, np.array(b.head_local), np.array(b.tail_local)) for b in arm.bones]; D = []
for nome, a_, b_ in B:
    ab = b_ - a_; t = np.clip((P - a_) @ ab / (ab @ ab), 0, 1); d = np.linalg.norm(P - a_ - t[:, None] * ab, axis=1)
    if nome.startswith(('braccio', 'avamb', 'mano')): d = d / 0.75 + 9 * (np.sign(P[:, 0]) != np.sign(a_[0]))
    elif nome.startswith(('coscia', 'gamba', 'piede')): d = d / 0.9 + 9 * ((np.sign(P[:, 0]) != np.sign(a_[0])) & (np.abs(P[:, 0]) > 0.012)) + 9 * (P[:, 2] > 1.02)
    else: d = d / 1.5
    D.append(d)
D = np.stack(D, 1); T = np.exp(-((D - D.min(1, keepdims=True)) / 0.028)); zaino = (P[:, 1] > 0.165) & (P[:, 2] > 0.93) & (np.abs(P[:, 0]) < 0.17); T[zaino] = 0; T[zaino, [b[0] for b in B].index('petto')] = 1
ed = np.array([e.vertices[:] for e in me.edges]); g = np.bincount(ed.ravel(), minlength=len(P))[:, None].clip(1)
for _ in range(2):
    A = np.zeros_like(T); np.add.at(A, ed[:, 0], T[ed[:, 1]]); np.add.at(A, ed[:, 1], T[ed[:, 0]]); T = np.where(zaino[:, None], T, 0.5 * T + 0.5 * A / g)
o_ = np.argsort(-T, 1)
for c_ in range(4, T.shape[1]): T[np.arange(len(P)), o_[:, c_]] = 0
T /= T.sum(1, keepdims=True); corpo.name = 'Corpo'
for c_, (nome, _, _) in enumerate(B):
    vg = corpo.vertex_groups.new(name=nome)
    for v in np.nonzero(T[:, c_] > 0.01)[0]: vg.add([int(v)], float(T[v, c_]), 'REPLACE')
mo = corpo.modifiers.new('ossa', 'ARMATURE'); mo.object = ao; corpo.parent = ao
for q in sc.objects: q.select_set(q in (corpo, ao))
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_format='GLB', export_skins=True, export_animations=False, export_vertex_color='MATERIAL')
if len(sys.argv) > 3:
    import cv2
    for n, a_ in (('braccio_S', (-20, 0, 25)), ('avambraccio_D', (-70, 0, 0)), ('braccio_D', (-35, 0, 0)), ('coscia_S', (-30, 0, 0)), ('gamba_S', (35, 0, 0))):
        b = ao.pose.bones[n]; b.rotation_mode = 'XYZ'; b.rotation_euler = [math.radians(q) for q in a_]
    cd = bpy.data.cameras.new('c'); cd.type = 'ORTHO'; cd.ortho_scale = 2.0; co = bpy.data.objects.new('c', cd); sc.collection.objects.link(co); sc.camera = co
    l = bpy.data.lights.new('l', 'AREA'); l.energy = 90; l.size = 1; lo = bpy.data.objects.new('l', l); sc.collection.objects.link(lo); w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[1].default_value = 0.35
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 10; sc.cycles.use_denoising = True; sc.render.resolution_x = 420; sc.render.resolution_y = 640; R = []
    for d in ((0, -1, 0.1), (0.8, -0.6, 0.1), (1, 0, 0), (0.3, 1, 0.2)):
        d = Vector(d).normalized(); co.location = Vector((0, 0, 0.87)) + d * 4; co.rotation_euler = d.to_track_quat('Z', 'Y').to_euler(); lo.location = Vector((0, 0, 1)) + d * 2.5 + Vector((-1, 0, 1.4)); lo.rotation_euler = (lo.location - Vector((0, 0, 1))).to_track_quat('Z', 'Y').to_euler()
        sc.render.filepath = '/tmp/co.png'; bpy.ops.render.render(write_still=True); R.append(cv2.imread('/tmp/co.png'))
    cv2.imwrite(sys.argv[3], np.hstack(R))
