import bpy, numpy as np, sys
f='/tmp/claude-0/s/039842774802/scratchpad/mani_mh/hbm/human-base-meshes-bundle-v1.4.1/human_base_meshes_bundle.blend'
bpy.ops.wm.read_factory_settings(use_empty=True)
with bpy.data.libraries.load(f, link=False) as (src, dst):
    print('OGGETTI', [o for o in src.objects if 'hand' in o.lower()])
    print('COLLEZIONI', [o for o in src.collections if 'hand' in o.lower()])
    dst.objects=[o for o in src.objects if 'hand' in o.lower()]
for o in dst.objects:
    if o is None or o.type!='MESH': print(o); continue
    me=o.data
    V=np.array([v.co[:] for v in me.vertices])
    print(o.name, 'v',len(me.vertices),'f',len(me.polygons),'quad', sum(len(p.vertices)==4 for p in me.polygons),'dim', (V.max(0)-V.min(0)).round(4), 'scala', o.scale[:], 'mod',[ (m.name,m.type) for m in o.modifiers],'uv',[u.name for u in me.uv_layers],'attr',[(a.name,a.domain,a.data_type) for a in me.attributes], 'min',V.min(0).round(3),'max',V.max(0).round(3), 'asset', (o.asset_data.license, o.asset_data.copyright, o.asset_data.author, o.asset_data.description) if o.asset_data else None)
bpy.ops.wm.save_as_mainfile(filepath='/tmp/claude-0/s/039842774802/scratchpad/mani_mh/mani_cc0.blend')
