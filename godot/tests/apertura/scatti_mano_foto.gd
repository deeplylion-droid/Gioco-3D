extends Node
## La mano con la foto nera, da sola (niente corridoio: pochi secondi). Prova più posizioni del polso.
## Uso: ... run.gd -- res://tests/apertura/scatti_mano_foto.gd <cartella> px,py,pz,dx,dy,dz,nx,ny,nz [...]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Grafica.imposta("profondita_campo", false)
	var r := Node3D.new()
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	r.add_child(we)
	var terra := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	terra.add_child(cs)
	r.add_child(terra)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	get_tree().root.add_child(r)
	for i in 5:
		await get_tree().process_frame
	p.input_enabled = false
	var k := 0
	for v: String in (a.slice(2) if a.size() > 2 else PackedStringArray(["-"])):
		if v != "-":
			var n := v.split_floats(",")
			PrologoFoto.POLSO = Vector3(n[0], n[1], n[2])
			PrologoFoto.DITA = Vector3(n[3], n[4], n[5])
			PrologoFoto.DORSO = Vector3(n[6], n[7], n[8])
		var f := PrologoFoto.new()
		r.add_child(f)
		f.prepara(p)
		while f.t < 0.2:
			await get_tree().process_frame
			f.avanza(0.12)
		Lente.palpebre(0.0, 0.0)
		f.quadro._luce.light_color = PrologoFoto.ROSA
		f.quadro.set_process(false)
		for i in 4:
			await get_tree().process_frame
			f.quadro._luce.light_energy = 0.9
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[1].path_join("m%d.jpg" % k), 0.92)
		print("salvato ", k)
		k += 1
		f.fine()
		await get_tree().process_frame
	print("memoria massima del processo")
	get_tree().quit()
