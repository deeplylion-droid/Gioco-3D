extends Node
## Collaudo della candidata 0.6.1: prendere lo zaino dalla rastrelliera dello stanzino dagli occhi del giocatore (con la
## tastiera), prima e dopo: il disegno «prendere» col tasto, poi «Raccolto: Zaino-pompa». ZP:.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 1280x720 --script res://tests/run.gd --
##   res://tests/collaudo/zaino_prendi.gd <cartella>

const PARTI_SALA := preload("res://tests/collaudo/parti_sala.gd")
var cart := ""


func _ready() -> void:
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _scatta(nome: String, hud: Hud) -> void:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cart.path_join(nome + ".jpg"), 0.92)
	print("ZP: scatto %s: disegno «%s», messaggio «%s»" % [nome, hud.disegno_mostrato, (hud.get(&"_message") as Label).text if hud.get(&"_message") and float(hud.get(&"_msg_left")) > 0.0 else ""])


func _run() -> void:
	cart = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	var ps = PARTI_SALA.new()
	ps.raggio = 30.0
	var radice: Node3D = await ps.carica(get_tree(), ["Interni"])
	var pl: Player = ps.giocatore
	var hud := pl.get_node(^"HUD") as Hud
	pl.camera.make_current()
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	for n in get_tree().root.find_children("*", "Node", true, false):
		if n is Neon and (n as Neon).modalita == Neon.Modalita.SFARFALLA:
			(n as Neon).modalita = Neon.Modalita.STABILE
	var e := InputEventKey.new()
	e.keycode = KEY_E
	Tasti.nota(e)
	var zaino: PackPickup = null
	for n in radice.find_children("*", "Area3D", true, false):
		if n is PackPickup:
			zaino = n
	if zaino == null:
		print("ZP: DIFETTO zaino non trovato")
		get_tree().quit()
		return
	var t := zaino.global_position
	print("ZP: zaino in %s" % t.snappedf(0.01))
	# davanti, dal lato della stanza (la rastrelliera è contro il muro a +x degli interni: la stanza verso -x del mondo)
	var inn := radice.get_node(^"Interni") as Node3D
	var fuori := inn.global_basis * Vector3(-1, 0, 0)
	var sp := pl.get_world_3d().direct_space_state
	var base := t + fuori * 1.3
	var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(base + Vector3.UP * 1.0, base + Vector3.DOWN * 3.0, Layers.WORLD))
	var piedi: Vector3 = (h.position as Vector3) if not h.is_empty() else Vector3(base.x, 0.0, base.z)
	pl.teleport(piedi + Vector3.UP * 0.05)
	await _fisica(5)
	ps.accendi(piedi + Vector3.UP * 1.6, t)
	for i in 40:
		pl.look_at_point(t)
		await get_tree().physics_frame
	await _scatta("zaino_prima", hud)
	zaino.interact(pl)
	await _fisica(20)
	await _scatta("zaino_dopo", hud)
	print("ZP: zaino preso %s, zaino del giocatore %s" % [not is_instance_valid(zaino) or not zaino.is_inside_tree() or not zaino.visible, pl.water_pack.equipped if pl.water_pack else "-"])
	print("ZP: finito")
	get_tree().quit()
