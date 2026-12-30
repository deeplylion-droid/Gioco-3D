extends Node
## Che cosa fa ridisegnare le ombre di una luce ferma: una stanzetta con quattro luci, e a ogni prova si scrive una cosa sola a ogni
## fotogramma. Stampa quanti disegni di ombre fa il motore a regime. Serve il renderer vero (xvfb-run, --rendering-driver vulkan).

var _luci: Array[Light3D] = []
var _mat: StandardMaterial3D
var _lampada: MeshInstance3D
var _cosa := ""
var _k := 0


func _ready() -> void:
	_run.call_deferred()


func _process(_d: float) -> void:
	_k += 1
	match _cosa:
		"energia della luce":
			for l in _luci:
				l.light_energy = 1.0 + 0.1 * (_k % 2)
		"emissione":
			_mat.emission_energy_multiplier = 1.0 + 0.1 * (_k % 2)
		"emissione, lampada senza ombra":
			_mat.emission_energy_multiplier = 1.0 + 0.1 * (_k % 2)
		"colore del materiale":
			_mat.albedo_color = Color(1, 1, 0.9 + 0.1 * (_k % 2))
		"sposta la lampada":
			_lampada.position.x = 0.01 * (_k % 2)


func _prima() -> void:
	if _cosa == "emissione prima e dopo il disegno":
		_mat.emission_energy_multiplier *= 0.4


func _dopo() -> void:
	if _cosa == "emissione prima e dopo il disegno":
		_mat.emission_energy_multiplier /= 0.4


func _run() -> void:
	LuciBianche.imposta(1.0)
	var r := Node3D.new()
	get_tree().root.add_child(r)
	for i in 6:
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		m.position = Vector3(i - 3, 0, -3)
		r.add_child(m)
	_mat = StandardMaterial3D.new()
	_mat.emission_enabled = true
	_mat.emission = Color.WHITE
	_lampada = MeshInstance3D.new()
	_lampada.mesh = SphereMesh.new()
	_lampada.material_override = _mat
	_lampada.position = Vector3(0, 2, -3)
	r.add_child(_lampada)
	for i in 4:
		var l: Light3D = OmniLight3D.new() if i % 2 == 0 else SpotLight3D.new()
		l.position = Vector3(i - 2, 2.5, -2)
		l.shadow_enabled = true
		r.add_child(l)
		_luci.append(l)
	var c := Camera3D.new()
	r.add_child(c)
	c.make_current()
	RenderingServer.frame_pre_draw.connect(_prima)
	RenderingServer.frame_post_draw.connect(_dopo)
	var vp := get_viewport().get_viewport_rid()
	for cosa: String in ["niente", "energia della luce", "emissione", "emissione prima e dopo il disegno", "colore del materiale", "emissione, lampada senza ombra", "sposta la lampada"]:
		_cosa = cosa
		_lampada.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if cosa.contains("senza ombra") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in 12:
			await RenderingServer.frame_post_draw
		var n := 0
		for i in 6:
			await RenderingServer.frame_post_draw
			n += RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		print("OMBRE RIFATTE, %-36s %.1f disegni a fotogramma" % [cosa + ":", n / 6.0])
	get_tree().quit()
