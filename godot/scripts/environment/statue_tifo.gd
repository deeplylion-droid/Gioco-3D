class_name StatueTifo
extends Node
## Le statue fanno il tifo per lei (visione «bambini e squalo», intervento 7). Prima del blackout il bagnino di vetroresina ha il pollice
## in su. Al buio il pollice è in giù: il polso spezzato, un po' di polvere bianca sul piedistallo. E le tre statue non guardano
## più dove guardavano: si voltano verso l'acqua in cui sta lei, al massimo di [constant GIRO_MAX] gradi, in mezzo secondo e solo
## quando non le vedi da più di un secondo: alle tue spalle senti scricchiolare. Mai un passo, mai un piedistallo vuoto.
## Figlio di MascotteSala. Com'era prima: [member voltate] = false e [member pollice] = false.

const GIU := "res://assets/models/mascotte/statua_squalo_A_giu.glb"
const GIRO_MAX := 35.0
const DURATA := 0.5
const NON_VISTA := 1.2
## Si muovono solo se cambia di almeno tanti gradi, e non più spesso di tanti secondi l'una.
const SOGLIA := 9.0
const PAUSA := 7.0

@export var voltate := true
@export var pollice := true
## Dove guardano (nel mondo); vuoto: la luce di lei (AcquaDiLei.punto_luce) quando c'è.
var verso := Callable()

var _statue: Array = []       # [Node3D, giro di partenza, da quanto non è vista, quando può rimuoversi, tween]
var _su: Array[MeshInstance3D] = []
var _giu: Node3D
var _polvere: MeshInstance3D
var _t := 0.0


func _ready() -> void:
	var m := get_parent()
	for n in [^"StatuaSqualo", ^"StatuaPolpoA", ^"StatuaPolpoB"]:
		var s := m.get_node_or_null(n) as Node3D
		if s:
			_statue.append([s, s.rotation.y, 0.0, 0.0, null])
	var sq := m.get_node_or_null(^"StatuaSqualo") as Node3D
	if sq and pollice:
		_pollice(sq)
	GameState.luci_cambiate.connect(func(_f): _aggiorna())
	_aggiorna()


func _pollice(sq: Node3D) -> void:
	for mi: MeshInstance3D in sq.find_children("*", "MeshInstance3D", true, false):
		_su.append(mi)
	if _su.is_empty():
		return
	_giu = (load(GIU) as PackedScene).instantiate() as Node3D
	_giu.name = "PolliceGiu"
	var pelle := _su[0].get_active_material(0)
	for mi: MeshInstance3D in _giu.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			if sm == null or not sm.resource_name.begins_with("vetroresina"):
				mi.set_surface_override_material(i, pelle)
	sq.add_child(_giu)
	# la polvere bianca sul piedistallo, sotto il polso: un velo a chiazze
	_polvere = MeshInstance3D.new()
	_polvere.name = "PolvereVetroresina"
	var q := QuadMesh.new()
	q.size = Vector2(0.24, 0.20)
	q.orientation = PlaneMesh.FACE_Y
	_polvere.mesh = q
	var im := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 1500:
		var p := Vector2(r.randfn(32.0, 9.0), r.randfn(32.0, 9.0))
		if p.x > 1 and p.y > 1 and p.x < 62 and p.y < 62:
			var c := im.get_pixelv(Vector2i(p))
			im.set_pixelv(Vector2i(p), Color(0.82, 0.80, 0.74, minf(1.0, c.a + r.randf_range(0.15, 0.6))))
	im.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(im)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	_polvere.material_override = mat
	_polvere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sq.add_child(_polvere)
	_polvere.position = Vector3(-0.40, _alto_del_piedistallo(sq, Vector2(-0.40, 0.30)) + 0.003, 0.30)


## Quanto è alto il piedistallo sotto [param p] (x, z della statua): la superficie più alta rivolta in su sotto i 35 cm.
func _alto_del_piedistallo(sq: Node3D, p: Vector2) -> float:
	var y := 0.0
	for mi in _su:
		var a := sq.global_transform.affine_inverse() * mi.global_transform
		for v: Vector3 in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var q := a * v
			if q.y < 0.35 and Vector2(q.x, q.z).distance_to(p) < 0.10:
				y = maxf(y, q.y)
	return y


func _aggiorna() -> void:
	var buio := GameState.luci == GameState.Luci.BLACKOUT
	if _giu:
		_giu.visible = buio
		_polvere.visible = buio
		for mi in _su:
			mi.visible = not buio
	set_process(voltate)
	if not buio:
		for s in _statue:
			(s[0] as Node3D).rotation.y = s[1]


func _dove_sta_lei() -> Vector3:
	if verso.is_valid():
		return verso.call()
	var a := AcquaDiLei.chi_la_usa()
	return a.punto_luce if a and a.punto_luce != Vector3.ZERO else Vector3.INF


func _process(delta: float) -> void:
	if GameState.luci != GameState.Luci.BLACKOUT:
		return
	_t += delta
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var lei := _dove_sta_lei()
	for s in _statue:
		var st := s[0] as Node3D
		s[2] = 0.0 if in_vista(st, cam) else float(s[2]) + delta
		if lei == Vector3.INF or float(s[2]) < NON_VISTA or _t < float(s[3]):
			continue
		var d := lei - st.global_position
		var voluto := float(s[1]) + clampf(angle_difference(float(s[1]), atan2(d.x, d.z)), -deg_to_rad(GIRO_MAX), deg_to_rad(GIRO_MAX))
		if absf(angle_difference(st.rotation.y, voluto)) < deg_to_rad(SOGLIA):
			continue
		s[3] = _t + PAUSA
		var tw := create_tween()
		tw.tween_property(st, ^"rotation:y", voluto, DURATA).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var a := get_node_or_null(^"/root/Audio")
		if a:
			a.call(&"suona", &"vetroresina", st.global_position + Vector3.UP * 1.2)
		return      # (una alla volta)


## Se la statua è nell'inquadratura (un cilindro largo 80 cm e alto 2,3 m), anche dietro un vetro o un muro: nel dubbio non si muove.
static func in_vista(st: Node3D, cam: Camera3D) -> bool:
	if cam.global_position.distance_to(st.global_position) < 2.5:
		return true
	for y: float in [0.1, 1.2, 2.3]:
		for l: float in [-0.8, 0.0, 0.8]:
			if cam.is_position_in_frustum(st.global_position + Vector3.UP * y + cam.global_basis.x * l):
				return true
	return false
