class_name Hud
extends CanvasLayer
## Interfaccia minima del graybox: mirino, testo di interazione ("[E] Raccogli ..."),
## messaggi brevi (oggetti, collezionabili) e l'indicatore del serbatoio dello zaino.
## Tutto a parole, com'era fino alla 0.5.0: i disegnini e i cartelli con l'omino della 0.6.0 sono tolti (richiesta dell'autore, 26 dicembre).
## Dalla 0.6.0 resta solo che i tasti scritti sono quelli del dispositivo in uso, tastiera o joypad (Tasti).
## Lo stile dell'interfaccia e dell'indicatore è ancora da decidere: qui è tutto provvisorio.

## Il giocatore da ascoltare (di solito il genitore).
@export var player: Player
## Secondi in cui resta visibile un messaggio.
@export var message_time := 2.5

var _prompt: Label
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
## Chi scrive la riga dei comandi che si vede adesso (per riscriverla se si passa dalla tastiera al joypad), e per quale dispositivo.
var _hint_testo := Callable()
var _hint_joypad := false
var _banner_left := 0.0


func _ready() -> void:
	_build()
	if player == null:
		player = get_parent() as Player
	if player == null:
		return
	player.interaction_target_changed.connect(_on_target_changed)
	player.item_added.connect(_on_item_added)
	if player.water_pack:
		var pack := player.water_pack
		pack.tank_changed.connect(_on_tank_changed)
		pack.tank_empty.connect(func() -> void: show_message(Lingua.t("Serbatoio vuoto: aspira con %s") % _tasto_in_frase(&"suck")))
		pack.tank_full.connect(func() -> void: show_message("Serbatoio pieno"))
		_on_tank_changed(pack.tank_amount, pack.tank_capacity)
	GameState.collectible_collected.connect(_on_collectible)


## Suggerimento su più righe in basso a sinistra (comandi, aiuti).
func show_hint(text: String, seconds := 8.0) -> void:
	_hint_testo = Callable()
	_hint.text = tr(text)
	_hint.modulate.a = 1.0
	_hint_left = seconds


## La riga dei comandi all'inizio, coi tasti del dispositivo in uso.
func mostra_comandi(seconds := 10.0) -> void:
	_mostra_riga(testo_comandi, seconds)


## La riga dello zaino, quando lo si prende.
func mostra_comandi_zaino(seconds := 9.0) -> void:
	_mostra_riga(testo_zaino, seconds)


## Un comando che serve adesso in una zona, nella stessa riga e coi tasti del dispositivo in uso: per esempio
## [code]mostra_comando("%s: sdraiati", [&"crouch"])[/code]. [param testo] è la chiave della lingua.
func mostra_comando(testo: String, azioni: Array[StringName], seconds := 8.0) -> void:
	_mostra_riga(func() -> String: return Lingua.t(testo) % azioni.map(func(a: StringName) -> String: return Tasti.primo(a)), seconds)


func _mostra_riga(testo: Callable, seconds: float) -> void:
	show_hint("", seconds)
	_hint_testo = testo
	_hint_joypad = Tasti.usa_joypad()
	_hint.text = testo.call()


static func testo_comandi() -> String:
	return Lingua.t("%s muoviti · %s corri · %s abbassati · %s salta · %s usa · %s pausa") % [_tasti_movimento(), Tasti.primo(&"sprint"),
			Tasti.primo(&"crouch"), Tasti.primo(&"jump"), Tasti.primo(&"interact"), Tasti.primo(&"pause")]


static func testo_zaino() -> String:
	return Lingua.t("%s: aspira l'acqua · %s: spruzza") % [Tasti.primo(&"suck"), Tasti.primo(&"spray")]


## «WASD» con la tastiera, «Levetta sinistra» col joypad.
static func _tasti_movimento() -> String:
	var nomi := PackedStringArray()
	for a: StringName in [&"move_forward", &"move_left", &"move_back", &"move_right"]:
		var n := Tasti.primo(a)
		if n != "" and not nomi.has(n):
			nomi.append(n)
	return "".join(nomi) if Array(nomi).all(func(n: String) -> bool: return n.length() == 1) else "/".join(nomi)


## Il tasto di [param azione] da mettere in una frase: «il tasto destro» con il mouse, «LT» col joypad.
static func _tasto_in_frase(azione: StringName) -> String:
	var k := Tasti.in_frase(azione)
	return Lingua.t("il %s") % k if not Tasti.usa_joypad() and Tasti.primo(azione).length() > 3 else k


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


func _process(delta: float) -> void:
	if _msg_left > 0.0:
		_msg_left -= delta
		_message.modulate.a = clampf(_msg_left / 0.5, 0.0, 1.0)
	if _hint_left > 0.0:
		_hint_left -= delta
		_hint.modulate.a = clampf(_hint_left / 1.0, 0.0, 1.0)
		if _hint_testo.is_valid() and Tasti.usa_joypad() != _hint_joypad:
			_hint_joypad = Tasti.usa_joypad()
			_hint.text = _hint_testo.call()
	# (il testo di un oggetto cambia anche mentre lo si guarda, la tessera presa per esempio, e il tasto se si prende in mano il joypad)
	if is_instance_valid(_bersaglio):
		_scrivi_invito()
	if _banner_left > 0.0:
		_banner_left -= delta
		_banner.modulate.a = clampf(_banner_left / 1.5, 0.0, 1.0)
	if player and player.water_pack:
		var pack := player.water_pack
		_tank_bar.visible = pack.equipped and pack.tank_enabled and pack.tank_indicator == WaterPack.TankIndicator.HUD_BAR


func _on_target_changed(target: Interactable) -> void:
	_bersaglio = target
	_scrivi_invito()


func _scrivi_invito() -> void:
	var testo := Lingua.t(_bersaglio.get_prompt(player)) if is_instance_valid(_bersaglio) else ""
	_prompt.text = "[%s]  %s" % [Tasti.etichetta(&"interact"), testo] if testo != "" else ""


## Quello che c'è scritto adesso sotto il mirino e nella riga dei comandi (per i test).
func invito() -> String:
	return _prompt.text


func riga_comandi() -> String:
	return _hint.text if _hint_left > 0.0 else ""


func _on_item_added(_id: StringName, item_name: String, total: int) -> void:
	show_message(tr("Raccolto: %s") % (tr(item_name) + ("" if total <= 1 else " (%d)" % total)))


## Le Polaroid si contano sempre su 16 (scelta A dell'utente del 4 novembre, proposta enigmi-1): prima il totale era
## quello delle zone già caricate, e cresceva andando avanti.
func _on_collectible(collection: StringName, _entry: StringName, count: int, total: int) -> void:
	if collection == &"polaroid":
		show_message(tr("Polaroid: %d su %d") % [PolaroidPhoto.quante_trovate(), PolaroidPhoto.NOMI_RACCOLTA.size()])
	elif collection != FotoSpeciali.RACCOLTA:     # (le due stampe in più entrano nell'album senza dirlo)
		show_message("%s %d/%d" % [tr(String(collection).capitalize()), count, total])


func _on_tank_changed(amount: float, capacity: float) -> void:
	_tank_bar.max_value = capacity
	_tank_bar.value = amount


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.75)
	dot.size = Vector2(4, 4)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.position = Vector2(-2, -2)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dot)
	_prompt = _label(root, 0.56, 20)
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
