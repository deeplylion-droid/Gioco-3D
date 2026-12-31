extends Node
## Il giro col solo joypad nel gioco vero (build 0.6.0, joypad in tutto il gioco), con eventi finti del joypad e
## nessun tasto della tastiera né del mouse: dal titolo (A su Nuova partita), lo spot saltato tenendo A, il caricamento,
## la sala (camminare, guardare, correre, saltare, abbassarsi, spruzzare, aspirare, usare), la pausa (Start, la croce
## fino a Comandi, A, B, l'album delle Polaroid, Start per riprendere), una morte saltata tenendo A e la ripartenza, il
## visore delle Polaroid chiuso con A e il riepilogo del capitolo chiuso con A, che torna al titolo.
## Stampa l'elenco dei punti provati (PUNTO: …).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_joypad_giro.gd

const TITOLO := "res://scenes/ui/menu_principale.tscn"
const SALA := "res://scenes/sala_principale.tscn"

var _ok := 0
var _ko := 0
var _punti: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		print("  KO    ", cosa)
	_punti.append(("ok  " if cond else "KO  ") + cosa)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _bottone(b: JoyButton, premuto: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = b
	e.pressed = premuto
	e.pressure = 1.0 if premuto else 0.0
	Input.parse_input_event(e)


func _premi(b: JoyButton) -> void:
	_bottone(b, true)
	await _frames(2)
	_bottone(b, false)
	await _frames(2)


func _tieni(b: JoyButton, secondi: float, finche: Callable = Callable()) -> void:
	_bottone(b, true)
	for i in int(secondi * 60.0):
		await get_tree().process_frame
		if finche.is_valid() and finche.call():
			break
	_bottone(b, false)
	await _frames(2)


func _asse(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _pulsante(radice: Node, testo: String) -> Button:
	for b in radice.find_children("*", "Button", true, false):
		if (b as Button).text == testo:
			return b
	return null


func _run() -> void:
	Grafica.salva_su_disco = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	print("Il titolo")
	get_tree().change_scene_to_file(TITOLO)
	await _frames(8)
	var menu := get_tree().current_scene
	var voci: Array = menu.call(&"voci")
	check(_focus() == voci[0], "titolo: Nuova partita ha il focus")
	GameState.snapshot = {"scene": "res://finta.tscn"}
	await _premi(JOY_BUTTON_A)
	var spot: Node = null
	var ts := Time.get_ticks_msec()      # (lo spot parte quando i thread l'hanno letto: secondi veri, non fotogrammi)
	while Time.get_ticks_msec() - ts < 20000:
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			if n is LettoreSpot:
				spot = n
		if spot:
			break
	check(spot != null, "A su Nuova partita fa partire lo spot")
	if spot:
		await _tieni(JOY_BUTTON_A, 4.0, func(): return not is_instance_valid(spot) or not spot.is_inside_tree() or bool(spot.get(&"_finito")))
		check(not is_instance_valid(spot) or bool(spot.get(&"_finito")), "lo spot si salta tenendo A")
	print("Il caricamento e la sala")
	var t0 := Time.get_ticks_msec()
	var arrivato := false
	while (Time.get_ticks_msec() - t0) / 1000.0 < 300.0:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == SALA and GameState.player and is_instance_valid(GameState.player):
			arrivato = true
			break
	check(arrivato, "senza toccare niente si arriva alla sala (%.0f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	if not arrivato:
		_fine()
		return
	for i in 900:
		if not Dissolvenza.presente(get_tree()):
			break
		await get_tree().process_frame
	await _frames(30)
	var p := GameState.player
	var da := p.global_position
	# (all'inizio della sala i comandi arrivano dopo la scena d'apertura)
	var attesa := 0
	while not p.input_enabled and attesa < 60 * 60:
		await get_tree().process_frame
		attesa += 1
	check(p.input_enabled, "i comandi arrivano da soli dopo l'apertura della sala (%.1f s), senza premere niente" % (attesa / 60.0))
	da = p.global_position
	_asse(JOY_AXIS_LEFT_Y, -1.0)
	await _frames(60)
	_asse(JOY_AXIS_LEFT_Y, 0.0)
	await _frames(20)
	check(p.global_position.distance_to(da) > 0.8, "levetta sinistra: cammina (%.2f m)" % p.global_position.distance_to(da))
	var yaw0 := p.yaw
	_asse(JOY_AXIS_RIGHT_X, 1.0)
	await _frames(30)
	_asse(JOY_AXIS_RIGHT_X, 0.0)
	await _frames(2)
	check(absf(wrapf(p.yaw - yaw0, -PI, PI)) > 0.5, "levetta destra: si guarda intorno (%.0f gradi)" % rad_to_deg(absf(wrapf(p.yaw - yaw0, -PI, PI))))
	_asse(JOY_AXIS_LEFT_Y, -1.0)
	await _premi(JOY_BUTTON_LEFT_STICK)
	await _frames(40)
	var corre := p.sta_correndo()
	_asse(JOY_AXIS_LEFT_Y, 0.0)
	await _frames(20)
	check(corre, "L3: corre")
	var y0 := p.global_position.y
	_bottone(JOY_BUTTON_A, true)
	var su := 0.0
	for i in 30:
		await get_tree().physics_frame
		su = maxf(su, p.global_position.y - y0)
	_bottone(JOY_BUTTON_A, false)
	await _frames(60)
	check(su > 0.3, "A: salta (%.2f m)" % su)
	_bottone(JOY_BUTTON_B, true)
	await _frames(40)
	var giu := p.is_crouching
	_bottone(JOY_BUTTON_B, false)
	await _frames(40)
	check(giu, "B: si abbassa")
	var pack := p.water_pack
	if pack:
		pack.suck_enabled = true
		_asse(JOY_AXIS_TRIGGER_LEFT, 1.0)
		await _frames(20)
		var aspira := pack.is_sucking or Input.is_action_pressed(&"suck")
		_asse(JOY_AXIS_TRIGGER_LEFT, 0.0)
		await _frames(5)
		_asse(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		await _frames(20)
		var spruzza := pack.is_spraying or Input.is_action_pressed(&"spray")
		_asse(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		await _frames(5)
		check(aspira and spruzza, "LT aspira e RT spruzza con lo zaino (aspira %s, spruzza %s)" % [pack.is_sucking or aspira, spruzza])
	_bottone(JOY_BUTTON_X, true)
	await _frames(1)
	var usa := Input.is_action_pressed(&"interact")
	_bottone(JOY_BUTTON_X, false)
	await _frames(2)
	check(usa, "X: usa e raccoglie (l'azione interact)")

	print("La pausa")
	await _premi(JOY_BUTTON_START)
	await _frames(3)
	var overlay := Game.get_node("PauseOverlay") as CanvasLayer
	check(get_tree().paused and overlay.visible, "Start apre la pausa")
	var b_comandi := _pulsante(overlay, "Comandi")
	var passi := 0
	while _focus() != b_comandi and passi < 10:
		await _premi(JOY_BUTTON_DPAD_DOWN)
		passi += 1
	check(_focus() == b_comandi, "la croce scorre le voci fino a Comandi (%d passi)" % passi)
	await _premi(JOY_BUTTON_A)
	await _frames(3)
	check(Game.find_child("Comandi", true, false) is SchermataComandi, "A apre i comandi sopra la pausa")
	await _premi(JOY_BUTTON_B)
	await _frames(3)
	check(Game.find_child("Comandi", true, false) == null and overlay.visible, "B li chiude e torna alla pausa")
	var b_album := _pulsante(overlay, "Polaroid")
	if b_album:
		passi = 0
		while _focus() != b_album and passi < 10:
			await _premi(JOY_BUTTON_DPAD_DOWN)
			passi += 1
		await _premi(JOY_BUTTON_A)
		await _frames(5)
		var album := Game.find_child("Album", true, false)
		check(album != null and not overlay.visible, "A apre l'album delle Polaroid")
		await _premi(JOY_BUTTON_B)
		await _frames(5)
		check(overlay.visible, "B chiude l'album e torna alla pausa")
	else:
		check(false, "nella pausa c'è l'album delle Polaroid")
	await _premi(JOY_BUTTON_START)
	await _frames(3)
	check(not get_tree().paused and not overlay.visible, "Start riprende il gioco")

	print("Una morte, saltata tenendo A")
	GameState.kill_player(&"medusa")
	await _frames(20)
	var ds: Node = null
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if n.get_script() and String(n.get_script().resource_path).ends_with("death_sequence.gd"):
			ds = n
	var invito := String((ds.get(&"_hint") as Label).text) if ds else ""
	check(ds != null and invito.contains("A"), "la scena di morte dice di tenere A («%s»)" % invito)
	var t_morte := Time.get_ticks_msec()
	await _tieni(JOY_BUTTON_A, 3.0, func(): return not GameState.is_dying)
	var ripartito := false
	# (secondi veri, non fotogrammi: chi muore appena entrato aspetta lo script che si sta compilando)
	while Time.get_ticks_msec() - t_morte < 20000:
		await get_tree().process_frame
		if not GameState.is_dying and GameState.player and is_instance_valid(GameState.player) and GameState.player != p:
			ripartito = true
			break
	check(ripartito, "tenendo A si salta e si riparte (%.1f s)" % ((Time.get_ticks_msec() - t_morte) / 1000.0))

	print("Il visore delle Polaroid e il riepilogo del capitolo")
	var pv_scr := load("res://scripts/ui/photo_viewer.gd") as GDScript
	var pv := pv_scr.new() as Node
	var img := Image.create(64, 80, false, Image.FORMAT_RGB8)
	img.fill(Color(0.8, 0.75, 0.7))
	pv.set(&"texture", ImageTexture.create_from_image(img))
	get_tree().root.add_child(pv)
	await _frames(30)
	await _premi(JOY_BUTTON_A)
	await _frames(40)
	check(not is_instance_valid(pv) or pv.is_queued_for_deletion() or not pv.is_inside_tree() or bool(pv.get(&"_closing")),
			"A chiude il visore delle Polaroid")
	if is_instance_valid(pv) and pv.is_inside_tree():
		pv.queue_free()
	var rc := RiepilogoCapitolo.mostra(get_tree().current_scene)
	for i in 600:
		await get_tree().process_frame
		if rc.pronto_al_tasto():
			break
	var t_rc := float(rc.get(&"_t"))
	await _premi(JOY_BUTTON_A)
	var chiuso := not is_instance_valid(rc) or bool(rc.get(&"_fatto"))
	var al_titolo := false
	var t_titolo := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_titolo < 20000:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == TITOLO:
			al_titolo = true
			break
	check(chiuso and al_titolo, "il riepilogo del capitolo si chiude con A e torna al titolo (A dopo %.1f s, prima che torni da solo)" % t_rc)
	_fine()


func _fine() -> void:
	for a in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		_asse(a, 0.0)
	print("")
	for punto in _punti:
		print("PUNTO: ", punto)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
