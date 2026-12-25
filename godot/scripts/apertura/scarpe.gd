class_name ScarpeInFila
extends Interactable
## Le tue scarpe (docs/visione/reparti/apertura.md, 3.6). Fin qui hai camminato scalzo. Sotto la panca degli spogliatoi, sei paia
## di stivaletti in fila, dal più grande al più piccolo, le punte al muro; in fondo un settimo paio, da adulto: il tuo, coi lacci
## già annodati. E: ti siedi, te le infili, ti rialzi, e da qui hai un passo. Nella fila resta il posto vuoto.
## Chi non le vede se le ritrova ai piedi lo stesso: appena è lontano e non guarda. Muoversi mentre si è seduti fa alzare subito.
## Sta negli interni come innesto (innesti/interni/30_apertura_scarpe.tscn). Ritorno: ScarpeInFila.scalzo = false.

static var scalzo := true

const STIVALETTO := preload("res://assets/tecnici/cuore/stivaletto.glb")
## Davanti alle panche est degli spogliatoi, le punte al filo dei piedi della panca (spazio degli interni): la fila va lungo z.
const PANCA_X := 9.02
const PRIMA_Z := -4.45
## Un paio sotto ogni telo di SeiSullaPanca (stesso passo).
const PASSO_Z := 0.50
## Quanto sono alti i sei paia (m), dal più grande al più piccolo; poi il tuo.
const ALTI := [0.200, 0.186, 0.174, 0.160, 0.148, 0.134]
const TUO := 0.285
## Un colore per bambino (gomma, tenuta un poco viva nel buio degli spogliatoi). L'arancione sei tu.
const COLORI := [Color(0.88, 0.68, 0.16), Color(0.92, 0.48, 0.60), Color(0.80, 0.16, 0.12), Color(0.26, 0.58, 0.28), Color(0.50, 0.30, 0.72), Color(0.18, 0.40, 0.82), Color(1.0, 0.42, 0.06)]
const SEDUTO := 2.4
const LONTANO := 9.0

var prese := false
var _tue: Node3D
var _seduto_t := -1.0
var _p: Player
var _vicino := false


func _ready() -> void:
	add_to_group(&"persist")
	prompt = "Infilati le scarpe"
	gesto = &"nessuno"
	one_shot = true
	if not scalzo:
		_metti()
	var base := STIVALETTO.instantiate() as Node3D
	var misura := _alto(base)
	for i in 7:
		var alto: float = TUO if i == 6 else ALTI[i]
		var paio := Node3D.new()
		paio.name = "Paio%d" % i
		add_child(paio)
		paio.position = Vector3(PANCA_X, 0.0, PRIMA_Z - i * PASSO_Z - (0.10 if i == 6 else 0.0))
		for lato in 2:
			var s := (base if i == 0 and lato == 0 else base.duplicate()) as Node3D
			var k := alto / misura
			paio.add_child(s)
			# le punte al muro (verso +x), appena aperte, mai due uguali; il sinistro è il destro allo specchio
			s.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 + (0.07 if lato == 0 else -0.09) + 0.02 * sin(i * 3.1))
					* Basis.from_scale(Vector3(k if lato == 0 else -k, k, k)), Vector3(0.0, 0.0, (-0.27 if lato == 0 else 0.27) * alto))
		_colora(paio, (COLORI[i] as Color).darkened(0.22), 0.09 if i == 6 else 0.045)
		if i == 6:
			_tue = paio
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.5, 0.45, 0.5)
	cs.shape = b
	cs.position = _tue.position + Vector3(-0.02, 0.2, 0.0)
	add_child(cs)
	_scrivi_passi()


static func _colora(paio: Node3D, colore: Color, luce: float) -> void:
	var m: StandardMaterial3D
	for mi: MeshInstance3D in paio.find_children("*", "MeshInstance3D", true, false):
		if m == null:
			m = mi.get_active_material(0).duplicate() as StandardMaterial3D
			m.albedo_color = colore
			m.emission_enabled = true
			m.emission = colore
			m.emission_texture = m.albedo_texture
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission_energy_multiplier = luce
		mi.material_override = m


## L'altezza del modello (m), per portarlo alla misura voluta.
static func _alto(n: Node3D) -> float:
	var su := 0.0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		su = maxf(su, (mi.transform * mi.get_aabb()).end.y)
	return maxf(su, 0.01)


func _on_interact(by: Node) -> void:
	_p = by as Player
	if _p == null or prese:
		return
	_seduto_t = 0.0
	_p.siedi(0.98, 0.7)
	Audio.suona(&"stoffa", _tue.global_position)


func _physics_process(delta: float) -> void:
	if prese:
		set_physics_process(false)
		return
	if _seduto_t >= 0.0:
		var prima := _seduto_t
		_seduto_t += delta
		if prima < 1.1 and _seduto_t >= 1.1:
			_metti_ai_piedi()
		var vuole := Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.3
		if _seduto_t >= SEDUTO or (vuole and _seduto_t > 0.3):
			_metti()
			if _p and is_instance_valid(_p):
				_p.alzati()
		return
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		return
	var d := p.global_position.distance_to(_tue.global_position)
	if d < 5.0:
		_vicino = true
	elif d > LONTANO and (_vicino or p.has_item(&"zaino_pompa")) and not Vista.vede_punto(_tue.global_position):
		_metti()


func _metti_ai_piedi() -> void:
	if _tue:
		_tue.visible = false
	Audio.suona(&"passo_piastrelle", _tue.global_position, -4.0, 0.8)


func _metti() -> void:
	prese = true
	enabled = false
	if _tue:
		_tue.visible = false
	_scrivi_passi()


func _scrivi_passi() -> void:
	Audio.scalzo = scalzo and not prese


func _exit_tree() -> void:
	Audio.scalzo = false


func save_state() -> Dictionary:
	return {"prese": prese}


func load_state(d: Dictionary) -> void:
	if bool(d.get("prese", false)):
		_metti()
