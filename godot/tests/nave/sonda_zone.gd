extends Node
## Com'è fatta una zona, per decidere cosa pende e dove sta la luce: ingombro, luci, nomi che sembrano appesi.
## Uso: ... -- res://tests/nave/sonda_zone.gd res://scenes/rapide/rapide.tscn [fotogrammi]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.save_to_disk = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var n := (load(a[1]) as PackedScene).instantiate() as Node3D
	add_child(n)
	for i in (int(a[2]) if a.size() > 2 else 240):
		await get_tree().process_frame
	var tutto := AABB()
	for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		if m is MeshInstance3D and (m as MeshInstance3D).mesh:
			var b := m.global_transform * m.get_aabb()
			tutto = b if tutto.size == Vector3.ZERO else tutto.merge(b)
	print("ZONA ", a[1].get_file(), " origine ", n.global_position, " ingombro ", tutto.position.snappedf(0.1), " ", tutto.size.snappedf(0.1))
	for l: Light3D in n.find_children("*", "Light3D", true, false):
		if l.light_energy > 0.01 and not l is DirectionalLight3D:
			var r: float = l.get("omni_range") if l is OmniLight3D else l.get("spot_range")
			print("LUCE ", n.get_path_to(l), " ", l.get_class().left(4), " ", l.global_position.snappedf(0.1), " e ", snappedf(l.light_energy, 0.1),
					" r ", snappedf(r, 0.1), " ", l.light_color.to_html(false), " ombra " if l.shadow_enabled else "", "" if l.is_visible_in_tree() else " spenta")
	var re := RegEx.create_from_string("(?i)lamp|caten|cavo|appes|corda|secchi|gancio|tenda|telo|bandier|lantern|insegn|liane|striscion|campan")
	for m: Node3D in n.find_children("*", "Node3D", true, false):
		if re.search(String(m.name)) and not (m is Light3D) and not (m is CollisionObject3D) and m.is_visible_in_tree():
			var b := (m.global_transform * (m as MeshInstance3D).get_aabb()) if m is MeshInstance3D else AABB(m.global_position, Vector3.ZERO)
			print("NOME ", n.get_path_to(m), " ", b.position.snappedf(0.1), " ", b.size.snappedf(0.1))
	# le mesh grandi: muri e gusci
	var grandi: Array = []
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.mesh:
			var b := m.global_transform * m.get_aabb()
			var mat := m.get_active_material(0)
			grandi.append([b.size.length(), "MURO %s %s %s mat %s" % [n.get_path_to(m), b.position.snappedf(0.1), b.size.snappedf(0.1), (mat.resource_name + " " + mat.get_class()) if mat else "-"]])
	grandi.sort_custom(func(x, y): return x[0] > y[0])
	for g in grandi.slice(0, 26):
		print(g[1])
	get_tree().quit()
