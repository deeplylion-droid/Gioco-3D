# Il guanto che manca al giocatore, sulla destra di lei: scoppiato nelle cuciture, le dita viola che escono dalle punte, e
# infilato alla rovescia (le tre cuciture nere stanno sul palmo). Nasce dalla sua mano, con le sue ossa: in gioco si attacca
# allo stesso scheletro (scripts/player/mani_palmo.gd).
# Uso: python tools/blender/mani_guanto_lei.py godot/assets/models/medusa/medusa.glb <uscita.glb> [scatto.png]
import bpy, bmesh, sys, math
import numpy as np
from mathutils import Vector
from mathutils.noise import noise, fractal
SRC, OUT = sys.argv[1:3]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=SRC); sc = bpy.context.scene
ao = [o for o in sc.objects if o.type == 'ARMATURE'][0]; m = [o for o in sc.objects if o.type == 'MESH' and o.name.startswith('Medusa_Mani')][0]
print('mani', len(m.data.vertices), 'scala', m.matrix_world.to_scale()[:])
DITA = ('pollice', 'indice', 'medio', 'anulare', 'mignolo')
R = [g.index for g in m.vertex_groups if g.name.endswith('.R') and (g.name.startswith('mano') or g.name.split('_')[0] in DITA)]
for q in list(sc.objects):
    if q not in (ao, m): bpy.data.objects.remove(q)
M = ao.matrix_world.inverted() @ m.matrix_world
bm = bmesh.new(); bm.from_mesh(m.data); dl = bm.verts.layers.deform.active
via = [v for v in bm.verts if sum(v[dl].get(i, 0) for i in R) < 0.35]; bmesh.ops.delete(bm, geom=via, context='VERTS')
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
# griglia più fitta per gli strappi
while len(bm.faces) < 9000: bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=1, use_grid_fill=True, smooth=0.6)
bm.normal_update(); B = ao.data.bones; T = lambda p: M @ p
testa = {k: [B['%s_%d.R' % (k, i)].head_local.copy() for i in (1, 2, 3)] + [B['%s_3.R' % k].tail_local.copy()] for k in DITA}
polso = B['mano.R'].head_local.copy(); nocche = [testa[k][0] for k in DITA[1:]]; c_n = sum(nocche, Vector()) / 4
lung = (testa['medio'][3] - polso).length; print('mano lunga', round(lung, 3)); U = lung / 0.185         # quante volte la nostra
asse = (c_n - polso).normalized(); trav = (nocche[0] - nocche[3]).normalized(); dorso = asse.cross(trav).normalized()
# il palmo è dalla parte verso cui si piegano le dita
piega = sum(((testa[k][3] - testa[k][0]).normalized() - asse for k in DITA[1:]), Vector()); print('piega·dorso', round(piega.dot(dorso), 3))
if piega.dot(dorso) > 0: dorso = -dorso
taglio = dict(pollice=1.35, indice=1.62, medio=1.40, anulare=1.75, mignolo=1.55)
col = bm.verts.layers.float_color.new('Col'); toglie = []; P0 = {}
for v in bm.verts:
    p = T(v.co); P0[v] = p; k = min(DITA, key=lambda q: min(((p - (testa[q][i].lerp(testa[q][i + 1], min(1, max(0, (p - testa[q][i]).dot(testa[q][i + 1] - testa[q][i]) / (testa[q][i + 1] - testa[q][i]).length_squared))))).length for i in range(3))))
    s = 0.0
    for i in range(3):
        a, b = testa[k][i], testa[k][i + 1]; t = (p - a).dot(b - a) / (b - a).length_squared
        if t > 0: s = i + min(t, 1.0)
    n = fractal(p * (26 / U), 1.0, 2.0, 4); n2 = noise(p * (80 / U)); y = (p - polso).dot(asse) / U
    h = (p - polso).dot(dorso) / U
    # strappi: in punta, lungo i fianchi delle dita (le cuciture scoppiate) e un taglio sul bordo del palmo
    if s > taglio[k] + 0.30 * n + 0.10 * n2: toglie.append(v)
    lato = abs((p - testa[k][0]).dot(dorso)) / U
    if 0.35 < s and lato < 0.0016 + 0.0030 * max(0, n) and n > 0.02: toglie.append(v)
    if y < 0.004 + 0.007 * n: toglie.append(v)
    taglio_p = abs((p - polso).dot(trav) / U - 0.030 - 0.004 * math.sin(y * 160)); 
    if h < 0 and 0.022 < y < 0.062 and taglio_p < 0.0030 * (1 - abs(y - 0.042) / 0.020) + 0.0012 * n2: toglie.append(v)
    # colore: cotone lercio, più scuro vicino agli strappi, le tre cuciture nere sul palmo
    c = np.array([0.60, 0.565, 0.49]) * (1 + 0.18 * n); sp = min(1, max(0, 0.35 + 0.9 * fractal(p * (14 / U), 1.0, 2.0, 5) + 0.35 * max(0, s - 0.6))); c = c * (1 - sp) + np.array([0.24, 0.19, 0.17]) * sp
    for i in range(3):
        f = (nocche[i] + nocche[i + 1]) / 2 - asse * 0.008 * U; g = polso + asse * 0.026 * U + (f - polso - asse * (f - polso).dot(asse)) * 0.62; ab = f - g; q = p - dorso * (p - g).dot(dorso); q0 = g; t = max(0, min(1, (q - q0).dot(ab) / ab.length_squared)); d = (q - q0 - ab * t).length / U
        if h < 0 and d < 0.00185 * (0.4 + 0.6 * math.sin(max(0.03, min(0.97, t)) * math.pi) ** 0.5): c = np.array([0.02, 0.018, 0.02])
    v[col] = (*c, 1.0)
for v in bm.verts: v.co += v.normal * (0.0030 * U * (0.9 + 0.35 * noise(P0[v] * (60 / U)) + 0.5 * abs(noise(P0[v] * (30 / U)))))
bmesh.ops.delete(bm, geom=list(set(toglie)), context='VERTS')
sciolti = [v for v in bm.verts if not v.link_faces]; bmesh.ops.delete(bm, geom=sciolti, context='VERTS')
# lembi arricciati: il bordo degli strappi si solleva e ha uno spessore
for v in bm.verts:
    if v.is_boundary: v.co += v.normal * 0.0028 * U * (0.6 + noise(v.co * (90 / U)))
me = bpy.data.meshes.new('GuantoLei'); bm.to_mesh(me); bm.free(); g = bpy.data.objects.new('GuantoLei', me); sc.collection.objects.link(g); g.matrix_world = m.matrix_world
for q in m.vertex_groups: g.vertex_groups.new(name=q.name)
bpy.data.objects.remove(m); g.parent = ao; g.matrix_parent_inverse = ao.matrix_world.inverted()
bpy.context.view_layer.objects.active = g; g.select_set(True)
s = g.modifiers.new('s', 'SOLIDIFY'); s.thickness = 0.0016 * U / max(g.matrix_world.to_scale()); s.offset = -1; bpy.ops.object.modifier_apply(modifier='s')
if len(me.polygons) > 9000: d = g.modifiers.new('d', 'DECIMATE'); d.ratio = 11000 / sum(len(p.vertices) - 2 for p in me.polygons); bpy.ops.object.modifier_apply(modifier='d')
mo = g.modifiers.new('ossa', 'ARMATURE'); mo.object = ao
for p in g.data.polygons: p.use_smooth = True
# solo le ossa che servono
usate = {q.group for v in g.data.vertices for q in v.groups if q.weight > 0.01}
for q in [q for q in g.vertex_groups if q.index not in usate]: g.vertex_groups.remove(q)
mt = bpy.data.materials.new('guanto_lei'); mt.use_nodes = True; n = mt.node_tree.nodes; at = n.new('ShaderNodeVertexColor'); at.layer_name = 'Col'; mt.node_tree.links.new(at.outputs[0], n['Principled BSDF'].inputs['Base Color']); n['Principled BSDF'].inputs['Roughness'].default_value = 0.75; g.data.materials.clear(); g.data.materials.append(mt)
print('guanto di lei: triangoli', sum(len(p.vertices) - 2 for p in g.data.polygons), 'gruppi', [q.name for q in g.vertex_groups])
for q in sc.objects: q.select_set(q in (g, ao))
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_format='GLB', export_skins=True, export_animations=False, export_vertex_color='MATERIAL', export_def_bones=False)
if len(sys.argv) > 3:
    import cv2
    c = ao.matrix_world @ (polso.lerp(testa['medio'][3], 0.5)); D = (ao.matrix_world.to_3x3() @ dorso).normalized(); A = (ao.matrix_world.to_3x3() @ asse).normalized(); L = lung * max(ao.matrix_world.to_scale())
    cd = bpy.data.cameras.new('c'); cd.type = 'ORTHO'; cd.ortho_scale = L * 1.5; co = bpy.data.objects.new('c', cd); sc.collection.objects.link(co); sc.camera = co
    l = bpy.data.lights.new('l', 'AREA'); l.energy = 40 * L * L * 4; l.size = L * .6; lo = bpy.data.objects.new('l', l); sc.collection.objects.link(lo); w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[1].default_value = 0.35
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 10; sc.cycles.use_denoising = True; sc.render.resolution_x = sc.render.resolution_y = 560; Rr = []
    from mathutils import Matrix
    for d in (D, -D):
        z = d; y = (A - z * A.dot(z)).normalized(); x = y.cross(z); co.matrix_world = Matrix.Translation(c + d * L * 3) @ Matrix((x, y, z)).transposed().to_4x4(); lo.location = c + d * L * 1.6 - x * L * 1.4 + y * L; lo.rotation_euler = (lo.location - c).to_track_quat('Z', 'Y').to_euler()
        sc.render.filepath = '/tmp/gl.png'; bpy.ops.render.render(write_still=True); Rr.append(cv2.imread('/tmp/gl.png'))
    cv2.imwrite(sys.argv[3], np.hstack(Rr))
