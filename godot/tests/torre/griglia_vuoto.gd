extends Node
## Il vuoto vero della torre in una griglia, per trovare la strada degli scarichi (tools/torre_scarichi_rotta.py):
## per ogni cella di LATO m, 1 se una sfera di RAGGIO m ci tocca qualcosa.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/torre/griglia_vuoto.gd <file>

const LATO := 0.35
const RAGGIO := 0.34
const DA := Vector3(20.2, -20.0, -26.0)
const N := Vector3i(57, 48, 63)


func _ready() -> void:
	var t: SalaTorre = load("res://scenes/sala/torre/sala_torre.tscn").instantiate()
	t.crea_luci = true
	t.oblo_lei = false
	t.set(&"inseguimento_scena", null)
	t.set(&"scarichi", false)
	add_child(t)
	for i in 4:
		await get_tree().physics_frame
	var sp := t.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = RAGGIO
	q.shape = s
	q.collision_mask = 0xFFFFFFFF
	var out := PackedByteArray()
	out.resize(N.x * N.y * N.z)
	for y in N.y:
		for z in N.z:
			for x in N.x:
				q.transform.origin = DA + (Vector3(x, y, z) + Vector3.ONE * 0.5) * LATO
				out[(y * N.z + z) * N.x + x] = 1 if not sp.intersect_shape(q, 1).is_empty() else 0
	var f := FileAccess.open(OS.get_cmdline_user_args()[1], FileAccess.WRITE)
	f.store_buffer(out)
	f.close()
	print("GRIGLIA piene %d su %d" % [out.count(1), out.size()])
	get_tree().quit()
