extends Node3D
## Le figure dei semi DENTRO il set vero dello spot (la sala della 0.6.1): prendono la sua luce e fanno ombra.
## - la festa: sei cappellini di spalle sul gradone del monumento, davanti a Jilly, e in mezzo una sedia da adulto, vuota
##   ([member settima]: occupata);
## - il guasto: gli stessi, voltati verso di te;
## - il bagnino: a bordo piscina, preme tre volte sul petto di un manichino da soccorso.

const POSTI := 7
const SEDIA := 4
const TUTE := {0: "crema", 2: "rosso", 3: "verde", 4: "viola", 5: "blu"}
const CONI := [Color(0.80, 0.62, 0.18), Color(0.78, 0.38, 0.54), Color(0.26, 0.56, 0.60), Color(0.80, 0.46, 0.18), Color(0.48, 0.64, 0.30), Color(0.80, 0.76, 0.70), Color(0.74, 0.24, 0.22)]
## Il centro del monumento e l'arco su cui stanno (raggio, altezza del gradone): si misura all'avvio.
static var CENTRO := Vector3(0.0, 0.0, 10.0)
static var RAGGIO := 2.52
static var QUOTA := 0.68
static var PASSO := 0.232        # radianti
static var GIRO := -0.10         # il mezzo della fila, dalla parte della camera
## Il bagnino: dove sta il petto del manichino, e quanto è girato.
static var PETTO := Vector3(8.75, 0.0, 3.2)
static var VOLTO := 0.55
static var MANICHINO := Vector3(-0.10, 0.12, -0.02)
const BAGNINO_DA := 2.62

var settima := false
var bagnino := false
var _bimbi: Array[Node3D] = []
var _coni: Array[Node3D] = []
var _giri: Array[float] = []
var _seduto: Node3D
var _girevole: Node3D
var _squalo: Node3D
var _anim: AnimationPlayer


func _ready() -> void:
	if bagnino:
		_soccorso()
	else:
		_festa()


## La pedana della festa: un settore d'anello contro il monumento, col tappeto rosso, da terra a [member QUOTA].
func _pedana() -> void:
	var da := GIRO - 4.0 * PASSO
	var a := GIRO + 4.0 * PASSO
	var dentro := 1.93
	var fuori := 2.98
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	var q := func(p: Array, nn: Vector3) -> void:
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(nn)
			st.add_vertex(p[i])
	for i in n:
		var x := lerpf(da, a, float(i) / n)
		var y := lerpf(da, a, float(i + 1) / n)
		var u := Vector3(sin(x), 0, cos(x))
		var v := Vector3(sin(y), 0, cos(y))
		var su := Vector3.UP * QUOTA
		q.call([u * dentro + su, v * dentro + su, v * fuori + su, u * fuori + su], Vector3.UP)
		q.call([u * fuori + su, v * fuori + su, v * fuori, u * fuori], (u + v).normalized())
	for x in [da, a]:
		var u := Vector3(sin(x), 0, cos(x))
		var su := Vector3.UP * QUOTA
		q.call([u * dentro + su, u * fuori + su, u * fuori, u * dentro], u.cross(Vector3.UP) * (1.0 if x == da else -1.0))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.33, 0.055, 0.065)
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	add_child(mi)
	mi.position = CENTRO


func _festa() -> void:
	_pedana()
	var k := 0
	for i in POSTI:
		var a := GIRO + (i - (POSTI - 1) * 0.5) * PASSO
		var dove := CENTRO + Vector3(sin(a), 0.0, cos(a)) * RAGGIO + Vector3.UP * QUOTA
		if i == SEDIA:
			_sedia(dove, a)
			continue
		_bimbo(k, dove, a)
		k += 1


func _bimbo(k: int, dove: Vector3, a: float) -> void:
	var agnello := k == 1
	var b := (load("res://assets/models/bambini/bambino_%s_calmo.glb" % ("agnello" if agnello else "cubo")) as PackedScene).instantiate() as Node3D
	add_child(b)
	b.position = dove
	b.rotation.y = a + PI + 0.12 * sin(k * 2.7)
	b.scale = Vector3.ONE * [1.0, 0.96, 1.05, 0.93, 1.02, 0.90][k]
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s) as BaseMaterial3D
			if m == null:
				continue
			m = m.duplicate() as BaseMaterial3D
			if TUTE.has(k) and m.albedo_texture:
				m.albedo_texture = load("res://assets/spotset/tuta_%s.jpg" % TUTE[k])
			elif m.albedo_texture:
				m.albedo_texture = load("res://assets/spotset/agnello_pulito.jpg")
			m.albedo_color = Color(0.92, 0.90, 0.87)
			m.emission_enabled = false
			m.roughness = maxf(m.roughness, 0.85)
			mi.set_surface_override_material(s, m)
	var ap := b.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var clip := &"batte_le_zampe" if agnello else &"fermo_vivo"
	if ap and ap.has_animation(clip):
		ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		ap.play(clip)
		ap.seek(0.37 * k, true)
	var sk := b.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var at := BoneAttachment3D.new()
	at.bone_name = "head_end" if sk.find_bone("head_end") >= 0 else "Head"
	sk.add_child(at)
	var c := _cono(CONI[k])
	add_child(c)
	c.set_meta(&"testa", at)
	_bimbi.append(b)
	_coni.append(c)
	_giri.append(b.rotation.y)


func _cono(colore: Color) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.006
	cm.bottom_radius = 0.085
	cm.height = 0.23
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.roughness = 0.75
	mi.material_override = m
	n.add_child(mi)
	for h in 2:
		var st := MeshInstance3D.new()
		var t := CylinderMesh.new()
		t.top_radius = [0.060, 0.034][h] + 0.001
		t.bottom_radius = t.top_radius + 0.010
		t.height = 0.028
		st.mesh = t
		st.position.y = [-0.045, 0.028][h]
		var mb := StandardMaterial3D.new()
		mb.albedo_color = Color(0.76, 0.74, 0.68)
		mb.roughness = 0.8
		st.material_override = mb
		n.add_child(st)
	var p := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.024
	s.height = 0.048
	p.mesh = s
	p.position.y = 0.12
	p.material_override = m
	n.add_child(p)
	return n


func _sedia(dove: Vector3, a: float) -> void:
	var g := (load("res://assets/infermeria/sedia_A.glb") as PackedScene).instantiate() as Node3D
	add_child(g)
	var alto := 0.01
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		alto = maxf(alto, (mi.transform * mi.get_aabb()).end.y)
	g.scale = Vector3.ONE * (0.98 / alto)
	g.position = dove
	g.rotation.y = a + PI
	_girevole = g
	if not settima:
		return
	# qualcuno l'ha riempita: giubbotto arancione, zaino, un cappellino troppo piccolo. Dentro il cappuccio non c'è niente.
	var o := MeshInstance3D.new()
	o.mesh = load("res://assets/spotset/seduto.res")
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.86, 0.82, 0.80)
	m.roughness = 0.6
	o.material_override = m
	_seduto = Node3D.new()
	add_child(_seduto)
	_seduto.position = dove + Vector3.UP * 0.20 - Vector3(sin(a), 0.0, cos(a)) * 0.17     # sul cuscino, e lo zaino fuori dallo schienale
	_seduto.rotation.y = a
	_seduto.add_child(o)
	var c := _cono(CONI[6])
	_seduto.add_child(c)
	# in cima al cappuccio vero
	var cima := Vector3.ZERO
	for v: Vector3 in (o.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		if v.y > cima.y:
			cima = v
	c.position = cima + Vector3(0.0, 0.07, 0.0)
	c.rotation.z = 0.16


func _soccorso() -> void:
	var perno := Node3D.new()
	add_child(perno)
	perno.position = PETTO
	perno.rotation.y = VOLTO
	_squalo = (load("res://assets/spotset/squalo.glb") as PackedScene).instantiate() as Node3D
	perno.add_child(_squalo)
	_anim = _squalo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_anim.play(&"risveglio")
	for mi: MeshInstance3D in _squalo.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var c := mi.get_active_material(i) as BaseMaterial3D
			if c and c.albedo_texture and c.albedo_texture.resource_path.contains("colore"):
				c = c.duplicate() as BaseMaterial3D
				c.albedo_texture = load("res://assets/spotset/costume_pulito.jpg")
				mi.set_surface_override_material(i, c)
	# il manichino sotto la sua mano: dove preme a 2,82 (la testa dalla parte opposta allo squalo)
	_anim.seek(2.92, true)
	var sk := _squalo.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var posti := {}
	for nome in ["mano.L", "mano.R", "testa", "radice", "bocca"]:
		var i := sk.find_bone(nome)
		if i >= 0:
			posti[nome] = perno.to_local(sk.global_transform * sk.get_bone_global_pose(i).origin)
	print("SET ossa ", posti)
	var mano: Vector3 = posti.get("mano.L", Vector3(0, 0, 1.2))
	_squalo.position = Vector3(-mano.x, 0.0, -mano.z)
	var man := (load("res://assets/spotset/manichino.glb") as PackedScene).instantiate() as Node3D
	perno.add_child(man)
	man.rotation.y = PI          # la testa (−Z nel glb) verso +Z
	man.scale = Vector3.ONE * 1.22
	man.position = MANICHINO
	# il materassino da palestra sotto la tavola
	var mat := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.86, MANICHINO.y, 1.46)
	mat.mesh = bm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.10, 0.30, 0.36)
	mm.roughness = 0.8
	mat.material_override = mm
	perno.add_child(mat)
	mat.position = Vector3(MANICHINO.x, MANICHINO.y * 0.5, MANICHINO.z + 0.09 * 1.22)


## La chiama la regia a ogni fotogramma, coi secondi dello spot.
func a_tempo(t: float) -> void:
	if bagnino:
		_anim.seek(BAGNINO_DA + maxf(t - 16.6, 0.0), true)
		return
	if voltati and not has_meta(&"girato"):     # la sedia è girevole: si volta anche lei, vuota o no
		set_meta(&"girato", true)
		_girevole.rotation.y += PI - 0.25
		if _seduto:
			_seduto.rotation.y += PI - 0.25
			var verso := (_seduto.position - CENTRO) * Vector3(1, 0, 1)
			_seduto.position += verso.normalized() * 0.23
	for i in _bimbi.size():
		_bimbi[i].rotation.y = _giri[i] + (PI + 0.10 * sin(i * 2.0) if voltati else 0.0)
		var a := _coni[i].get_meta(&"testa") as Node3D
		_coni[i].global_transform = Transform3D(Basis.from_euler(Vector3(0.0, 0.0, 0.10 * sin(i * 2.1))), a.global_position + Vector3(0.0, 0.055, 0.0))


var voltati := false
