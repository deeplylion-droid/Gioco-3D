extends Node
## I campioni delle squadre (res://riscaldamento/<squadra>/) compilano tutti, col renderer vero: una cartella per volta,
## ogni materiale disegnato davvero, e la memoria liberata fra una cartella e l'altra (tutti insieme nel riscaldamento
## non stanno nella memoria della CI su llvmpipe). Gli errori di compilazione li vede l'elenco della CI («vietato»):
## "SHADER ERROR" e gli errori di pipeline finiscono nel registro. Non controlla gli scatti al primo uso.
## Con argomenti: solo quelle cartelle.

const LATO := 64
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(vero: bool, cosa: String) -> void:
	if vero:
		_ok += 1
	else:
		_ko += 1
		printerr("  FALLITO ", cosa)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	GameState.save_to_disk = false
	if RenderingServer.get_rendering_device() == null:
		printerr("  FALLITO serve il renderer vero")
		get_tree().quit(1)
		return
	var solo := OS.get_cmdline_user_args().slice(1)
	var cartelle := {}
	for p in RiscaldamentoShader.campioni(".tres") + RiscaldamentoShader.campioni(".tscn"):
		var c := p.get_base_dir().get_file()
		if solo.is_empty() or solo.has(c):
			cartelle.get_or_add(c, []).append(p)
	check(not cartelle.is_empty(), "ci sono dei campioni")
	for c: String in cartelle:
		var t := Time.get_ticks_msec()
		await _cartella(cartelle[c])
		await _frames(4)
		print("  %s: %d campioni, %.1f s" % [c, cartelle[c].size(), (Time.get_ticks_msec() - t) / 1000.0])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)


func _cartella(percorsi: Array) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(LATO, LATO)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var sole := DirectionalLight3D.new()
	sole.shadow_enabled = true
	sole.rotation_degrees = Vector3(-50, 30, 0)
	sv.add_child(sole)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 3)
	sv.add_child(cam)
	cam.current = true
	for p: String in percorsi:
		var ris := ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE)
		check(ris != null, p + ": si carica")
		if ris == null:
			continue
		var n: Node
		if ris is PackedScene:
			n = (ris as PackedScene).instantiate()
		else:
			var m := ris as Material
			check(m != null and (not m is ShaderMaterial or (m as ShaderMaterial).shader != null), p + ": è un materiale col suo shader")
			if m == null:
				continue
			match RiscaldamentoShader._modo(m):
				Shader.MODE_SPATIAL:
					var mi := MeshInstance3D.new()
					mi.mesh = SphereMesh.new()
					mi.material_override = m
					n = mi
				Shader.MODE_CANVAS_ITEM:
					var r := ColorRect.new()
					r.size = Vector2(LATO, LATO)
					r.material = m
					n = r
				Shader.MODE_SKY:
					var env := Environment.new()
					env.background_mode = Environment.BG_SKY
					env.sky = Sky.new()
					env.sky.sky_material = m
					var we := WorldEnvironment.new()
					we.environment = env
					n = we
				_:
					check(false, p + ": un tipo di shader che il riscaldamento non disegna")
					continue
		sv.add_child(n)
		for g in n.find_children("*", "GPUParticles3D", true, false):
			(g as GPUParticles3D).emitting = true
		await _frames(3)
		n.queue_free()
	await _frames(1)
	sv.queue_free()
