extends Node
## Impronta di una scena: una riga per nodo, da confrontare fra due versioni del gioco (la lancia impronte.sh, che spiega come si legge).
## In ogni riga: classe, posizione nel mondo e assi, visibile; per le mesh file, scatola, vertici e materiali coi loro valori; per le luci
## tutti i parametri; forme e strati di collisione; ambienti; ordine dei checkpoint; chi lavora a ogni fotogramma.
## Argomenti: scena, file d'uscita, fotogrammi, nodo da cui partire («.»: tutta), [ferma].

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"precarica_torre_spento", true)
	seed(7)
	if a.size() > 5 and a[5] == "ferma":
		var r := (load(a[1]) as PackedScene).instantiate()
		get_tree().root.add_child(r)
		r.process_mode = Node.PROCESS_MODE_DISABLED
		get_tree().current_scene = r
	else:
		get_tree().change_scene_to_file(a[1])
	for i in int(a[3]):
		await get_tree().process_frame
	var da := get_tree().current_scene.get_node_or_null(NodePath(a[4]))
	if da == null:
		printerr("FALLITO: in %s non c'è il nodo %s" % [a[1], a[4]])
		get_tree().quit(1)
		return
	var righe := PackedStringArray()
	_giro(da, righe)
	var f := FileAccess.open(a[2], FileAccess.WRITE)
	f.store_string("\n".join(righe) + "\n")
	f.close()
	print("RISULTATO: impronta di %d nodi, 0 falliti" % righe.size())
	get_tree().quit(0)


## Un valore in parole, uguale da una corsa all'altra: le risorse col file, le altre col tipo.
func _val(v: Variant) -> String:
	if v is Resource:
		var p := (v as Resource).resource_path
		return p if p != "" else "<%s>" % (v as Resource).get_class()
	if v is float:
		return "%.5f" % v
	if v is Object:
		return "<oggetto>"
	return str(v)


## I valori salvati di una risorsa o di una luce (esclusi il nome, il percorso e lo script).
func _proprieta(o: Object, salta: Array) -> String:
	var s := PackedStringArray()
	for q: Dictionary in o.get_property_list():
		if int(q["usage"]) & PROPERTY_USAGE_STORAGE and not String(q["name"]) in salta and not String(q["name"]).begins_with("metadata/"):
			s.append("%s=%s" % [q["name"], _val(o.get(q["name"]))])
	return " ".join(s)


var _note := {}


func _mat(m: Material) -> String:
	if m == null:
		return "-"
	if not _note.has(m):
		var s := m.resource_name + "|" + m.resource_path
		if m is ShaderMaterial and (m as ShaderMaterial).shader:
			s += "|" + _val((m as ShaderMaterial).shader)
			for u: Dictionary in (m as ShaderMaterial).shader.get_shader_uniform_list():
				s += " %s=%s" % [u["name"], _val((m as ShaderMaterial).get_shader_parameter(u["name"]))]
		else:
			s += "|" + _proprieta(m, ["resource_name", "resource_path", "script", "resource_local_to_scene"])
		_note[m] = s
	return _note[m]


func _giro(n: Node, righe: PackedStringArray) -> void:
	# (i nomi automatici con @ portano un contatore: si tiene solo la classe)
	var pezzi := PackedStringArray()
	for q in String(get_tree().current_scene.get_path_to(n)).split("/"):
		pezzi.append("@" + q.get_slice("@", 1) if q.begins_with("@") else q)
	var s := "%s <%s>" % ["/".join(pezzi), n.get_class()]
	if n is Node3D:
		var t := (n as Node3D).global_transform if n.is_inside_tree() else (n as Node3D).transform
		s += " " + str(t.origin.snapped(Vector3.ONE * 0.00001)) + str(t.basis.x.snapped(Vector3.ONE * 0.0001)) + str(t.basis.y.snapped(Vector3.ONE * 0.0001)) + " vis %s" % (n as Node3D).visible
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var m := (n as MeshInstance3D).mesh
		var vertici := 0
		if m is ArrayMesh:
			for i in m.get_surface_count():
				vertici += (m as ArrayMesh).surface_get_array_len(i)
		s += " mesh %s %s sup %d vert %d ovr %s" % [m.resource_path, m.get_aabb(), m.get_surface_count(), vertici, _mat((n as MeshInstance3D).material_override)]
		for i in m.get_surface_count():
			s += " [%s]" % _mat((n as MeshInstance3D).get_active_material(i))
	if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
		var mm := (n as MultiMeshInstance3D).multimesh
		s += " multimesh %d di %s %s ovr %s" % [mm.instance_count, _val(mm.mesh), mm.get_aabb(), _mat((n as MultiMeshInstance3D).material_override)]
	if n is CollisionShape3D and (n as CollisionShape3D).shape:
		var f := (n as CollisionShape3D).shape
		s += " forma %s" % f.get_class()
		if f is BoxShape3D:
			s += str((f as BoxShape3D).size)
	if n is Light3D:
		s += " luce " + _proprieta(n, ["script", "transform", "name", "owner"])
	if n is WorldEnvironment and (n as WorldEnvironment).environment:
		s += " ambiente %s %s" % [(n as WorldEnvironment).environment.resource_path, _proprieta((n as WorldEnvironment).environment, ["resource_name", "resource_path", "script"])]
	if n is CollisionObject3D:
		s += " strati %d %d" % [(n as CollisionObject3D).collision_layer, (n as CollisionObject3D).collision_mask]
	if n is Checkpoint:
		s += " ordine %s" % float((n as Checkpoint).order)
	s += " passi %s%s" % [n.is_processing(), n.is_physics_processing()]
	righe.append(s)
	for c in n.get_children(true):
		_giro(c, righe)
