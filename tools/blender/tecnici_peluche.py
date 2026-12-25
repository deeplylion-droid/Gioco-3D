"""I peluche della parete del deposito (tecnici_tessera.md, 9): l'agnellino di pezza già approvato (agnello_calmo.glb, 25.000
triangoli) alleggerito a 1.500 e a 500, alto 50 cm, coi piedi nell'origine e il muso verso +Z di Godot. Nel colore dei
vertici: rosso = quanto segue la testa (0 sotto il collo, 1 sopra). La texture è quella
dell'originale. Uso: blender-venv/bin/python tools/blender/tecnici_peluche.py"""
import bpy, os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'assets')
ALTO = 0.48
OCCHI = [(-.105, .915), (.105, .915)]           # x e z (metri del modello, alto 1,2): lo shader li cerca da sé
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(R, 'models/bambini/agnello_calmo.glb'))
src = next(o for o in bpy.data.objects if o.type == 'MESH')
bpy.context.view_layer.objects.active = src; src.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for v in src.data.vertices: pass
zs = [v.co.z for v in src.data.vertices]; alto = max(zs) - min(zs)
out = []
for nome, tri in (('PELUCHE_vicino', 1500), ('PELUCHE_lontano', 500)):
    o = src.copy(); o.data = src.data.copy(); bpy.context.collection.objects.link(o); o.name = nome; o.data.name = nome
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    # la saldatura prima: le cuciture delle UV non si devono aprire
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-5); bpy.ops.object.mode_set(mode='OBJECT')
    m = o.modifiers.new('d', 'DECIMATE'); m.ratio = tri / len(o.data.polygons); bpy.ops.object.modifier_apply(modifier='d')
    c = o.data.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
    for i, v in enumerate(o.data.vertices):
        t = min(1, max(0, (v.co.z - .75) / .05)); t = t * t * (3 - 2 * t)
        c.data[i].color = (t, 0, 0, 1)
    o.data.color_attributes.active_color = c
    s = ALTO / alto
    for v in o.data.vertices: v.co *= s
    for p in o.data.polygons: p.use_smooth = True
    print(nome, len(o.data.polygons), [round(k, 3) for k in o.dimensions]); out.append(o)
bpy.ops.object.select_all(action='DESELECT')
for o in out: o.data.materials.clear(); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(R, 'tecnici/deposito/peluche.glb'), use_selection=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_materials='NONE', export_tangents=False)
