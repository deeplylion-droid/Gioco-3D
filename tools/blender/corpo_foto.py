# Il corpo del giocatore per la foto ricordo e per l'ombra nei tubi: seduto in corsa nello scivolo, la sinistra nuda alzata contro
# il flash, la destra col guanto sulla lancia, giacca di cerata arancione col cappuccio su. Dal corpo CC0 di Blender Studio.
# Uso: /home/user/tools/blender-venv/bin/python tools/blender/corpo_foto.py assets_src/corpo/corpo_cc0.blend godot/assets/models/corpo/corpo_foto.glb
import bpy, sys, math, numpy as np
from mathutils import Vector as V, Matrix as M, noise
SRC, OUT = sys.argv[1:3]
bpy.ops.wm.open_mainfile(filepath=SRC)
o = bpy.data.objects['GEO-body_male_realistic']; o.location = (0, 0, 0)
for x in list(bpy.data.objects):
    if x != o: bpy.data.objects.remove(x)
bpy.context.view_layer.objects.active = o; o.select_set(True)
md = o.modifiers[0]; md.levels = 2; md.name = 'mr'
bpy.ops.object.modifier_apply(modifier='mr')
# --- scheletro
J = dict(pelvis=(0, 0, .90), vita=(0, 0, 1.03), petto=(0, 0, 1.18), collo=(0, -.02, 1.39), testa=(0, -.035, 1.47), cima=(0, -.05, 1.68),
         clav=(.04, -.02, 1.36), spalla=(.175, .005, 1.345), gomito=(.292, .005, 1.07), polso=(.372, -.075, .865), dita=(.425, -.115, .72),
         anca=(.09, 0, .87), ginocchio=(.145, .0, .47), caviglia=(.172, .055, .09), punta=(.21, -.09, .02))
ar = bpy.data.objects.new('Scheletro', bpy.data.armatures.new('Scheletro')); bpy.context.collection.objects.link(ar)
bpy.context.view_layer.objects.active = ar; bpy.ops.object.mode_set(mode='EDIT')
def osso(n, a, b, p=None, s=1):
    e = ar.data.edit_bones.new(n); f = lambda q: V((q[0] * s, q[1], q[2])); e.head, e.tail = f(J[a]), f(J[b])
    if p: e.parent = ar.data.edit_bones[p]
osso('bacino', 'pelvis', 'vita'); osso('schiena', 'vita', 'petto', 'bacino'); osso('petto', 'petto', 'collo', 'schiena'); osso('collo', 'collo', 'testa', 'petto'); osso('testa', 'testa', 'cima', 'collo')
for s, k in ((1, 'S'), (-1, 'D')):
    osso('clav' + k, 'clav', 'spalla', 'petto', s); osso('braccio' + k, 'spalla', 'gomito', 'clav' + k, s); osso('avambraccio' + k, 'gomito', 'polso', 'braccio' + k, s); osso('mano' + k, 'polso', 'dita', 'avambraccio' + k, s)
    osso('coscia' + k, 'anca', 'ginocchio', 'bacino', s); osso('gamba' + k, 'ginocchio', 'caviglia', 'coscia' + k, s); osso('piede' + k, 'caviglia', 'punta', 'gamba' + k, s)
bpy.ops.object.mode_set(mode='OBJECT')
rest = {b.name: b.matrix_local.copy() for b in ar.data.bones}; lung = {b.name: b.length for b in ar.data.bones}
# --- pesi: distanza dall'osso, sfumata (il corpo e' uno solo e le parti sono lontane fra loro nella posa a braccia aperte)
co = np.array([v.co[:] for v in o.data.vertices]); nomi = list(rest)
D = []
for n in nomi:
    b = ar.data.bones[n]; a, c = np.array(b.head_local), np.array(b.tail_local); ac = c - a
    t = np.clip(((co - a) @ ac) / (ac @ ac), 0, 1); d = np.linalg.norm(co - a - t[:, None] * ac, axis=1)
    if n[:-1] in ('coscia', 'gamba', 'piede', 'clav', 'braccio', 'avambraccio', 'mano'):
        d = d + np.where(co[:, 0] * (1 if n[-1] == 'S' else -1) < -0.004, 1.0, 0.0)
    if n[:-1] in ('braccio', 'avambraccio', 'mano'): d = d + np.clip((0.19 - abs(co[:, 0])) * 4, 0, 1) * 0.6
    if n in ('bacino', 'schiena', 'petto'): d = np.maximum(d - {'bacino': .05, 'schiena': .06, 'petto': .08}[n], 0.002)
    if n == 'testa': d = np.maximum(d - .05, .002)
    D.append(d)
D = np.array(D); W = 1.0 / (D ** 4 + 1e-7); W[D > D.min(0) * 2.2 + .012] = 0; W /= W.sum(0)
for k, n in enumerate(nomi):
    g = o.vertex_groups.new(name=n)
    for i in np.nonzero(W[k] > .01)[0]: g.add([int(i)], float(W[k][i]), 'REPLACE')
# (ammorbidiamo i pesi sulle giunture)
bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode='WEIGHT_PAINT'); bpy.ops.object.vertex_group_smooth(group_select_mode='ALL', factor=.5, repeat=14); bpy.ops.object.vertex_group_normalize_all(lock_active=False); bpy.ops.object.mode_set(mode='OBJECT')
# --- posa (mondo: -y davanti, z in alto; il fondo dello scivolo e' z = 0)
P = {}
def mira(n, testa, dir, asse_da=None, asse_a=None):
    """mette l'osso n con la testa in testa, lungo dir; asse_da (a riposo) va verso asse_a"""
    r = rest[n].to_3x3(); d0 = (r @ V((0, 1, 0))).normalized(); d1 = V(dir).normalized(); R = d0.rotation_difference(d1).to_matrix()
    if asse_da is not None:
        a = R @ V(asse_da); a = (a - d1 * a.dot(d1)).normalized(); b = V(asse_a); b = (b - d1 * b.dot(d1)).normalized()
        R = M.Rotation(math.atan2(a.cross(b).dot(d1), a.dot(b)), 3, d1) @ R
    P[n] = M.Translation(V(testa)) @ (R @ r).to_4x4(); return V(testa) + d1 * lung[n], R
def segue(n, padre): P[n] = P[padre] @ rest[padre].inverted() @ rest[n]; return P[n].to_translation()
def due(s, a, l1, l2, polo):
    v = V(s) - V(a); d = min(v.length, (l1 + l2) * .995); dv = v.normalized(); c = max(-1, min(1, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d))); p = V(polo); p = (p - dv * p.dot(dv)).normalized()
    g = V(a) + dv * l1 * c + p * l1 * math.sqrt(1 - c * c); return g, V(a) + dv * d
e, _ = mira('bacino', (0, 0.02, .125), (0, .70, .71)); e, _ = mira('schiena', e, (.01, .52, .85)); e, _ = mira('petto', e, (.02, .33, .94)); e, _ = mira('collo', e, (.03, -.10, .99)); testa_p, RT = mira('testa', e, (.05, -.16, .98))
for s, k in ((1, 'S'), (-1, 'D')):
    segue('clav' + k, 'petto'); sp = P['clav' + k] @ V((0, lung['clav' + k], 0))
    if k == 'S':   # la mano contro il flash, davanti al viso
        polso = P['testa'].to_translation() + V((.085, -.27, .015)); polo = (.75, .15, -.65)
    else:          # la lancia, di fianco
        polso = V((-.27, -.33, .40)); polo = (-.8, .4, -.35)
    g, polso = due(polso, sp, lung['braccio' + k], lung['avambraccio' + k], polo)
    mira('braccio' + k, sp, g - sp); mira('avambraccio' + k, g, polso - g)
    hv = co[(co[:, 0] * s > .33) & (co[:, 2] < .86)]; q = hv - hv.mean(0); palmo = np.linalg.svd(q, full_matrices=False)[2][2]; palmo = palmo * (-1 if palmo[0] * s > 0 else 1)
    if k == 'S': mira('mano' + k, polso, (-.30, -.10, .95), palmo, (-.05, -1, .28))
    else: mira('mano' + k, polso, (.25, -.93, .12), palmo, (.75, .2, -.55))
    an = P['bacino'] @ rest['bacino'].inverted() @ V((J['anca'][0] * s, J['anca'][1], J['anca'][2]))
    kn, _ = mira('coscia' + k, an, (.13 * s, -.93, .33 if k == 'S' else .20), (0, -1, 0), (0, .2, 1)); an2, _ = mira('gamba' + k, kn, (.02 * s, -.93, -.36 if k == 'S' else -.22), (0, -1, 0), (0, .25, 1)); mira('piede' + k, an2, (.10 * s, -.45, .89))
am = o.modifiers.new('ar', 'ARMATURE'); am.object = ar
for pb in ar.pose.bones:
    pb.matrix = P[pb.name]; bpy.context.view_layer.update()
bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='ar')
bpy.context.view_layer.objects.active = ar; bpy.ops.object.mode_set(mode='POSE'); bpy.ops.pose.armature_apply(selected=False); bpy.ops.object.mode_set(mode='OBJECT')
# --- i vestiti: gusci del corpo gonfiati, con le pieghe
gi = {g.name: g.index for g in o.vertex_groups}; me = o.data; n = len(me.vertices); w = np.zeros((len(gi), n), np.float32)
for v in me.vertices:
    for g in v.groups: w[g.group, v.index] = g.weight
def somma(*k): return sum(w[gi[x]] for x in k)
dom = w.argmax(0); idx = {v: k for k, v in gi.items()}; cor = co            # co = posizioni a riposo (per tagliare)
def guscio(nome, scegli, gonfia, piega, scala, seme, liscia=5):
    nm = me.copy(); q = bpy.data.objects.new(nome, nm); bpy.context.collection.objects.link(q)
    for g in o.vertex_groups: q.vertex_groups.new(name=g.name)
    nor = np.zeros(n * 3, np.float32); me.vertices.foreach_get('normal', nor); nor = nor.reshape(-1, 3); p = np.zeros(n * 3, np.float32); me.vertices.foreach_get('co', p); p = p.reshape(-1, 3)
    f = np.array([noise.fractal(V(a) * scala + V((seme, 0, 0)), .8, 2.1, 4) for a in cor * [1, 1, .55]]) if piega else 0
    f = np.sign(f) * np.abs(f) ** .7 if piega else 0
    p = p + nor * (gonfia + piega * f)[:, None] if hasattr(gonfia, 'shape') else p + nor * (gonfia + piega * f)[:, None]
    nm.vertices.foreach_set('co', p.astype(np.float32).ravel())
    import bmesh
    bm = bmesh.new(); bm.from_mesh(nm); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not scegli[v.index]], context='VERTS'); bm.to_mesh(nm); bm.free()
    bpy.context.view_layer.objects.active = q
    sm = q.modifiers.new('s', 'SMOOTH'); sm.factor = .5; sm.iterations = liscia; mods = ['s']
    if liscia > 10:     # stoffa: via i muscoli, poi le pieghe (grandi, tirate) e la grana piccola
        for k, (tipo, mis, forza) in enumerate((('MARBLE', .085, .026), ('CLOUDS', .035, .012))):
            tx = bpy.data.textures.new(nome + str(k), tipo); tx.noise_scale = mis; tx.noise_depth = 2
            if tipo == 'MARBLE': tx.turbulence = 9; tx.marble_type = 'SHARP'
            dp = q.modifiers.new('p%d' % k, 'DISPLACE'); dp.texture = tx; dp.strength = forza; dp.mid_level = .45; dp.texture_coords = 'LOCAL'; mods.append('p%d' % k)
        s2 = q.modifiers.new('s2', 'SMOOTH'); s2.factor = .5; s2.iterations = 4; mods.append('s2')
    so = q.modifiers.new('t', 'SOLIDIFY'); so.thickness = .004; so.offset = -1
    for m in mods + ['t']: bpy.ops.object.modifier_apply(modifier=m)
    for f_ in nm.polygons: f_.use_smooth = True
    return q
z, x, y = cor[:, 2], abs(cor[:, 0]), cor[:, 1]
br = np.isin(dom, [gi[k] for k in ('braccioS', 'braccioD', 'avambraccioS', 'avambraccioD', 'clavS', 'clavD')]); ma = np.isin(dom, [gi['manoS'], gi['manoD']])
tronco = np.isin(dom, [gi[k] for k in ('bacino', 'schiena', 'petto', 'collo')]); gambe = np.isin(dom, [gi[k] for k in ('cosciaS', 'cosciaD', 'gambaS', 'gambaD')]); piedi = np.isin(dom, [gi['piedeS'], gi['piedeD']])
polsino = ((np.linalg.norm(cor * [1, 1, 1] - np.c_[np.sign(cor[:, 0]) * J['polso'][0], np.full(n, J['polso'][1]), np.full(n, J['polso'][2])], axis=1)) < .058)
giacca = (br & ~polsino) | (tronco & (z > .86) & (z < 1.44)) | (gambe & (z > .70)) | (np.isin(dom, [gi['bacino']]) & (z > .70))
g1 = np.full(n, .030); g1 += np.clip((.98 - z) / .22, 0, 1) * .040 * (~br); g1 += .012 * br
G = guscio('Giacca', giacca, g1 + .012, .0, 6.5, 3.1, 70)
# il cappuccio: la testa gonfiata, aperta davanti al viso
cap = np.isin(dom, [gi['testa'], gi['collo']]) & (z > 1.36) & ~((y < -.075) & (z > 1.44) & (z < 1.635) & (x < .085))
C = guscio('Cappuccio', cap, .040 + .026 * np.clip((y + .02) / .08, 0, 1) + .012 * np.clip((z - 1.6) / .08, 0, 1), .0, 7.0, 9.7, 40)
pant = (gambe & (z > .13)) | (np.isin(dom, [gi['bacino']]) & (z < .98)); T = guscio('Pantaloni', pant, np.full(n, .030), .0, 8.0, 5.5, 60)
stiv = (np.isin(dom, [gi['gambaS'], gi['gambaD']]) & (z < .30)) | piedi; S = guscio('Stivali', stiv, np.full(n, .017), .0, 1, 1)
des = cor[:, 0] < 0
GU = guscio('Guanto', (ma | polsino) & des, np.full(n, .003), .0, 1, 1); SX = guscio('ManoNuda', (ma | polsino) & ~des, np.full(n, .0), .0, 1, 1)
vis = np.isin(dom, [gi['testa'], gi['collo']]); VI = guscio('Viso', vis, np.full(n, .0), .0, 1, 1)
bpy.data.objects.remove(o)
def mat(q, nome, c, r):
    if nome in bpy.data.materials: q.data.materials.clear(); q.data.materials.append(bpy.data.materials[nome]); return
    m = bpy.data.materials.new(nome); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = r; q.data.materials.clear(); q.data.materials.append(m)
mat(G, 'M_giacca', (.78, .20, .025), .35); mat(C, 'M_giacca', (.78, .20, .025), .35); mat(T, 'M_pantaloni', (.035, .045, .07), .5); mat(S, 'M_stivali', (.02, .02, .022), .25); mat(GU, 'M_guanto', (.85, .84, .80), .6); mat(SX, 'M_pelle', (.62, .40, .31), .45); mat(VI, 'M_viso', (.10, .06, .05), .6)
for q in (G, C, T, S, GU, SX, VI):
    while q.data.uv_layers: q.data.uv_layers.remove(q.data.uv_layers[0])
    bpy.ops.object.select_all(action='DESELECT'); q.select_set(True); bpy.context.view_layer.objects.active = q
    dc = q.modifiers.new('d', 'DECIMATE'); dc.ratio = {'Giacca': .10, 'Cappuccio': .16, 'Pantaloni': .06, 'Stivali': .08, 'Viso': .08}.get(q.name, .22); bpy.ops.object.modifier_apply(modifier='d')
    q.parent = ar; q.modifiers.new('ar', 'ARMATURE').object = ar
# --- i posti: la tempia (dalla parte destra di chi guarda la foto... la sua sinistra), la spalla, la schiena per lo zaino, la presa
def posto(nome, m, osso_):
    e = bpy.data.objects.new(nome, None); bpy.context.collection.objects.link(e); e.parent = ar; e.matrix_world = m
T0 = P['testa']; sc = P['petto']
posto('Tempia', M.Translation(T0 @ rest['testa'].inverted() @ V((-.085, -.06, 1.58))), 'testa')
posto('Spalla', M.Translation(sc @ rest['petto'].inverted() @ V((.165, .0, 1.405))), 'petto')
posto('Polso', P['manoS'].copy(), 'manoS')
posto('Schiena', sc @ rest['petto'].inverted() @ M.Translation(V((0, .10, 1.0))), 'petto')
posto('Presa', M.Translation(P['manoD'] @ V((0, .085, 0))), 'manoD')
print('triangoli', sum(sum(len(p.vertices) - 2 for p in q.data.polygons) for q in (G, C, T, S, GU, SX, VI)))
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_yup=True, export_animations=False, export_skins=True, export_apply=False)
