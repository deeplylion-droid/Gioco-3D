extends Node
## Collaudo 0.6.0, seconda candidata (92aee53a): i due cartelli con «Raccolto: …» aperto, tastiera e joypad, dagli
## occhi negli interni davanti allo zaino-pompa (col disegno d'azione sotto il mirino). CB:.
## Per ogni cartello e dispositivo: messaggio dopo il cartello e cartello dopo il messaggio (aperto, nella sfumata);
## il cartello scade col messaggio ancora visibile (il messaggio deve restare fermo); il messaggio dopo torna al centro.
## Misura sullo schermo (rettangoli globali): messaggio contro cartello (aria >= Hud.ARIA_CARTELLO), contro gli altri
## elementi in basso, dentro lo schermo, a destra del cartello; cartello contro gli altri elementi. Stampa DIFETTO.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 1280x720 (o 1920x1080) --fixed-fps 60 --script res://tests/run.gd --
##   res://tests/collaudo/cartelli_msg.gd <cartella>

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


var difetti := 0


func _g(c: Control) -> Rect2:
	return c.get_global_rect() if c != null and c.is_visible_in_tree() else Rect2()


## Il testo del messaggio in coordinate globali (Hud.rettangolo_messaggio è nelle coordinate del suo genitore).
func _msg() -> Rect2:
	var r: Rect2 = hud.rettangolo_messaggio()
	if r.size == Vector2.ZERO:
		return r
	var m := hud.get(&"_message") as Control
	return Rect2(r.position + m.get_global_rect().position - m.get_rect().position, r.size)


func _s(r: Rect2) -> String:
	return "-" if r.size == Vector2.ZERO else "(%d,%d %dx%d)" % [r.position.x, r.position.y, r.size.x, r.size.y]


func _altri() -> Array:
	var out := []
	for c in [["comando", hud.get(&"_comando")], ["macchia", hud.get(&"_macchia")], ["aiuto", hud.get(&"_hint")], ["serbatoio", hud.get(&"_tank_bar")]]:
		var n: Control = c[1]
		if n.is_visible_in_tree() and n.modulate.a > 0.0 and (c[0] != "aiuto" or float(hud.get(&"_hint_left")) > 0.0):
			out.append([c[0], n.get_global_rect()])
	return out


func _controlla(nome: String, col_cartello: bool) -> void:
	var m := _msg()
	var c := _g(hud.cartello())
	var schermo := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	var righe := ["CB: %s: messaggio %s cartello %s alfa %.2f schermo %s" % [nome, _s(m), _s(c),
			(hud.get(&"_cartello") as Control).modulate.a, schermo.size]]
	if m.size == Vector2.ZERO:
		righe.append("CB:   DIFETTO %s: messaggio non visibile" % nome)
	else:
		if not schermo.encloses(m):
			righe.append("CB:   DIFETTO %s: messaggio fuori dallo schermo" % nome)
		if col_cartello and c.size != Vector2.ZERO:
			var aria := m.position.x - c.end.x
			righe.append("CB:   aria a destra del cartello %.0f px, centro y messaggio %.0f, cartello y %.0f-%.0f" % [aria, m.get_center().y, c.position.y, c.end.y])
			if c.grow(Hud.ARIA_CARTELLO - 0.5).intersects(m):
				righe.append("CB:   DIFETTO %s: messaggio sotto il cartello (aria %.0f)" % [nome, aria])
			if aria < 0.0:
				righe.append("CB:   DIFETTO %s: messaggio non a destra del cartello" % nome)
		for a in _altri():
			if (a[1] as Rect2).intersects(m):
				righe.append("CB:   DIFETTO %s: messaggio su %s %s" % [nome, a[0], _s(a[1])])
	if c.size != Vector2.ZERO:
		for a in _altri():
			if (a[1] as Rect2).intersects(c):
				righe.append("CB:   DIFETTO %s: cartello su %s %s" % [nome, a[0], _s(a[1])])
	for r in righe:
		print(r)
		if "DIFETTO" in r:
			difetti += 1


func _scatta(nome: String, col_cartello := true) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cart.path_join(nome + ".jpg"), 0.92)
	_controlla(nome, col_cartello)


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
	var vicino := t + migliore * 1.2
	pl.teleport(vicino)
	await _fisica(5)
	ps.accendi(vicino + Vector3.UP * 1.6, t)
	for i in 30:
		pl.look_at_point(t)
		await get_tree().physics_frame
	print("CB: disegno d'azione %s" % hud.disegno_mostrato)
	var dims := get_viewport().get_visible_rect().size
	var pref := "%dx%d_" % [dims.x, dims.y]
	for voce in [["comandi", Hud.CARTELLO_COMANDI, 12.0], ["zaino", Hud.CARTELLO_ZAINO, 10.0]]:
		for joy in [false, true]:
			_joy(joy)
			await _fisica(2)
			var nome: String = pref + "%s_%s" % [voce[0], "joypad" if joy else "tastiera"]
			# 1. il messaggio dopo il cartello
			hud.mostra_cartello(voce[1], voce[2])
			await _fisica(3)
			hud.show_message("Raccolto: Zaino-pompa")
			await _fisica(10)
			await _scatta(nome + "_aperto")
			# 2. il cartello scade col messaggio ancora visibile: il messaggio resta fermo
			hud.set(&"_msg_left", 2.0)
			hud.set(&"_cartello_left", 0.5)
			await _fisica(6)
			var prima := _msg()
			await _scatta(nome + "_sfumata")
			await _fisica(40)
			var dopo := _msg()
			var cv := (hud.get(&"_cartello") as Control).visible
			print("CB: %s scaduto: cartello visibile %s, messaggio prima %s dopo %s" % [nome, cv, _s(prima), _s(dopo)])
			if cv:
				print("CB:   DIFETTO %s: il cartello non è scaduto" % nome)
				difetti += 1
			if not prima.is_equal_approx(dopo):
				print("CB:   DIFETTO %s: il messaggio si è spostato quando il cartello è scaduto" % nome)
				difetti += 1
			await _scatta(nome + "_scaduto", false)
			# 3. il messaggio dopo torna al centro
			hud.set(&"_msg_left", 0.0)
			await _fisica(2)
			hud.show_message("Raccolto: Tessera magnetica del personale")
			await _fisica(3)
			var mc := _msg()
			var dx := mc.get_center().x - dims.x / 2.0
			print("CB: %s messaggio dopo %s, scarto dal centro %.0f px" % [nome, _s(mc), dx])
			if absf(dx) > 2.0:
				print("CB:   DIFETTO %s: il messaggio dopo non torna al centro" % nome)
				difetti += 1
			await _scatta(nome + "_dopo_centro", false)
			# 4. il cartello che compare sopra un messaggio già visibile
			hud.mostra_cartello(voce[1], voce[2])
			await _fisica(3)
			await _scatta(nome + "_cartello_sopra_messaggio")
			hud.set(&"_cartello_left", 0.01)
			hud.set(&"_msg_left", 0.01)
			await _fisica(4)
	print("CB: finito, difetti %d" % difetti)
	get_tree().quit()
