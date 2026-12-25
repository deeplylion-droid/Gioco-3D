extends Node
## Test dei cartelli d'aiuto e dei messaggi (collaudo della 0.6.0: col cartello dei comandi aperto «Raccolto: …» passava
## sotto il cartello). Per i due cartelli (comandi, zaino), con tastiera e joypad, alle quattro forme dello schermo
## (16:9, 16:10, 4:3, 21:9: con lo stretch canvas_items/expand l'HUD è 1280×720 allargato in un verso):
## 1. il rettangolo del testo del messaggio non tocca quello del cartello, con almeno Hud.ARIA_CARTELLO px d'aria;
## 2. nessun altro elemento dell'HUD in basso (il disegno del comando sotto il mirino, la sua macchia, la riga d'aiuto,
##    la barra del serbatoio) finisce sotto il cartello;
## 3. il messaggio resta dentro lo schermo, e senza cartello torna al centro;
## 4. sul cartello chiaro i tasti sono nell'inchiostro scuro dei disegni (le varianti chiare restano accanto al mirino).
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_cartelli_messaggio.gd

const FORME := {"16:9": Vector2i(1280, 720), "16:10": Vector2i(1280, 800), "4:3": Vector2i(1280, 960), "21:9": Vector2i(1680, 720)}
## I messaggi da provare: quello del collaudo e i più lunghi del gioco.
const MESSAGGI := ["Raccolto: Zaino-pompa", "Raccolto: Tessera magnetica del personale", "Serbatoio vuoto: aspira con Tasto destro del mouse"]

var _passed := 0
var _failed := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, what: String, extra: Variant = null) -> void:
	if cond:
		_passed += 1
		print("  ok    ", what)
	else:
		_failed += 1
		printerr("  FALLITO ", what, "" if extra == null else "  " + str(extra))


func _run() -> void:
	# (i cartelli e i messaggi della 0.6.1 ci sono ancora, con «Aiuti: tutti» e «Mirino: sempre»)
	Preferenze.imposta(&"aiuti", 2)
	Preferenze.imposta(&"mirino", 2)
	for forma in FORME:
		var vp := SubViewport.new()
		vp.size = FORME[forma]
		vp.disable_3d = true
		add_child(vp)
		var hud := Hud.new()
		vp.add_child(hud)
		await get_tree().process_frame
		var schermo := Rect2(Vector2.ZERO, Vector2(FORME[forma]))
		# il disegno del comando sotto il mirino acceso, come quando si guarda una cosa da raccogliere
		var cosa := Interactable.new()
		cosa.prompt = "Raccogli"
		vp.add_child(cosa)
		hud.call(&"_on_target_changed", cosa)
		for voci in [["comandi", Hud.CARTELLO_COMANDI], ["zaino", Hud.CARTELLO_ZAINO]]:
			for joy in [false, true]:
				Tasti.nota(_joy() if joy else _tastiera())
				hud.mostra_cartello(voci[1], 5.0)
				var in_basso: Array = hud.elementi_in_basso().map(func(e: Array) -> String: return e[0])
				check(in_basso.has("comando") and in_basso.has("macchia"), "%s: il disegno del comando sotto il mirino si vede" % forma, in_basso)
				for m in MESSAGGI:
					hud.show_message(m)
					await get_tree().process_frame
					await get_tree().process_frame
					var c := hud.cartello().get_rect()
					var r := hud.rettangolo_messaggio()
					var nome := "%s, cartello %s, %s, «%s»" % [forma, voci[0], "joypad" if joy else "tastiera", m]
					check(r.size.x > 0.0 and not c.grow(Hud.ARIA_CARTELLO - 0.5).intersects(r), "%s: il messaggio non tocca il cartello" % nome,
							"messaggio %s, cartello %s" % [r, c])
					check(schermo.encloses(r), "%s: il messaggio sta nello schermo" % nome, r)
					for e in hud.elementi_in_basso():
						check(not (e[1] as Rect2).intersects(c), "%s: %s non va sotto il cartello" % [nome, e[0]], "%s, cartello %s" % [e[1], c])
				# 4. i tasti scritti sul cartello: inchiostro scuro
				for t in hud.cartello().find_children("*", "Label", true, false):
					var l := t as Label
					check(l.get_theme_color("font_color").get_luminance() < 0.2, "%s, cartello %s, %s: il tasto «%s» è scuro" % [forma, voci[0], "joypad" if joy else "tastiera", l.text])
				for t in hud.cartello().find_children("*", "", true, false):
					var tex: Texture2D = null
					if t is TextureRect:
						tex = (t as TextureRect).texture
					elif t is NinePatchRect:
						tex = (t as NinePatchRect).texture
					if tex and tex.resource_path.contains("tasto"):
						check(tex.resource_path.ends_with("_scuro.png"), "%s, cartello %s: disegno del tasto scuro" % [forma, voci[0]], tex.resource_path)
		# 3. il cartello scade mentre si legge un messaggio: il messaggio resta dov'è; quello dopo è al centro
		hud.mostra_cartello(Hud.CARTELLO_COMANDI, 5.0)
		hud.show_message(MESSAGGI[0])
		await get_tree().process_frame
		await get_tree().process_frame
		var prima := hud.rettangolo_messaggio()
		hud.set(&"_cartello_left", 0.001)
		await get_tree().process_frame
		await get_tree().process_frame
		check(hud.cartello() == null and hud.rettangolo_messaggio().is_equal_approx(prima),
				"%s: il cartello scade, il messaggio visibile non si sposta" % forma, "%s -> %s" % [prima, hud.rettangolo_messaggio()])
		check(is_equal_approx((hud.get(&"_comando") as Control).offset_top, -60.0), "%s: il disegno del comando torna subito al suo posto" % forma)
		hud.show_message(MESSAGGI[0])
		await get_tree().process_frame
		var r0 := hud.rettangolo_messaggio()
		check(hud.cartello() == null and absf(r0.get_center().x - schermo.size.x / 2.0) < 2.0,
				"%s: senza cartello il messaggio è al centro" % forma, r0)
		check(is_equal_approx((hud.get(&"_macchia") as Control).offset_bottom, 85.0), "%s: senza cartello la macchia è intera" % forma)
		Tasti.nota(_tastiera())
		vp.queue_free()
		await get_tree().process_frame

	print("RISULTATO: %d controlli ok, %d falliti" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _tastiera() -> InputEvent:
	var k := InputEventKey.new()
	k.keycode = KEY_E
	k.pressed = true
	return k


func _joy() -> InputEvent:
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_X
	b.pressed = true
	return b
