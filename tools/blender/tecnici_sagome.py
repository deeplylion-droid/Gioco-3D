"""Le sagome dei quattro bambini del girotondo che non hanno ancora un modello (rosso, verde, viola, blu), per il fosfene:
si vedono solo bianche o nere, a 480 × 270, per un secondo. Ognuno col suo segno (docs/visione/reparti/bambini_squalo.md):
rosso il secchiello rovesciato in testa, verde il cappuccio a coccodrillo, viola la gonna e l'ombrello coi nastri, blu la
testa di gommapiuma del delfino. Piedi nell'origine, guardano verso +Z di Godot, alti come il cubo (circa 1,1 m).
Uso: blender-venv/bin/python tools/blender/tecnici_sagome.py"""
import bpy, math, os
from mathutils import Vector, Matrix
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))
OUT = os.path.join(R, 'godot/assets/tecnici/cuore/sagome_bambini.glb')
bpy.ops.wm.read_factory_settings(use_empty=True)
M = bpy.data.materials.new('sagoma')
def B(x, y, z): return Vector((x, -z, y))
def corpo(largo=1.0, braccia=((-.20, .40, .02), (.20, .40, .02))):
    P = [(0, .44, 0), (0, .58, 0), (0, .71, 0), (0, .77, .005), (-.10, .70, 0), (-.155, .55, .0), braccia[0], (.10, .70, 0), (.155, .55, .0), braccia[1],
         (-.06, .40, 0), (-.062, .20, .0), (-.065, .05, -.01), (-.066, .03, .07), (.06, .40, 0), (.062, .20, .0), (.065, .05, -.01), (.066, .03, .07)]
    L = [(0, 1), (1, 2), (2, 3), (2, 4), (4, 5), (5, 6), (2, 7), (7, 8), (8, 9), (0, 10), (10, 11), (11, 12), (12, 13), (0, 14), (14, 15), (15, 16), (16, 17)]
    G = [.105, .10, .085, .035, .042, .034, .026, .042, .034, .026, .060, .046, .050, .036, .060, .046, .050, .036]
    me = bpy.data.meshes.new('c'); me.from_pydata([B(*p) for p in P], L, []); o = bpy.data.objects.new('c', me); bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.modifiers.new('s', 'SKIN'); o.modifiers.new('u', 'SUBSURF').levels = 1
    for v, g in zip(me.skin_vertices[0].data, G): v.radius = (g * largo, g)
    me.skin_vertices[0].data[0].use_root = True
    for m in ('s', 'u'): bpy.ops.object.modifier_apply(modifier=m)
    return o
def sfera(c, s, giro=0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=1, location=B(*c)); o = bpy.context.object
    o.scale = (s[0], s[2], s[1]); o.rotation_euler.x = math.radians(giro); return o
def cono(a, b, r1, r2, seg=20):
    a, b = B(*a), B(*b); d = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=seg, radius1=r1, radius2=r2, depth=d.length, location=(a + b) / 2); o = bpy.context.object
    o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = d.to_track_quat('Z', 'Y'); return o
def fine(nome, obs, x):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join(); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o = bpy.context.object; o.name = o.data.name = nome; o.data.materials.clear(); o.data.materials.append(M); o.data.validate()
    o.data.calc_loop_triangles(); print(nome, len(o.data.loop_triangles), [round(k, 2) for k in o.dimensions]); return o
testa = lambda y=.90: sfera((0, y, .01), (.115, .135, .12))
# rosso: il secchiello rovesciato, col manico che gli pende sotto il mento
o = [corpo(), testa(.88), cono((0, .87, .01), (0, 1.13, .01), .165, .115), cono((0, .865, .01), (0, .885, .01), .180, .180)]
bpy.ops.mesh.primitive_torus_add(major_radius=.155, minor_radius=.008, location=B(0, .80, .05), rotation=(math.radians(115), 0, 0)); o.append(bpy.context.object)
fine('SAGOMA_rosso', o, 0)
# verde: il coccodrillo sgonfio come cappuccio, il muso che gli cade davanti, la cresta e la coda dietro
o = [corpo(1.05), testa(.89), sfera((0, .98, .0), (.15, .13, .17)), cono((0, .985, .08), (0, .92, .36), .095, .055), sfera((-.07, 1.08, .06), (.035, .04, .035)), sfera((.07, 1.08, .06), (.035, .04, .035))]
for k in range(6): o.append(cono((0, 1.02 - .12 * k, -.13 - .015 * k), (0, 1.08 - .12 * k, -.23 - .015 * k), .045, .004, 6))
o.append(cono((0, .46, -.12), (.10, .06, -.42), .09, .015))
fine('SAGOMA_verde', o, 1)
# viola: la gonna, i codini, l'ombrello trasparente coi nastri attaccati (vestita da lei)
o = [corpo(.9, ((-.19, .42, .03), (.17, .74, .13))), testa(.89), cono((0, .34, 0), (0, .60, 0), .24, .08), sfera((-.15, .93, -.03), (.06, .075, .06)), sfera((.15, .93, -.03), (.06, .075, .06)), cono((.17, .62, .13), (.12, 1.42, .06), .009, .009, 8)]
cu = cono((.128, 1.24, .068), (.12, 1.42, .06), .40, .03, 16); o.append(cu)
for k in range(8):
    a = k * math.pi / 4; x, z = .128 + .385 * math.cos(a), .068 + .385 * math.sin(a)
    o.append(cono((x, 1.25, z), (x + .03 * math.sin(k * 2.1), .93 - .05 * (k % 3), z + .02), .013, .006, 6))
fine('SAGOMA_viola', o, 2)
# blu: la testa di gommapiuma del delfino, troppo grande
o = [corpo(), sfera((0, .97, .01), (.19, .21, .20)), cono((0, .93, .15), (0, .90, .36), .075, .035), cono((0, 1.12, -.05), (0, 1.30, -.17), .07, .008), cono((-.17, .92, -.02), (-.33, .80, -.08), .055, .01), cono((.17, .92, -.02), (.33, .80, -.08), .055, .01)]
fine('SAGOMA_blu', o, 3)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_animations=False)
# anteprima interna
sc = bpy.context.scene; sc.render.engine = 'BLENDER_WORKBENCH'; sc.render.resolution_x = 1000; sc.render.resolution_y = 420
for k, n in enumerate(('rosso', 'verde', 'viola', 'blu')):
    q = bpy.data.objects['SAGOMA_' + n]; q.location.x = (k - 1.5) * .95; q.rotation_mode = 'XYZ'; q.rotation_euler.z = math.radians(-35)
c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera = c; c.location = (0, -4.6, .85); c.rotation_euler = (math.radians(88), 0, 0); c.data.lens = 40
sc.render.filepath = '/tmp/claude-0/s/821342380128/scratchpad/sagome.png'
sc.render.engine = 'CYCLES'; sc.cycles.samples = 8; w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
bpy.ops.object.light_add(type='SUN', rotation=(.8, .3, 0)); bpy.context.object.data.energy = 3
bpy.ops.render.render(write_still=True)
