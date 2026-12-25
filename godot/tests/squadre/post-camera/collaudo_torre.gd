extends Node
## La torre con l'inseguimento montato, com'è nel gioco, per guardare la bocca del tubo. Le mesh a più di [param raggio] metri dalla
## bocca si tolgono, altrimenti non sta nella memoria del renderer software: non si accende niente a mano.
## Uso (render.lock): ... res://tests/run.gd -- res://tests/squadre/post-camera/collaudo_torre.gd <cartella> [preset] [raggio]

const VISTE := {
	"cgradini": [Vector3(36.6, -17.9, -14.6), Vector3(37.9, -18.3, -17.4)],
	"cfondo": [Vector3(37.3, -18.3, -12.4), Vector3(39.4, -18.4, -17.4)],
	"cvolo": [Vector3(38.2, -15.2, -15.6), Vector3(38.6, -18.8, -17.6)],
	"flangia_su": [Vector3(37.0, -17.4, -16.2), Vector3(39.9, -17.0, -18.6)],
	"flangia_giu": [Vector3(37.4, -18.6, -15.6), Vector3(39.9, -19.0, -17.4)],
	"dentro": [Vector3(37.2, -18.15, -17.4), Vector3(42.0, -18.4, -17.4)],
	"oblo": [Vector3(35.9, -18.4, -13.2), Vector3(40.0, -18.3, -13.7)],
}


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	_vai.call_deferred()


func _vai() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[2] if a.size() > 2 else "alto")
	var raggio := float(a[3]) if a.size() > 3 else 14.0
	var env: Environment = load("res://addons/grafica/sala/ambiente_sala.tres").duplicate()
	env.volumetric_fog_enabled = false
	env.ssr_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	GameState.luci = GameState.Luci.BLACKOUT
	var torre: SalaTorre = load("res://scenes/sala/torre/sala_torre.tscn").instantiate()
	if torre.inseguimento_scena == null:
		torre.inseguimento_scena = load("res://scenes/sala/torre/sala_inseguimento.tscn")
	add_child(torre)
	for i in 30:
		await get_tree().process_frame
	print("inseguimento montato: ", torre.inseguimento)
	var bocca := Vector3(39.0, -18.2, -17.4)
	var tolte := 0
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		var b := g.global_transform * g.get_aabb()
		if bocca.distance_to(bocca.clamp(b.position, b.end)) > raggio:
			g.visible = false
			tolte += 1
	print("mesh tolte %d" % tolte)
	var cam := Camera3D.new()
	cam.fov = 75
	add_child(cam)
	cam.current = true
	RenderingServer.render_loop_enabled = true
	for n: String in VISTE:
		cam.look_at_from_position(VISTE[n][0], VISTE[n][1], Vector3.UP)
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[1].path_join(n + ".jpg"), 0.92)
		print("scatto ", n, " ", Time.get_ticks_msec() / 1000)
	get_tree().quit()
