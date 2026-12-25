"""Il manichino da salvataggio dello spot (il bagnino gli preme sul petto): busto e testa di plastica liscia, maglia rossa con la
croce bianca, la bocca aperta per il fiato, su una tavola arancione. Sdraiato sulla schiena: la testa verso +Y, il petto in su (Z).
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


pelle, maglia = mat('pelle', (0.80, 0.52, 0.36), 0.28), mat('maglia', (0.55, 0.035, 0.03), 0.45)
croce, tavola = mat('croce', (0.86, 0.85, 0.80), 0.5), mat('tavola', (0.80, 0.30, 0.03), 0.4)
nera, capelli = mat('bocca', (0.05, 0.01, 0.01), 0.7), mat('capelli', (0.10, 0.045, 0.02), 0.35)
# testa: cranio, mascella, naso, orecchie, collo. Il viso guarda in su (+Z)
testa = fondi([palla((0, 0.44, 0.125), (0.080, 0.118, 0.098)), palla((0, 0.385, 0.140), (0.064, 0.085, 0.074)), palla((0, 0.425, 0.232), (0.014, 0.030, 0.020)),
    palla((0, 0.452, 0.215), (0.050, 0.014, 0.014)), palla((0.083, 0.43, 0.115), (0.014, 0.030, 0.022)), palla((-0.083, 0.43, 0.115), (0.014, 0.030, 0.022)),
    palla((0, 0.383, 0.213), (0.030, 0.020, 0.012)), palla((0, 0.29, 0.104), (0.054, 0.11, 0.050))], 0.005, 6, pelle, 'Testa')
cuffia = palla((0, 0.475, 0.112), (0.090, 0.094, 0.100)); cuffia.data.materials.append(capelli); bpy.ops.object.shade_smooth()
occhi = []
for x in (-0.030, 0.030):     # le palpebre chiuse
    o = palla((x, 0.440, 0.209), (0.019, 0.010, 0.010)); o.data.materials.append(pelle); bpy.ops.object.shade_smooth()
    bpy.ops.mesh.primitive_torus_add(location=(x, 0.434, 0.2125), major_radius=0.017, minor_radius=0.0016, rotation=(0.35, 0, 0)); t = bpy.context.object; t.scale = (1, 0.30, 1); t.data.materials.append(nera)
o = palla((0, 0.383, 0.2235), (0.017, 0.010, 0.005)); o.data.materials.append(nera)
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
for x in (-1, 1):     # i monconi delle spalle, di plastica nera
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=20, location=(x * 0.196, 0.135, 0.112)); o = bpy.context.object; o.scale = (0.030, 0.052, 0.058); o.data.materials.append(nera); bpy.ops.object.shade_smooth()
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
