extends OccluderInstance3D
## I muri, i pavimenti e i soffitti pieni di una zona, dietro cui il motore non disegna niente (né oggetti, né luci, né ombre, né
## illuminazione globale). Senza, dal corridoio del risveglio si disegnava tutta la sala dietro i muri, e dalla sala gli spogliatoi e i
## locali tecnici. A schermo non cambia niente: i rettangoli vengono dai modelli veri (tests/cuoci_occlusori.gd), con 20 cm di margine
## attorno a ogni porta.
## Chi apre un vano nuovo in un muro che c'era già chiama [method apri], se no quello che c'è dietro resta nascosto.

const CARTELLA := "res://scenes/occlusori/"
const GRUPPO := &"occlusori"
const IO := "res://scripts/rendering/occlusori.gd"


## Mette gli occlusori di [param nome] sotto [param zona] (se ci sono già non fa niente). Vanno via con lei.
static func metti(zona: Node3D, nome: String) -> void:
	var file := CARTELLA + nome + ".res"
	if zona.has_node(^"Occlusori") or not ResourceLoader.exists(file):
		return
	var o := OccluderInstance3D.new()
	o.set_script(load(IO))
	o.name = "Occlusori"
	o.occluder = load(file)
	zona.add_child(o)


func _enter_tree() -> void:
	add_to_group(GRUPPO)


## Toglie i rettangoli che toccano [param scatola] (coordinate del mondo): in un muro si apre un passaggio.
static func apri(scatola: AABB) -> void:
	for o in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(GRUPPO):
		(o as OccluderInstance3D).call(&"togli", scatola)


func togli(scatola: AABB) -> void:
	var occ := occluder as ArrayOccluder3D
	if occ == null:
		return
	var v := occ.get_vertices()
	var tenuti := PackedVector3Array()
	for i in range(0, v.size(), 4):
		var b := AABB(global_transform * v[i], Vector3.ZERO)
		for k in range(1, 4):
			b = b.expand(global_transform * v[i + k])
		if not b.grow(0.05).intersects(scatola):
			tenuti.append_array(v.slice(i, i + 4))
	if tenuti.size() == v.size():
		return
	var ind := PackedInt32Array()
	for i in range(0, tenuti.size(), 4):
		ind.append_array(PackedInt32Array([i, i + 1, i + 2, i, i + 2, i + 3]))
	var nuovo := ArrayOccluder3D.new()
	nuovo.set_arrays(tenuti, ind)
	occluder = nuovo
