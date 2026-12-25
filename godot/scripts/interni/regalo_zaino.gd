class_name RegaloZaino
extends Interactable
## Il regalo (docs/visione/reparti/interni.md, intervento 8): lo zaino-pompa è avvolto in un telo a righe col fiocco. Il primo gesto
## tira il fiocco e il telo scivola giù (1,2 s); il secondo prende lo zaino, com'è sempre stato (PackPickup). Chi non vuole
## il regalo mette [member attivo] a falso: lo zaino è scoperto.

signal scartato

const DURATA := 1.2
const PRONTO := 0.7          # s dal fiocco: lo zaino si può già prendere mentre il telo finisce di cadere

@export var attivo := true

var aperto := false
var _pacco: MeshInstance3D
var _telo: Node3D
var _prendi: PackPickup
var _zaino: Node3D
var _mat: ShaderMaterial
var _pieno: StaticBody3D


func prepara(ambienti: Node3D, zaino: Node3D) -> void:
	_zaino = zaino
	_pacco = ambienti.find_child("regalo", true, false) as MeshInstance3D
	_telo = ambienti.find_child("regalo_telo", true, false) as Node3D
	_prendi = zaino.find_child("Prendi", true, false) as PackPickup if zaino else null
	if _telo:
		_telo.visible = false
	prompt = "Tira il fiocco"
	gesto = &"fiocco"
	mano_su = _pacco
	one_shot = true
	add_to_group(&"persist")
	if _pacco == null or _prendi == null or not attivo:
		if _pacco:
			_pacco.visible = false
		enabled = false
		aperto = true
		return
	_avvolgi()
	var bb := _pacco.global_transform * _pacco.get_aabb()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = bb.size * Vector3(0.9, 0.95, 0.9)
	cs.shape = b
	add_child(cs)
	global_position = bb.get_center()
	# finché è chiuso è un pacco: non ci si entra con la testa (più piccolo della presa, che il raggio deve trovare prima)
	_pieno = StaticBody3D.new()
	_pieno.name = "Pieno"
	_pieno.collision_layer = Layers.WORLD
	_pieno.collision_mask = 0
	var cs2 := CollisionShape3D.new()
	var b2 := BoxShape3D.new()
	b2.size = bb.size * 0.8
	cs2.shape = b2
	_pieno.add_child(cs2)
	add_child(_pieno)
	_prendi.enabled = false
	_zaino.visible = false
	# il telo che cade: la mesh del pacco con le sue texture e la caduta nello shader
	var base := _pacco.mesh.surface_get_material(0) as BaseMaterial3D
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://addons/grafica/interni/telo_cade.gdshader")
	if base:
		_mat.set_shader_parameter(&"albedo_tex", base.albedo_texture)
		_mat.set_shader_parameter(&"normale_tex", base.normal_texture)
	_mat.set_shader_parameter(&"suolo", -_pacco.position.y)
	_mat.set_shader_parameter(&"alto", _pacco.get_aabb().size.y)
	# il verso della caduta nello spazio della mesh: verso la stanza (ovest)
	_mat.set_shader_parameter(&"verso", _pacco.global_basis.inverse() * Vector3(-0.42, 0, 0))
	_pacco.custom_aabb = _pacco.get_aabb().grow(0.9)


## Il pacco sta intorno allo zaino, sul suo gancio (visto in movimento: era sul montante accanto, e lo zaino gli compariva di
## fianco). Il modello è più stretto dello zaino: si allarga quanto serve per coprirlo.
func _avvolgi() -> void:
	var b := _pacco.global_transform * _pacco.get_aabb()
	var c := b.get_center()
	var z := _zaino.global_position
	var primo := true
	var zb := AABB()
	for n in _zaino.find_children("*", "MeshInstance3D", true, false):
		var q: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
		zb = q if primo else zb.merge(q)
		primo = false
	if primo:
		return
	z = zb.get_center()
	var a := Vector3(z.x, c.y, z.z - 0.04)
	var k := Vector3(0.80, 1.0, (zb.size.z + 0.10) / b.size.z)
	_pacco.global_transform = Transform3D(Basis.from_scale(k), a) * Transform3D(Basis.IDENTITY, -c) * _pacco.global_transform
	if _telo:
		_telo.global_position.z += a.z - c.z


func _on_interact(_by: Node) -> void:
	scarta()


func scarta(subito := false) -> void:
	if aperto or _pacco == null:
		return
	aperto = true
	enabled = false
	if _pieno:
		_pieno.queue_free()
		_pieno = null
	if is_instance_valid(_zaino):      # (ripartendo con lo zaino già preso, può essere già andato via)
		_zaino.visible = true
	if not subito:
		_pacco.set_surface_override_material(0, _mat)
		Audio.suona(&"stoffa_scivola", global_position, 0.0)
		var t := create_tween()
		t.tween_method(func(k: float) -> void: _mat.set_shader_parameter(&"cade", k), 0.0, 1.0, DURATA)
		get_tree().create_timer(PRONTO, false).timeout.connect(func() -> void:
			if is_instance_valid(_prendi):
				_prendi.enabled = true)
		await t.finished
	_pacco.visible = false
	if _telo:
		_telo.visible = true
	if is_instance_valid(_prendi):
		_prendi.enabled = true
	scartato.emit()


func save_state() -> Dictionary:
	return {"aperto": aperto}


func load_state(d: Dictionary) -> void:
	if bool(d.get("aperto", false)):
		scarta(true)
