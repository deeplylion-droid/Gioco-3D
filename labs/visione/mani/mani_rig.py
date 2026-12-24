# prototipo: scheletro e pesi automatici sulle mani CC0 di Blender Studio, dagli insiemi di facce
import bpy, numpy as np, collections, math
from mathutils import Vector, Matrix
SP='/tmp/claude-0/s/039842774802/scratchpad/'
bpy.ops.wm.open_mainfile(filepath=SP+'mani_mh/mani_cc0.blend')
CONF={
 'Hand  - Realistic':dict(palmo=24, unghie=10, dita=dict(pollice=(23,22,21),indice=(19,16,3),medio=(18,15,4),anulare=(17,14,5),mignolo=(13,12,11))),
 'Hand - Stylized ':dict(palmo=273, unghie=None, dita=dict(pollice=(288,285,284),indice=(278,283,282),medio=(277,279,272),anulare=(280,274,275),mignolo=(281,286,276))),
}
fatti={}
for nome,c in CONF.items():
    o=bpy.data.objects[nome]; me=o.data
    o.modifiers.clear(); o.animation_data_clear(); o.parent=None; o.matrix_world=Matrix.Identity(4)
    if o.name not in bpy.context.scene.collection.objects: bpy.context.scene.collection.objects.link(o)
    S=np.array([d.value for d in me.attributes['.sculpt_face_set'].data])
    V=np.array([v.co[:] for v in me.vertices])
    vert=lambda s: {v for p,t in zip(me.polygons,S) if t==s for v in p.vertices}
    P=vert(c['palmo'])
    # da che parte sta il dorso: la direzione in cui le dita si piegano e' il palmo
    piega=np.mean([V[list(vert(d[2]))].mean(0)[1]-V[list(vert(d[0]))].mean(0)[1] for k,d in c['dita'].items() if k!='pollice'])
    print(nome,'piega y',piega)
    s=-1.0 if piega>0 else 1.0      # dorso verso +Z nuovo
    M=np.array([[1,0,0],[0,0,-1],[0,s,0]],float)
    if np.linalg.det(M)<0: print('specchiata: diventa',end=' ')
    N=V@M.T
    # polso: centro dell'anello del palmo piu' vicino all'avambraccio, a y circa 0
    G={}
    for k,(a,b,d) in c['dita'].items():
        A,B,D=vert(a),vert(b),vert(d)
        base=N[list(A&P)].mean(0); j1=N[list(A&B)].mean(0); j2=N[list(B&D)].mean(0)
        dirz=(j2-j1)/np.linalg.norm(j2-j1)
        tutti=list(D)
        punta=N[tutti][np.argmax((N[tutti]-j2)@dirz)]
        punta=j2+dirz*((punta-j2)@dirz)
        G[k]=[base,j1,j2,punta]
    polso=np.array([N[list(P)][:,0].mean()*0,0,N[list(P)][:,2].mean()])
    for v,q in zip(me.vertices,N): v.co=q
    if np.linalg.det(M)<0: me.flip_normals()
    me.update()
    arm=bpy.data.armatures.new('Arm_'+nome); ao=bpy.data.objects.new('Arm_'+nome,arm); bpy.context.scene.collection.objects.link(ao)
    bpy.context.view_layer.objects.active=ao; bpy.ops.object.mode_set(mode='EDIT')
    eb=arm.edit_bones
    mcp=np.mean([G[k][0] for k in G if k!='pollice'],0)
    ymin=N[:,1].min()
    av=eb.new('avambraccio'); av.head=Vector((0,min(ymin-0.18,-0.25),0)); av.tail=Vector((0,0.0,0.0))
    m=eb.new('mano'); m.head=Vector((0,0,0)); m.tail=Vector(mcp); m.parent=av
    for k,J in G.items():
        prev=m
        for i in range(3):
            b=eb.new('%s_%d'%(k,i+1)); b.head=Vector(J[i]); b.tail=Vector(J[i+1]); b.parent=prev
            if i>0: b.use_connect=True
            prev=b
            y=(b.tail-b.head).normalized()
            dorso=Vector((0,0,1)) if k!='pollice' else Vector((0.75,0.0,0.65))
            b.align_roll(dorso)          # Z dell'osso sul dorso: X e' l'asse di piega
    for b in (av,m): b.align_roll(Vector((0,0,1)))
    bpy.ops.object.mode_set(mode='OBJECT')
    print(nome,'nocche',{k:np.round(J[0],3).tolist() for k,J in G.items()},'lunghezze',{k:[round(float(np.linalg.norm(J[i+1]-J[i])),4) for i in range(3)] for k,J in G.items()})
    for x in bpy.context.selected_objects: x.select_set(False)
    o.select_set(True); ao.select_set(True); bpy.context.view_layer.objects.active=ao
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    senza=sum(1 for v in me.vertices if not v.groups); print('vertici senza peso',senza,'di',len(me.vertices), 'influenze max', max(len(v.groups) for v in me.vertices))
bpy.ops.wm.save_as_mainfile(filepath=SP+'mani_mh/mani_rig.blend')
