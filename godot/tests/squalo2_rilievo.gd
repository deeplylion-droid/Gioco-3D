extends Node
## (di lavoro) rilievo per chi anima lo squalo: che cosa c'è nel corridoio attorno a lui (spazio del nodo della scena) e la camera della scena
## fotogramma per fotogramma. Uso: prova.sh squalo rilievo 400 --fps 60 squalo2_rilievo.gd <cartella>

const LEVEL := "res://scenes/interni/interni.tscn"

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	Game.pause_on_focus_loss = false
	var args := OS.get_cmdline_user_args()
	var cartella: String = args[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	get_tree().change_scene_to_file(LEVEL)
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	for i in 60:
		await get_tree().process_frame
	var level := get_tree().current_scene
	var p := GameState.player
	var s := level.get_node("Gioco/RisveglioSqualo") as RisveglioSqualo
	var inv := s.global_transform.affine_inverse()
	var out := {"nodo": str(s.global_transform), "giocatore": str(inv * p.global_position), "yaw": p.yaw, "alto": p.stand_eye_height, "fov": p.camera.fov, "mesh": [], "collisioni": []}
	var campo := AABB(Vector3(-1.9, -0.3, -10.0), Vector3(3.8, 3.4, 14.0))
	for n in level.find_children("*", "VisualInstance3D", true, false):
		var v := n as VisualInstance3D
		if v is Light3D or not v.is_visible_in_tree():
			continue
		var b := inv * v.global_transform * v.get_aabb()
		if campo.intersects(b) and b.get_longest_axis_size() < 30.0:
			out["mesh"].append([str(v.name), v.get_class(), b.position.x, b.position.y, b.position.z, b.end.x, b.end.y, b.end.z])
	for n in level.find_children("*", "CollisionShape3D", true, false):
		var c := n as CollisionShape3D
		if c.shape == null or c.disabled:
			continue
		var m := c.shape.get_debug_mesh()
		var b := inv * c.global_transform * m.get_aabb()
		if campo.intersects(b):
			out["collisioni"].append([str(c.get_parent().name) + "/" + str(c.name), c.shape.get_class(), b.position.x, b.position.y, b.position.z, b.end.x, b.end.y, b.end.z, (c.get_parent() as CollisionObject3D).collision_layer if c.get_parent() is CollisionObject3D else 0])
	for n in level.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		var q := inv * l.global_position
		if campo.has_point(q):
			out["mesh"].append(["LUCE " + str(l.name), l.get_class(), q.x, q.y, q.z, l.light_energy, l.light_color.r, l.light_color.b])
	level.call(&"fai_risveglio", p, true)
	var cam: Array = []
	var t := 0.0
	var fatto := [false]
	s.finito.connect(func(): fatto[0] = true)
	while not fatto[0] and t < 24.0:
		await get_tree().process_frame
		t += 1.0 / 60.0
		var c := inv * p.camera.global_transform
		var b: Vector3 = inv * (s.call(&"_punto_bocca") as Vector3) if s.squalo else Vector3.ZERO
		cam.append([float(s.get(&"_t")), c.origin.x, c.origin.y, c.origin.z, -c.basis.z.x, -c.basis.z.y, -c.basis.z.z, c.basis.y.x, c.basis.y.y, c.basis.y.z, b.x, b.y, b.z])
	out["camera"] = cam
	var f := FileAccess.open(cartella.path_join("rilievo.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("RISULTATO rilievo: %d mesh, %d collisioni, %d fotogrammi" % [out["mesh"].size(), out["collisioni"].size(), cam.size()])
	get_tree().quit()
