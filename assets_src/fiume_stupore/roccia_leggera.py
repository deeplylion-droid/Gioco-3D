"""Il pannello di roccia del fiume (roccia_parete.glb, 40 mila triangoli, messo 282 volte) in una versione da 5 mila triangoli:
la forma si semplifica, le normali vengono dal modello
intero (così le crepe prendono luce come prima). Uso: /home/user/tools/blender-venv/bin/python assets_src/fiume_stupore/roccia_leggera.py"""
import bpy, os
from mathutils import Vector
QUI = os.path.dirname(os.path.abspath(__file__))
A = os.path.join(QUI, '..', '..', 'godot', 'assets')
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(A, 'fiume_lento', 'roccia_parete.glb'))
alto = [o for o in bpy.data.objects if o.type == 'MESH'][0]
alto.data.transform(alto.matrix_world)
for o in list(bpy.data.objects):
    if o != alto:
        bpy.data.objects.remove(o)
alto.parent = None
alto.matrix_world.identity()
import bmesh
bm = bmesh.new(); bm.from_mesh(alto.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
bm.to_mesh(alto.data); bm.free()
for p in alto.data.polygons:
    p.use_smooth = True
for k, tri in enumerate((5000,)):
    o = alto.copy(); o.data = alto.data.copy()
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    m = o.modifiers.new('d', 'DECIMATE'); m.ratio = tri / len(o.data.polygons); m.use_symmetry = False
    bpy.ops.object.modifier_apply(modifier='d')
    t = o.modifiers.new('n', 'DATA_TRANSFER'); t.object = alto
    t.use_loop_data = True; t.data_types_loops = {'CUSTOM_NORMAL'}; t.loop_mapping = 'POLYINTERP_NEAREST'
    bpy.ops.object.modifier_apply(modifier='n')
    o.data.materials.clear()
    for x in bpy.data.objects:
        x.select_set(x == o)
    o.name = 'roccia_leggera'
    bpy.ops.export_scene.gltf(filepath=os.path.join(A, 'fiume_stupore', 'roccia_leggera.glb'), export_format='GLB', use_selection=True)
    print('FATTO', len(o.data.polygons), [round(v, 2) for v in o.dimensions])
