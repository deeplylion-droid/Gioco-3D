class_name ArganoMontacarichi
extends Interactable
## L'argano sul muro della passerella nord: fa scendere il montacarichi. Si gira tenendo il tasto: undici manovelle, un secondo
## l'una (Montacarichi.CHIAMATA). La cabina scende solo mentre giri; se molli resta dov'è. Fa rumore finché gira, e lei lo sente
## (SensoDiLei): quando smette di contare guarda per prima lì.

## Più in là di così le mani mollano (m, in pianta dai piedi).
const LONTANO := 1.5
const RUMORE := 0.9

var montacarichi: Montacarichi
var _ruota: Node3D
## Lei ha smesso di contare e tiene la catena (ContaDeposito): la ruota non gira finché non ricomincia.
var bloccato := false:
	set(v):
		if v and not bloccato and _ruota:
			_ferma_a = _ruota.rotation.z
			if _tiene:
				Audio.suona(&"cancello_fine", global_position, -4.0, 1.4)
		bloccato = v
var _ferma_a := 0.0
var _trema := 0.0
var _tiene := false
var _chi: Player
var _manovelle := 0.0
## L'anello del mirino, più largo, che si riempie: quanto è scesa la cabina. Prima che il giocatore abbia capito che si tiene
## premuto, mentre guarda la ruota un pezzetto si riempie e si svuota, piano.
var _anello: TextureProgressBar
var _capito := false
var _tenuto := 0.0
var _invito := 0.0
const ANELLO := 72.0


func _init() -> void:
	super()
	prompt = "Gira l'argano"
	gesto = &"volantino"


func _ready() -> void:
	var ferro := Superfici.nudo("metallo_grezzo")
	var rosso := Superfici.materiale("vernice_rossa", DepositoPremi.ZONA)
	# la piastra sul muro (la faccia è verso +z), il perno, la ruota a sei razze
	for d in [[Vector3(0.24, 0.30, 0.02), Vector3(0, 0, 0.01), ferro], [Vector3(0.05, 0.05, 0.103), Vector3(0, 0, 0.0715), ferro], [Vector3(0.012, 1.06, 0.012), Vector3(0.07, 0.67, 0.012), ferro]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Superfici.scatola(d[0])
		mi.position = d[1]
		mi.material_override = d[2]
		mi.name = "Pezzo_%d" % get_child_count()
		add_child(mi)
	_ruota = Node3D.new()
	_ruota.name = "Ruota"
	_ruota.position = Vector3(0, 0, 0.13)
	add_child(_ruota)
	_ruota.set_meta(&"raggio", 0.15)
	mano_su = _ruota
	var t := TorusMesh.new()
	t.inner_radius = 0.135
	t.outer_radius = 0.165
	t.rings = 28
	t.ring_segments = 8
	var cerchio := MeshInstance3D.new()
	cerchio.name = "Cerchio"
	cerchio.mesh = t
	cerchio.rotation.x = PI * 0.5
	cerchio.material_override = rosso
	_ruota.add_child(cerchio)
	for i in 3:
		var r := MeshInstance3D.new()
		r.name = "Razza%d" % i
		r.mesh = Superfici.scatola(Vector3(0.29, 0.018, 0.014))
		r.rotation.z = PI * i / 3.0
		r.material_override = rosso
		_ruota.add_child(r)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.45, 0.45, 0.3)
	f.shape = b
	f.position.z = 0.12
	add_child(f)


func can_interact(by: Node) -> bool:
	return enabled and by is Player and montacarichi != null and montacarichi.chiamabile()


func get_prompt(by: Node) -> String:
	return prompt if can_interact(by) and not _tiene else ""


func _on_interact(by: Node) -> void:
	_chi = by as Player
	_tiene = true
	_tenuto = 0.0


## Da quando le mani sono sulla ruota finché il tasto resta giù.
func gira() -> bool:
	return _tiene


func _physics_process(delta: float) -> void:
	_aggiorna_anello(delta)
	if not _tiene:
		return
	var tasto := Input.is_action_pressed(&"interact")
	if not tasto or not is_instance_valid(_chi) or not _chi.input_enabled or GameState.is_dying or not montacarichi.chiamabile() \
			or _chi.global_position.distance_to(global_position + Vector3.DOWN * 1.15) > LONTANO:
		_tiene = false
		montacarichi.molla()
		return
	SensoDiLei.tieni(&"leva", global_position, RUMORE)
	_tenuto += delta
	if _tenuto > 1.5:
		_capito = true
	if bloccato:
		# (lei tiene la catena dall'altra parte: la ruota trema sotto le mani, la cabina non si muove)
		_trema += delta
		_ruota.rotation.z = _ferma_a + 0.035 * sin(_trema * 41.0)
		return
	# a scatti: ogni manovella parte dura, prende, e rallenta (mai ferma del tutto: le mani mollerebbero)
	var prima := _manovelle
	_manovelle += delta
	var spinta := 1.0 - 0.75 * cos(TAU * _manovelle)
	montacarichi.cala(delta * spinta)
	_ruota.rotation.z -= delta * spinta * TAU * 0.55
	if int(prima) != int(_manovelle) or prima == 0.0:
		Audio.suona(&"catena_tirata", global_position, -2.0, randf_range(0.68, 0.76))


func _aggiorna_anello(delta: float) -> void:
	var g := GameState.player
	var guarda := is_instance_valid(g) and g.input_enabled and g.interactor != null and g.interactor.current == self and can_interact(g)
	var aiuto := guarda and not _capito and int(Preferenze.valore(&"aiuti")) > 0
	if not _tiene and not aiuto and (_anello == null or not _anello.visible):
		return
	if _anello == null:
		_fai_anello()
	_invito = fposmod(_invito + delta / 1.6, 1.0) if aiuto and not _tiene else 0.0
	var fatto := 1.0 - montacarichi.manca()
	_anello.value = minf(fatto + 0.35 * sin(PI * _invito), 1.0)
	# (bloccata da lei: l'anello sbiadisce, non si riempie)
	_anello.modulate.a = 0.35 if bloccato else 1.0
	_anello.visible = _tiene or aiuto


func _fai_anello() -> void:
	var strato := CanvasLayer.new()
	strato.name = "AnelloArgano"
	add_child(strato)
	_anello = TextureProgressBar.new()
	var t := DisegniComandi.texture("mirino_anello")
	_anello.texture_under = t
	_anello.texture_progress = t
	_anello.tint_under = Color(1, 1, 1, 0.18)
	_anello.fill_mode = TextureProgressBar.FILL_CLOCKWISE
	_anello.nine_patch_stretch = true
	_anello.max_value = 1.0
	_anello.step = 0.0
	_anello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strato.add_child(_anello)
	_anello.set_anchors_preset(Control.PRESET_CENTER)
	_anello.size = Vector2.ONE * ANELLO
	_anello.position = -Vector2.ONE * ANELLO * 0.5 + _anello.get_viewport_rect().size * 0.5
	_anello.visible = false
