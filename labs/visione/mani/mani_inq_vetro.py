# inquadratura: l'oblo' appannato. La tua mano sinistra (vera, col segno) sul vetro; dall'altra parte la sua, col tuo guanto strappato
Y=0.44
posa(nudaA,dict(indice=(-3,4,3),medio=(-3,4,3),anulare=(-2,5,4),mignolo=(-2,6,4),pollice=(-6,0,2)))
apri(nudaA,'indice',5); apri(nudaA,'mignolo',-9); apri(nudaA,'anulare',-3)
metti(nudaA,Vector((-0.045,Y-0.021,-0.135)),Vector((0.10,0.02,1.0)),Vector((0.0,-1.0,0.05)))
mn=manica(nudaA,-0.105,-0.42,0.042,0.060,5)
mn.matrix_world=Matrix.Translation((0,0,0))@nudaA.matrix_world
# lei: mano 2,3 volte la tua, palmo contro il vetro, dita di vinile che escono dal tuo guanto
posa(guaA,dict(indice=(-2,4,3),medio=(-2,3,3),anulare=(-2,4,3),mignolo=(-2,5,4),pollice=(-8,0,2)))
apri(guaA,'indice',7); apri(guaA,'mignolo',-10)
metti(guaA,Vector((-0.075,Y+0.060,-0.265)),Vector((0.10,0.0,1.0)),Vector((0.0,1.0,0.0)),specchio=True,scala=2.05)
RG=np.zeros(len(gua.data.vertices)*3,np.float32); gua.data.attributes['riposo'].data.foreach_get('vector',RG); RG=RG.reshape(-1,3)
from mathutils import noise as nz
st=[]
for q in RG:
    lim=0.150+0.012*nz.noise(Vector((q[0]*90,q[2]*90,3.0)))+0.006*nz.noise(Vector((q[0]*300,q[2]*300,1.0)))
    if q[0]>0.040: lim=0.088+0.010*nz.noise(Vector((q[1]*90,q[2]*90,7.0)))    # il pollice
    st.append(1.0 if q[1]<lim else 0.0)
attr(gua,'stoffa',np.array(st))
m=gua.data.materials[0]; n=m.node_tree.nodes
[setattr(x.color_ramp.elements[0],'color',(0.50,0.46,0.38,1)) or setattr(x.color_ramp.elements[1],'color',(0.92,0.90,0.85,1)) for x in n if x.type=='VALTORGB']; l=m.node_tree.links; b=n['Principled BSDF']
out=[x for x in n if x.type=='OUTPUT_MATERIAL'][0]
v=n.new('ShaderNodeBsdfPrincipled'); v.inputs['Base Color'].default_value=(0.30,0.27,0.80,1); v.inputs['Roughness'].default_value=0.16; v.inputs['Coat Weight'].default_value=0.8
v.inputs['Subsurface Weight'].default_value=0.2; v.inputs['Subsurface Radius'].default_value=(0.02,0.006,0.02)
a=n.new('ShaderNodeAttribute'); a.attribute_name='stoffa'; mx=n.new('ShaderNodeMixShader')
l.new(a.outputs['Fac'],mx.inputs[0]); l.new(v.outputs[0],mx.inputs[1]); l.new(b.outputs[0],mx.inputs[2]); l.new(mx.outputs[0],out.inputs['Surface'])
# l'oblo': cornice, muro, vetro appannato con la passata della mano
bpy.ops.mesh.primitive_torus_add(major_radius=0.315,minor_radius=0.042,major_segments=96,minor_segments=24,location=(0,Y-0.01,0.0),rotation=(math.radians(90),0,0))
c=bpy.context.active_object
for p in c.data.polygons: p.use_smooth=True
m_,n_,l_,b_=mat('Ottone'); b_.inputs['Base Color'].default_value=(0.33,0.15,0.07,1); b_.inputs['Metallic'].default_value=0.9; b_.inputs['Roughness'].default_value=0.28; c.data.materials.append(m_)
for k in range(14):
    t=2*math.pi*k/14; bpy.ops.mesh.primitive_uv_sphere_add(radius=0.011,location=(0.352*math.cos(t),Y-0.028,0.352*math.sin(t))); bpy.context.active_object.data.materials.append(m_)
# muro bucato: anello piatto
nn=96; vs=[];fs=[]
for r in (0.31,3.0):
    for k in range(nn): t=2*math.pi*k/nn; vs.append((r*math.cos(t),Y+0.004,r*math.sin(t)))
for k in range(nn): fs.append((k,(k+1)%nn,nn+(k+1)%nn,nn+k))
me=bpy.data.meshes.new('muro'); me.from_pydata(vs,[],fs); mu=bpy.data.objects.new('muro',me); sc.collection.objects.link(mu)
m_,n_,l_,b_=mat('Muro'); b_.inputs['Base Color'].default_value=(0.10,0.065,0.05,1); b_.inputs['Roughness'].default_value=0.55; mu.data.materials.append(m_)
ns=n_.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=6; ns.inputs['Detail'].default_value=10; bu=n_.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=0.6; bu.inputs['Distance'].default_value=0.02; l_.new(ns.outputs[0],bu.inputs['Height']); l_.new(bu.outputs['Normal'],b_.inputs['Normal'])
bpy.ops.mesh.primitive_circle_add(vertices=96,radius=0.315,fill_type='NGON',location=(0,Y+0.002,0),rotation=(math.radians(90),0,0)); ve_=bpy.context.active_object
m_=bpy.data.materials.new('Vetro'); m_.use_nodes=True; n_=m_.node_tree.nodes; l_=m_.node_tree.links; n_.clear()
o_=n_.new('ShaderNodeOutputMaterial'); tr=n_.new('ShaderNodeBsdfTransparent'); tl=n_.new('ShaderNodeBsdfTranslucent'); tl.inputs[0].default_value=(0.55,0.60,0.66,1); gl=n_.new('ShaderNodeBsdfGlossy'); gl.inputs['Roughness'].default_value=0.05
mx=n_.new('ShaderNodeMixShader'); mx2=n_.new('ShaderNodeMixShader'); mx2.inputs[0].default_value=0.035
tc=n_.new('ShaderNodeTexCoord'); sx=n_.new('ShaderNodeSeparateXYZ'); l_.new(tc.outputs['Object'],sx.inputs[0])
# passata: un arco pulito in mezzo, coi bordi sfrangiati
ns=n_.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=14; ns.inputs['Detail'].default_value=8; l_.new(tc.outputs['Object'],ns.inputs['Vector'])
ln=n_.new('ShaderNodeVectorMath'); ln.operation='LENGTH'; mp=n_.new('ShaderNodeMapping'); mp.inputs['Location'].default_value=(0.03,-0.02,0); mp.inputs['Scale'].default_value=(1.0,0.82,1); l_.new(tc.outputs['Object'],mp.inputs['Vector']); l_.new(mp.outputs[0],ln.inputs[0])
ma=n_.new('ShaderNodeMath'); ma.operation='MULTIPLY_ADD'; ma.inputs[1].default_value=0.16; l_.new(ns.outputs[0],ma.inputs[0]); l_.new(ln.outputs['Value'],ma.inputs[2])
mr=n_.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value=0.245; mr.inputs['From Max'].default_value=0.335; mr.inputs['To Min'].default_value=0.05; mr.inputs['To Max'].default_value=0.80; l_.new(ma.outputs[0],mr.inputs['Value'])
l_.new(mr.outputs[0],mx.inputs[0]); l_.new(tr.outputs[0],mx.inputs[1]); l_.new(tl.outputs[0],mx.inputs[2]); l_.new(mx.outputs[0],mx2.inputs[1]); l_.new(gl.outputs[0],mx2.inputs[2]); l_.new(mx2.outputs[0],o_.inputs[0])
ve_.data.materials.append(m_)
luce('POINT',(0.10,Y+0.42,0.16),(1.0,0.16,0.45),3.2,0.10)
luce('POINT',(-0.28,Y+0.30,-0.25),(1.0,0.12,0.40),1.1,0.10)
luce('AREA',(-0.45,-0.10,0.35),(0.75,0.85,1.0),1.9,0.35,verso=(0,Y+0.05,0))
luce('AREA',(0.3,-0.3,0.7),(1.0,0.16,0.08),2.0,0.4,verso=(0,Y,0))
p=nudaA.matrix_world@Vector((0.0,0.03,0.06)); luce('POINT',p,(1.0,0.18,0.42),0.05,0.02)
