extends Node
## Quanto costa un fotogramma della sala, e a chi. Da un punto fermo spegne un gruppo alla volta e stampa: triangoli, disegni e oggetti
## che il motore disegna davvero (vista e ombre a parte) e il tempo. I conti valgono anche su una scheda vera; i tempi del
## Vulkan software dicono solo chi pesa di più, non quanti millisecondi fa il gioco.
## Uso (sotto render.lock, con xvfb): ... --script res://tests/run.gd -- res://tests/squadre/sala/misura_fotogramma.gd [preset=alto] [viste=soglia,centro] [gruppi=...|no]

const FOTOGRAMMI := 5

var _cam := Camera3D.new()
var _l: Node


func _opz(nome: String, base: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(nome + "="):
			return a.trim_prefix(nome + "=")
	return base


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(_opz("preset", "alto"))
	Engine.set_meta(&"precarica_torre_spento", true)
	if "grigio" in OS.get_cmdline_user_args():
		get_tree().node_added.connect(_ingrigisci)
	get_tree().change_scene_to_file("res://scenes/sala_principale.tscn")
	if "senza_ombre_ferme" in OS.get_cmdline_user_args():
		OmbreFerme.attive = false
	OmbreFerme.attesa = 0.02
	for i in 16:
		await _uno()
		print("F avvio %d %.1f s" % [i, Time.get_ticks_msec() / 1000.0])
	_l = get_tree().current_scene
	_l.add_child(_cam)
	_cam.fov = 75.0
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var viste: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/squadre/sala/viste_fotogramma.json"))
	for v in _opz("viste", ",".join(viste.keys())).split(","):
		_cam.global_position = Vector3(viste[v][0][0], viste[v][0][1], viste[v][0][2])
		_cam.look_at(Vector3(viste[v][1][0], viste[v][1][1], viste[v][1][2]))
		_cam.make_current()
		await _misura(v, "tutto")
		_passi()
		var w := _cam.get_world_3d().environment
		print("F ambiente: sfondo %d nebbia %s ssao %s ssil %s ssr %s bagliore %s sdfgi %s cielo %s; scala %.2f msaa %d taa %s; atlante %d; nebbia %s" % [w.background_mode, w.volumetric_fog_enabled,
				w.ssao_enabled, w.ssil_enabled, w.ssr_enabled, w.glow_enabled, w.sdfgi_enabled, w.sky, get_viewport().scaling_3d_scale, get_viewport().msaa_3d, get_viewport().use_taa,
				get_viewport().positional_shadow_atlas_size, ProjectSettings.get_setting("rendering/environment/volumetric_fog/volume_size")])
		var gruppi := _opz("gruppi", "Interni,Tecnici,Risalita,Player,Sala/AngoloPalloni,Sala/AngoloScatoloni,Sala/Dettagli,Sala/AreaBimbi,Sala/Oggetti,Sala/Luci,Sala/PavimentiBagnati,Sala/SuperficiBagnate,LuciSala,Gioco/EnigmaAcquari,CieloSala,Mascotte,Vasca,Vasche,Piscina,Sala/Architettura,Sala/Cupola,gi,nebbia,composito,ombre")
		if gruppi == "luci":
			await _una_luce_alla_volta()
			continue
		if gruppi == "no":
			continue
		for g in gruppi.split(","):
			var rimetti := _spegni(g)
			if rimetti.is_valid():
				await _misura(v, "senza " + g)
				rimetti.call()
			else:
				print("F ? ", g)
	get_tree().quit()


## Col solo argomento «grigio»: un materiale per tutti, niente rimbalzo né nebbia. I conti di triangoli e disegni sono gli stessi e la
## scena intera ci sta in memoria (coi materiali veri e il preset alto no: la compilazione del Vulkan software passa i 30 GB).
var _grigio := StandardMaterial3D.new()


func _ingrigisci(n: Node) -> void:
	if n is GeometryInstance3D:
		_grigio.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		(n as GeometryInstance3D).material_override = _grigio
	elif n is VoxelGI or n is GPUParticles3D or n is FogVolume or n is Decal or n is ReflectionProbe:
		(n as Node3D).visible = false
	elif n is WorldEnvironment:
		(n as WorldEnvironment).compositor = null
		if (n as WorldEnvironment).environment:
			(n as WorldEnvironment).environment.volumetric_fog_enabled = false


func _spegni(g: String) -> Callable:
	if g.begins_with("env:"):
		# una proprietà dell'Environment della sala, spenta (chi la riaccende da solo si vede dalla stampa)
		var w := get_viewport().get_camera_3d().get_world_3d().environment
		var nome := g.trim_prefix("env:")
		print("F %s era %s" % [nome, w.get(nome)])
		var com: Variant = w.get(nome)
		w.set(nome, false if com is bool else (Environment.BG_COLOR if nome == "background_mode" else null))
		return func(): w.set(nome, com)
	match g:
		"niente3d":
			get_viewport().disable_3d = true
			return func(): get_viewport().disable_3d = false
		"viste":
			var vv := get_tree().root.find_children("*", "SubViewport", true, false).filter(func(n): return n.render_target_update_mode != SubViewport.UPDATE_DISABLED)
			vv.map(func(n): print("F vista ", n.get_path(), " ", n.size, " modo ", n.render_target_update_mode))
			var com := vv.map(func(n): return n.render_target_update_mode)
			vv.map(func(n): n.render_target_update_mode = SubViewport.UPDATE_DISABLED)
			return func(): for i in vv.size(): vv[i].render_target_update_mode = com[i]
		"acque":
			var aa := get_tree().root.find_children("*", "", true, false).filter(func(n): return n is WaterBody and n.is_processing())
			aa.map(func(n): print("F acqua ", _l.get_path_to(n), " ", n.ripple_sim.size if n.ripple_sim else null, " vista ", n.is_visible_in_tree()))
			aa.map(func(n): n.set_process(false))
			return func(): aa.map(func(n): n.set_process(true))
		"particelle":
			var pp := get_tree().root.find_children("*", "GPUParticles3D", true, false).filter(func(n): return n.visible)
			pp.map(func(n): if n.is_visible_in_tree(): print("F particelle ", _l.get_path_to(n), " ", n.amount, " emette ", n.emitting))
			pp.map(func(n): n.visible = false)
			return func(): pp.map(func(n): n.visible = true)
		"gi":
			var gg := _l.find_children("*", "VoxelGI", true, false).filter(func(n): return n.visible)
			gg.map(func(n): n.visible = false)
			return func(): gg.map(func(n): n.visible = true)
		"ombre":
			var ll := _l.find_children("*", "Light3D", true, false).filter(func(n): return n.shadow_enabled)
			ll.map(func(n): n.shadow_enabled = false)
			return func(): ll.map(func(n): n.shadow_enabled = true)
		"nebbia", "composito":
			var e := get_tree().root.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment
			if g == "nebbia":
				e.environment.volumetric_fog_enabled = false
				return func(): e.environment.volumetric_fog_enabled = true
			var c := e.compositor
			e.compositor = null
			return func(): e.compositor = c
	var n := _l.get_node_or_null(g)
	if n == null:
		return Callable()
	if n is Node3D:
		if not (n as Node3D).visible:
			return Callable()
		(n as Node3D).visible = false
		return func(): (n as Node3D).visible = true
	var figli := n.find_children("*", "Node3D", true, false).filter(func(x): return x.visible and not (x.get_parent() is Node3D))
	figli.map(func(x): x.visible = false)
	return func(): figli.map(func(x): x.visible = true)


## I tempi passo per passo che il motore ha preso per l'ultimo fotogramma (solo i più lunghi).
func _passi() -> void:
	var rd := RenderingServer.get_rendering_device()
	var n := rd.get_captured_timestamps_count()
	var v := []
	for i in n - 1:
		v.append([(rd.get_captured_timestamp_gpu_time(i + 1) - rd.get_captured_timestamp_gpu_time(i)) / 1000000,
				(rd.get_captured_timestamp_cpu_time(i + 1) - rd.get_captured_timestamp_cpu_time(i)) / 1000, rd.get_captured_timestamp_name(i)])
	v.sort_custom(func(a, b): return a[0] + a[1] > b[0] + b[1])
	var vp := get_viewport().get_viewport_rid()
	print("F passi (%d): gpu %.0f ms cpu %.0f ms preparazione %.0f ms; script %.0f fisica %.0f ms" % [n, RenderingServer.viewport_get_measured_render_time_gpu(vp),
			RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.get_frame_setup_time_cpu(),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
	for x in v.slice(0, 14):
		print("F   gpu %6d ms cpu %6d ms  %s" % x)


## Tutte le ombre spente, poi una alla volta: quanto ridisegna ogni luce quando è già pronta da un po'. Una luce ferma su cose ferme
## deve dare zero: chi non dà zero si muove, cambia, o ha dentro qualcosa che si muove.
func _una_luce_alla_volta() -> void:
	var ll := _l.find_children("*", "Light3D", true, false).filter(func(n): return n.shadow_enabled and n.is_visible_in_tree())
	ll.map(func(n): n.shadow_enabled = false)
	for i in 3:
		await _uno()
	var vp := get_viewport().get_viewport_rid()
	for x in ll:
		if not is_instance_valid(x):
			continue
		var n := x as Light3D
		n.shadow_enabled = true
		var r := []
		for i in 3:
			await _uno()
			r.append(RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000)
		n.shadow_enabled = false
		if r[-1] > 0: print("F luce %-55s %s d%.0f r%.1f en%.2f | migliaia per fotogramma %s" % [String(_l.get_path_to(n)).right(55), n.get_class().left(4),
				n.global_position.distance_to(_cam.global_position), n.get_param(Light3D.PARAM_RANGE), n.light_energy, r])
	ll.map(func(n): if is_instance_valid(n): n.shadow_enabled = true)


func _uno() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _misura(vista: String, cosa: String) -> void:
	await _uno()
	var t := Time.get_ticks_usec()
	var tempi := []
	for i in FOTOGRAMMI:
		await _uno()
		var o := Time.get_ticks_usec()
		tempi.append((o - t) / 1000)
		t = o
	tempi.sort()
	var vp := get_viewport().get_viewport_rid()
	var r := []
	for tipo in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		for info in [RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME]:
			r.append(RenderingServer.viewport_get_render_info(vp, tipo, info))
	print("F %-9s %-26s %6d ms | vista %8d tri %5d dis | ombre %8d tri %5d dis" % ([vista, cosa, tempi[FOTOGRAMMI / 2]] + r))
