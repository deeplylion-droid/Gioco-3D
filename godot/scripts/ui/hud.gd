class_name Hud
extends CanvasLayer
## Interfaccia minima del graybox: mirino, il disegno di interazione col tasto (build 3 «Le finiture»: le scritte come
## «[E] Raccogli ...» diventano disegnini a pastello, DisegniComandi), messaggi brevi (oggetti, collezionabili) e
## l'indicatore del serbatoio dello zaino.
## Il mirino è un puntino; su una cosa che si può usare diventa un anello a pastello.
## Lo stile dell'interfaccia e dell'indicatore è ancora da decidere: qui è tutto provvisorio.

## Il giocatore da ascoltare (di solito il genitore).
@export var player: Player
## Secondi in cui resta visibile un messaggio.
@export var message_time := 2.5
## Le frasi «Serbatoio vuoto» e «Serbatoio pieno» (17 dicembre): dal 24 dicembre lo dicono la lancia che tossisce e l'ago.
@export var messaggi_zaino := false
var mirino: Mirino

var _prompt: Label
## Il disegno del gesto e il tasto accanto (la lettera nel tasto disegnato).
var _gesto: TextureRect
var _tasto: TextureRect
var _tasto_lettera: Label
var _comando: Control
var _macchia: TextureRect
## Dove sta il disegno, in altezza (parte dello schermo, sotto il mirino).
const ALTEZZA_COMANDO := 0.64
var _puntino: ColorRect
var _anello: TextureRect
## Il disegno mostrato adesso ("" se niente), per i test.
var disegno_mostrato := ""
var _bersaglio: Interactable
var _message: Label
var _hint: Label
var _banner: Label
## Il livello della scritta grande: sopra il nero delle fini (80), sotto il menu di pausa (100).
const LIVELLO_SCRITTA := 90
var strato_scritta: CanvasLayer
var _tank_bar: ProgressBar
var _msg_left := 0.0
var _hint_left := 0.0
## Il cartello d'aiuto a disegni (in basso a sinistra) e le sue voci, per ridisegnarlo se cambia il dispositivo.
var _cartello: Control
var _cartello_voci: Array = []
var _cartello_joypad := false
var _cartello_left := 0.0
const CARTELLI := "res://assets/ui/cartelli/"
## I comandi all'inizio e quelli dello zaino: [pittogramma, azioni].
const CARTELLO_COMANDI := [["cammina", [&"move_forward", &"move_left", &"move_back", &"move_right"]], ["corri", [&"sprint"]],
		["abbassati", [&"crouch"]], ["salta", [&"jump"]], ["usa", [&"interact"]], ["pausa", [&"pause"]]]
const CARTELLO_ZAINO := [["aspira", [&"suck"]], ["spruzza", [&"spray"]]]
var _banner_left := 0.0


func _ready() -> void:
	_build()
	if player == null:
		player = get_parent() as Player
	if player == null:
		return
	mirino.player = player
	player.interaction_target_changed.connect(_on_target_changed)
	player.item_added.connect(_on_item_added)
	if player.water_pack:
		var pack := player.water_pack
		pack.tank_changed.connect(_on_tank_changed)
		pack.tank_empty.connect(func() -> void: if messaggi_zaino: show_message(Lingua.t("Serbatoio vuoto: aspira con %s") % _tasto_in_frase(&"suck")))
		pack.tank_full.connect(func() -> void: if messaggi_zaino: show_message("Serbatoio pieno"))
		_on_tank_changed(pack.tank_amount, pack.tank_capacity)
	GameState.collectible_collected.connect(_on_collectible)


## Suggerimento su più righe in basso a sinistra (comandi, aiuti).
func show_hint(text: String, seconds := 8.0) -> void:
	_hint.text = tr(text)
	_hint.modulate.a = 1.0
	_hint_left = seconds


## Il cartello d'aiuto a disegni, come i cartelli del parco (build 3 «Le finiture», voce 16): per ogni voce
## [pittogramma, azioni] il disegno e sotto il tasto del dispositivo in uso (col mouse, il mouse col tasto pieno).
## Senza parole. [code]voci[/code]: per esempio [constant CARTELLO_COMANDI].
func mostra_cartello(voci: Array, seconds := 10.0) -> void:
	_cartello_voci = voci
	_cartello_joypad = Tasti.usa_joypad()
	_riempi_cartello()
	_cartello.modulate.a = 1.0
	_cartello.visible = true
	_cartello_left = seconds
	_posa_messaggio()


## Il cartello che si vede adesso (per i test e gli scatti), o null.
func cartello() -> Control:
	return _cartello if _cartello.visible and _cartello_left > 0.0 else null


func _riempi_cartello() -> void:
	var fila: HBoxContainer = _cartello.get_node(^"Fila")
	for c in fila.get_children():
		fila.remove_child(c)
		c.queue_free()
	var joy := Tasti.usa_joypad()
	for v in _cartello_voci:
		var cella := VBoxContainer.new()
		cella.name = String(v[0])
		cella.add_theme_constant_override("separation", 2)
		cella.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cella.add_child(_immagine(load(CARTELLI + String(v[0]) + ".png"), Vector2(78, 78)))
		var mouse := _tasto_mouse(v[1][0]) if not joy else -1
		var nome := _nomi_tasti(v[1], joy)
		if mouse >= 0:
			cella.add_child(_immagine(load(CARTELLI + ("mouse_destro" if mouse == MOUSE_BUTTON_RIGHT else "mouse_sinistro") + ".png"), Vector2(78, 50)))
		elif joy and Tasti.nomi_italiani(v[1], true).has("Levetta sinistra"):
			# (la levetta disegnata, non la scritta)
			cella.add_child(_immagine(load(CARTELLI + "levetta_sinistra.png"), Vector2(78, 50)))
		else:
			cella.add_child(_tasto_scritto(nome, joy, true))
		fila.add_child(cella)


## Il tasto del mouse della prima azione, o -1 se non è del mouse.
static func _tasto_mouse(azione: StringName) -> int:
	for e in InputMap.action_get_events(azione):
		if e is InputEventMouseButton:
			return (e as InputEventMouseButton).button_index
		if e is InputEventKey:
			return -1
	return -1


## I tasti di [param azioni] per il dispositivo: uno per azione, senza doppioni («W/A/S/D», «Levetta sinistra»).
static func _nomi_tasti(azioni: Array, joy: bool) -> String:
	var nomi := PackedStringArray()
	for a in azioni:
		var n := Tasti.nomi_italiani([a], joy)
		if not n.is_empty() and not nomi.has(Lingua.t(n[0])):
			nomi.append(Lingua.t(n[0]))
	return "/".join(nomi)


func _immagine(tex: Texture2D, misura: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = misura
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## L'inchiostro dei disegni dei cartelli (quello delle PNG in assets/ui/cartelli).
const INCHIOSTRO := Color8(22, 20, 24)


## Il tasto disegnato col nome dentro (si allarga col nome: il disegno è a nove pezzi). [param scuro]: sul cartello
## chiaro, il tasto e il nome nell'inchiostro scuro dei disegni (le varianti chiare sono per il gioco scuro, accanto al
## mirino: sul cartello si leggevano male, collaudo della 0.6.0).
func _tasto_scritto(nome: String, joy: bool, scuro := false) -> Control:
	var t: Control
	var suff := "_scuro" if scuro else ""
	if joy and nome.length() <= 2:
		# il bottone tondo del joypad non si allarga (a nove pezzi diventava un rombo)
		t = _immagine(load(CARTELLI + "tasto_tondo_scuro.png") if scuro else DisegniComandi.texture("tasto_tondo"), Vector2(50, 50))
	else:
		var n := NinePatchRect.new()
		n.texture = load(CARTELLI + "tasto_piccolo" + suff + ".png") if scuro else DisegniComandi.texture("tasto_piccolo")
		for lato in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			n.set_patch_margin(lato, 16)
		n.custom_minimum_size = Vector2(maxf(50.0, 30.0 + 11.0 * nome.length()), 50)
		t = n
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = nome
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 22 if nome.length() <= 3 else 17)
	if scuro:
		l.add_theme_color_override("font_color", INCHIOSTRO)
		l.add_theme_constant_override("outline_size", 0)
	else:
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(l)
	return t


## Scritta grande al centro (per esempio "Fine del capitolo 1"). I testi di show_hint, show_banner e show_message si
## traducono qui (vedi Lingua).
## La scritta grande, la sua etichetta (per i test).
func banner_label() -> Label:
	return _banner


func show_banner(title: String, subtitle := "", seconds := 6.0) -> void:
	_banner.text = tr(title) + ("\n" + tr(subtitle) if subtitle != "" else "")
	_banner.modulate.a = 1.0
	_banner_left = seconds


func show_message(text: String) -> void:
	_message.text = tr(text)
	_message.modulate.a = 1.0
	_msg_left = message_time
	_posa_messaggio(true)


## Un messaggio non sta mai sotto un cartello (collaudo della 0.6.0: col cartello dei comandi aperto «Raccolto: …» si
## leggeva a metà). Finché il cartello si vede, anche mentre sfuma, la riga va nello spazio libero alla sua destra, alla
## stessa altezza, con almeno [constant ARIA_CARTELLO] px d'aria (sopra il cartello finirebbe sul disegno del comando
## sotto il mirino). Quando il cartello sparisce, un messaggio visibile resta dov'è finché finisce: il messaggio dopo
## torna al centro ([param solo_messaggio_nuovo] vero da show_message). Si sposta solo se un cartello gli compare sopra.
const ARIA_CARTELLO := 12.0


func _posa_messaggio(solo_messaggio_nuovo := false) -> void:
	# anche la macchia scura dietro il disegno del comando (sotto il mirino) a 16:9 scendeva 2 cm dentro il cartello:
	# finché il cartello si vede, finisce sul suo bordo alto
	# e il disegno del comando (alto 124 px) a 16:9 ci entrava di 3 px: finché il cartello si vede sale quel poco
	_macchia.offset_bottom = 85
	_comando.offset_top = -60
	_comando.offset_bottom = 60
	if _cartello.visible:
		var r := _cartello.get_rect()
		var alto_macchia := (_macchia.get_parent() as Control).size.y * ALTEZZA_COMANDO
		_macchia.offset_bottom = clampf(r.position.y - alto_macchia, 60.0, 85.0)
		var su := maxf(0.0, alto_macchia - 60.0 + maxf(120.0, _comando.get_combined_minimum_size().y) - r.position.y + 1.0)
		_comando.offset_top = -60.0 - su
		_comando.offset_bottom = 60.0 - su
		_message.offset_left = r.end.x + ARIA_CARTELLO
		_message.offset_right = -ARIA_CARTELLO * 2.0
		_message.offset_top = -40
		_message.offset_bottom = 40
		_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif solo_messaggio_nuovo or _msg_left <= 0.0:
		# un messaggio che si sta leggendo non salta al centro quando il cartello sparisce: ci torna il prossimo
		_message.offset_left = 0
		_message.offset_right = 0
		_message.offset_top = -20
		_message.offset_bottom = 20
		_message.autowrap_mode = TextServer.AUTOWRAP_OFF


## Il rettangolo del messaggio che si vede adesso (solo il testo, nelle coordinate dell'HUD), per i test; vuoto se non
## c'è messaggio.
func rettangolo_messaggio() -> Rect2:
	if _msg_left <= 0.0 or _message.text == "":
		return Rect2()
	var font := _message.get_theme_font("font")
	var fs := _message.get_theme_font_size("font_size")
	var w := _message.size.x
	var testo := font.get_multiline_string_size(_message.text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, -1,
			TextServer.BREAK_MANDATORY | (TextServer.BREAK_WORD_BOUND if _message.autowrap_mode != TextServer.AUTOWRAP_OFF else 0))
	var r := _message.get_rect()
	return Rect2(r.position + Vector2((r.size.x - testo.x) / 2.0, (r.size.y - testo.y) / 2.0), testo)


## Gli altri elementi dell'HUD in basso che si vedono adesso (per i test): [nome, rettangolo].
func elementi_in_basso() -> Array:
	var out := []
	for c in [["comando", _comando], ["macchia", _macchia], ["aiuto", _hint], ["serbatoio", _tank_bar]]:
		var n: Control = c[1]
		if n.visible and n.modulate.a > 0.0 and (n != _hint or _hint_left > 0.0):
			out.append([c[0], n.get_rect()])
	return out


func _process(delta: float) -> void:
	if _msg_left > 0.0:
		_msg_left -= delta
		_message.modulate.a = clampf(_msg_left / 0.5, 0.0, 1.0)
	if _hint_left > 0.0:
		_hint_left -= delta
		_hint.modulate.a = clampf(_hint_left / 1.0, 0.0, 1.0)
	if _cartello_left > 0.0:
		_cartello_left -= delta
		_cartello.modulate.a = clampf(_cartello_left / 1.0, 0.0, 1.0)
		if _cartello_left <= 0.0:
			_cartello.visible = false
			_posa_messaggio()
		elif Tasti.usa_joypad() != _cartello_joypad:
			_cartello_joypad = Tasti.usa_joypad()
			_riempi_cartello()
		if _cartello.visible:
			_posa_messaggio()   # (il cartello cambia larghezza col dispositivo)
	if _banner_left > 0.0:
		_banner_left -= delta
		_banner.modulate.a = clampf(_banner_left / 1.5, 0.0, 1.0)
	# (il dispositivo può cambiare mentre si guarda la stessa cosa, e lo stato del bersaglio anche: la keycard presa)
	if _comando and (_comando.visible or _anello.visible or is_instance_valid(_bersaglio)):
		_aggiorna_comando()
	if mirino:
		mirino.modulate.a = 0.0 if _anello.visible else 1.0
		_puntino.visible = not _anello.visible and not mirino.occupa
	if player and player.water_pack:
		var pack := player.water_pack
		_tank_bar.visible = pack.equipped and pack.tank_enabled and pack.tank_indicator == WaterPack.TankIndicator.HUD_BAR


func _on_target_changed(target: Interactable) -> void:
	_bersaglio = target
	_prompt.text = ""
	_aggiorna_comando()


## Il disegno e il tasto del bersaglio di adesso; il mirino si allarga solo se c'è qualcosa da fare.
func _aggiorna_comando() -> void:
	var nome := DisegniComandi.disegno(_bersaglio, player) if is_instance_valid(_bersaglio) else ""
	disegno_mostrato = nome
	var tex := DisegniComandi.texture(nome)
	_comando.visible = tex != null
	_macchia.visible = tex != null
	# (con la keycard che manca non c'è niente da premere: niente tasto)
	_tasto.visible = nome != "manca_tessera"
	_anello.visible = nome != ""
	_puntino.visible = nome == "" and not mirino.occupa
	if tex:
		_gesto.texture = tex
		var joy := Tasti.usa_joypad()
		_tasto.texture = DisegniComandi.texture("tasto_tondo" if joy else "tasto")
		var lettera := Tasti.etichetta(&"interact")
		_tasto_lettera.text = lettera
		_tasto_lettera.add_theme_font_size_override("font_size", 30 if lettera.length() <= 2 else 18)


## Il tasto di [param azione] da mettere in una frase: «il tasto destro» con il mouse, «LT» col joypad.
static func _tasto_in_frase(azione: StringName) -> String:
	var k := Tasti.in_frase(azione)
	return Lingua.t("il %s") % k if not Tasti.usa_joypad() and Tasti.primo(azione).length() > 3 else k


## La lettera nel tasto disegnato (per i test).
func tasto_mostrato() -> String:
	return _tasto_lettera.text if _comando.visible and _tasto.visible else ""


func _on_item_added(_id: StringName, item_name: String, total: int) -> void:
	show_message(tr("Raccolto: %s") % (tr(item_name) + ("" if total <= 1 else " (%d)" % total)))


## Le Polaroid si contano sempre su 16 (scelta A dell'utente del 4 novembre, proposta enigmi-1): prima il totale era
## quello delle zone già caricate, e cresceva andando avanti.
func _on_collectible(collection: StringName, _entry: StringName, count: int, total: int) -> void:
	if collection == &"polaroid":
		show_message(tr("Polaroid: %d su %d") % [PolaroidPhoto.quante_trovate(), PolaroidPhoto.NOMI_RACCOLTA.size()])
	else:
		show_message("%s %d/%d" % [tr(String(collection).capitalize()), count, total])


func _on_tank_changed(amount: float, capacity: float) -> void:
	_tank_bar.max_value = capacity
	_tank_bar.value = amount


static func _key_name(action: StringName) -> String:
	for e in InputMap.action_get_events(action):
		var k := e as InputEventKey
		if k:
			return OS.get_keycode_string(k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode)
	return String(action)


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# il mirino: un puntino con un filo scuro intorno (si vede sul chiaro e sul buio); sulle cose da usare, l'anello
	var ombra := ColorRect.new()
	ombra.color = Color(0, 0, 0, 0.6)
	ombra.size = Vector2(6, 6)
	ombra.position = Vector2(-1, -1)
	ombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_puntino = ColorRect.new()
	_puntino.color = Color(1, 1, 1, 0.85)
	_puntino.size = Vector2(4, 4)
	_puntino.set_anchors_preset(Control.PRESET_CENTER)
	_puntino.position = Vector2(-2, -2)
	_puntino.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_puntino.add_child(ombra)
	ombra.show_behind_parent = true
	root.add_child(_puntino)
	_anello = TextureRect.new()
	_anello.texture = DisegniComandi.texture("mirino_anello")
	_anello.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_anello.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_anello.set_anchors_preset(Control.PRESET_CENTER)
	_anello.size = Vector2(40, 40)
	_anello.position = Vector2(-20, -20)
	_anello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anello.visible = false
	root.add_child(_anello)
	mirino = Mirino.new()
	root.add_child(mirino)
	_prompt = _label(root, 0.56, 20)
	# il disegno del gesto col tasto accanto, sotto il mirino
	# (a 1280×720 il disegno è sui 75 px, il tasto in proporzione; con lo stretch canvas_items scala con l'altezza
	# dello schermo. Dietro, una macchia scura morbida come una sfumatura di gesso, perché si stacchi da ogni sfondo:
	# correzioni del coordinatore del 17 dicembre)
	_macchia = TextureRect.new()
	# (una PNG, non una GradientTexture2D: quella nella scena vera usciva trasparente, scatti del 17 dicembre)
	_macchia.texture = DisegniComandi.texture("macchia")
	_macchia.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_macchia.stretch_mode = TextureRect.STRETCH_SCALE
	_macchia.anchor_left = 0.5
	_macchia.anchor_right = 0.5
	_macchia.anchor_top = ALTEZZA_COMANDO
	_macchia.anchor_bottom = ALTEZZA_COMANDO
	_macchia.offset_left = -150
	_macchia.offset_right = 150
	_macchia.offset_top = -85
	_macchia.offset_bottom = 85
	_macchia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_macchia.visible = false
	root.add_child(_macchia)
	_comando = HBoxContainer.new()
	_comando.anchor_left = 0.5
	_comando.anchor_right = 0.5
	_comando.anchor_top = ALTEZZA_COMANDO
	_comando.anchor_bottom = ALTEZZA_COMANDO
	_comando.offset_left = -120
	_comando.offset_right = 120
	_comando.offset_top = -60
	_comando.offset_bottom = 60
	_comando.alignment = BoxContainer.ALIGNMENT_CENTER
	_comando.add_theme_constant_override("separation", 0)
	_comando.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_comando.visible = false
	root.add_child(_comando)
	_gesto = TextureRect.new()
	_gesto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gesto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_gesto.custom_minimum_size = Vector2(124, 124)
	_gesto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_comando.add_child(_gesto)
	_tasto = TextureRect.new()
	_tasto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tasto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tasto.custom_minimum_size = Vector2(60, 60)
	_tasto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tasto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_comando.add_child(_tasto)
	_tasto_lettera = Label.new()
	_tasto_lettera.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tasto_lettera.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tasto_lettera.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tasto_lettera.add_theme_constant_override("outline_size", 6)
	_tasto_lettera.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_tasto_lettera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tasto.add_child(_tasto_lettera)
	_message = _label(root, 0.82, 22)
	_message.modulate.a = 0.0
	# la scritta grande (la fine del capitolo 1) su un livello suo, sopra il nero delle fini (l'inseguimento lo mette al
	# livello 80) e sotto il menu di pausa (100): prima stava qui, al livello 1, e alla fine dell'inseguimento restava
	# sotto il nero (collaudo della v0.3.13). Il resto dell'interfaccia resta sotto.
	strato_scritta = CanvasLayer.new()
	strato_scritta.name = "StratoScritta"
	strato_scritta.layer = LIVELLO_SCRITTA
	add_child(strato_scritta)
	var sopra := Control.new()
	sopra.set_anchors_preset(Control.PRESET_FULL_RECT)
	sopra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strato_scritta.add_child(sopra)
	_banner = _label(sopra, 0.3, 40)
	_banner.offset_top = -60
	_banner.offset_bottom = 60
	_banner.modulate.a = 0.0
	# il cartello d'aiuto: la lastra chiara (a nove pezzi) con la fila dei disegni, in basso a sinistra
	_cartello = PanelContainer.new()
	var lastra := StyleBoxTexture.new()
	lastra.texture = load(CARTELLI + "lastra.png")
	lastra.set_texture_margin_all(40)
	lastra.set_content_margin_all(22)
	_cartello.add_theme_stylebox_override("panel", lastra)
	_cartello.anchor_top = 1.0
	_cartello.anchor_bottom = 1.0
	_cartello.offset_left = 24
	_cartello.offset_bottom = -24
	_cartello.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cartello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartello.visible = false
	var fila := HBoxContainer.new()
	fila.name = "Fila"
	fila.add_theme_constant_override("separation", 14)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartello.add_child(fila)
	root.add_child(_cartello)
	_hint = Label.new()
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = 24
	_hint.offset_right = 900
	_hint.offset_top = -80
	_hint.offset_bottom = -24
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.add_theme_constant_override("outline_size", 5)
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_hint.modulate.a = 0.0
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hint)
	_tank_bar = ProgressBar.new()
	_tank_bar.show_percentage = false
	_tank_bar.custom_minimum_size = Vector2(180, 10)
	_tank_bar.anchor_left = 1.0
	_tank_bar.anchor_right = 1.0
	_tank_bar.anchor_top = 1.0
	_tank_bar.anchor_bottom = 1.0
	_tank_bar.offset_left = -204
	_tank_bar.offset_right = -24
	_tank_bar.offset_top = -36
	_tank_bar.offset_bottom = -24
	_tank_bar.value = 100
	_tank_bar.visible = false
	# Indicatore provvisorio del serbatoio: l'aspetto vero è una scelta di design.
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.07, 0.09, 0.65)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.35, 0.75, 0.95, 0.9)
	fill.set_corner_radius_all(3)
	_tank_bar.add_theme_stylebox_override("background", bg)
	_tank_bar.add_theme_stylebox_override("fill", fill)
	root.add_child(_tank_bar)


func _label(root: Control, y_anchor: float, font_size: int) -> Label:
	var l := Label.new()
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = y_anchor
	l.anchor_bottom = y_anchor
	l.offset_top = -20
	l.offset_bottom = 20
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return l
