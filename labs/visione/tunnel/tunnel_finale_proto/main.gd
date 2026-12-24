extends Node3D
const PIANO:=-30.0
const ACQUA:=-30.42
const FONDO:=-30.92
const IMP:=-25.82
const CHI:=-22.42
const C:=3.7
const M:=6.3
var asse:Array
var mats_lampo:Array[ShaderMaterial]=[]
var mats_sol:Array[ShaderMaterial]=[]
var lamp:PackedVector4Array=[]
var fulmine:DirectionalLight3D
var cam:Camera3D
var occhio_mat:ShaderMaterial
var occhio_luce:SpotLight3D
var t0:=0

func sm(f:String, p:={})->ShaderMaterial:
	var m:=ShaderMaterial.new(); m.shader=load("res://"+f+".gdshader")
	for k in p: m.set_shader_parameter(k,p[k])
	mats_lampo.append(m); return m

func at(s:float)->Array:
	var i:int=clampi(int(s/0.5053),0,asse.size()-2)
	while i>0 and float(asse[i]["s"])>s: i-=1
	while i<asse.size()-2 and float(asse[i+1]["s"])<s: i+=1
	var a:Dictionary=asse[i]; var b:Dictionary=asse[i+1]
	var f:float=clampf((s-float(a["s"]))/maxf(float(b["s"])-float(a["s"]),1e-5),-20.0,20.0)
	var pa:=Vector3(a["pos"][0],0,a["pos"][2]); var pb:=Vector3(b["pos"][0],0,b["pos"][2])
	var d:=Vector3(a["dir"][0],0,a["dir"][2]).normalized()
	return [pa.lerp(pb,f), d, d.cross(Vector3.UP).normalized()]

func pt(s:float,u:float,y:float)->Vector3:
	var a:=at(s); var p:Vector3=a[0]+a[2]*u; p.y=y; _su[p]=Vector2(s,u); return p

var _su:={}
func quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	var n:=(b-a).cross(d-a).normalized()
	for v in [a,b,c,a,c,d]:
		st.set_normal(n); st.set_uv(_su.get(v,Vector2.ZERO)); st.add_vertex(v)

func fine(st:SurfaceTool,m:Material,ombra:=true,nome:="")->MeshInstance3D:
	var mi:=MeshInstance3D.new(); mi.mesh=st.commit(); mi.material_override=m; mi.name=nome if nome!="" else "m"
	if not ombra: mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); return mi

func nuova()->SurfaceTool:
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); return st

func profilo_alto(basso:float)->Array:
	var out:Array=[Vector2(-M,basso),Vector2(-M,IMP)]
	for k in range(1,16):
		var a:=PI*float(k)/16.0
		out.append(Vector2(-cos(a)*M, IMP+sin(a)*(CHI-IMP)))
	out.append(Vector2(M,IMP)); out.append(Vector2(M,basso)); return out

func tunnel(s0:float,s1:float,vetro:bool,galleria:=Vector2(-1,-1))->void:
	var mos:=nuova(); var gra:=nuova(); var acq:=nuova(); var vet:=nuova(); var fer:=nuova()
	var s:=s0
	while s<s1-0.01:
		var t:=minf(s+1.0,s1); var m:=(s+t)*0.5
		quad(mos,pt(s,-C,FONDO),pt(s,C,FONDO),pt(t,C,FONDO),pt(t,-C,FONDO))
		for l in [-1.0,1.0]:
			quad(gra,pt(s,l*C,PIANO),pt(t,l*C,PIANO),pt(t,l*M,PIANO),pt(s,l*M,PIANO)) if l<0 else quad(gra,pt(s,l*C,PIANO),pt(s,l*M,PIANO),pt(t,l*M,PIANO),pt(t,l*C,PIANO))
			quad(mos,pt(s,l*C,PIANO),pt(t,l*C,PIANO),pt(t,l*C,FONDO),pt(s,l*C,FONDO)) if l>0 else quad(mos,pt(s,l*C,PIANO),pt(s,l*C,FONDO),pt(t,l*C,FONDO),pt(t,l*C,PIANO))
		quad(acq,pt(s,-C,ACQUA),pt(s,C,ACQUA),pt(t,C,ACQUA),pt(t,-C,ACQUA))
		var g:=m>galleria.x and m<galleria.y
		# il muretto (0,8 m) e, sopra, vetro o mosaico
		for l in [-1.0,1.0]:
			var h:=PIANO+0.8
			if g and l<0: h=PIANO+1.40
			quad(mos,pt(s,l*M,PIANO),pt(t,l*M,PIANO),pt(t,l*M,h),pt(s,l*M,h)) if l>0 else quad(mos,pt(s,l*M,PIANO),pt(s,l*M,h),pt(t,l*M,h),pt(t,l*M,PIANO))
		var pr:=profilo_alto(PIANO+0.8)
		if g: pr[0]=Vector2(-M,PIANO+1.40)
		for k in pr.size()-1:
			var a:Vector2=pr[k]; var b:Vector2=pr[k+1]
			quad(vet if vetro else mos,pt(s,a.x,a.y),pt(s,b.x,b.y),pt(t,b.x,b.y),pt(t,a.x,a.y))
		if g:
			# la galleria bassa dietro il muro, colla fessura di vetro verso il mare
			var u0:=-M; var u1:=-M-1.5
			quad(gra,pt(s,u1,PIANO),pt(s,u0,PIANO),pt(t,u0,PIANO),pt(t,u1,PIANO))
			quad(mos,pt(s,u1,PIANO+1.25),pt(t,u1,PIANO+1.25),pt(t,u0,PIANO+1.25),pt(s,u0,PIANO+1.25))
			quad(mos,pt(s,u0-0.02,PIANO),pt(t,u0-0.02,PIANO),pt(t,u0-0.02,PIANO+1.25),pt(s,u0-0.02,PIANO+1.25))
			quad(mos,pt(s,u1,PIANO),pt(s,u1,PIANO+0.55),pt(t,u1,PIANO+0.55),pt(t,u1,PIANO))
			quad(mos,pt(s,u1,PIANO+1.12),pt(s,u1,PIANO+1.25),pt(t,u1,PIANO+1.25),pt(t,u1,PIANO+1.12))
			quad(vet,pt(s,u1,PIANO+0.55),pt(s,u1,PIANO+1.12),pt(t,u1,PIANO+1.12),pt(t,u1,PIANO+0.55))
		s=t
	if vetro:
		# le costole d'acciaio ogni 3 m, e i correnti
		var r:=ceilf(s0/3.0)*3.0
		var pr2:=profilo_alto(PIANO+0.8)
		while r<=s1:
			for k in pr2.size()-1:
				var a:Vector2=pr2[k]; var b:Vector2=pr2[k+1]
				var ca:=a*1.0; var cb:=b*1.0
				var ia:=Vector2(a.x*0.965, a.y-0.0-(0.16 if a.y>IMP+0.2 else 0.0)); var ib:=Vector2(b.x*0.965, b.y-(0.16 if b.y>IMP+0.2 else 0.0))
				var w:=0.09
				quad(fer,pt(r-w,ia.x,ia.y),pt(r-w,ib.x,ib.y),pt(r+w,ib.x,ib.y),pt(r+w,ia.x,ia.y))
				quad(fer,pt(r-w,ca.x,ca.y),pt(r-w,cb.x,cb.y),pt(r-w,ib.x,ib.y),pt(r-w,ia.x,ia.y))
				quad(fer,pt(r+w,ia.x,ia.y),pt(r+w,ib.x,ib.y),pt(r+w,cb.x,cb.y),pt(r+w,ca.x,ca.y))
			r+=3.0
		for k in [1,5,8,11,15,17]:
			var a:Vector2=pr2[k]
			s=s0
			while s<s1-0.01:
				var t:=minf(s+1.0,s1)
				quad(fer,pt(s,a.x*0.985,a.y-0.05),pt(s,a.x*0.985,a.y+0.05),pt(t,a.x*0.985,a.y+0.05),pt(t,a.x*0.985,a.y-0.05))
				s=t
	var bl:=1.0 if vetro else 0.0
	mats_sol.append(sm("solido",{"tipo":0,"blu":bl})); fine(mos,mats_sol[-1]); mats_sol.append(sm("solido",{"tipo":1,"blu":bl})); fine(gra,mats_sol[-1]); mats_sol.append(sm("solido",{"tipo":3,"blu":bl})); fine(acq,mats_sol[-1])
	if vetro:
		fine(vet,sm("vetro_tunnel"),false)
		mats_sol.append(sm("solido",{"tipo":2})); fine(fer,mats_sol[-1])

func lampada(s:float,l:float,col:Color,en:float)->void:
	var p:=pt(s,l*(M-0.5),PIANO+3.0)
	if lamp.size()<6: lamp.append(Vector4(p.x,p.y,p.z,en))
	var b:=MeshInstance3D.new(); var sf:=SphereMesh.new(); sf.radius=0.09; sf.height=0.18; sf.radial_segments=12; sf.rings=6; b.mesh=sf
	var m:=StandardMaterial3D.new(); m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color=Color(col.r,col.g,col.b)*0.8; b.material_override=m
	add_child(b); b.position=pt(s,l*(M-0.2),PIANO+3.0)
	for q in mats_sol: q.set_shader_parameter("lamp_col",Vector3(col.r,col.g,col.b))

func luci()->void:
	while lamp.size()<6: lamp.append(Vector4(0,-900,0,0))
	for q in mats_sol: q.set_shader_parameter("lamp",lamp)

func scafo()->void:
	# il ventre della nave: mezza superellisse lungo z, centro x 0, mezza larghezza 25, dal punto piu' basso a -14
	var st:=nuova(); var n:=28; var z:=-130.0
	while z<210.0:
		var z1:=z+10.0
		for k in n:
			var a0:=PI*float(k)/n; var a1:=PI*float(k+1)/n
			var P:=func(a:float,zz:float)->Vector3:
				var pr:=clampf(minf((zz+130.0)/70.0,(210.0-zz)/50.0),0.05,1.0); pr=pow(pr,0.5)
				var cx:=signf(cos(a))*pow(absf(cos(a)),0.55); var sx:=pow(absf(sin(a)),0.62)
				return Vector3(-cx*25.0*pr, 10.0-sx*24.0*(0.6+0.4*pr), zz)
			quad(st,P.call(a0,z),P.call(a1,z),P.call(a1,z1),P.call(a0,z1))
		z=z1
	fine(st,sm("mare_solido",{"lamiere":1.0,"oblo_accesi":1.0,"colore":Color(0.42,0.40,0.38)}),false,"scafo")
	# i pilastri che tengono il tunnel sotto la chiglia
	var pl:=nuova()
	for q in [[30.0,30.0],[27.0,60.0],[33.0,92.0]]:
		tubo(pl,Vector3(q[0],-22.0,q[1]),Vector3(q[0]*0.72,-8.0,q[1]),0.35,8)
	fine(pl,sm("mare_solido",{"colore":Color(0.3,0.3,0.3)}),false)

func tubo(st:SurfaceTool,a:Vector3,b:Vector3,r:float,n:=6)->void:
	var d:=(b-a).normalized(); var x:=d.cross(Vector3.UP if absf(d.y)<0.9 else Vector3.RIGHT).normalized(); var y:=d.cross(x)
	for k in n:
		var a0:=TAU*float(k)/n; var a1:=TAU*float(k+1)/n
		var p0:=(x*cos(a0)+y*sin(a0))*r; var p1:=(x*cos(a1)+y*sin(a1))*r
		quad(st,a+p0,a+p1,b+p1,b+p0)

func ancora(perno:Vector3,ang:float)->void:
	var st:=nuova(); var L:=13.0
	var giu:=Vector3(sin(ang),-cos(ang),0.0); var lato:=Vector3(cos(ang),sin(ang),0.0)
	var i:=0
	var d:=0.0
	while d<L:
		var a:=perno+giu*d; var b:=perno+giu*(d+0.62)
		var tr:=Vector3(0,0,1) if i%2==0 else lato
		for w in [-0.13,0.13]: tubo(st,a+tr*w,b+tr*w,0.055,5)
		tubo(st,a-tr*0.13,a+tr*0.13,0.055,5); tubo(st,b-tr*0.13,b+tr*0.13,0.055,5)
		d+=0.52; i+=1
	var o:=perno+giu*L
	tubo(st,o,o+giu*3.4,0.19,8)                                     # il fusto
	tubo(st,o+giu*0.35-Vector3(0,0,1.25),o+giu*0.35+Vector3(0,0,1.25),0.13,8)   # il ceppo
	var f:=o+giu*3.4; var prev:=f
	for l in [-1.0,1.0]:
		prev=f
		for k in range(1,7):
			var a:=float(k)/6.0*1.15
			var q:=f+lato*l*sin(a)*1.9-giu*(1.0-cos(a))*1.9
			tubo(st,prev,q,0.20-0.018*k,8); prev=q
		quad(st,prev+Vector3(0,0,0.42),prev-Vector3(0,0,0.42),prev-giu*0.75+lato*l*0.12,prev-giu*0.75+lato*l*0.12)
	fine(st,sm("mare_solido",{"colore":Color(0.34,0.24,0.17),"densita":0.8}),false,"ancora")

func lei(pos:Vector3,verso:Vector3,scala:=1.0)->void:
	var n:=Node3D.new(); add_child(n); n.position=pos; n.basis=Basis.looking_at(verso,Vector3.UP); n.scale=Vector3.ONE*scala
	var mr:=sm("lei_finta",{"forza":0.55}); var mv:=sm("lei_finta",{"colore":Color(0.42,0.36,0.75),"forza":0.16})
	var cam_m:=SphereMesh.new(); cam_m.radius=1.05; cam_m.height=1.5; cam_m.is_hemisphere=true
	var b:=MeshInstance3D.new(); b.mesh=cam_m; b.material_override=mr; b.position.y=1.7; n.add_child(b)
	var bu:=MeshInstance3D.new(); var cy:=CylinderMesh.new(); cy.top_radius=0.20; cy.bottom_radius=0.30; cy.height=1.3; bu.mesh=cy; bu.material_override=mv; bu.position.y=3.0; n.add_child(bu)
	var te:=MeshInstance3D.new(); var ts:=SphereMesh.new(); ts.radius=0.42; ts.height=0.9; te.mesh=ts; te.material_override=mv; te.position=Vector3(0,4.0,-0.05); n.add_child(te)
	var oc:=MeshInstance3D.new(); var os:=SphereMesh.new(); os.radius=0.26; os.height=0.52; oc.mesh=os; var om:=StandardMaterial3D.new(); om.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; om.albedo_color=Color(0.9,0.55,0.68); oc.material_override=om; oc.position=Vector3(0,4.02,-0.28); n.add_child(oc)
	var st:=nuova(); var rng:=RandomNumberGenerator.new(); rng.seed=7
	for k in 16:
		var a:=TAU*k/16.0; var p:=Vector3(cos(a)*0.85,1.75,sin(a)*0.85); var v:=Vector3(cos(a)*0.25,-1.0,sin(a)*0.25+0.55)
		var tan:=Vector3(-sin(a),0,cos(a))
		for j in 12:
			var q:=p+v.normalized()*0.42+tan*sin(j*0.9+k)*0.10
			var w0:=0.10*(1.0-j/13.0); var w1:=0.10*(1.0-(j+1)/13.0)
			quad(st,p-tan*w0,p+tan*w0,q+tan*w1,q-tan*w1); p=q; v+=Vector3(0,-0.10,0.16)
	var ca:=nuova()
	for k in 18:
		var a:=TAU*k/18.0; var p:=Vector3(cos(a)*0.36,4.25,sin(a)*0.36+0.05); var v:=Vector3(cos(a)*0.5,0.35,sin(a)*0.5+0.7); var tan:=Vector3(-sin(a),0,cos(a))
		for j in 7:
			var q:=p+v.normalized()*0.17; quad(ca,p-tan*0.07,p+tan*0.07,q+tan*0.06,q-tan*0.06); p=q; v+=Vector3(0,-0.12,0.05)
	for s2 in [[st,mr],[ca,sm("lei_finta",{"colore":Color(0.95,0.72,0.75),"forza":0.30})]]:
		var mi:=MeshInstance3D.new(); mi.mesh=(s2[0] as SurfaceTool).commit(); mi.material_override=s2[1]; mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(mi)
	for l in [-1.0,1.0]:
		var br:=nuova(); tubo(br,Vector3(l*0.28,3.5,0),Vector3(l*0.75,3.15,-0.35),0.06); tubo(br,Vector3(l*0.75,3.15,-0.35),Vector3(l*0.55,3.55,-0.95),0.05)
		var mb:=MeshInstance3D.new(); mb.mesh=br.commit(); mb.material_override=mv; n.add_child(mb)

func neve(centro:Vector3)->void:
	var mm:=MultiMesh.new(); mm.transform_format=MultiMesh.TRANSFORM_3D; mm.use_colors=true
	var q:=QuadMesh.new(); q.size=Vector2(0.035,0.035)
	var m:=StandardMaterial3D.new(); m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED; m.vertex_color_use_as_albedo=true; m.disable_fog=true
	q.material=m; mm.mesh=q; mm.instance_count=2600
	var r:=RandomNumberGenerator.new(); r.seed=3
	for i in mm.instance_count:
		var p:=Vector3(r.randf_range(-26,26),r.randf_range(-9,13),r.randf_range(-26,26))
		mm.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*r.randf_range(0.5,1.6)),centro+p))
		var b:=r.randf_range(0.03,0.16); mm.set_instance_color(i,Color(b*0.6,b*0.95,b))
	var mi:=MultiMeshInstance3D.new(); mi.multimesh=mm; mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.name="neve"; add_child(mi)

func campana(c:Vector3)->void:
	# la stazione: una campana di vetro e costole con la luce calda dentro
	var fe:=nuova(); var R:=4.4
	for k in 10:
		var a:=TAU*k/10.0; var prev:=c+Vector3(cos(a)*R,0,sin(a)*R)
		for j in range(1,9):
			var e:=float(j)/8.0*PI*0.5
			var q:=c+Vector3(cos(a)*R*cos(e),1.6+sin(e)*3.6,sin(a)*R*cos(e))
			tubo(fe,prev,q,0.09,5); prev=q
	for h in [0.0,1.6]:
		for k in 24:
			tubo(fe,c+Vector3(cos(TAU*k/24.0)*R,h,sin(TAU*k/24.0)*R),c+Vector3(cos(TAU*(k+1)/24.0)*R,h,sin(TAU*(k+1)/24.0)*R),0.12,5)
	fine(fe,sm("mare_solido",{"colore":Color(0.3,0.26,0.2),"densita":0.7}),false)
	var g:=MeshInstance3D.new(); var sf:=SphereMesh.new(); sf.radius=R*0.98; sf.height=8.2; g.mesh=sf; g.position=c+Vector3(0,1.4,0)
	var m:=ShaderMaterial.new(); var sh:=Shader.new()
	sh.code="shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, fog_disabled, cull_back;\nvarying vec3 wp; void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}\nvoid fragment(){ float f=clamp(dot(NORMAL,VIEW),0.0,1.0); float d=length(wp-CAMERA_POSITION_WORLD); ALBEDO=vec3(1.0,0.60,0.25)*(0.10+0.55*pow(f,1.5))*exp(-d*0.045); }"
	m.shader=sh; g.material_override=m; g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
	var ba:=MeshInstance3D.new(); var cy:=CylinderMesh.new(); cy.top_radius=R+0.2; cy.bottom_radius=R-0.6; cy.height=0.9; ba.mesh=cy; ba.position=c-Vector3(0,0.45,0); ba.material_override=sm("mare_solido",{"colore":Color(0.25,0.25,0.25)}); add_child(ba)

func occhio(centro:Vector3,verso:Vector3,largo:float,alto:float)->void:
	# una calotta bassa, cosi' si gira intorno a chi guarda
	var st:=nuova(); var nx:=24; var ny:=12; var b:=Basis.looking_at(-verso,Vector3.UP)
	var P:=func(i:int,j:int)->Vector3:
		var x:=(float(i)/nx-0.5)*2.0; var y:=(float(j)/ny-0.5)*2.0
		return centro+b*Vector3(x*largo*0.5,y*alto*0.5,(x*x*0.9+y*y*0.35)*7.0)
	for i in nx:
		for j in ny:
			var q:=[[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]
			for e in q:
				st.set_uv(Vector2(float(e[0])/nx,1.0-float(e[1])/ny)); st.set_normal(verso); st.add_vertex(P.call(e[0],e[1]))
	occhio_mat=sm("occhio_mare"); fine(st,occhio_mat,false,"occhio")

func sonda(_s:float,_l:float)->void:
	pass

func rosa(p:Vector3,f:float)->void:
	for q in mats_sol: q.set_shader_parameter("rosa",Vector4(p.x,p.y,p.z,f))

func lampo(v:float)->void:
	for m in mats_lampo: m.set_shader_parameter("lampo",v)

func _ready()->void:
	asse=JSON.parse_string(FileAccess.get_file_as_string("res://strada.json"))["asse"]
	var env:=Environment.new(); env.background_mode=Environment.BG_COLOR; env.background_color=Color.BLACK
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color=Color(0.05,0.06,0.08); env.ambient_light_energy=0.12
	env.tonemap_mode=Environment.TONE_MAPPER_AGX; env.tonemap_exposure=1.4
	env.glow_enabled=true; env.glow_intensity=0.55; env.glow_bloom=0.04; env.glow_hdr_threshold=0.9
	var we:=WorldEnvironment.new(); we.environment=env; add_child(we)
	cam=Camera3D.new(); cam.fov=75.0; cam.far=400.0; cam.near=0.05; add_child(cam); cam.make_current()
	var cu:=MeshInstance3D.new(); var sf:=SphereMesh.new(); sf.radius=300; sf.height=600; cu.mesh=sf; cu.material_override=sm("mare_cupola"); cu.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; cu.name="cupola"; add_child(cu)
	var quale:=OS.get_environment("SCENA")
	match quale:
		"v1": await _v1()
		"v3": await _v3()
		"v4": await _v4()
		"st": await _st()
	get_tree().quit()

func scatta(nome:String,pos:Vector3,mira:Vector3,fov:=75.0)->void:
	cam.fov=fov; cam.look_at_from_position(pos,mira,Vector3.UP)
	(get_node("cupola") as Node3D).position=pos
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im:=get_viewport().get_texture().get_image(); im.save_jpg("res://"+nome+".jpg",0.92)
	print("fatto ",nome," ",Time.get_ticks_msec())

func seg(t:String)->void:
	print(t," ",Time.get_ticks_msec())

func _v1()->void:
	seg("v1")
	tunnel(24.0,34.0,false); seg("a"); tunnel(34.0,74.0,true); seg("b"); tunnel(74.0,96.0,false); seg("c")
	scafo(); seg("scafo"); neve(pt(48.0,0,-26)); seg("neve"); sonda(52.0,34.0)
	for q in [[39.0,1.0],[48.0,-1.0],[57.0,1.0],[66.0,-1.0],[84.0,1.0]]: lampada(q[0],q[1],Color(1.0,0.76,0.5),0.32)
	lei(pt(51.5,10.6,-29.6),(at(51.5)[1]*0.9-at(51.5)[2]*0.45).normalized())
	var a:=pt(40.0,-4.7,PIANO+1.62); var b:=pt(56.0,6.0,-26.6)
	luci(); seg("luci")
	await scatta("v1_calma",a,b); lampo(1.0); await scatta("v1_lampo",a,b); lampo(0.0)
	await scatta("v1_su",pt(44.0,-4.6,PIANO+1.62),pt(53.0,7.0,-20.0),85.0)

func _v3()->void:
	tunnel(404.0,470.0,true,Vector2(425.0,437.0)); neve(pt(431.0,-14,-27)); sonda(414.0,18.0)
	for q in [[408.0,1.0],[420.0,-1.0],[444.0,1.0],[456.0,-1.0]]: lampada(q[0],q[1],Color(0.32,0.48,1.0),0.6)
	var d:Vector3=at(432.5)[1]; var fuori:Vector3=-at(432.5)[2]
	var c:=pt(433.5,-M-27.0,-27.2); occhio(c,-fuori,64.0,34.0)
	lei(pt(434.6,-M-10.0,-29.6),(d*0.6-fuori*0.2).normalized(),1.0)
	luci()
	var a:=pt(428.6,-M-0.62,PIANO+0.98); var b:=pt(434.4,-M-6.0,PIANO+0.95)
	await scatta("v3_fessura_chiusa",a,b)
	occhio_mat.set_shader_parameter("apre",0.35); rosa(c,0.5); await scatta("v3_fessura_meta",a,b)
	occhio_mat.set_shader_parameter("apre",1.0); rosa(c,1.6); await scatta("v3_fessura_aperta",a,b)
	await scatta("v3_dal_canale",pt(423.0,1.2,ACQUA+1.25),pt(434.0,-9.0,-27.0),80.0)

func _v4()->void:
	tunnel(470.0,484.0,false); tunnel(484.0,508.0,true); tunnel(508.0,530.0,false)
	neve(pt(497.0,8,-27)); sonda(496.0,20.0)
	for q in [[480.0,1.0],[489.0,-1.0],[507.0,-1.0],[518.0,1.0]]: lampada(q[0],q[1],Color(1.0,0.76,0.5),0.32)
	luci()
	var a:=pt(486.5,-4.7,PIANO+1.62); var b:=pt(499.0,6.0,-27.2)
	ancora(Vector3(-40.0,-12.0,77.5),-0.12); await scatta("v4_ancora_lontana",a,b)
	(get_node("ancora") as Node).free(); ancora(Vector3(-40.0,-12.0,77.5),-0.50); lampo(0.7); await scatta("v4_ancora_vicina",a,b)

func _st()->void:
	tunnel(172.0,204.0,true); tunnel(204.0,222.0,false); neve(pt(196.0,-10,-27)); sonda(188.0,30.0)
	for q in [[178.0,1.0],[187.0,-1.0],[196.0,1.0]]: lampada(q[0],q[1],Color(1.0,0.76,0.5),0.32)
	luci(); campana(Vector3(-8.6,PIANO,60.0)); lei(Vector3(-14.8,-29.4,64.5),Vector3(0.75,0,-0.65).normalized())
	await scatta("st_da_ramo2",pt(181.0,4.6,PIANO+1.62),Vector3(-7.0,-27.6,62.0),70.0)
