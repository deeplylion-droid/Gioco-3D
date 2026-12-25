extends Node3D
func _t() -> float:
	return Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
func _aspetta(n := 10) -> void:
	for i in n: await get_tree().process_frame
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.position.z = 4
	var mi := MeshInstance3D.new(); mi.mesh = BoxMesh.new(); add_child(mi)
	_run.call_deferred(cam)
func _run(cam: Camera3D) -> void:
	await _aspetta()
	var base := _t()
	print("MEM finestra %s: base %.0f MB; reflection_count %s" % [str(get_window().size), base, ProjectSettings.get_setting("rendering/reflections/reflection_atlas/reflection_count")])
	var s := ReflectionProbe.new(); s.size = Vector3(10, 10, 10); add_child(s)
	await _aspetta()
	print("MEM +1 ReflectionProbe: +%.0f MB" % (_t() - base)); base = _t()
	var we := WorldEnvironment.new(); var e := Environment.new(); we.environment = e; e.background_mode = Environment.BG_COLOR; add_child(we)
	await _aspetta(4); base = _t()
	for c in [["ssao", func(): e.ssao_enabled = true; RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH, false, 0.5, 2, 50, 300)],
			["ssil", func(): e.ssil_enabled = true],
			["ssr mezza", func(): e.ssr_enabled = true],
			["ssr intera", func(): RenderingServer.environment_set_ssr_half_size(false)],
			["nebbia 64", func(): e.volumetric_fog_enabled = true],
			["glow", func(): e.glow_enabled = true],
			["dof", func(): var a := CameraAttributesPractical.new(); a.dof_blur_far_enabled = true; cam.attributes = a],
			["smaa", func(): get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA],
			["taa", func(): get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED; get_viewport().use_taa = true],
			["msaa 4x", func(): get_viewport().use_taa = false; get_viewport().msaa_3d = Viewport.MSAA_4X]]:
		(c[1] as Callable).call()
		await _aspetta(5)
		print("MEM %s: %+.0f MB (totale %.0f)" % [c[0], _t() - base, _t()]); base = _t()
	get_tree().quit()
