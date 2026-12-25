"""Il manichino da salvataggio dello spot (il bagnino gli preme sul petto). Si deve leggere come PLASTICA in mezzo secondo, mai come
una persona: testa e collo calvi, di un solo grigio-azzurro chiaro, lineamenti appena accennati, la giuntura al collo e quella dello
stampo, i tappi grigi con la vite al posto delle braccia. Busto rosso con la croce bianca, su una tavola arancione. Sdraiato sulla schiena: la testa verso +Y, il petto in su (Z).
Uso: /home/user/tools/blender-venv/bin/python assets_src/spot/semi/manichino.py <uscita.glb>"""
import bpy, sys, math
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(nome, c, r, m=0.0):
    x = bpy.data.materials.new(nome); x.use_nodes = True
    b = x.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = r; b.inputs['Metallic'].default_value = m
    return x


def palla(p, s, giro=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=32, location=p, rotation=giro); o = bpy.context.object; o.scale = s; return o


def fondi(pezzi, voxel, liscia, m, nome):
    bpy.ops.object.select_all(action='DESELECT')
    for o in pezzi: o.select_set(True)
    bpy.context.view_layer.objects.active = pezzi[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); bpy.ops.object.join()
    o = bpy.context.object; o.name = nome
    r = o.modifiers.new('r', 'REMESH'); r.mode = 'VOXEL'; r.voxel_size = voxel
    s = o.modifiers.new('s', 'SMOOTH'); s.factor = 0.5; s.iterations = liscia
    d = o.modifiers.new('d', 'DECIMATE'); d.ratio = 0.35
    for k in ('r', 's', 'd'): bpy.ops.object.modifier_apply(modifier=k)
    o.data.materials.clear(); o.data.materials.append(m)
    bpy.ops.object.shade_smooth()
    return o


pelle, maglia = mat('plastica', (0.38, 0.52, 0.62), 0.24), mat('maglia', (0.55, 0.035, 0.03), 0.45)
croce, tavola = mat('croce', (0.86, 0.85, 0.80), 0.5), mat('tavola', (0.80, 0.30, 0.03), 0.4)
giunta, tappo = mat('giuntura', (0.10, 0.13, 0.16), 0.6), mat('tappo', (0.36, 0.38, 0.40), 0.4)
# testa calva da manichino: uovo, mento, un naso e un'arcata appena accennati; il viso guarda in su (+Z). Niente occhi, niente orecchie
testa = fondi([palla((0, 0.452, 0.122), (0.082, 0.125, 0.100)), palla((0, 0.385, 0.136), (0.062, 0.082, 0.072)), palla((0, 0.425, 0.216), (0.011, 0.030, 0.014)),
    palla((0, 0.458, 0.206), (0.046, 0.012, 0.012)), palla((0, 0.30, 0.104), (0.052, 0.10, 0.050))], 0.005, 9, pelle, 'Testa')


def anello(p, r, spessore, giro, scala, m):
    bpy.ops.mesh.primitive_torus_add(location=p, major_radius=r, minor_radius=spessore, major_segments=64, minor_segments=10, rotation=giro); o = bpy.context.object
    o.scale = scala; o.data.materials.append(m); bpy.ops.object.shade_smooth(); return o


# la giuntura del collo: un collare grigio con la fessura scura in mezzo
for y, r_, sp, m in ((0.296, 0.053, 0.0075, tappo), (0.284, 0.054, 0.0045, giunta), (0.272, 0.055, 0.0075, tappo)):
    anello((0, y, 0.104), r_, sp, (math.pi / 2, 0, 0), (1.0, 0.96, 1.0), m)
# la riga dello stampo, da una tempia all'altra passando per la cima della testa
anello((0, 0.452, 0.122), 1.0, 0.018, (0, 0, 0), (0.0825, 0.1255, 0.09), giunta)
# il busto: sezioni a superellisse dalla vita al collo (y, mezza larghezza, mezza altezza, quota del centro)
SEZ = [(-0.330, 0.128, 0.070, 0.095), (-0.325, 0.146, 0.084, 0.100), (-0.24, 0.150, 0.086, 0.102), (-0.12, 0.158, 0.092, 0.108), (0.0, 0.176, 0.102, 0.116),
    (0.09, 0.196, 0.108, 0.120), (0.155, 0.206, 0.100, 0.116), (0.200, 0.190, 0.086, 0.110), (0.232, 0.140, 0.070, 0.106), (0.252, 0.078, 0.058, 0.104), (0.256, 0.055, 0.050, 0.104)]
N, vv, ff = 64, [], []
for y, w, h, z in SEZ:
    for k in range(N):
        a = 2 * math.pi * k / N; c, d = math.cos(a), math.sin(a); e = 2 / 2.7
        petto = 0.010 * max(0, d) * math.exp(-((y - 0.07) / 0.07) ** 2) * (1 - math.exp(-(c / 0.35) ** 2))     # i pettorali
        vv.append((w * math.copysign(abs(c) ** e, c), y, z + h * math.copysign(abs(d) ** e, d) + petto))
for r in range(len(SEZ) - 1):
    for k in range(N): ff.append((r * N + k, r * N + (k + 1) % N, (r + 1) * N + (k + 1) % N, (r + 1) * N + k))
ff += [tuple(range(N))[::1], tuple(range((len(SEZ) - 1) * N, len(SEZ) * N))[::-1]]
me = bpy.data.meshes.new('Busto'); me.from_pydata(vv, [], ff); busto = bpy.data.objects.new('Busto', me); bpy.context.collection.objects.link(busto)
bpy.ops.object.select_all(action='DESELECT'); busto.select_set(True); bpy.context.view_layer.objects.active = busto
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
q = busto.modifiers.new('q', 'SUBSURF'); q.levels = 2; bpy.ops.object.modifier_apply(modifier='q'); me.materials.append(maglia); bpy.ops.object.shade_smooth()
for x in (-1, 1):     # i tappi piatti dove si attaccano le braccia, con la vite
    for dx, r_, m in ((0.188, 0.056, tappo), (0.196, 0.018, giunta)):
        bpy.ops.mesh.primitive_cylinder_add(vertices=40, radius=r_, depth=0.030, location=(x * dx, 0.120, 0.112), rotation=(0, math.pi / 2, 0)); o = bpy.context.object
        b = o.modifiers.new('b', 'BEVEL'); b.width = 0.005; b.segments = 3; bpy.ops.object.modifier_apply(modifier='b'); o.data.materials.append(m); bpy.ops.object.shade_smooth()
# la croce, appoggiata sul petto con uno shrinkwrap
for m_x, m_y in ((0.105, 0.034), (0.034, 0.105)):
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=24, y_subdivisions=24, size=2, location=(0, 0.02, 0.4)); c = bpy.context.object
    c.scale = (m_x, m_y, 1); bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    w = c.modifiers.new('w', 'SHRINKWRAP'); w.target = busto; w.wrap_method = 'PROJECT'; w.use_project_z = True; w.use_negative_direction = True; w.use_positive_direction = False; w.offset = 0.004
    bpy.ops.object.modifier_apply(modifier='w'); c.data.materials.append(croce); bpy.ops.object.shade_smooth()
# la tavola
bpy.ops.mesh.primitive_cube_add(size=2, location=(0, 0.09, 0.012)); t = bpy.context.object; t.scale = (0.27, 0.52, 0.012); bpy.ops.object.transform_apply(scale=True)
b = t.modifiers.new('b', 'BEVEL'); b.width = 0.05; b.segments = 6; b.affect = 'EDGES'; b.limit_method = 'ANGLE'; bpy.ops.object.modifier_apply(modifier='b'); t.data.materials.append(tavola)
bpy.ops.export_scene.gltf(filepath=sys.argv[1], export_yup=True, export_apply=True)
print('triangoli', sum(len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH'))
