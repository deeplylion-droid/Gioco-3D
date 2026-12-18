extends Node
## Collaudo 0.6.0 (9682c6c7), punto 2: i due cartelli degli aiuti a disegni (Hud.mostra_cartello): i comandi
## all'inizio (12 s) e lo zaino quando lo prendi (10 s), con la tastiera e col joypad, dagli occhi negli interni (davanti
## allo zaino-pompa: lo sfondo vero del primo cartello e del secondo). Non schiariti. CA:.
## Per ogni cartello e dispositivo: scatti a 0,5 s, a metà, nella sfumata (a 0,5 s dalla fine), a 0,2 s dopo la fine;
## poi il cartello insieme a un messaggio (show_message) e al disegno d'azione dello zaino, per vedere se si coprono;
## e il cambio di dispositivo a cartello aperto (si ridisegna). Stampa posizione e misura del cartello sullo schermo e
## quelle del messaggio e del disegno d'azione.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 1280x720 (o 1920x1080) --fixed-fps 60 --script res://tests/run.gd --
##   res://tests/collaudo/cartelli_scatti.gd <cartella>

const PARTI_SALA := preload("res://tests/collaudo/parti_sala.gd")
var cart := ""
var ps
var pl: Player
var hud: Hud
var zaino: Node3D


func _ready() -> void:
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _secondi(s: float) -> void:
	await _fisica(int(s * 60.0))


func _joy(si: bool) -> void:
	var e: InputEvent
	if si:
		e = InputEventJoypadButton.new()
		(e as InputEventJoypadButton).button_index = JOY_BUTTON_X
	else:
		e = InputEventKey.new()
		(e as InputEventKey).keycode = KEY_E
	Tasti.nota(e)


func _rett(c: Control) -> String:
	if c == null or not c.is_visible_in_tree():
		return "-"
	var r := c.get_global_rect()
	return "(%d,%d %dx%d)" % [r.position.x, r.position.y, r.size.x, r.size.y]


func _scatta(nome: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cart.path_join(nome + ".jpg"), 0.92)
	var c := hud.cartello()
	var msg := hud.get(&"_message") as Control
	var com := hud.get(&"_comando") as Control
	print("CA: scatto %s: cartello %s alfa %.2f, messaggio %s, disegno %s %s, schermo %s" % [nome, _rett(c),
			(hud.get(&"_cartello") as Control).modulate.a, _rett(msg) if msg and msg.modulate.a > 0.01 and String((msg as Label).text) != "" else "-",
			hud.disegno_mostrato, _rett(com), get_viewport().get_visible_rect().size])


func _run() -> void:
	cart = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	ps = PARTI_SALA.new()
	ps.raggio = 30.0
	var radice: Node3D = await ps.carica(get_tree(), ["Interni"])
	pl = ps.giocatore
	hud = pl.get_node(^"HUD") as Hud
	pl.camera.make_current()
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	for n in radice.find_children("*", "Area3D", true, false):
		if n is PackPickup:
			zaino = n
	# davanti allo zaino, a 2,5 m (il disegno d'azione non c'è ancora: oltre la portata di 2,3 m)
	var t := zaino.global_position
	var sp := pl.get_world_3d().direct_space_state
	var migliore := Vector3.FORWARD
	var lib := 0.0
	for k in 16:
		var d := Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0))
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(t + d * 0.2 + Vector3.UP * 0.5, t + d * 4.0 + Vector3.UP * 0.5, Layers.WORLD))
		var l := 4.0 if h.is_empty() else t.distance_to(h.position)
		if l > lib:
			lib = l
			migliore = d
	var lontano := t + migliore * minf(2.8, lib - 0.3)
	var vicino := t + migliore * 1.2
	pl.teleport(lontano)
	await _fisica(5)
	pl.look_at_point(t)
	ps.accendi(lontano + Vector3.UP * 1.6, t)
	await _fisica(30)
	for voce in [["comandi", Hud.CARTELLO_COMANDI, 12.0], ["zaino", Hud.CARTELLO_ZAINO, 10.0]]:
		for joy in [false, true]:
			_joy(joy)
			await _fisica(2)
			var nome := "%s_%s" % [voce[0], "joypad" if joy else "tastiera"]
			var dur: float = voce[2]
			# (su llvmpipe un secondo di gioco è un minuto: il tempo del cartello si porta avanti a mano; la durata vera
			# la misura la sonda senza schermo)
			hud.mostra_cartello(voce[1], dur)
			await _secondi(0.5)
			await _scatta(nome + "_0_5s")
			hud.set(&"_cartello_left", 0.5)
			await _fisica(2)
			await _scatta(nome + "_sfumata")
			await _secondi(0.7)
			await _scatta(nome + "_finito")
	# il cartello dello zaino insieme al messaggio e al disegno d'azione (davanti allo zaino, nella portata)
	pl.teleport(vicino)
	await _fisica(5)
	for i in 20:
		pl.look_at_point(t)
		await get_tree().physics_frame
	for joy in [false, true]:
		_joy(joy)
		hud.mostra_cartello(Hud.CARTELLO_ZAINO, 10.0)
		hud.show_message("Raccolto: Zaino-pompa")
		await _secondi(0.3)
		await _scatta("zaino_con_messaggio_e_disegno_%s" % ("joypad" if joy else "tastiera"))
		hud.set(&"_cartello_left", 0.01)
		await _fisica(3)
	# il cambio di dispositivo a cartello aperto
	_joy(false)
	hud.mostra_cartello(Hud.CARTELLO_COMANDI, 12.0)
	await _fisica(5)
	await _scatta("cambio_prima_tastiera")
	_joy(true)
	await _fisica(3)
	await _scatta("cambio_dopo_joypad")
	print("CA: finito")
	get_tree().quit()
