extends Node
## La foto nera nelle schermate (raccolta e album) e i tasti dei joypad PlayStation e Nintendo.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/interfaccia/test_nera_e_joypad.gd

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _visore(foto: int) -> CanvasLayer:
	var v: CanvasLayer = PolaroidPhoto.VIEWER.new()
	v.set(&"texture", PolaroidPhoto.texture_di(foto))
	add_child(v)
	return v


func _tasto(codice: Key) -> void:
	for giu in [true, false]:
		var e := InputEventKey.new()
		e.keycode = codice
		e.physical_keycode = codice
		e.pressed = giu
		Input.parse_input_event(e)
		await _frames(2)


func _run() -> void:
	Game.pause_on_focus_loss = false
	print("Raccogliendo")
	FotoNera.ricomincia()
	var v := _visore(3)
	check(v.has_node(^"FotoNeraSulMazzo"), "sopra il mazzo c'è la foto nera")
	await _frames(30)
	await _tasto(KEY_ESCAPE)
	check(is_instance_valid(v) and not v.is_queued_for_deletion(), "non si salta per sbaglio")
	await _frames(35)
	check(not v.has_node(^"FotoNeraSulMazzo"), "dopo poco più di un secondo resta quella nuova")
	await _tasto(KEY_ESCAPE)
	await _frames(2)
	FotoNera._metti(0.3)
	v = _visore(4)
	var lunga: float = v.get(&"_sopra_s")
	v.free()
	v = _visore(5)
	var corta: float = v.get(&"_sopra_s")
	v.free()
	check(is_equal_approx(lunga, 0.9) and is_equal_approx(corta, 0.6), "cresciuta resta 0,9 s, se no 0,6 (%.1f %.1f)" % [lunga, corta])
	get_tree().paused = false

	print("Nell'album")
	var album := (load("res://scenes/ui/album_polaroid.tscn") as PackedScene).instantiate()
	add_child(album)
	await _frames(3)
	var a := album.get_node(^"Album") as AlbumPolaroid
	var nera := album.find_child("LaFotoNera", true, false) as Button
	check(nera != null and a.cornici().size() == 16 and not a.cornici().has(nera), "c'è, e non è fra le sedici")
	check((album.find_child("Conteggio", true, false) as Label).text.ends_with("16"), "il conto non cambia")
	var schermo := Rect2(Vector2.ZERO, Vector2(1280, 720))
	check(schermo.encloses(nera.get_global_rect()) and schermo.encloses(a.cornici()[7].get_global_rect()), "tutto dentro lo schermo a 1280")
	check(a.cornici()[0].find_valid_focus_neighbor(SIDE_LEFT) == nera and nera.find_valid_focus_neighbor(SIDE_RIGHT) == a.cornici()[0], "si raggiunge a sinistra della prima")
	check((nera.get_child(0) as Control).rotation != 0.0, "è cresciuta: sta un po' storta")
	nera.grab_focus()
	nera.pressed.emit()
	await _frames(3)
	var aperta: Node = a.get(&"_visore")
	check(aperta != null and aperta.get(&"nera") == true and not aperta.has_node(^"FotoNeraSulMazzo"), "si apre come le altre")
	aperta.call(&"gira")
	check(aperta.get(&"girata") == true, "e si gira")
	aperta.free()
	await _frames(2)
	check((nera.get_child(0) as Control).rotation == 0.0, "guardata: torna dritta")
	album.free()
	FotoNera.ricomincia()

	print("I joypad")
	for x in [["DualSense Wireless Controller", Tasti.Marca.PLAYSTATION], ["PS4 Controller", Tasti.Marca.PLAYSTATION], ["Wireless Controller", Tasti.Marca.PLAYSTATION],
			["Xbox Wireless Controller", Tasti.Marca.XBOX], ["Xbox Series X Controller", Tasti.Marca.XBOX], ["Nintendo Switch Pro Controller", Tasti.Marca.NINTENDO],
			["", Tasti.Marca.XBOX], ["8BitDo Ultimate", Tasti.Marca.XBOX]]:
		check(Tasti.marca_da(x[0]) == x[1], "«%s»" % x[0])
	Tasti._cambia_marca(Tasti.Marca.PLAYSTATION)
	check(Tasti.nomi_italiani([&"interact"], true)[0] == "Quadrato" and Tasti.nomi_italiani([&"spray"], true)[0] == "R2"
			and Tasti.nomi_italiani([&"pause"], true)[0] == "Options", "PlayStation: quadrato, R2, Options")
	Tasti._joypad = true
	var t := TastoDisegnato.nuovo([&"interact"])
	check(t.find_children("*", "SegnoJoypad", true, false).size() == 1 and t.find_children("*", "Label", true, false).is_empty(), "il quadrato è disegnato, non scritto")
	add_child(t)
	Tasti._cambia_marca(Tasti.Marca.XBOX)
	await _frames(3)
	check(t.testo() == "X" and t.find_children("*", "SegnoJoypad", true, false).is_empty(), "cambiato joypad, il disegno cambia da sé")
	t.free()
	check(StileMenu.tasto("Croce").find_children("*", "SegnoJoypad", true, false).size() == 1, "anche nella schermata dei comandi")
	Tasti._joypad = false
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
