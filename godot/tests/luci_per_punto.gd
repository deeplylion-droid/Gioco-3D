extends "res://tests/analisi_costo.gd"
## Quante lampade toccano ogni punto che si vede, vista per vista: la scheda le calcola tutte, una per una, per ogni pixel, e per quelle con
## l'ombra legge anche l'ombra (una decina di letture ciascuna). Si contano i punti colpiti da una griglia di raggi, contro le collisioni.
## Uso, senza schermo: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/luci_per_punto.gd <zona di analisi_costo>

const GRIGLIA := Vector2i(48, 27)


func _run() -> void:
	zona = OS.get_cmdline_user_args()[1]
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	seed(1)
	Grafica.applica_preset("alto")
	if ResourceLoader.exists("res://scripts/game/ombre_ferme.gd"):
		(load("res://scripts/game/ombre_ferme.gd") as GDScript).set(&"attesa", 0.02)
	var viste := await _monta()
	await _fotogrammi(90)
	await get_tree().physics_frame
	var spazio := get_viewport().find_world_3d().direct_space_state
	var luci: Array = get_tree().root.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool:
		return l.is_visible_in_tree() and not l is DirectionalLight3D and l.light_energy > 0.0)
	for nome: String in viste:
		var v: Array = viste[nome]
		var t := Transform3D(Basis.IDENTITY, v[0]).looking_at(v[1])
		var alto := tan(deg_to_rad(float(v[2]) * 0.5))
		var punti := 0
		var tot := 0
		var con_ombra := 0
		var peggio := 0
		var chi := {}
		for y in GRIGLIA.y:
			for x in GRIGLIA.x:
				var s := Vector2((x + 0.5) / GRIGLIA.x * 2.0 - 1.0, 1.0 - (y + 0.5) / GRIGLIA.y * 2.0)
				var d := (t.basis * Vector3(s.x * alto * 16.0 / 9.0, s.y * alto, -1.0)).normalized()
				var q := PhysicsRayQueryParameters3D.create(v[0], (v[0] as Vector3) + d * 60.0)
				var r := spazio.intersect_ray(q)
				if r.is_empty():
					continue
				punti += 1
				var qui := 0
				for l: Light3D in luci:
					var da: Vector3 = (r["position"] as Vector3) - l.global_position
					# (la dissolvenza da lontano: spenta del tutto la scheda non la calcola)
					if l.distance_fade_enabled and l.global_position.distance_to(v[0]) > l.distance_fade_begin + l.distance_fade_length:
						continue
					if da.length() > l.get_param(Light3D.PARAM_RANGE):
						continue
					if l is SpotLight3D and rad_to_deg((-l.global_basis.z).angle_to(da)) > (l as SpotLight3D).spot_angle:
						continue
					qui += 1
					con_ombra += int(l.shadow_enabled)
					chi[l] = int(chi.get(l, 0)) + 1
				tot += qui
				peggio = maxi(peggio, qui)
		var n := maxi(punti, 1)
		print("LUCI %s %s: %d punti, lampade per punto %.1f (con l'ombra %.1f), al più %d" % [zona, nome, punti, float(tot) / n, float(con_ombra) / n, peggio])
		var ord := chi.keys()
		ord.sort_custom(func(a: Light3D, b: Light3D) -> bool: return chi[a] > chi[b])
		for l: Light3D in ord.slice(0, 14):
			print("LUCI      %3d%% dei punti  %s, raggio %.1f, energia %.2f%s" % [100 * chi[l] / n, get_tree().root.get_path_to(l), l.get_param(Light3D.PARAM_RANGE),
					l.light_energy, ", ombra" if l.shadow_enabled else ""])
	get_tree().quit()
