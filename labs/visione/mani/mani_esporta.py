import bpy
SP='/tmp/claude-0/s/039842774802/scratchpad/'
bpy.ops.wm.open_mainfile(filepath=SP+'mani_mh/mani_rig.blend')
for nome,arm,out in (('Hand  - Realistic','Arm_Hand  - Realistic','mano_vera.glb'),('Hand - Stylized ','Arm_Hand - Stylized ','guanto.glb')):
    o=bpy.data.objects[nome]; a=bpy.data.objects[arm]
    bpy.context.view_layer.objects.active=o
    m=o.modifiers.new('s','SUBSURF'); m.levels=1
    while o.modifiers[0].name!='s': bpy.ops.object.modifier_move_up(modifier='s')
    bpy.ops.object.modifier_apply(modifier='s')
    for p in o.data.polygons: p.use_smooth=True
    o.data.materials.clear()
    for x in bpy.data.objects: x.select_set(False)
    o.select_set(True); a.select_set(True)
    bpy.ops.export_scene.gltf(filepath=SP+'mani_prova/'+out,use_selection=True,export_format='GLB',export_skins=True,export_animations=False)
    print('TRI',nome,sum(len(p.vertices)-2 for p in o.data.polygons),'VERT',len(o.data.vertices))
