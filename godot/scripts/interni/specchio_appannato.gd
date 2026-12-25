class_name SpecchioAppannato
extends Interactable
## Lo specchio in fondo agli spogliatoi (docs/visione/reparti/interni.md, intervento 7, versione corta): appannato, con una luce
## calda da dentro. Ci passi la mano: sei figure di schiena sulla panca, con l'asciugamano in testa. Ti volti: la panca è
## vuota, sei macchie bagnate. Riguardi: il vetro si sta riappannando, e nell'ultimo pezzo pulito si sono girati.

signal girati

const RIAPPANNA := 6.0
const LARGO := 2.46

var mat: ShaderMaterial
var passate := 0
var si_sono_girati := false
var _voltato := false
var _pulito := 0.0
var _luce: SpotLight3D
var _macchie: Node3D
var _t := 0.0
var _x := 0.5
var _mano := 1.0             # 0-1: quanto è già passata la mano


func prepara(vetro: MeshInstance3D, materiale: ShaderMaterial) -> void:
	mat = materiale
	prompt = "Passa la mano"
	gesto = &"specchio"
	var bb := vetro.global_transform * vetro.get_aabb()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(bb.size.x, bb.size.y, 0.12)
	cs.shape = b
	add_child(cs)
	global_position = bb.get_center()
	# la luce che esce dal vetro, sui lavandini e sulla panca
	_luce = SpotLight3D.new()
	_luce.name = "LuceSpecchio"
	_luce.light_color = Color(1.0, 0.68, 0.36)
	_luce.light_energy = 2.4
	_luce.spot_range = 5.5
	_luce.spot_angle = 62.0
	_luce.spot_attenuation = 1.1
	_luce.light_size = 0.5
	_luce.shadow_enabled = false
	_luce.light_specular = 0.08
	add_child(_luce)
	_luce.position = Vector3(0, 0, -0.10)
	_luce.rotation = Vector3(deg_to_rad(-14.0), 0.0, 0.0)     # guarda verso nord (-z)
	add_to_group(&"persist")
	_applica()


func can_interact(by: Node) -> bool:
	return super.can_interact(by) and _pulito < 0.35


func _on_interact(by: Node) -> void:
	passate += 1
	_pulito = 1.0
	_mano = 0.0
	_voltato = false
	# la passata sta dove guardi: x del vetro da sinistra a destra per chi guarda verso sud (la x del mondo al contrario)
	var p := by as Player
	if p:
		var d := p.get_aim_direction()
		var o := p.get_eye_position()
		if absf(d.z) > 0.05:
			var c := o + d * ((global_position.z - o.z) / d.z)
			_x = clampf(0.5 - (c.x - global_position.x) / LARGO, 0.26, 0.74)
	Audio.suona(&"tenda_scorre", global_position, -9.0, 0.55)
	if passate == 1:
		_bagna_panca()


## Sei macchie d'acqua sulla panca vera, dove nello specchio sono seduti.
func _bagna_panca() -> void:
	if _macchie:
		return
	_macchie = Node3D.new()
	_macchie.name = "MacchiePanca"
	add_child(_macchie)
	for i in 6:
		var d := Decal.new()
		d.texture_albedo = load("res://assets/ambienti_interni/shader_tex/decal_macchia.png")
		d.modulate = Color(0.10, 0.11, 0.12)
		d.albedo_mix = 0.85
		d.size = Vector3(0.34, 0.18, 0.30)
		_macchie.add_child(d)
		d.global_position = get_parent_node_3d().to_global(Vector3(9.35, 0.47, -4.45 - i * 0.50))
		d.rotation.y = i * 1.3


func _process(delta: float) -> void:
	if mat == null:
		return
	_pulito = maxf(0.0, _pulito - delta / RIAPPANNA)
	_mano = minf(1.0, _mano + delta / 0.8)
	_t -= delta
	if _t <= 0.0:
		_t = 0.1
		_guarda()
	_applica()


func _guarda() -> void:
	if si_sono_girati or passate == 0:
		return
	var vede := VistaInterni.vede(GameState.player, global_position, 1.0)
	if not vede:
		_voltato = true
	if _voltato and not vede:
		si_sono_girati = true
		# ne resta un pezzo pulito per chi si volta subito
		_pulito = maxf(_pulito, 0.55)
		girati.emit()


func _applica() -> void:
	if mat == null:
		return
	mat.set_shader_parameter(&"girati", 1.0 if si_sono_girati else 0.0)
	mat.set_shader_parameter(&"pulito", _pulito)
	# la striscia si allarga con la mano, da sinistra a destra
	var w := lerpf(0.04, 0.27, smoothstep(0.0, 1.0, _mano))
	mat.set_shader_parameter(&"passata", Vector4(_x - (0.27 - w), 0.50, w, 0.30))


func save_state() -> Dictionary:
	return {"passate": passate, "girati": si_sono_girati}


func load_state(d: Dictionary) -> void:
	passate = int(d.get("passate", 0))
	si_sono_girati = bool(d.get("girati", false))
	if passate > 0:
		_bagna_panca()
