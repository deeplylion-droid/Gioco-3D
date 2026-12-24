extends Node
## Misure per «Ti cerca»: occhio e testa di lei in ogni posa, elenco delle clip, mesh dei giocattoli della sala.
func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var m := MedusaAffacciata.new()
	m.model = LeiOblo.MODELLO
	m.bell_material = LeiOblo.CAMPANA
	m.material_map = LeiOblo.MATERIALI.duplicate()
	m.animazioni_inseguimento = true
	add_child(m)
	await get_tree().process_frame
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for n in ap.get_animation_list():
		var a := ap.get_animation(n)
		ap.play(n)
		var r := []
		for k in [0.0, 0.5, 1.0]:
			ap.seek(a.length * k, true)
			await get_tree().process_frame
			await get_tree().process_frame
			r.append(m.get_eye_position().snapped(Vector3.ONE * 0.01))
		print("CLIP %s %.2f s %s occhio %s" % [n, a.length, a.loop_mode, r])
	var ossa := []
	for i in sk.get_bone_count():
		if sk.get_bone_parent(i) < 0 or not String(sk.get_bone_name(i)).contains("tentac") and not String(sk.get_bone_name(i)).contains("capell"):
			ossa.append(sk.get_bone_name(i))
	print("OSSA ", ossa)
	var o := (load("res://assets/ambiente/sala/sala_oggetti.glb") as PackedScene).instantiate()
	add_child(o)
	for n in o.find_children("ogg_*", "MeshInstance3D", true, false):
		var b := (n as MeshInstance3D).mesh.get_aabb()
		print("OGG %s mesh %s scala %s posto %s mondo %s" % [n.name, b.size.snapped(Vector3.ONE * 0.01), n.scale.snapped(Vector3.ONE * 0.01), n.global_position.snapped(Vector3.ONE * 0.01), ((n as Node3D).global_transform * b).size.snapped(Vector3.ONE * 0.01)])
	get_tree().quit()
