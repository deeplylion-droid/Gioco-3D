# inquadratura: corridoio rosso, la lancia a riposo nella destra col guanto, la sinistra vera alzata col segno
bpy.ops.import_scene.gltf(filepath=SP+'mani_asset/lancia_c1_antincendio.gltf')
lan=[o for o in bpy.context.selected_objects]
padre=bpy.data.objects.new('LanciaP',None); sc.collection.objects.link(padre)
for o in lan:
    if o.parent is None: o.parent=padre
# lancia a riposo: tubo che guarda avanti, un po' a sinistra e in giu'
rot=Matrix.Rotation(math.radians(24),4,'Z')@Matrix.Rotation(math.radians(-26),4,'X')@Matrix.Rotation(math.radians(-20),4,'Y')
H=Vector((0.205,0.45,-0.175))   # dove sta l'impugnatura (x, avanti, su)
padre.matrix_world=Matrix.Translation(H)@rot@Matrix.Translation(-Vector((0.0,-0.49,-0.245)))
# guanto destro sull'impugnatura (coordinate della lancia: x di lato, -y verso chi guarda, z su)
posa(guaA,dict(indice=(62,58,34),medio=(64,60,36),anulare=(64,60,36),mignolo=(62,58,36),pollice=(16,28,30)))
loc=padre.matrix_world
polso=loc@Vector((0.060,-0.600,-0.255)); dita=(loc.to_3x3()@Vector((-0.10,1.0,0.06))); dorso=(loc.to_3x3()@Vector((1.0,0.12,0.12)))
metti(guaA,polso,dita,dorso,specchio=True,scala=0.80)
mg=manica(guaA,-0.012,-0.40,0.043,0.058,3)
# mano sinistra vera
posa(nudaA,dict(indice=(10,20,14),medio=(16,26,18),anulare=(22,30,20),mignolo=(24,30,22),pollice=(4,10,16)))
apri(nudaA,'indice',4); apri(nudaA,'mignolo',-6)
metti(nudaA,Vector((-0.172,0.33,-0.085)),Vector((0.34,0.50,0.80)),Vector((-0.62,0.70,-0.10)))
mn=manica(nudaA,-0.070,-0.42,0.041,0.060,5)
# il corridoio: pareti, pavimento, luce rossa in fondo e di taglio
def piano(pos,rotz,sx,sy,col,ru):
    bpy.ops.mesh.primitive_plane_add(size=1,location=pos); o=bpy.context.active_object; o.scale=(sx,sy,1); o.rotation_euler=rotz
    m_,n_,l_,b_=mat('P'); b_.inputs['Base Color'].default_value=(*col,1); b_.inputs['Roughness'].default_value=ru; o.data.materials.append(m_); return o
piano((0,6,-1.6),(0,0,0),2.6,14,(0.05,0.055,0.06),0.18)
piano((-1.3,6,0.2),(0,math.radians(90),0),3.8,14,(0.20,0.19,0.16),0.5)
piano((1.3,6,0.2),(0,math.radians(90),0),3.8,14,(0.20,0.19,0.16),0.5)
piano((0,6,1.1),(0,0,0),2.6,14,(0.05,0.05,0.05),0.8)
piano((0,12.5,0),(math.radians(90),0,0),2.6,4,(0.25,0.05,0.04),0.6)
luce('POINT',(0.2,9.5,0.9),(1.0,0.06,0.03),160,0.15)
luce('POINT',(-0.9,3.4,0.9),(1.0,0.10,0.05),28,0.12)
luce('AREA',(0.9,0.2,0.9),(0.55,0.80,1.0),7.5,0.5,verso=(0.1,0.6,-0.2))
luce('AREA',(0.75,0.15,0.12),(1.0,0.82,0.70),1.3,0.25,verso=(0.28,0.42,-0.24))
# la luce del segno: piccola, attaccata alla mano (in gioco: una OmniLight3D da 1,3 m)
p=nudaA.matrix_world@Vector((0.0,0.03,-0.05)); luce('POINT',p,(1.0,0.18,0.42),0.20,0.03)
