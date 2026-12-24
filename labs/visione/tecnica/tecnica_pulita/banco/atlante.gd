extends Node3D
## Luci con ombra tutte FERME: quante mappe d'ombra si rifanno a ogni fotogramma, a regime? (atlante 4096)
var vp: RID
func _box(p: Vector3, s: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; mi.mesh = b; mi.material_override = m; add_child(mi); mi.position = p
func _misura(nome: String) -> void:
	for i in 40: await get_tree().process_frame
	var dr := []
	for i in 12:
		await RenderingServer.frame_post_draw
		dr.append(RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
	var s := 0
	for d in dr: s += d
	print("ATLANTE %s: draw delle ombre a fotogramma, media %.0f (%s)" % [nome, s / 12.0, str(dr)])
func _ready() -> void:
	vp = get_viewport().get_viewport_rid()
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 1.6, 6)
	var m := StandardMaterial3D.new()
	_box(Vector3(0, -0.1, 0), Vector3(40, 0.2, 40), m)
	for i in 200: _box(Vector3(randf_range(-12, 12), randf_range(0, 2.4), randf_range(-20, 4)), Vector3.ONE * 0.2, m)
	_run.call_deferred()
func _metti(tipo: String, n: int, passo: float) -> Array:
	var out := []
	for i in n:
		var l: Light3D
		if tipo == "omni": l = OmniLight3D.new(); (l as OmniLight3D).omni_range = 7.0
		else: l = SpotLight3D.new(); (l as SpotLight3D).spot_range = 8.0; (l as SpotLight3D).spot_angle = 60.0; l.rotation_degrees.x = -90
		l.shadow_enabled = true; l.position = Vector3(-8 + (i % 5) * 4, 3.4, 2 - (i / 5) * passo); add_child(l); out.append(l)
	return out
func _run() -> void:
	for q in [[2, 2, 3, 4], [3, 3, 3, 4]]:
		for k in 4: get_viewport().set_positional_shadow_atlas_quadrant_subdiv(k, q[k])
		for c in [[1, 0], [4, 0], [8, 0], [0, 8], [0, 16], [7, 15]]:
			var a := _metti("omni", c[0], 5.0) + _metti("spot", c[1], 6.0)
			await _misura("quadranti %s, %d omni + %d spot" % [str(q), c[0], c[1]])
			for l in a: l.free()
	get_tree().quit()
