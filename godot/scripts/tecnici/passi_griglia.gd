class_name PassiSullaGriglia
extends Node3D
## Passi sopra la testa (build di stupore, tecnici 6). Sei alla goccia, da solo, contento: il fascio freddo si spezza.
## Lassù, fra il faro e la griglia del cavedio, qualcosa di pesante cammina: quattro passi, si ferma sopra di te, un po'
## di polvere scende nella luce, riparte. Entra da un cunicolo e se ne va dall'altro; chi alza gli occhi vede due piedi
## larghi, neri, contro la luce.
## Il momento lo sceglie il regista con [method avvia] (una volta sola, prima di CAM 3); se nessuno lo fa e
## [member da_solo] è vero, parte poco dopo la prima pompa. Se non può, salta.

signal cominciati
signal finiti

const MODELLO := "res://assets/tecnici/cuore/passi_griglia.glb"
## Il piano della griglia e il centro del cavedio (Tecnici).
const GRIGLIA := 5.505
const CENTRO := Vector3(35.8, 0.0, 0.9)
## Dove posa i piedi, lungo x: entra da est, si ferma sul quarto, riparte verso ovest.
const PASSI := [1.35, 0.92, 0.46, 0.02, -0.46, -0.94, -1.42]
const FERMO_AL := 3
const PASSO := 0.78
const FERMO := 2.6

@export var da_solo := true
var fatti := false
var in_corso := false
var _corpo: Node3D
var _gambe: Array[Node3D] = []
var _polvere: GPUParticles3D
var _ris: Node
var _attesa := -1.0


func _ready() -> void:
	add_to_group(&"persist")
	CodaSala.dopo(self, _collega)


func _collega() -> void:
	if not is_inside_tree():
		return
	_ris = get_parent().find_child("Risveglio", true, false)
	if _ris and _ris.has_signal(&"pompa_avviata"):
		_ris.connect(&"pompa_avviata", func(i: int):
			if i == 0 and da_solo and not fatti:
				_attesa = 3.2)


func _process(delta: float) -> void:
	if _attesa > 0.0:
		_attesa -= delta
		if _attesa <= 0.0:
			avvia()


## Falso se non è il momento (già fatti, luci cambiate, giocatore fuori dalla sala).
func avvia() -> bool:
	var p := GameState.player as Node3D
	if fatti or in_corso or p == null or not is_instance_valid(p) or GameState.luci != GameState.Luci.PRIMA_DEL_RISVEGLIO:
		return false
	var l := (get_parent() as Node3D).to_local(p.global_position)
	if l.x < 28.0 or l.x > 46.3 or l.y < -2.0 or l.y > 3.0:
		return false
	fatti = true
	in_corso = true
	_costruisci()
	cominciati.emit()
	_cammina()
	return true


func _costruisci() -> void:
	var g := (load(MODELLO) as PackedScene).instantiate()
	var nero := StandardMaterial3D.new()
	nero.albedo_color = Color(0.008, 0.009, 0.011)
	nero.roughness = 0.6
	_corpo = Node3D.new()
	_corpo.name = "ChiCammina"
	add_child(_corpo)
	for n in ["PASSI_corpo", "PASSI_gamba", "PASSI_gamba"]:
		var m := (g.find_child(n, true, false) as MeshInstance3D).duplicate() as MeshInstance3D
		m.transform = Transform3D.IDENTITY
		m.material_override = nero
		if n == "PASSI_corpo":
			_corpo.add_child(m)
		else:
			add_child(m)
			_gambe.append(m)
	g.free()
	for m in _gambe:
		m.rotation.y = -PI * 0.5
	_corpo.rotation.y = -PI * 0.5
	_metti(PASSI[0] + 0.5, 0, 0.0)
	_polvere = GPUParticles3D.new()
	_polvere.name = "PolvereDallaGriglia"
	_polvere.emitting = false
	_polvere.one_shot = true
	_polvere.amount = 90
	_polvere.lifetime = 5.5
	_polvere.explosiveness = 0.55
	_polvere.visibility_aabb = AABB(Vector3(-1.5, -6.0, -1.5), Vector3(3, 6.5, 3))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.35, 0.02, 0.35)
	pm.gravity = Vector3(0, -0.35, 0)
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.35
	pm.direction = Vector3.DOWN
	pm.spread = 40.0
	pm.damping_min = 0.1
	pm.damping_max = 0.4
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 2.0
	pm.scale_min = 0.4
	pm.scale_max = 1.3
	_polvere.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.022, 0.022)
	var mq := StandardMaterial3D.new()
	mq.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mq.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mq.albedo_color = Color(0.75, 0.80, 0.86, 0.5)
	mq.albedo_texture = _tonda()
	q.material = mq
	_polvere.draw_pass_1 = q
	add_child(_polvere)
	_polvere.position = CENTRO + Vector3(PASSI[FERMO_AL], GRIGLIA - 0.1, 0.0)


static func _tonda() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	return t


## Il corpo a [param x] dal centro, la gamba [param quale] a mezz'aria di [param su].
func _metti(x: float, quale: int, su: float) -> void:
	_corpo.position = CENTRO + Vector3(x, GRIGLIA + 0.02 * absf(su), 0.05 * (1 if quale else -1))
	for k in 2:
		_gambe[k].position = CENTRO + Vector3(x, GRIGLIA, 0.15 * (1 if k else -1))


func _cammina() -> void:
	var piede := [PASSI[0] + 0.5, PASSI[0] + 0.2]
	for i in PASSI.size():
		var k := i % 2
		var da: float = piede[k]
		var a: float = PASSI[i]
		var t := 0.0
		while t < PASSO:
			await get_tree().process_frame
			if not is_inside_tree():
				return
			t += get_process_delta_time()
			var u := clampf(t / (PASSO * 0.62), 0.0, 1.0)
			u = u * u * (3.0 - 2.0 * u)
			var x := lerpf(da, a, u)
			_gambe[k].position = CENTRO + Vector3(x, GRIGLIA + 0.16 * sin(u * PI), 0.15 * (1 if k else -1))
			_gambe[1 - k].position = CENTRO + Vector3(piede[1 - k], GRIGLIA, 0.15 * (-1 if k else 1))
			_corpo.position = CENTRO + Vector3((x + float(piede[1 - k])) * 0.5, GRIGLIA + 0.03 * sin(u * PI), 0.04 * (1 if k else -1))
			if u >= 1.0 and float(piede[k]) != a:
				piede[k] = a
				Audio.suona(&"passo_griglia", _gambe[k].global_position, 0.0, randf_range(0.94, 1.04))
		if i == FERMO_AL:
			# si ferma. Sotto, un po' di polvere scende nella luce
			_polvere.restart()
			_polvere.emitting = true
			var f := 0.0
			while f < FERMO:
				await get_tree().process_frame
				if not is_inside_tree():
					return
				f += get_process_delta_time()
	_corpo.visible = false
	for g in _gambe:
		g.visible = false
	in_corso = false
	finiti.emit()
	await get_tree().create_timer(6.0).timeout
	if is_inside_tree():
		for n in _gambe + [_corpo, _polvere]:
			if is_instance_valid(n):
				n.queue_free()
		_gambe.clear()


func save_state() -> Dictionary:
	return {"fatti": fatti}


func load_state(data: Dictionary) -> void:
	fatti = bool(data.get("fatti", false))
