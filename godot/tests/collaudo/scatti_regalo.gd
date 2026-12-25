extends Node
## Il regalo alla fossa nella sala vera, dagli occhi del giocatore. Uso: scatti_regalo.gd <cartella> [preset] [secondi/separati]

const PARTI := ["Sala/Architettura", "Sala/AreaBimbi", "Sala/Luci", "Vasche/VascaBimbi1", "Vasche/VascaBimbi2", "Vasche/AcquaVascaBimbi1",
	"Vasche/AcquaVascaBimbi2", "Vasche/AcquaFossaBimbi", "Polaroid", "Gioco/LeiSbuca"]
var _s := preload("res://tests/collaudo/parti_sala.gd").new()


func _ready() -> void:
	_run.call_deferred()


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[2] if a.size() > 2 else "basso")
	RenderingServer.render_loop_enabled = false
	_s.raggio = 5.0
	await _s.carica(get_tree(), PARTI)
	var l := _s.radice.get_node(^"Gioco/LeiSbuca") as LeiSbuca
	_s.sempre.append(l)
	_s.sempre.append(_s.radice.get_node(^"Polaroid/Polaroid09"))
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	l.esito = &"non_trovato"
	var p: Player = _s.giocatore
	p.camera.make_current()
	var x := l.punto_sbuca.global_transform
	p.teleport(x * Vector3(0.0, 0.6, 8.0))
	p.look_at_point(l.punto_sbuca.global_position + Vector3.UP * 1.9)
	for i in 60 * 14:
		await get_tree().physics_frame
		if l.fase == LeiSbuca.Fase.GUARDA:
			break
	await _passi(90)
	var bordo := l._sul_bordo_della_fossa(2.0)
	p.teleport(x * Vector3(0.35, 0.6, 3.75))
	await _passi(2)
	print("accese ", _s.accendi(p.camera.global_position, bordo))
	for t in (a[3].split("/") if a.size() > 3 else PackedStringArray(["1.3", "1.7", "2.6", "4.6"])):
		while l._dono == null or l._regalo_t < float(t):
			p.look_at_point(bordo + Vector3.UP * (0.75 if float(t) > 4.0 else 0.35))
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		get_viewport().get_texture().get_image().save_png(a[1].path_join("regalo_%s.png" % t))
		print("salvato ", t)
	get_tree().quit()
