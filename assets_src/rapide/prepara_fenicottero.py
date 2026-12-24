"""Il fenicottero di Meshy: 1,05 m, piedi nell'origine, muso verso +Z, una texture sola da 1024. Con la venv di Blender."""
import bpy, os, sys, math
qui = os.path.dirname(os.path.abspath(__file__)); from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.join(qui, 'meshy/fenicottero_grezzo.glb'))
ms = [o for o in bpy.data.objects if o.type == 'MESH']
for o in ms: o.select_set(True)
bpy.context.view_layer.objects.active = ms[0]
if len(ms) > 1: bpy.ops.object.join()
o = bpy.context.view_layer.objects.active; o.parent = None; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
v = [p.co.copy() for p in o.data.vertices]; lo = [min(p[i] for p in v) for i in range(3)]; hi = [max(p[i] for p in v) for i in range(3)]; k = 1.05/(hi[2]-lo[2])
print('misure', [round(h-l, 2) for h, l in zip(hi, lo)], len(o.data.polygons))
piedi = [p for p in v if p[2] < lo[2]+0.05*(hi[2]-lo[2])]; cx = sum(p[0] for p in piedi)/len(piedi); cy = sum(p[1] for p in piedi)/len(piedi)
testa = [p for p in v if p[2] > lo[2]+0.85*(hi[2]-lo[2])]; tx = sum(p[0] for p in testa)/len(testa)-cx; ty = sum(p[1] for p in testa)/len(testa)-cy; print('testa', tx, ty)
for p in o.data.vertices: p.co = Vector(((p.co.x-cx)*k, (p.co.y-cy)*k, (p.co.z-lo[2])*k))
for im in bpy.data.images:
    if im.size[0] > 1024: im.scale(1024, 1024)
o.name = 'fenicottero'; bpy.ops.export_scene.gltf(filepath=os.path.join(qui, '../../godot/assets/rapide/fenicottero.glb'), export_format='GLB', export_image_format='JPEG', export_jpeg_quality=88, use_selection=True)
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.render.resolution_x = 700; sc.render.resolution_y = 500; w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[1].default_value = 1.2
c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); c.location = (2.4, -1.6, 0.8); c.rotation_euler = (Vector((0, 0, 0.55))-c.location).to_track_quat('-Z', 'Y').to_euler(); sc.camera = c
sc.render.filepath = sys.argv[-1]; bpy.ops.render.render(write_still=True)
