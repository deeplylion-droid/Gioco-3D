class_name ToccaInterni
extends Node3D
## Le cose da toccare degli interni, prima metà (docs/visione/reparti/interni.md, intervento 11): una striscia di carta che viene
## via, la maniglia di una cabina chiusa che qualcuno gira dall'altra parte, il fischietto a cui risponde un altro,
## lontanissimo, dalla sala. (Volantino, paperella e specchio hanno il loro script.) Ognuna risponde subito, col suono.

signal toccato(nome: StringName)

var usate := {}
var _interni: Node3D
var _maniglia: Node3D
var _maniglia_porta: Node3D
var _striscia: MeshInstance3D
var _striscia_mat: ShaderMaterial


func prepara(interni: Node3D, ambienti: Node3D) -> void:
	_interni = interni
	# la carta: il telo già aperto a x 11,52, la striscia che pende
	_striscia = ambienti.find_child("striscia_viva", true, false) as MeshInstance3D
	if _striscia:
		_punto(&"carta", "Tira la carta", _striscia.global_transform * _striscia.get_aabb().get_center(), Vector3(0.45, 0.9, 0.35), _strappa, _striscia)
	# la maniglia della cabina del gabbiano (ovest, y 9,6): è chiusa; da dentro la girano
	_maniglia_porta = ambienti.find_child("porta_cabina_W096", true, false) as Node3D
	_maniglia = ambienti.find_child("maniglia_W096", true, false) as Node3D
	if _maniglia:
		_punto(&"maniglia", "Prova la maniglia", _maniglia.global_position, Vector3(0.45, 0.4, 0.45), _prova_maniglia, _maniglia)
	var f := ambienti.find_child("fischietto_1", true, false) as Node3D
	if f:
		_punto(&"fischietto", "Suona il fischietto", f.global_position, Vector3(0.22, 0.4, 0.25), _fischia, f)
	add_to_group(&"persist")


func _punto(nome: StringName, testo: String, dove: Vector3, misura: Vector3, fai: Callable, su: Node3D = null) -> void:
	var a := Interactable.new()
	a.gesto = nome
	a.mano_su = su
	a.name = String(nome).capitalize()
	a.prompt = testo
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = misura
	cs.shape = b
	a.add_child(cs)
	add_child(a)
	a.global_position = dove
	a.interacted.connect(func(_by: Node) -> void:
		usate[nome] = int(usate.get(nome, 0)) + 1
		toccato.emit(nome)
		fai.call(a))


## La striscia viene via per 80 cm: scende, si arriccia, resta per terra.
func _strappa(a: Interactable) -> void:
	a.enabled = false
	Audio.suona(&"carta_strappo", _striscia.global_transform * _striscia.get_aabb().get_center(), 1.0)
	var t := create_tween()
	var da := _striscia.position
	t.tween_property(_striscia, "position", da + Vector3(0, -0.34, 0.05), 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_striscia, "rotation:x", 0.12, 0.85)
	t.tween_property(_striscia, "position", da + Vector3(0.10, -1.62, 0.30), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_striscia, "rotation:x", 1.35, 0.55)


## È chiusa. Un attimo dopo la maniglia gira da sola, due volte, piano: qualcuno prova dall'altra parte.
func _prova_maniglia(a: Interactable) -> void:
	a.enabled = false
	var dove := _maniglia.global_position
	var r := _maniglia.rotation
	Audio.suona(&"maniglione_bloccato", dove, -10.0, 1.7)
	var t := create_tween()
	t.tween_property(_maniglia, "rotation:x", r.x + 0.42, 0.10)
	t.tween_property(_maniglia, "rotation:x", r.x, 0.16)
	if int(usate[&"maniglia"]) == 1:
		t.tween_interval(1.7)
		for k in 2:
			t.tween_callback(func() -> void: Audio.suona(&"cassaforte_clic_b", dove, 2.0, 0.7))
			t.tween_property(_maniglia, "rotation:x", r.x + 0.55, 0.55).set_trans(Tween.TRANS_SINE)
			t.tween_property(_maniglia, "rotation:x", r.x, 0.35).set_trans(Tween.TRANS_SINE)
			t.tween_interval(0.35)
	t.tween_callback(func() -> void: a.enabled = true)


## Lo suoni, e dalla sala, lontanissimo, un altro risponde.
func _fischia(a: Interactable) -> void:
	a.enabled = false
	Audio.suona(&"fischietto", a.global_position, -4.0)
	await get_tree().create_timer(2.3).timeout
	if is_inside_tree():
		Audio.suona(&"fischietto_risposta", _interni.to_global(Vector3(9.7, 2.0, -26.0)), 6.0, 0.97)
		a.enabled = true


func save_state() -> Dictionary:
	return {"usate": usate.duplicate()}


func load_state(d: Dictionary) -> void:
	usate = (d.get("usate", {}) as Dictionary).duplicate()
	if usate.has(&"carta") or usate.has("carta"):
		if _striscia:
			_striscia.visible = false
		var a := get_node_or_null(^"Carta") as Interactable
		if a:
			a.enabled = false
