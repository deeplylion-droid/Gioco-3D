extends "res://tests/griglia/scatti_griglia.gd"
## Le luci che arrivano in un punto, con energia, ombra e sagoma. PUNTO="0,1,11" PRESET=basso ... che_luci.gd <parte>

func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"precarica_torre_spento", &"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset(OS.get_environment("PRESET") if OS.get_environment("PRESET") != "" else "alto")
	await _carica(OS.get_cmdline_user_args()[1])
	cam = Camera3D.new()
	radice.add_child(cam)
	cam.make_current()
	_vai({"pos": [0, 1.6, 18.6], "yaw": 0.0})
	await _fisica(120)
	var c := OS.get_environment("PUNTO").split_floats(",")
	var p := Vector3(c[0], c[1], c[2])
	for n in get_tree().root.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if not l.is_visible_in_tree() or l.light_energy < 0.01:
			continue
		var d := l.global_position.distance_to(p)
		var portata := 999.0
		var dentro := true
		if l is OmniLight3D:
			portata = (l as OmniLight3D).omni_range
		elif l is SpotLight3D:
			portata = (l as SpotLight3D).spot_range
			dentro = rad_to_deg((-l.global_basis.z).angle_to(p - l.global_position)) < (l as SpotLight3D).spot_angle + 3.0
		if d < portata and dentro:
			print("LUCE %-60s energia %6.2f  a %.1f m su %.0f  ombra %s  sagoma %s  colore %s  cull %x" % [String(get_tree().root.get_path_to(l)).right(60), l.light_energy, d,
					portata, l.shadow_enabled, l.light_projector != null, l.light_color, l.light_cull_mask])
	print("RISULTATO: finito")
	get_tree().quit()
