extends Node
## Tre scatti di lei fuori dall'acqua, dagli occhi del giocatore: niente getto, acqua chiara, la sua, e mentre beve.
## Uso: xvfb-run ... godot --path godot --rendering-driver vulkan --script res://tests/run.gd -- res://tests/scatti_difesa.gd <cartella>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var fuori: String = OS.get_cmdline_user_args()[1]
	for b: Array in [[Vector3(30, 0.2, 30), Vector3(0, -0.1, 0)], [Vector3(30, 8, 0.3), Vector3(0, 4, -5)]]:
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		(m.mesh as BoxMesh).size = b[0]
		var c := StandardMaterial3D.new()
		c.albedo_color = Color(0.32, 0.34, 0.36)
		m.material_override = c
		add_child(m)
		m.position = b[1]
		m.create_trimesh_collision()
	var l := OmniLight3D.new()
	l.position = Vector3(1.6, 3.2, 3.2)
	l.omni_range = 12.0
	l.light_energy = 1.6
	add_child(l)
	var p: Player = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	for nome: String in ["niente", "chiara", "sua", "beve"]:
		var a := AcquaDiLei.new()
		a.pelo = 0.0
		var m := Marker3D.new()
		a.add_child(m)
		a.punti_uscita = [m] as Array[Node3D]
		a.letale = false
		add_child(a)
		p.teleport(Vector3(0, 0, 3.4), 0.0)
		SensoDiLei.azzera()
		await get_tree().physics_frame
		a.chiama()
		while a.fase != AcquaDiLei.Fase.SU:
			await get_tree().physics_frame
		for i in 40:
			p.look_at_point(a._viso.global_position + Vector3.DOWN * 0.4)
			if nome == "chiara":
				a.risposte.chiara = 2.0
			elif nome == "sua":
				a.risposte.sua = 2.0
			elif nome == "beve" and i == 0:
				a._bevi()
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/difesa_%s.jpg" % [fuori, nome], 0.9)
		print("SCATTO ", nome)
		a.queue_free()
		for i in 4:
			await get_tree().physics_frame
	get_tree().quit()
