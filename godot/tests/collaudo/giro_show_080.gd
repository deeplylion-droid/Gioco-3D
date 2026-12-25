extends "res://tests/show/scatti_show.gd"
## Collaudo 0.8.0 (squadra interfaccia, che lo show non l'ha costruito): la vasca dello show da punti dati a mano, e i quattro bambini veri da vicino.
## La lista ha una riga per scatto: nome tappa prepara px py pz qx qy qz campo; «nome tappa prepara vero I» il bambino I dal corridoio, davanti e di fianco.
## Uso: tools/scatto_sicuro.sh res://tests/collaudo/giro_show_080.gd <cartella> <lista>


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var wm := get_node_or_null("/root/WaterManager")
	if wm:
		wm.quality = 2
	Grafica.salva_su_disco = false
	DirAccess.make_dir_recursive_absolute(a[1])
	get_tree().root.scaling_3d_scale = 1.0
	var v: VascaShow = null
	var tappa := ""
	var cam: Camera3D
	for r in FileAccess.get_file_as_string(a[2]).split("\n", false):
		var c := r.strip_edges().split(" ", false)
		if c.is_empty() or c[0].begins_with("#"):
			continue
		if v == null or tappa != c[1]:
			if v:
				v.get_parent().free()
			v = PROVA.crea(self, false, StringName(c[1]), c[1] == "tribuna")
			tappa = c[1]
			cam = Camera3D.new()
			cam.near = 0.05
			v.get_parent().add_child(cam)
		var viste := []
		if c[3] == "vero":
			var p: Vector3 = v.pubblico.posti_veri[int(c[4])] + Vector3(0, 0.95, 0)
			viste = [["_davanti", p + Vector3(0.25, 0.35, -1.5), p, 45.0], ["_lato", p + Vector3(1.4, 0.4, -0.5), p, 45.0]]
		else:
			var n := []
			for k in range(3, 10):
				n.append(float(c[k]))
			viste = [["", Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]), n[6]]]
		_prepara(v, c[2].trim_suffix("_senza"))
		v.lei.corpo.visible = not c[2].ends_with("_senza")       # («culla_senza»: la stessa posa senza lei, per capire che cosa è suo)
		if c[2] == "culla":
			print("lei ", v.lei.dove, " emersa ", v.lei.emersa, " corpo ", v.lei.corpo.global_position)
		for w: Array in viste:
			cam.look_at_from_position(w[1], w[2])
			cam.fov = w[3]
			cam.make_current()
			for i in 10:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(a[1].path_join(c[0] + w[0] + ".jpg"), 0.92)
			print("salvato ", c[0] + w[0])
	OS.kill(OS.get_process_id())
