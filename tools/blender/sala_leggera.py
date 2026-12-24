"""La dieta della sala (docs/visione/reparti/sala.md, intervento 10): mesh leggere degli oggetti ripetuti, con le stesse UV e le
normali prese dagli originali. I GLB della sala non si toccano (li usa anche lo spot): le scambia a runtime dieta_sala.gd.
Niente immagini nel file. Uso: python tools/blender/sala_leggera.py"""
import re

import bpy

BUDGET = {'paperella_gigante': 3000, 'lettino_plastica': 5000, 'orsacchiotto_grande': 5000, 'fungo_fontana': 8000, 'sedia_bagnino': 6000,
          'panca': 5000, 'cestino_pesce': 4000, 'delfino_gonfiabile_sgonfio': 6000, 'ciambella_gonfiabile': 2500, 'salvagente_nave': 3000}
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='godot/assets/ambiente/sala/sala_oggetti.glb')
fatti = []
for o in list(bpy.data.objects):
    m = re.match(r'ogg_(.+)_\d+$', o.name)
    if o.type != 'MESH' or m is None or m.group(1) not in BUDGET or any(f[0] == m.group(1) for f in fatti):
        continue
    tipo = m.group(1)
    vecchio = o.data
    n0 = sum(len(p.vertices) - 2 for p in vecchio.polygons)
    q = bpy.data.objects.new('leggero_' + tipo, vecchio.copy())
    bpy.context.collection.objects.link(q)
    bpy.context.view_layer.objects.active = q
    for s in bpy.context.selected_objects:
        s.select_set(False)
    q.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.remove_doubles(threshold=0.0004)
    bpy.ops.object.mode_set(mode='OBJECT')
    d = q.modifiers.new('d', 'DECIMATE')
    d.ratio = min(1.0, BUDGET[tipo] / n0)
    d.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier='d')
    for p in q.data.polygons:
        p.use_smooth = True
    fonte = bpy.data.objects.new('fonte', vecchio)
    bpy.context.collection.objects.link(fonte)
    t = q.modifiers.new('n', 'DATA_TRANSFER')
    t.object = fonte
    t.use_loop_data = True
    t.data_types_loops = {'CUSTOM_NORMAL'}
    t.loop_mapping = 'POLYINTERP_NEAREST'
    bpy.ops.object.modifier_apply(modifier='n')
    bpy.data.objects.remove(fonte)
    lo = [min(v.co[i] for v in vecchio.vertices) - min(v.co[i] for v in q.data.vertices) for i in range(3)]
    fatti.append((tipo, n0, len(q.data.polygons), max(abs(x) for x in lo)))
    print('leggero:', *fatti[-1])
for o in list(bpy.data.objects):
    o.select_set(o.name.startswith('leggero_'))
bpy.ops.export_scene.gltf(filepath='godot/assets/ambiente/sala/oggetti_leggeri.glb', export_format='GLB', use_selection=True,
                          export_image_format='NONE', export_materials='PLACEHOLDER')
