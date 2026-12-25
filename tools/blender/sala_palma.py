"""La palma di plastica della sala: quella del fiume (28 mila triangoli) alleggerita, nel suo vaso di cemento.
Le texture restano quelle del fiume, già nel pacchetto (assets/fiume_lento/palma_finta_Image_*.jpg): qui niente immagini.
Colore dei vertici: r = quanto pende (0 al piede, 1 in cima alle foglie), b = vaso. Uso: python tools/blender/sala_palma.py USCITA.glb"""
import math
import sys

import bpy

# Dove scrivere si dice sempre: il modello nel gioco (godot/assets/ambiente/sala/palma_sala.glb) è stato poi rifinito da
# tools/sala_palma_tronco.py (tronco ad anelli, terra nel vaso), e rilanciare questo da solo lo rovinerebbe.
if len(sys.argv) < 2:
    sys.exit('uso: python tools/blender/sala_palma.py USCITA.glb')
USCITA = sys.argv[1]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='godot/assets/fiume_lento/palma_finta.glb')
ob = next(o for o in bpy.data.objects if o.type == 'MESH')
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.remove_doubles(threshold=0.006)
bpy.ops.object.mode_set(mode='OBJECT')
# Si riducono solo le foglie. Il tronco (vicino all'asse, sotto la chioma) si stacca prima e si riunisce dopo: riducendo tutto insieme la
# riduzione se lo mangiava, e la palma finiva a punta 40 cm sopra il vaso (collaudo del 25 dicembre 2026).
alta = max(v.co.z for v in ob.data.vertices)
TRONCO_R, TRONCO_Z = 0.30, alta * 0.62
for x in list(ob.data.vertices) + list(ob.data.edges):
    x.select = False
bpy.context.tool_settings.mesh_select_mode = (False, False, True)
for p in ob.data.polygons:
    # (in basso il cilindro è più largo: il piede è svasato)
    p.select = all(math.hypot(ob.data.vertices[i].co.x, ob.data.vertices[i].co.y) < (TRONCO_R if ob.data.vertices[i].co.z > alta * 0.3 else 1.0) and ob.data.vertices[i].co.z < TRONCO_Z
                   for i in p.vertices)
piede = min(v.co.z for v in ob.data.vertices)
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.separate(type='SELECTED')
bpy.ops.object.mode_set(mode='OBJECT')
tronco = next(o for o in bpy.context.selected_objects if o is not ob)
print('tronco:', len(tronco.data.polygons), 'facce; foglie:', len(ob.data.polygons))
m = ob.modifiers.new('d', 'DECIMATE')
m.ratio = min(1.0, max(5200 - len(tronco.data.polygons), 2600) / len(ob.data.polygons))
m.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier='d')
bpy.ops.object.join()
assert min(v.co.z for v in ob.data.vertices) < piede + 0.02, 'il tronco non arriva più al piede'
ob.data.materials.clear()
foglia = bpy.data.materials.new('M_palma')
vaso_m = bpy.data.materials.new('M_vaso')
ob.data.materials.append(foglia)
ob.data.materials.append(vaso_m)
# il vaso: un tronco di cono a dodici lati, col bordo e la terra dentro
prof = [(0.0, 0.0), (0.40, 0.0), (0.52, 0.50), (0.58, 0.50), (0.58, 0.58), (0.49, 0.58), (0.47, 0.50), (0.0, 0.50)]
N = 16
v, f = [], []
for r, z in prof:
    for k in range(N):
        a = k / N * math.tau
        v.append((r * math.cos(a), r * math.sin(a), z))
for i in range(len(prof) - 1):
    for k in range(N):
        j = (k + 1) % N
        f.append((i * N + k, i * N + j, (i + 1) * N + j, (i + 1) * N + k))
me = bpy.data.meshes.new('vaso')
me.from_pydata(v, [], f)
me.validate()
vaso = bpy.data.objects.new('vaso', me)
bpy.context.collection.objects.link(vaso)
me.materials.append(foglia)
me.materials.append(vaso_m)
for p in me.polygons:
    p.material_index = 1
uv = me.uv_layers.new(name=ob.data.uv_layers[0].name)
for p in me.polygons:
    for li in p.loop_indices:
        c = me.vertices[me.loops[li].vertex_index].co
        uv.data[li].uv = (math.atan2(c.y, c.x) / math.tau * 3, c.z * 1.5 + math.hypot(c.x, c.y))
ob.location.z += 0.40
bpy.ops.object.transform_apply(location=True)
vaso.select_set(True)
bpy.ops.object.join()
me = ob.data
ob.name = 'palma_sala'
for a in list(me.color_attributes):
    me.color_attributes.remove(a)
col = me.color_attributes.new(name='Col', type='FLOAT_COLOR', domain='CORNER')
for p in me.polygons:
    for li in p.loop_indices:
        c = me.vertices[me.loops[li].vertex_index].co
        k = 0.0 if p.material_index else max(0.0, (c.z - 0.5) / 3.9) ** 1.6 + 0.35 * max(0.0, math.hypot(c.x, c.y) - 0.35)
        col.data[li].color = (min(k, 1.0), 0, float(p.material_index), 1)
bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
print('palma:', len(me.polygons), 'facce')
bpy.ops.export_scene.gltf(filepath=USCITA, export_format='GLB', export_vertex_color='ACTIVE',
                          export_all_vertex_colors=False, export_image_format='NONE')
