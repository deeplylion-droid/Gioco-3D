class_name PalmoOblo
extends Node3D
## Palmo contro palmo (documento mani, sezione 4). Sta sotto un ObloLei: lei è lì col palmo sul vetro, sul mirino compare
## la mano. Se premi E la tua sinistra si posa sul vetro; il segno si accende e la sua luce passa di là. La sua mano ha
## addosso il tuo guanto.
## Se non premi, dopo qualche secondo lei se ne va come sempre.
## Uso: PalmoOblo.metti(oblo) dopo averlo aggiunto al livello.

## Indietro: false = l'oblò di prima (lei si stacca quando ti avvicini).
static var attivo := true

const GUANTO := "res://assets/models/corpo/guanto_strappato.glb"
## Per quanto aspetta la tua mano prima di andarsene (s).
const ATTESA := 7.0
const DITA: Array[StringName] = [&"pollice", &"indice", &"medio", &"anulare", &"mignolo"]
## Quando tocca il vetro con ogni dito (s dall'inizio): indice, medio, anulare.
const TOC := {2.80: 1, 3.25: 2, 3.70: 3}

signal toccata
signal finita

var oblo: ObloLei
var in_scena := false
var t := 0.0

var _vicino0 := 1.6
var _usa: Interactable
var _atteso := 0.0
var _gia := false
var _guanto: MeshInstance3D
var _dita: DitaLei
var _vetro: MeshInstance3D
var _mat: ShaderMaterial
var _punto := Vector3.ZERO
var _su := Vector3.UP
var _dove0 := Vector3.ZERO
var _corpo: Corpo
var _luce: OmniLight3D
var _fatti := {}
var _via_t := 0.0
var _lascia := false
var _impronta := 0.0


static func metti(o: ObloLei) -> PalmoOblo:
	if not attivo or o == null:
		return null
	var n := PalmoOblo.new()
	n.name = "PalmoControPalmo"
	n.oblo = o
	o.add_child(n)
	return n


func _ready() -> void:
	process_priority = 70
	_vicino0 = oblo.vicino
	# non si stacca più quando ti avvicini: decidi tu
	oblo.vicino = 0.0
	_usa = Interactable.new()
	_usa.name = "PosaLaMano"
	_usa.prompt = "Posa la mano"
	_usa.gesto = &"nessuno"
	_usa.enabled = false
	var cs := CollisionShape3D.new()
	var f := CylinderShape3D.new()
	f.radius = oblo.raggio_vetro
	f.height = 0.06
	cs.shape = f
	cs.rotation_degrees.x = 90.0
	_usa.add_child(cs)
	# (un filo davanti alla faccia del muro: il corpo dell'oblò ferma il raggio)
	_usa.position.z = 0.04
	add_child(_usa)
	_usa.interacted.connect(func(_b: Node) -> void: comincia())
	_vetro = MeshInstance3D.new()
	_vetro.name = "Impronte"
	var q := QuadMesh.new()
	q.size = Vector2.ONE * oblo.raggio_vetro * 2.0
	_vetro.mesh = q
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/corpo/vetro_impronta.gdshader")
	_mat.set_shader_parameter(&"lato", q.size)
	_mat.set_shader_parameter(&"raggio_vetro", oblo.raggio_vetro)
	_vetro.material_override = _mat
	_vetro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vetro.position.z = _z_vetro() + 0.0015
	_vetro.visible = false
	add_child(_vetro)


## La faccia del vetro dalla parte del corridoio, nello spazio dell'oblò.
func _z_vetro() -> float:
	return -oblo.spessore_muro + 0.03


func _scheletro_lei() -> Skeleton3D:
	if oblo.lei == null or oblo.lei.lei == null:
		return null
	for s in oblo.lei.lei.find_children("*", "Skeleton3D", true, false):
		if (s as Skeleton3D).find_bone("mano.R") >= 0:
			return s as Skeleton3D
	return null


## Il guanto addosso a lei, con le sue ossa. Una volta sola, appena il suo modello c'è (l'oblò la prepara prima).
static func metti_guanto(sk: Skeleton3D) -> MeshInstance3D:
	if sk == null or not ResourceLoader.exists(GUANTO):
		return null
	var gia := sk.get_node_or_null(^"GuantoLei") as MeshInstance3D
	if gia:
		return gia
	var s := (load(GUANTO) as PackedScene).instantiate()
	var mi := s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var g := MeshInstance3D.new()
	g.name = "GuantoLei"
	g.mesh = mi.mesh
	g.skin = mi.skin
	g.material_override = materiale_guanto()
	sk.add_child(g)
	g.skeleton = g.get_path_to(sk)
	s.free()
	return g


static func materiale_guanto() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.62
	m.metallic_specular = 0.35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.normal_enabled = true
	m.normal_texture = load("res://assets/models/corpo/trama.png")
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 24.0
	m.normal_scale = 0.8
	return m


func _process(dt: float) -> void:
	if not is_instance_valid(oblo) or oblo.stato == ObloLei.Stato.FINITA:
		_usa.enabled = false
		if in_scena:
			_finisci()
		return
	if _guanto == null and oblo.lei != null:
		var sk := _scheletro_lei()
		if sk:
			_guanto = metti_guanto(sk)
			_dita = DitaLei.new()
			sk.add_child(_dita)
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		return
	if in_scena:
		_scena(dt, p)
		return
	var c_e := oblo.stato in [ObloLei.Stato.PRONTA, ObloLei.Stato.VISTA]
	var d := p.camera.global_position.distance_to(oblo.global_position)
	_usa.enabled = c_e and not _gia and d < 2.6
	if c_e and not _gia and d < maxf(_vicino0, 1.9):
		# ti aspetta; poi, se non vuoi, se ne va
		_atteso += dt
		if _atteso > ATTESA:
			_gia = true
			oblo.via()


## Comincia (la chiama il tasto; nei test si può chiamare diretta).
func comincia() -> void:
	var p := GameState.player
	_corpo = Corpo.di(p)
	var sk := _scheletro_lei()
	if in_scena or _gia or _corpo == null or sk == null:
		return
	in_scena = true
	_gia = true
	t = 0.0
	_fatti.clear()
	_usa.enabled = false
	# dov'è il suo palmo, nello spazio dell'oblò
	var inv := global_transform.affine_inverse()
	var polso := inv * _osso(sk, "mano.R")
	var nocca := inv * _osso(sk, "medio_1.R")
	var punta := inv * _osso(sk, "medio_3.R")
	var palmo := polso.lerp(nocca, 0.62)
	var su := Vector3(punta.x - polso.x, punta.y - polso.y, 0.0).normalized()
	# la tua mano sta dentro la sua, col palmo sul palmo, dove il braccio arriva e dentro il vetro
	var q := Vector2(palmo.x, palmo.y)
	q = q.limit_length(oblo.raggio_vetro - 0.13)
	_punto = Vector3(q.x, q.y, _z_vetro())
	# le dita come le sue, ma un polso non gira più di tanto
	var a := clampf(atan2(-su.x, su.y), deg_to_rad(-32.0), deg_to_rad(32.0))
	_su = Vector3(-sin(a), cos(a), 0.0)
	_dove0 = p.global_position
	_corpo.lancia(Corpo.Lancia.UNA_MANO)
	_corpo.mano(Corpo.SINISTRA).vai(_sul_vetro, &"tesa", 0.42, false, Vector3(0.0, 0.0, 0.05))
	_corpo.segno_vai(0.02, 0.3)
	_luce = OmniLight3D.new()
	_luce.name = "LuceDiLa"
	_luce.light_color = Color(1.0, 0.46, 0.60)
	_luce.omni_range = 1.5
	_luce.omni_attenuation = 1.2
	_luce.light_energy = 0.0
	_luce.shadow_enabled = false
	add_child(_luce)
	_luce.position = _punto + Vector3(-0.06, -0.16, -0.07)
	_vetro.visible = true
	toccata.emit()


static func _osso(sk: Skeleton3D, nome: String) -> Vector3:
	var i := sk.find_bone(nome)
	return sk.global_transform * sk.get_bone_global_pose(i).origin if i >= 0 else sk.global_position


## Il polso della sinistra col palmo sul vetro: il dorso verso di te, le dita in su.
func _sul_vetro() -> Transform3D:
	var n := global_basis.z.normalized()
	var su := (global_basis * _su).normalized()
	var o := global_transform * _punto
	return Transform3D(Corpo.base_mano(su - n * 0.02, n), o + n * 0.0235 - su * 0.072)


func _ora(chiave: String, quando: float) -> bool:
	if t < quando or _fatti.has(chiave):
		return false
	_fatti[chiave] = true
	return true


func _scena(dt: float, p: Player) -> void:
	t += dt
	var sin := _corpo.mano(Corpo.SINISTRA)
	# un passo verso il vetro, per arrivarci col braccio
	if t < 0.5:
		var occhi := global_transform.affine_inverse() * p.global_position
		var avanti := occhi.z - 0.42
		if avanti > 0.02:
			var m := -global_basis.z.normalized() * minf(avanti, 2.4 * dt)
			if not p.test_move(p.global_transform, m):
				p.global_position += m
		_dove0 = p.global_position
	if _ora("posa", 0.36):
		sin.posa(&"aperta")
		_suona(&"palmo_vetro", _punto, -8.0)
		_scrivi_mani()
	var f := smoothstep(0.4, 1.6, t)
	if not _lascia:
		_mat.set_shader_parameter(&"preme", f)
		_mat.set_shader_parameter(&"alone", 0.105 * f + 0.05 * smoothstep(2.0, 9.0, t))
		_mat.set_shader_parameter(&"appanna", f * (0.85 + 0.15 * _corpo.fiato()))
		if t > 0.6 and t < 1.6:
			_scrivi_mani()
	# niente. Poi il segno si accende, dal polso alle dita, e la sua luce passa il vetro
	if _ora("segno", 1.2):
		_corpo.segno_vai(1.15, 0.7)
		_corpo.segno_batti()
	if _ora("secondo", 2.1) or _ora("terzo", 3.5) or _ora("quarto", 5.2):
		_corpo.segno_batti()
	var acceso := smoothstep(1.25, 2.0, t) * (0.0 if _lascia else 1.0)
	_luce.light_energy = move_toward(_luce.light_energy, 0.34 * acceso * (0.88 + 0.12 * sin(t * 5.6)), dt * 1.6)
	# toc: un dito alla volta sul tuo, come si insegna a contare
	for q in TOC:
		var dito: int = TOC[q]
		if _ora("toc%d" % dito, q):
			_suona(&"toc_vetro", _punto_dito(dito), -4.0, 1.0 + 0.06 * (dito - 2))
			_corpo.segno_lampo(1.2, 0.35)
	if _dita:
		# adesso la vedi: si apre, viene dritta sulla tua, e le dita si stendono una dopo l'altra
		if not _lascia:
			_dita.peso = smoothstep(0.9, 2.3, t)
			_dita.disteso = [1.0, 1.0, 1.0, 1.0, 1.0]
		_dita.normale = global_basis.z.normalized()
		_dita.su = (global_basis * _su).normalized()
		_dita.centro = global_transform * (_punto + _su * 0.004 + _su.cross(Vector3.BACK) * 0.052 + Vector3(0.0, 0.0, -0.032 - 0.05 * sin(PI * smoothstep(0.9, 2.3, t))))
		# ogni dito resta staccato dal vetro finché tocca a lui; pollice e mignolo si posano piano
		_dita.gradi[&"pollice"] = 10.0 * (1.0 - smoothstep(2.0, 2.5, t))
		_dita.gradi[&"mignolo"] = 15.0 * (1.0 - smoothstep(3.95, 4.3, t))
		for q in TOC:
			var x: float = t - float(q)
			_dita.gradi[DITA[TOC[q]]] = (15.0 + 7.0 * smoothstep(-0.30, -0.08, x)) * (1.0 - smoothstep(-0.05, 0.0, x))
	# dietro la mano, l'occhio: non guarda te, guarda le mani
	if t > 1.9 and oblo.lei and oblo.lei.lei and oblo.lei.lei.get(&"_bersaglio"):
		var b := oblo.lei.lei.get(&"_bersaglio") as Node3D
		var k := smoothstep(3.9, 4.4, t)
		b.global_position = p.camera.global_position.lerp(global_transform * (_punto + Vector3(0.0, 0.0, 0.05)), k)
	# si va via quando si vuole
	var via := p.global_position.distance_to(_dove0) > 0.30 or (t > 1.0 and (Input.is_action_just_pressed(&"interact") or Input.is_action_pressed(&"spray") or Input.is_action_pressed(&"suck")))
	if not _lascia and (via or not p.input_enabled and t > 0.5):
		_lascia = true
		_via_t = 0.0
		_scrivi_mani()
		sin.lascia(0.45)
		_corpo.lancia(Corpo.Lancia.AUTO)
		_corpo.segno_vai(0.18, 1.5)
		_mat.set_shader_parameter(&"impronta", 1.0)
		_mat.set_shader_parameter(&"preme", 0.0)
	if _lascia:
		_via_t += dt
		_mat.set_shader_parameter(&"appanna", lerpf(1.0, 0.45, smoothstep(0.5, 14.0, _via_t)))
		# lei la tiene lì. Se ti volti, due colpetti
		var cam := p.camera
		var guarda := (-cam.global_basis.z).angle_to(oblo.global_position - cam.global_position)
		if guarda > deg_to_rad(65.0) and _ora("colpetti", 0.0):
			_colpetti()
		if _fatti.has("colpetti") and _via_t > 4.0 and guarda > deg_to_rad(65.0) or cam.global_position.distance_to(oblo.global_position) > 4.5:
			_finisci()


func _colpetti() -> void:
	for i in 2:
		await get_tree().create_timer(0.55 + i * 0.32, false).timeout
		if is_inside_tree():
			_suona(&"toc_vetro", _punto, 0.0, 0.92)


func _finisci() -> void:
	in_scena = false
	_mat.set_shader_parameter(&"impronta_sua", 1.0)
	if _dita:
		_dita.gradi.clear()
		var dd := _dita
		dd.create_tween().tween_property(dd, ^"peso", 0.0, 1.2)
	if _luce:
		_luce.queue_free()
		_luce = null
	if _corpo:
		_corpo.segno_riposo()
		if not _lascia:
			_corpo.mano(Corpo.SINISTRA).lascia(0.4)
			_corpo.lancia(Corpo.Lancia.AUTO)
	if is_instance_valid(oblo):
		oblo.via()
	finita.emit()


func _punto_dito(k: int) -> Vector3:
	return global_transform.affine_inverse() * (_corpo.global_transform * _corpo.braccia[Corpo.SINISTRA].punta(k))


func _suona(nome: StringName, dove: Vector3, volume := 0.0, tono := 1.0) -> void:
	if _corpo:
		_corpo.suona(nome, global_transform * dove, volume, tono)


## Le due mani come capsule sul vetro: 15 falangi e 3 fasce di palmo.
func _scrivi_mani() -> void:
	var inv := global_transform.affine_inverse()
	var b := _corpo.braccia[Corpo.SINISTRA]
	var sm := b.skel
	var a := _capsule(func(n: String) -> Vector3: return inv * (sm.global_transform * sm.get_bone_global_pose(sm.find_bone(n)).origin),
			"", 1.0, func(k: int) -> Vector3: return inv * (_corpo.global_transform * b.punta(k)))
	_mat.set_shader_parameter(&"mia", a[0])
	_mat.set_shader_parameter(&"mia_r", a[1])
	var sk := _scheletro_lei()
	if sk:
		var u := _osso(sk, "mano.R").distance_to(_osso(sk, "medio_3.R")) / 0.158
		var l := _capsule(func(n: String) -> Vector3: return inv * _osso(sk, n + ".R"), "", u, func(k: int) -> Vector3:
			var p2 := inv * _osso(sk, String(DITA[k]) + "_2.R")
			var p3 := inv * _osso(sk, String(DITA[k]) + "_3.R")
			return p3 + (p3 - p2) * 0.85)
		_mat.set_shader_parameter(&"sua", l[0])
		_mat.set_shader_parameter(&"sua_r", l[1])


func _capsule(osso: Callable, _suff: String, u: float, punta: Callable) -> Array:
	var seg := PackedVector4Array()
	var r := PackedFloat32Array()
	var raggi := [0.0095, 0.0080, 0.0082, 0.0076, 0.0066]
	for k in 5:
		var p: Array[Vector3] = []
		for i in 3:
			p.append(osso.call("%s_%d" % [DITA[k], i + 1]))
		p.append(punta.call(k))
		for i in 3:
			# (la prima falange tocca il vetro solo dalla metà in su)
			var da := p[i].lerp(p[i + 1], 0.42 if i == 0 else 0.06)
			seg.append(Vector4(da.x, da.y, p[i + 1].x, p[i + 1].y))
			r.append(raggi[k] * u * (1.0 if i else 0.92))
	var polso: Vector3 = osso.call("mano")
	for c in [["indice_1", "mignolo_1", 0.90, 0.92, 0.0125], ["pollice_1", "pollice_2", 0.55, 0.95, 0.0150], ["mignolo_1", "mignolo_1", 0.30, 0.85, 0.0135]]:
		var q0: Vector3 = polso.lerp(osso.call(c[0]), c[2])
		var q1: Vector3 = polso.lerp(osso.call(c[1]), c[3])
		seg.append(Vector4(q0.x, q0.y, q1.x, q1.y))
		r.append(float(c[4]) * u)
	return [seg, r]
