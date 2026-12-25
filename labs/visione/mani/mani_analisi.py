import bpy, numpy as np, collections
bpy.ops.wm.open_mainfile(filepath='/tmp/claude-0/s/039842774802/scratchpad/mani_mh/mani_cc0.blend')
for nome in ('Hand  - Realistic','Hand - Stylized '):
    o=bpy.data.objects[nome]; me=o.data
    for m in o.modifiers:
        if m.type=='MULTIRES': print('MULTIRES', m.levels, m.sculpt_levels, m.render_levels, m.total_levels)
    V=np.array([v.co[:] for v in me.vertices])
    fs=[a for a in me.attributes if a.name=='.sculpt_face_set'][0]
    S=np.array([d.value for d in fs.data])
    vf=collections.defaultdict(set)
    for p,s in zip(me.polygons,S):
        for v in p.vertices: vf[v].add(int(s))
    print('==',nome,'insiemi',sorted(collections.Counter(S.tolist()).items(), key=lambda x:-x[1]))
    for s in sorted(set(S.tolist())):
        idx=sorted({v for p,t in zip(me.polygons,S) if t==s for v in p.vertices})
        nb=collections.Counter(t for v in idx for t in vf[v] if t!=s)
        print('  set',s,'n',len(idx),'centro',V[idx].mean(0).round(4),'zmin',V[idx][:,2].min().round(4),'vicini',dict(nb))
