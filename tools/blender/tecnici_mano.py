"""La mano che si chiude sulla luce (build di stupore, tecnici 3) e la sagoma del giocatore per l'ombra nel corridoio.
La mano: un avambraccio sottile e cinque dita troppo lunghe, con un osso per falange; le pose le fa il gioco
(scripts/tecnici/mano_ombra.gd). A riposo è aperta e piatta: il braccio lungo -X, le dita verso +X, il palmo in giù
(coordinate di Godot). La lunghezza da polso a punta del medio è 48 cm. Si vede quasi solo la sua ombra.
Uso: /home/user/tools/blender-venv/bin/python tools/blender/tecnici_mano.py"""
import bpy, math, os
from mathutils import Vector
R = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))
OUT = os.path.join(R, 'godot/assets/tecnici/cuore')
def pulisci(): bpy.ops.wm.read_factory_settings(use_empty=True)
def B(x, y, z): return Vector((x, -z, y))
def pelle(nome, punti, lati, raggi, sub=2):
    me = bpy.data.meshes.new(nome); me.from_pydata([B(*p) for p in punti], lati, [])
    o = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    m = o.modifiers.new('s', 'SKIN'); m.use_smooth_shade = True; m.branch_smoothing = .6
    for v, r in zip(me.skin_vertices[0].data, raggi): v.radius = r if isinstance(r, tuple) else (r, r)
    me.skin_vertices[0].data[0].use_root = True
    o.modifiers.new('u', 'SUBSURF').levels = sub
    bpy.ops.object.modifier_apply(modifier='s'); bpy.ops.object.modifier_apply(modifier='u')
    o.data.validate(clean_customdata=True); o.data.update()
    mat = bpy.data.materials.new('sagoma'); o.data.materials.append(mat)
    for p in o.data.polygons: p.use_smooth = True
    return o
# ---- la mano: per ogni dito base, direzione (gradi nel piano del palmo), lunghezze delle falangi, raggio
pulisci()
DITA = {'pollice': ((.045, -.075), -58, (.085, .082, .062), .0205), 'indice': ((.165, -.066), -11, (.120, .088, .064), .0172),
        'medio': ((.176, -.018), -2, (.138, .100, .072), .0178), 'anulare': ((.166, .030), 7, (.126, .092, .068), .0168),
        'mignolo': ((.142, .074), 19, (.098, .072, .056), .0145)}
P = [(-1.6, 0, 0), (-1.0, 0, 0), (-.45, 0, 0), (-.10, 0, 0), (0, 0, 0), (.085, 0, 0)]
G = [.052, .048, .044, .034, (.040, .030), (.082, .030)]
L = [(k, k + 1) for k in range(5)]
ossa = [('braccio', P[0], P[2], None), ('avambraccio', P[2], P[4], 'braccio'), ('palmo', P[4], (.14, 0, 0), 'avambraccio')]
for n, ((bx, bz), g, fal, r) in DITA.items():
    a = math.radians(g); x, z = bx, bz; k0 = 5 if n != 'pollice' else 4
    P.append((x, 0, z)); G.append(r * 1.35); L.append((k0, len(P) - 1)); pad = 'palmo'
    for i, l in enumerate(fal):
        q = (x + math.cos(a) * l, 0, z + math.sin(a) * l)
        m = (x + math.cos(a) * l * .5, 0, z + math.sin(a) * l * .5)
        P.append(m); G.append(r * (.86 - .15 * i)); L.append((len(P) - 2, len(P) - 1))
        P.append(q); G.append(r * ((1.04, .88, .34)[i])); L.append((len(P) - 2, len(P) - 1))
        # le nocche: un filo più grosse
        ossa.append((f'{n}_{i + 1}', (x, 0, z), q, pad)); pad = f'{n}_{i + 1}'; x, z = q[0], q[2]
o = pelle('MANO', P, L, G)
# il palmo pieno, col cuscinetto del pollice
pal = []
for c, d in (((.095, 0, -.004), (.108, .030, .086)), ((.055, .004, -.050), (.075, .030, .050)), ((.150, 0, .004), (.045, .024, .082))):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=1, location=B(*c)); q = bpy.context.object
    q.scale = (d[0], d[2], d[1]); q.data.materials.append(o.data.materials[0]); pal.append(q)
bpy.ops.object.select_all(action='DESELECT')
for q in [o] + pal: q.select_set(True)
bpy.context.view_layer.objects.active = o; bpy.ops.object.join(); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.shade_smooth()
o.data.calc_loop_triangles(); print('mano', len(o.data.loop_triangles), [round(k, 2) for k in o.dimensions])
ar = bpy.data.objects.new('SCHELETRO', bpy.data.armatures.new('SCHELETRO')); bpy.context.scene.collection.objects.link(ar)
bpy.context.view_layer.objects.active = ar; bpy.ops.object.mode_set(mode='EDIT')
for n, a, b, pad in ossa:
    e = ar.data.edit_bones.new(n); e.head = B(*a); e.tail = B(*b); e.align_roll(Vector((0, 0, 1)))
    if pad: e.parent = ar.data.edit_bones[pad]
bpy.ops.object.mode_set(mode='OBJECT'); bpy.ops.object.select_all(action='DESELECT')
o.select_set(True); ar.select_set(True); bpy.context.view_layer.objects.active = ar
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
senza = sum(1 for v in o.data.vertices if not v.groups); print('vertici senza osso', senza)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, 'mano_ombra.glb'), export_format='GLB', export_animations=False)
# ---- la sagoma del giocatore: di spalle, zaino, la lancia al fianco (la vera la farà la squadra mani)
pulisci()
P = [(0, .95, 0), (0, 1.18, 0), (0, 1.42, 0), (0, 1.54, .01), (0, 1.62, .015), (0, 1.75, .01),
     (-.19, 1.43, 0), (-.27, 1.16, .02), (-.24, .92, .12), (.19, 1.43, 0), (.26, 1.17, .06), (.20, 1.08, .28),
     (-.10, .88, 0), (-.12, .48, .02), (-.13, .08, 0), (-.13, .04, .16), (.10, .88, 0), (.13, .48, -.02), (.14, .08, -.02), (.15, .04, .14)]
L = [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (2, 6), (6, 7), (7, 8), (2, 9), (9, 10), (10, 11), (0, 12), (12, 13), (13, 14), (14, 15), (0, 16), (16, 17), (17, 18), (18, 19)]
G = [(.17, .12), (.17, .12), (.19, .12), .065, .095, .085, .075, .055, .04, .075, .055, .04, .105, .075, .055, .04, .105, .075, .055, .04]
o = pelle('SAGOMA', P, L, G, 1)
bpy.ops.mesh.primitive_cube_add(size=1, location=B(0, 1.24, -.20)); z = bpy.context.object; z.scale = (.34, .20, .48)
bpy.ops.mesh.primitive_cylinder_add(radius=.045, depth=.95, location=B(.21, 1.06, .42), rotation=(math.radians(90), 0, 0)); c = bpy.context.object
for k in (z, c): k.data.materials.append(o.data.materials[0])
bpy.ops.object.select_all(action='DESELECT')
for k in (o, z, c): k.select_set(True)
bpy.context.view_layer.objects.active = o; bpy.ops.object.join(); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
o.name = 'SAGOMA'; o.data.calc_loop_triangles(); print('sagoma', len(o.data.loop_triangles), [round(k, 2) for k in o.dimensions])
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, 'sagoma_giocatore.glb'), export_format='GLB', export_animations=False)

# ---- chi cammina sulla griglia, visto da sotto: il corpo e una gamba col piede largo (due copie), solo ombra e nero
pulisci()
corpo = pelle('PASSI_corpo', [(0, .86, 0), (0, 1.10, 0), (0, 1.38, 0), (0, 1.52, .03), (0, 1.66, .10), (0, 1.80, .02), (-.27, 1.36, .02), (-.36, 1.05, .10), (.27, 1.36, .02), (.36, 1.05, .10), (0, .80, -.25), (0, .62, -.52)],
              [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (2, 6), (6, 7), (2, 8), (8, 9), (0, 10), (10, 11)], [(.23, .19), (.25, .20), (.24, .18), .12, (.17, .20), .06, .09, .07, .09, .07, .10, .03], 1)
gamba = pelle('PASSI_gamba', [(0, .90, 0), (0, .48, .03), (0, .10, -.02), (0, .045, .04), (0, .035, .20), (0, .025, .32)], [(k, k + 1) for k in range(5)],
              [.12, .09, .075, (.08, .05), (.12, .035), (.13, .02)], 1)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, 'passi_griglia.glb'), export_format='GLB', export_animations=False)
print('passi', [round(k, 2) for k in corpo.dimensions], [round(k, 2) for k in gamba.dimensions])
# ---- l'impronta della mano premuta dentro il vetro del monitor (texture, bianco su nero, sfocata)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, 'mano_ombra.glb'))
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 4; sc.render.resolution_x = 320; sc.render.resolution_y = 240
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (0, 0, 0, 1)
m = bpy.data.materials.new('b'); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
e = nt.nodes.new('ShaderNodeEmission'); u = nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(e.outputs[0], u.inputs[0])
for o in bpy.data.objects:
    if o.type == 'MESH': o.data.materials.clear(); o.data.materials.append(m)
c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera = c
c.data.type = 'ORTHO'; c.data.ortho_scale = .66; c.location = (.20, 0, 2); c.rotation_euler = (0, 0, math.radians(-78))
sc.view_settings.view_transform = 'Standard'
sc.render.filepath = '/tmp/mano_vetro.png'; bpy.ops.render.render(write_still=True)
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
a = np.asarray(Image.open('/tmp/mano_vetro.png').convert('L'), float) / 255
premuta = gaussian_filter(a, 2.2) * .75 + .5 * np.clip(gaussian_filter(a, 6) * 1.6 - .45, 0, 1)
Image.fromarray((np.clip(premuta, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, 'mano_sul_vetro.png'))
