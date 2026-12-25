extends Node
## Le due mani sul volantino del portello, nel finale: chiude il giocatore vero, tenendo E.
## Uso: ... --fixed-fps 20 --script res://tests/run.gd -- res://tests/squadre/mani/scatti_portello.gd <cartella> [preset]
const SCENA := preload("res://tests/squadre/tunnel/scena_finale.gd")

var cart := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset(a[2] if a.size() > 2 else "alto")
	var sala := SCENA.costruisci(get_tree())
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	for i in 12:
		await get_tree().physics_frame
	var p := GameState.player
	for c in p.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	p.water_pack.set_equipped(true, false)
	Input.action_press(&"interact")
	sala.chiudi_portello()
	while Corpo.di(p).scala._ruota == 0:
		await get_tree().process_frame
	for n in 7:
		for i in 7:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(cart.path_join("%d.png" % n))
		print("SALVATO ", n, " polsi ", Corpo.di(p).braccia[0].corto, Corpo.di(p).braccia[1].corto, " dist ", p.global_position.distance_to(sala._volantino.global_position))
	OS.kill(OS.get_process_id())
