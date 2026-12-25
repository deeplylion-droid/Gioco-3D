"""Lo stivaletto per il gioco: pianta a terra (y 0), punta verso +Z di Godot, alto 19 cm, 1.500 triangoli, texture 512
senza tinta (la tinta la dà il gioco, una per bambino). Uso: blender-venv/bin/python .../rifinisci_stivaletto.py [gradi]"""
import bpy, math, os, sys
from mathutils import Matrix, Vector
QUI = os.path.dirname(os.path.abspath(__file__)); R = os.path.abspath(os.path.join(QUI, '../../..'))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(QUI, 'grezzo.glb'))
ob = [o for o in bpy.data.objects if o.type == 'MESH']
bpy.context.view_layer.objects.active = ob[0]
for o in ob: o.select_set(True)
if len(ob) > 1: bpy.ops.object.join()
o = bpy.context.object
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
g = float(sys.argv[1]) if len(sys.argv) > 1 else 0.0
o.data.transform(Matrix.Rotation(math.radians(g), 4, 'Z'))
def lim():
    c = [v.co for v in o.data.vertices]; return Vector([min(k[i] for k in c) for i in range(3)]), Vector([max(k[i] for k in c) for i in range(3)])
lo, hi = lim(); s = .19 / (hi.z - lo.z)
o.data.transform(Matrix.Scale(s, 4) @ Matrix.Translation(-Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))))
o.data.calc_loop_triangles(); n = len(o.data.loop_triangles)
m = o.modifiers.new('d', 'DECIMATE'); m.ratio = 1500 / n; bpy.ops.object.modifier_apply(modifier='d')
o.name = o.data.name = 'STIVALETTO'
for p in o.data.polygons: p.use_smooth = True
for im in bpy.data.images:
    if im.size[0] > 512: im.scale(512, 512)
o.data.materials[0].name = 'stivaletto'
lo, hi = lim(); print('misure', [round(k, 3) for k in hi - lo], n, '->', len(o.data.polygons))
bpy.ops.export_scene.gltf(filepath=os.path.join(R, 'godot/assets/tecnici/cuore/stivaletto.glb'), export_format='GLB', export_image_format='JPEG', export_tangents=True)
# anteprima interna
import mathutils
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.render.resolution_x = 900; sc.render.resolution_y = 300
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[1].default_value = .8
for k, a in enumerate((90, 180)):
    c = o.copy(); c.location.x = .28 * (k + 1); c.rotation_euler.z = math.radians(a); sc.collection.objects.link(c)
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
cam.location = (.28, -1.0, .38); cam.rotation_euler = (math.radians(74), 0, 0); cam.data.lens = 42
sc.render.filepath = os.path.join(sys.argv[2] if len(sys.argv) > 2 else QUI, 'anteprima_gioco.png'); bpy.ops.render.render(write_still=True)
