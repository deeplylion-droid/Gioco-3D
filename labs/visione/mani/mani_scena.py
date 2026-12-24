# prototipo del reparto mani: guanto di cotone (destra, sulla lancia vera) e mano vera col segno (sinistra)
import bpy, numpy as np, math, sys
from mathutils import Vector, Matrix
SP='/tmp/claude-0/s/039842774802/scratchpad/'
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
cosa=args[0] if args else 'due'; W=int(args[1]) if len(args)>1 else 480; SPP=int(args[2]) if len(args)>2 else 16
bpy.ops.wm.open_mainfile(filepath=SP+'mani_mh/mani_rig.blend')
sc=bpy.context.scene
for o in list(sc.collection.objects):
    if o.name.startswith('GEO') or o.type=='EMPTY': bpy.data.objects.remove(o)
nuda=bpy.data.objects['Hand  - Realistic']; nudaA=bpy.data.objects['Arm_Hand  - Realistic']
gua=bpy.data.objects['Hand - Stylized ']; guaA=bpy.data.objects['Arm_Hand - Stylized ']

def subd(o,liv):
    bpy.context.view_layer.objects.active=o
    m=o.modifiers.new('s','SUBSURF'); m.levels=liv; m.render_levels=liv
    while o.modifiers[0].name!='s': bpy.ops.object.modifier_move_up(modifier='s')
    bpy.ops.object.modifier_apply(modifier='s')
    for p in o.data.polygons: p.use_smooth=True
subd(nuda,3); subd(gua,2)

def attr(o,nome,val):
    a=o.data.attributes.new(nome,'FLOAT','POINT'); a.data.foreach_set('value',np.asarray(val,np.float32))
def rest(o):
    v=np.zeros(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get('co',v); v=v.reshape(-1,3)
    a=o.data.attributes.new('riposo','FLOAT_VECTOR','POINT'); a.data.foreach_set('vector',v.ravel()); return v
R=rest(nuda); rest(gua)
# il segno: un nastro che gira a elica dal polso al palmo (passo 4,6 cm, largo 1,9 cm), coi bordi sfumati e le ventose
phi=np.arctan2(R[:,2]+0.002,R[:,0]-0.002)
def nastro(y0,passo,largo,giri,verso=1.0):
    out=np.zeros(len(R)); lungo=np.zeros(len(R)); lat=np.full(len(R),9.0)
    for k in range(-1,giri+1):
        g=k+phi*verso/(2*math.pi)
        yc=y0+passo*g
        d=(R[:,1]-yc)
        ok=(g>=0)&(g<=giri)
        w=largo*(0.55+0.45*np.sin(np.clip(g/giri,0,1)*math.pi)**0.5)
        s=np.clip(1.0-np.abs(d)/(w*0.5),0,1)*ok
        m=s>out; out=np.where(m,s,out); lungo=np.where(m,g,lungo); lat=np.where(m,d/(w*0.5),lat)
    return out,lungo,lat
s,g,lat=nastro(-0.040,0.044,0.024,3)
attr(nuda,'segno',np.clip(s*2.2,0,1)); attr(nuda,'lungo',g)
# ventose: anelli lungo il nastro, due file
circ=0.17
u=(g*circ/0.0125); fu=(u-np.floor(u)-0.5)*0.0125
rv=np.minimum(np.hypot(fu,(lat-0.38)*0.012),np.hypot(fu,(lat+0.38)*0.012))
attr(nuda,'ventose',np.where(s>0,np.exp(-((rv-0.0034)/0.0012)**2),0))

def posa(ao,piega):
    for k,(a,b,c) in piega.items():
        for i,x in enumerate((a,b,c)):
            pb=ao.pose.bones['%s_%d'%(k,i+1)]; pb.rotation_mode='XYZ'; pb.rotation_euler=(math.radians(-x),0,0)
def apri(ao,k,gradi):
    pb=ao.pose.bones[k+'_1']; pb.rotation_euler.z=math.radians(gradi)
def metti(ao,polso,dita,dorso,specchio=False,scala=1.0):
    y=Vector(dita).normalized(); z=Vector(dorso); z=(z-y*z.dot(y)).normalized(); x=y.cross(z)
    if specchio: x=-x
    M=Matrix((x*scala,y*scala,z*scala)).transposed().to_4x4(); M.translation=Vector(polso); ao.matrix_world=M

def mat(nome): 
    m=bpy.data.materials.new(nome); m.use_nodes=True; return m, m.node_tree.nodes, m.node_tree.links, m.node_tree.nodes['Principled BSDF']
# pelle: fredda, bagnata, coi solchi dell'acqua; il segno brilla
m,n,l,b=mat('Pelle')
b.inputs['Base Color'].default_value=(0.46,0.30,0.25,1); b.inputs['Roughness'].default_value=0.34
b.inputs['Subsurface Weight'].default_value=0.12; b.inputs['Subsurface Radius'].default_value=(0.01,0.004,0.002); b.inputs['Subsurface Scale'].default_value=0.6
tc=n.new('ShaderNodeAttribute'); tc.attribute_name='riposo'
ns=n.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=420; ns.inputs['Detail'].default_value=6
l.new(tc.outputs['Vector'],ns.inputs['Vector'])
wv=n.new('ShaderNodeTexWave'); wv.inputs['Scale'].default_value=55; wv.inputs['Distortion'].default_value=9; wv.inputs['Detail'].default_value=3; wv.bands_direction='Y'
l.new(tc.outputs['Vector'],wv.inputs['Vector'])
ad=n.new('ShaderNodeMath'); ad.operation='MULTIPLY_ADD'; ad.inputs[1].default_value=0.5
l.new(wv.outputs['Fac'] if 'Fac' in wv.outputs else wv.outputs[1],ad.inputs[0]); l.new(ns.outputs[0],ad.inputs[2])
bu=n.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=0.35; bu.inputs['Distance'].default_value=0.0006
l.new(ad.outputs[0],bu.inputs['Height']); l.new(bu.outputs['Normal'],b.inputs['Normal'])
sg=n.new('ShaderNodeAttribute'); sg.attribute_name='segno'; ve=n.new('ShaderNodeAttribute'); ve.attribute_name='ventose'
n2=n.new('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value=95; n2.inputs['Detail'].default_value=8; l.new(tc.outputs['Vector'],n2.inputs['Vector'])
mr=n.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value=0.35; mr.inputs['From Max'].default_value=0.7; l.new(n2.outputs[0],mr.inputs['Value'])
m1=n.new('ShaderNodeMath'); m1.operation='MULTIPLY'; l.new(sg.outputs['Fac'],m1.inputs[0]); l.new(mr.outputs[0],m1.inputs[1])
m2=n.new('ShaderNodeMath'); m2.operation='MULTIPLY_ADD'; m2.inputs[1].default_value=0.55; l.new(m1.outputs[0],m2.inputs[0]); 
m3=n.new('ShaderNodeMath'); m3.operation='MULTIPLY'; m3.inputs[1].default_value=1.0; l.new(ve.outputs['Fac'],m3.inputs[0]); l.new(m3.outputs[0],m2.inputs[2])
m4=n.new('ShaderNodeMath'); m4.operation='MULTIPLY'; m4.inputs[1].default_value=float(args[3]) if len(args)>3 else 4.0; l.new(m2.outputs[0],m4.inputs[0])
b.inputs['Emission Color'].default_value=(1.0,0.10,0.34,1); l.new(m4.outputs[0],b.inputs['Emission Strength'])
nuda.data.materials.clear(); nuda.data.materials.append(m)
# guanto: cotone bianco sporco, trama fitta, cuciture sul dorso
m,n,l,b=mat('Cotone'); b.inputs['Roughness'].default_value=0.85; b.inputs['Sheen Weight'].default_value=0.4
tc=n.new('ShaderNodeAttribute'); tc.attribute_name='riposo'
ns=n.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=26; ns.inputs['Detail'].default_value=9; l.new(tc.outputs['Vector'],ns.inputs['Vector'])
cr=n.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].position=0.36; cr.color_ramp.elements[0].color=(0.33,0.29,0.22,1); cr.color_ramp.elements[1].position=0.60; cr.color_ramp.elements[1].color=(0.78,0.76,0.70,1)
l.new(ns.outputs[0],cr.inputs['Fac']); l.new(cr.outputs[0],b.inputs['Base Color'])
tr=n.new('ShaderNodeTexChecker'); tr.inputs['Scale'].default_value=1300; l.new(tc.outputs['Vector'],tr.inputs['Vector'])
n3=n.new('ShaderNodeTexNoise'); n3.inputs['Scale'].default_value=70; n3.inputs['Detail'].default_value=5; n3.inputs['Distortion'].default_value=1.2; l.new(tc.outputs['Vector'],n3.inputs['Vector'])
ad=n.new('ShaderNodeMath'); ad.operation='MULTIPLY_ADD'; ad.inputs[1].default_value=0.12; l.new(tr.outputs['Fac'],ad.inputs[0]); l.new(n3.outputs[0],ad.inputs[2])
bu=n.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=0.7; bu.inputs['Distance'].default_value=0.0022; l.new(ad.outputs[0],bu.inputs['Height']); l.new(bu.outputs['Normal'],b.inputs['Normal'])
gua.data.materials.clear(); gua.data.materials.append(m)
# cerata arancione
m,n,l,b=mat('Cerata'); b.inputs['Base Color'].default_value=(0.80,0.20,0.03,1); b.inputs['Roughness'].default_value=0.30; b.inputs['Coat Weight'].default_value=0.3
ns=n.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=9; ns.inputs['Detail'].default_value=8; tx=n.new('ShaderNodeTexCoord'); l.new(tx.outputs['Object'],ns.inputs['Vector'])
bu=n.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=0.5; bu.inputs['Distance'].default_value=0.01; l.new(ns.outputs[0],bu.inputs['Height']); l.new(bu.outputs['Normal'],b.inputs['Normal'])
cerata=m

def manica(ao,da,a,r0,r1,seme,specchio=1.0):
    # tubo lungo l'avambraccio (asse Y del braccio), con pieghe ad anello e risvolto; segue l'oggetto
    nr,ns_=90,72; vs=[]; rng=np.random.default_rng(seme); fas=rng.uniform(0,6.28,8); amp=rng.uniform(0.6,1.0,8)
    for i in range(nr):
        t=i/(nr-1); y=da+(a-da)*t
        for j in range(ns_):
            th=2*math.pi*j/ns_
            r=r0+(r1-r0)*t
            pieghe=0.0
            for k in range(4): pieghe+=amp[k]*math.sin((9+5*k)*t*6.28+fas[k]+1.3*math.sin(th*(1+k%2)+fas[k+4]))/(k+1.5)
            r+=0.0032*pieghe*math.sin(math.pi*min(1,t*1.4+0.15))
            if t<0.10: r+=0.0045*math.sin(t/0.10*math.pi)
            vs.append((r*math.cos(th)*1.10,y,r*math.sin(th)*0.92))
    fs=[]
    for i in range(nr-1):
        for j in range(ns_): fs.append((i*ns_+j,i*ns_+(j+1)%ns_,(i+1)*ns_+(j+1)%ns_,(i+1)*ns_+j))
    me=bpy.data.meshes.new('manica'); me.from_pydata(vs,[],fs); me.update()
    for p in me.polygons: p.use_smooth=True
    o=bpy.data.objects.new('Manica',me); sc.collection.objects.link(o); o.data.materials.append(cerata)
    so=o.modifiers.new('sp','SOLIDIFY'); so.thickness=0.0025
    o.matrix_world=ao.matrix_world; return o

def luce(tipo,pos,col,en,size=0.3,verso=None,ang=1.0):
    d=bpy.data.lights.new('L',tipo); d.color=col; d.energy=en
    if tipo=='AREA': d.size=size
    if tipo in('POINT','SPOT'): d.shadow_soft_size=size
    if tipo=='SPOT': d.spot_size=ang; d.spot_blend=0.8
    o=bpy.data.objects.new('L',d); sc.collection.objects.link(o); o.location=pos
    if verso is not None: o.rotation_euler=(Vector(verso)-Vector(pos)).to_track_quat('-Z','Y').to_euler()
    return o
cam=bpy.data.objects.new('Cam',bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera=cam
cam.data.sensor_fit='VERTICAL'; cam.data.angle=math.radians(62); cam.data.clip_start=0.01; cam.rotation_euler=(math.radians(90),0,0)
w=bpy.data.worlds.new('W'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(0.004,0.008,0.012,1); w.node_tree.nodes['Background'].inputs[1].default_value=1.0
sc.render.engine='CYCLES'; sc.cycles.samples=SPP; sc.cycles.use_denoising=True; sc.cycles.device='CPU'
sc.render.resolution_x=W; sc.render.resolution_y=int(W*9/16); sc.render.threads_mode='FIXED'; sc.render.threads=2
sc.view_settings.view_transform='AgX'
exec(open(SP+'mani_inq_%s.py'%cosa).read())
sc.render.image_settings.file_format='JPEG'; sc.render.image_settings.quality=90
sc.render.filepath=SP+'mani_render_%s.jpg'%cosa
bpy.ops.render.render(write_still=True); print('FATTO',sc.render.filepath)
