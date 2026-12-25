extends Node
## Le acque basse affiancate: 4, 15 e 40 cm su un fondo piatto, con la schiuma di riva di prima (fila dietro) e di adesso
## (davanti). Il fondo di una vaschetta si deve vedere: la schiuma sta solo contro i bordi.
## Uso: tools/scatto_sicuro.sh res://tests/collaudo/banco_acque_basse.gd <file.jpg> [preset]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[2] if a.size() > 2 else "alto")
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.5, 0.55, 0.6)
	we.environment.ambient_light_energy = 0.5
	we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(we)
	var l := OmniLight3D.new()
	l.omni_range = 14.0
	l.light_energy = 2.0
	add_child(l)
	l.position = Vector3(0, 3.5, -1)
	var piastrelle := StandardMaterial3D.new()
	piastrelle.albedo_color = Color(0.16, 0.36, 0.40)
	var bordo := StandardMaterial3D.new()
	bordo.albedo_color = Color(0.5, 0.42, 0.3)
	var stili := ["stile_1_limpida", "stile_2_torbida", "stile_1_limpida"]
	var alte := [0.04, 0.15, 0.40]
	for fila in 2:
		for i in 3:
			var c := Vector3((i - 1) * 2.4, 0.0, -2.4 * (1 - fila))
			_scatola(c + Vector3(0, -0.05, 0), Vector3(2.0, 0.1, 2.0), piastrelle)
			for lato: Array in [[Vector3(1.04, 0.25, 0), Vector3(0.08, 0.6, 2.16)], [Vector3(-1.04, 0.25, 0), Vector3(0.08, 0.6, 2.16)],
					[Vector3(0, 0.25, 1.04), Vector3(2.0, 0.6, 0.08)], [Vector3(0, 0.25, -1.04), Vector3(2.0, 0.6, 0.08)]]:
				_scatola(c + lato[0], lato[1], bordo)
			var w := WaterBody.new()
			w.size = Vector2(2, 2)
			w.position = c
			w.max_level = 0.5
			w.bottom = 0.0
			w.level = alte[i]
			var st: WaterStyle = load("res://addons/acqua/presets/%s.tres" % stili[i]).duplicate()
			st.foam_shore_width = 0.22
			w.style = st
			w.capture_env_cubemap = false
			add_child(w)
			if fila == 0:
				w.material.set_shader_parameter(&"alta", 100.0)
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 4.6, 3.4), Vector3(0, 0, -1.0))
	cam.current = true
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(a[1], 0.92)
	print("salvato ", a[1])
	print("memoria massima del processo")
	OS.kill(OS.get_process_id())


func _scatola(p: Vector3, s: Vector3, m: Material) -> void:
	var i := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	i.mesh = b
	i.material_override = m
	i.position = p
	add_child(i)
