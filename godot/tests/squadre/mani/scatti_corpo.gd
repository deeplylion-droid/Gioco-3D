extends Node
## Le pose di CorpoOmbra viste da fuori, di fianco e di tre quarti. Uso: ... -- res://tests/squadre/mani/scatti_corpo.gd <cartella>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var cart := OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cart)
	var r := Node3D.new()
	get_tree().root.add_child(r)
	var cam := Camera3D.new()
	r.add_child(cam)
	cam.current = true
	cam.fov = 40.0
	cam.look_at_from_position(Vector3(-3.4, 1.5, -5.6), Vector3(0.0, 0.8, 0.0))
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.8, 2.6, 0.0)
	l.shadow_enabled = true
	r.add_child(l)
	var t := MeshInstance3D.new()
	t.mesh = PlaneMesh.new()
	(t.mesh as PlaneMesh).size = Vector2(12, 12)
	r.add_child(t)
	var k := 0
	for nome: StringName in [&"fermo", &"mira", &"seduto", &"sdraiato", &"fermo"]:
		var o := CorpoOmbra.new()
		o.solo_ombra = false
		o.con_lancia = true
		r.add_child(o)
		o.position = Vector3((k - 2) * 1.35, 0.0, 0.0)
		o._teso = 1.0 if k == 4 else 0.0
		o.posa(nome, 0.0, 1.0)
		k += 1
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cart.path_join("corpo.png"))
	print("SALVATO")
	get_tree().quit()
