extends Node
## Una zona da sola con la nave viva, prima (ferma, muri asciutti) e dopo (all'estremo, coi suoi muri che piangono).
## Uso: tools/scatto_sicuro.sh res://tests/nave/scatti_zona.gd <cartella> <scena.tscn> <fotogrammi di costruzione> <bagnato> <forza> \
##   nome,ox,oy,oz,mx,my,mz ...      (occhio e mira nello spazio della zona)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	DirAccess.make_dir_recursive_absolute(a[0])
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Grafica.imposta("antialiasing", 2)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	r.add_child(we)
	var z := (load(a[1]) as PackedScene).instantiate() as Node3D
	r.add_child(z)
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.near = 0.05
	cam.far = 120.0
	r.add_child(cam)
	cam.make_current()
	var prima := a[5].split(",")
	cam.look_at_from_position(Vector3(float(prima[1]), float(prima[2]), float(prima[3])), Vector3(float(prima[4]), float(prima[5]), float(prima[6])))
	for i in int(a[2]):
		await get_tree().process_frame
	var vesti := ZoneCapitolo.new()
	if z.get_node_or_null(^"Guscio"):
		vesti._vesti_rapide(z)
	Nave.imposta_forza(float(a[4]), 0.0)
	Nave.zona = null
	for riga in a.slice(5):
		var c := riga.split(",")
		cam.look_at_from_position(Vector3(float(c[1]), float(c[2]), float(c[3])), Vector3(float(c[4]), float(c[5]), float(c[6])))
		for dopo in [false, true]:
			Nave.bagnato = float(a[3]) if dopo else 0.0
			Nave.aria = 0.6 if dopo else 0.0
			Nave.ferma_a(1.0 if dopo else 0.0)
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var f := a[0].path_join("%s_%s.jpg" % [c[0], "dopo" if dopo else "prima"])
			get_viewport().get_texture().get_image().save_jpg(f, 0.9)
			print("salvato ", f)
	vesti.free()
	print("memoria massima del processo %d MB" % (OS.get_static_memory_peak_usage() / 1048576))
	get_tree().quit()
