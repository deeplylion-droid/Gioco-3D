extends Node
## Le cose dell'apertura negli interni, dagli occhi del giocatore, senza la scena dello squalo: il contorno, le orme, le scarpe,
## il televisore e il cavo. Uso: tools/scatto_sicuro.sh res://tests/apertura/scatti_interni.gd <cartella> [viste] [preset]

const VISTE := {
	"contorno": [Vector3(12.6, 1.6, -1.3), Vector3(15.0, 0.0, -1.3)],
	"alzato": [Vector3(14.5, 1.6, -1.3), Vector3(11.0, 0.7, -1.4)],
	"orme": [Vector3(13.6, 1.6, -1.2), Vector3(11.4, 0.0, -0.95)],
	"scarpe": [Vector3(7.4, 1.6, -5.4), Vector3(9.1, 0.1, -5.7)],
	"tue": [Vector3(8.0, 1.6, -6.9), Vector3(9.06, 0.15, -7.05)],
	"tele": [Vector3(13.9, 1.6, -1.2), Vector3(15.6, 0.3, -2.2)],
	"cavo": [Vector3(9.5, 1.6, -1.2), Vector3(6.2, 0.0, -2.5)],
}
const RAGGIO := 9.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[3] if a.size() > 3 else "alto")
	get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
	await get_tree().scene_changed
	var level := get_tree().current_scene
	for i in 300:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and i > 20:
			break
	var p := GameState.player
	p.input_enabled = false
	p.set_physics_process(false)
	for c in p.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var tutti := {}
	for v: VisualInstance3D in level.find_children("*", "VisualInstance3D", true, false):
		if not p.is_ancestor_of(v):
			tutti[v] = v.visible
	print("pronto a %d s" % (Time.get_ticks_msec() / 1000))
	for nome in (a[2].split(",") if a.size() > 2 else PackedStringArray(VISTE.keys())):
		var c: Array = VISTE[nome]
		for v: VisualInstance3D in tutti:
			if is_instance_valid(v):
				var dove := v.global_position if v is Light3D else v.global_transform * v.get_aabb().get_center()
				v.visible = tutti[v] and not v is ReflectionProbe and dove.distance_to(c[0]) < RAGGIO
		p.global_position = c[0] - Vector3.UP * p.stand_eye_height
		p.reset_physics_interpolation()
		var d: Vector3 = c[1] - c[0]
		p.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		for i in 14:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[1].path_join(nome + ".jpg"), 0.93)
		print("salvato ", nome, " a %d s" % (Time.get_ticks_msec() / 1000))
	print("memoria massima del processo")
	get_tree().quit()
