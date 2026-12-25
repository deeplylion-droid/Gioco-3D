extends Node
## Locale: che cosa fa rifare al motore le pipeline di tutto quello che c'è già.
var sv: SubViewport
var _fuori := []
var ultimo := [0, 0, 0, 0]


func _ready() -> void:
	_run.call_deferred()


func _quante() -> Array:
	return [int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)),
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))]


func _passo(nome: String, metti: Callable) -> void:
	metti.call()
	var per := []
	for i in 6:
		await get_tree().process_frame
		var q := _quante()
		per.append("m%d s%d d%d z%d" % [q[0] - ultimo[0], q[1] - ultimo[1], q[2] - ultimo[2], q[3] - ultimo[3]] if q != ultimo else "-")
		ultimo = q
	print("RISULTATO %-34s %s" % [nome, per])


func _palla(m: Material, x: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = SphereMesh.new()
	mi.material_override = m
	mi.scale = Vector3.ONE * 0.2
	mi.position = Vector3(x, 0, 0)
	sv.add_child(mi)
	return mi


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	var preset := OS.get_environment("PRESET")
	Grafica.applica_preset(preset if preset != "" else "alto")
	sv = SubViewport.new()
	sv.size = Vector2i(64, 64)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	RiscaldamentoShader.copia_viewport(sv, get_viewport())
	add_child(sv)
	var we := WorldEnvironment.new()
	we.environment = RiscaldamentoShader.ambiente()
	sv.add_child(we)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 3)
	sv.add_child(cam)
	cam.current = true
	var omni := OmniLight3D.new()
	omni.position = Vector3(0, 1, 1.5)
	omni.shadow_enabled = true
	sv.add_child(omni)
	ultimo = _quante()
	await _passo("5 palle diverse", func() -> void:
		for i in 5:
			var m := StandardMaterial3D.new()
			m.emission_enabled = i & 1 == 1
			m.rim_enabled = i & 2 == 2
			m.clearcoat_enabled = i & 4 == 4
			_palla(m, -0.8 + i * 0.4))
	if OS.get_environment("CORTO") == "":
		await _resto_prove()
	await _passo("VoxelGI vuota", func() -> void:
		var g := VoxelGI.new()
		g.size = Vector3.ONE * 8.0
		sv.add_child(g))
	await _passo("VoxelGI cotta qui", func() -> void:
		var g := VoxelGI.new()
		g.size = Vector3.ONE * 4.0
		g.subdiv = VoxelGI.SUBDIV_64
		sv.add_child(g)
		var t := Time.get_ticks_usec()
		g.bake(sv)
		print("RISULTATO cotta in %.0f ms, dati %s" % [(Time.get_ticks_usec() - t) / 1000.0, g.data]))
	print("RISULTATO fine corta")
	Game.esci(0)


func _resto_prove() -> void:
	await _passo("trasparente semplice", func() -> void:
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = 0.5
		_palla(m, 0.1))
	await _passo("niente", func() -> void: pass)
	await _passo("Gorgo a mano", func() -> void:
		var g := MeshInstance3D.new()
		g.mesh = PlaneMesh.new()
		var gm := ShaderMaterial.new()
		gm.shader = load("res://shaders/vortex.gdshader")
		g.material_override = gm
		g.scale = Vector3.ONE * 0.3
		sv.add_child(g))
	await _passo("gli effetti campione, fuori", func() -> void: _fuori = RiscaldamentoShader.effetti_campione())
	await _passo("Gorgo", func() -> void: sv.add_child(_fuori[0]))
	await _passo("palla SSS nascosta", func() -> void:
		var m := StandardMaterial3D.new()
		m.subsurf_scatter_enabled = true
		m.subsurf_scatter_strength = 0.3
		_palla(m, 0.2).visible = false)
	await _passo("SSS", func() -> void:
		var m := StandardMaterial3D.new()
		m.subsurf_scatter_enabled = true
		m.subsurf_scatter_strength = 0.4
		_palla(m, 0.2))
	await _passo("sonda dei riflessi", func() -> void:
		var p := ReflectionProbe.new()
		p.size = Vector3.ONE * 6.0
		sv.add_child(p))
	await _passo("faretto con ombra", func() -> void:
		var l := SpotLight3D.new()
		l.shadow_enabled = true
		l.position = Vector3(0, 0, 2)
		sv.add_child(l))
	await _passo("sole con ombra", func() -> void:
		var l := DirectionalLight3D.new()
		l.shadow_enabled = true
		sv.add_child(l))
	await _passo("omni a doppio paraboloide", func() -> void:
		var l := OmniLight3D.new()
		l.shadow_enabled = true
		l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		l.position = Vector3(0.5, 1, 1.5)
		sv.add_child(l))
	await _passo("VoxelGI vuota", func() -> void:
		var g := VoxelGI.new()
		g.size = Vector3.ONE * 8.0
		sv.add_child(g))
	await _passo("VoxelGI cotta qui", func() -> void:
		var g := VoxelGI.new()
		g.size = Vector3.ONE * 4.0
		g.subdiv = VoxelGI.SUBDIV_64
		sv.add_child(g)
		var t := Time.get_ticks_usec()
		g.bake(sv)
		print("RISULTATO cotta in %.0f ms, dati %s" % [(Time.get_ticks_usec() - t) / 1000.0, g.data]))
	await _passo("un'altra palla", func() -> void:
		var m := StandardMaterial3D.new()
		m.anisotropy_enabled = true
		_palla(m, 0.0))
	print("RISULTATO fine")
	Game.esci(0)
