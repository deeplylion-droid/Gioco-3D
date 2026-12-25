extends Node
## Test della messa in scena «Il vetro» collegata al titolo vero (MenuScena, MenuRegia): la marea sale da sola, sopra il
## pelo lei non si muove di un millimetro, la linea dell'acqua resta nel suo posto, lei va al vetro e torna, e in ogni
## fase una voce premuta agisce nello stesso fotogramma.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_menu_scena.gd

const TITOLO := "res://scenes/ui/menu_principale.tscn"

var _passed := 0
var _failed := 0
var menu: Node
var scena: MenuScena


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	PrecaricaSala.accesa = false      # (la prova test_catena.gd)
	(load("res://scripts/ui/menu/menu_principale.gd") as GDScript).set(&"visita_forzata", &"normale")   # (non quella dell'ora)
	get_tree().change_scene_to_file(TITOLO)
	await _frames(5)
	menu = get_tree().current_scene
	scena = menu.call(&"scena")
	check(scena != null, "il titolo ha la messa in scena")
	if scena == null:
		_fine()
		return
	print("L'emersione e la linea dell'acqua")
	check(scena.emerge > 0.9 and not scena.acqua.visible, "si parte sott'acqua, guardando in su")
	var fuori := 0
	for i in 60 * 10:
		await get_tree().process_frame
		if scena._t > 4.5:
			var y := scena.linea_schermo().x * 720.0
			fuori += int(y < 480.0 or y > 560.0)
	check(scena.emerge == 0.0 and scena.acqua.visible and is_equal_approx(scena.camera.fov, MenuScena.FOV), "dopo dieci secondi la camera galleggia")
	check(fuori == 0, "la linea resta fra 480 e 560 px")
	check(scena.tentacoli != null and scena.tentacoli.quante_catene() == 21, "i ventuno tentacoli")
	var gocce := GocceOcchi.quante()
	check(gocce == 0, "nessuna goccia sugli occhi: c'è il vetro (%d)" % gocce)

	print("Sopra il pelo è vinile, sotto è viva")
	await _ossa()

	print("La marea sale da sola e una voce la pompa via")
	scena.regia.salta_a(40.0)
	await _frames(3)
	check(absf(scena.acqua.level - 2.65) < 0.03, "a 40 s l'acqua è a %.2f" % scena.acqua.level)
	await _tasto(KEY_DOWN)
	check(scena.regia.fase == MenuRegia.Fase.RITIRA, "un tasto: la pompa parte")
	check(get_viewport().gui_get_focus_owner() == menu.call(&"voci")[1], "e la voce cambia nello stesso momento")

	print("In ogni fase una voce premuta agisce subito")
	for s in [5.0, 30.0, 52.0, 56.0, 65.0, 78.0, 86.0, 100.0]:
		await _giu()
		scena.regia.salta_a(s)
		await _frames(2)
		var voce: Button = menu.call(&"voci")[1]
		voce.grab_focus()
		_manda(KEY_ENTER, true)
		_manda(KEY_ENTER, false)
		var subito: bool = menu.call(&"sottomenu") != null
		check(subito, "a %d s Opzioni si apre nello stesso fotogramma" % int(s))
		if subito:
			(menu.call(&"sottomenu") as Node).queue_free()
			menu.set(&"_sottomenu", null)
			for n in [&"_menu", &"_testata", &"_logo"]:
				(menu.get(n) as CanvasItem).visible = true

	print("Al vetro e ritorno")
	await _giu()
	var posto := scena.statua.global_transform
	scena.regia.salta_a(76.0)
	await _frames(20)
	check(not scena.statua.visible, "a 75 s il piedistallo è vuoto")
	scena.regia.salta_a(91.0)
	await _frames(200)
	var occhio := scena.camera.unproject_position(_occhio())
	check(scena.statua.visible and scena.camera.global_position.distance_to(_occhio()) < 1.35, "a 91 s è al vetro")
	# (senza schermo la vista è quadrata: si guarda dov'è rispetto alla camera, non in pixel)
	var visto := scena.camera.global_transform.affine_inverse() * _occhio()
	var alto := occhio.y / get_viewport().get_visible_rect().size.y
	check(visto.x > 0.0 and visto.x < 0.6 and alto > 0.25 and alto < 0.6, "l'occhio sta a destra delle voci e sopra il pelo (%.2f m, %.2f)" % [visto.x, alto])
	scena.regia.salta_a(104.1)
	var prima := scena.suonati
	await _frames(80)
	check(scena.suonati - prima == 3 or scena.CATALOGO.SUONI.has(&"tre_colpi"), "bussa tre volte, e si sente (%d)" % (scena.suonati - prima))
	scena.tocco()
	await _frames(60 * 5)
	check(scena.statua.visible and scena.statua.global_transform.is_equal_approx(posto) and scena.regia.fase == MenuRegia.Fase.BASSA,
		"un tasto: è di nuovo al suo posto")

	print("Con un pannello aperto la marea sta giù")
	menu.call(&"apri_comandi")
	for i in 60:
		scena.regia.fermo = 60.0 if i == 0 else scena.regia.fermo
		await get_tree().process_frame
	check(scena.regia.fermo == 0.0 and is_equal_approx(scena.livello, MenuRegia.LIVELLO_BASSO), "coi comandi aperti non sale")

	(menu.call(&"sottomenu") as Node).queue_free()
	menu.set(&"_sottomenu", null)
	await _frames(2)

	print("Il vetro si rompe")
	for fretta in [false, true]:
		var p := PassaggioMenu.rompi(get_tree(), scena)
		var fatto := [false]
		p.finito.connect(func(): fatto[0] = true)
		var n := 0
		while not fatto[0] and n < 600:
			if fretta and n == 20:
				_manda(KEY_SPACE, true)
				_manda(KEY_SPACE, false)
			n += 1
			await get_tree().process_frame
		check(fatto[0] and (n < 75 if fretta else n > 120 and n < 200), "si affonda in %.1f s%s" % [n / 60.0, " con un tasto" if fretta else ""])
		p.queue_free()

	print("L'interruttore: messa_in_scena = false è il titolo di prima")
	menu.queue_free()
	await _frames(3)
	var vecchio: Node = (load(TITOLO) as PackedScene).instantiate()
	vecchio.set(&"messa_in_scena", false)
	get_tree().root.add_child(vecchio)
	get_tree().current_scene = vecchio
	await _frames(5)
	check(vecchio.call(&"scena") == null and vecchio.get_node_or_null(^"Sfondo/Acqua") != null
			and (vecchio.get_node(^"Statua/FaroGalleriaSinistro") as Node3D).visible, "niente vetro, le luci e lo specchio di prima")
	_fine()


func _ossa() -> void:
	var sk: Skeleton3D = scena.tentacoli.get_skeleton()
	var senza := {}
	scena.dirige = false
	scena.sguardo = 0.0
	scena.livello = 2.6
	scena.palpebra = 0.0
	await _frames(30)
	var sopra := 0.0
	var sotto := 0.0
	for giro in 40:
		await sk.skeleton_updated
		for b in sk.get_bone_count():
			var riposo := sk.global_transform * sk.get_bone_global_rest(b).origin
			var ora := sk.global_transform * sk.get_bone_global_pose(b).origin
			var d := riposo.distance_to(ora)
			if riposo.y > scena.livello:
				sopra = maxf(sopra, d)
			else:
				sotto = maxf(sotto, d)
			senza[b] = riposo
	check(sopra < 0.001, "sopra il pelo nessun osso si muove (%.2f mm)" % (sopra * 1000.0))
	check(sotto > 0.03 and sotto < 0.25, "sotto i tentacoli ondeggiano (%.0f mm)" % (sotto * 1000.0))
	scena.dirige = true


func _occhio() -> Vector3:
	var sk: Skeleton3D = scena.tentacoli.get_skeleton()
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("occhio")).origin


## Riporta giù l'acqua, com'è da ferma.
func _giu() -> void:
	scena.tocco()
	for i in 60 * 6:
		if scena.regia.fase == MenuRegia.Fase.BASSA:
			break
		await get_tree().process_frame
	await _frames(20)


func _manda(k: Key, giu: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = giu
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _tasto(k: Key) -> void:
	_manda(k, true)
	_manda(k, false)
	await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func check(ok: bool, cosa: String) -> void:
	if ok:
		_passed += 1
		print("  ok  ", cosa)
	else:
		_failed += 1
		print("  FALLITO  ", cosa)


func _fine() -> void:
	print("RISULTATO: %d ok, %d falliti" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)
