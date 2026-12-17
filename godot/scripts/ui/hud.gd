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

var _prompt: Label
## Il disegno del gesto e il tasto accanto (la lettera nel tasto disegnato).
var _gesto: TextureRect
var _tasto: TextureRect
var _tasto_lettera: Label
var _comando: Control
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
	_hint.text = tr(text)
	_hint.modulate.a = 1.0
	_hint_left = seconds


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
	if _banner_left > 0.0:
		_banner_left -= delta
		_banner.modulate.a = clampf(_banner_left / 1.5, 0.0, 1.0)
	# (il dispositivo può cambiare mentre si guarda la stessa cosa, e lo stato del bersaglio anche: la keycard presa)
	if _comando and (_comando.visible or _anello.visible or is_instance_valid(_bersaglio)):
		_aggiorna_comando()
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
	_anello.visible = nome != ""
	_puntino.visible = nome == ""
	if tex:
		_gesto.texture = tex
		var joy := Tasti.usa_joypad()
		_tasto.texture = DisegniComandi.texture("tasto_tondo" if joy else "tasto")
		var lettera := Tasti.etichetta(&"interact")
		_tasto_lettera.text = lettera
		_tasto_lettera.add_theme_font_size_override("font_size", 22 if lettera.length() <= 2 else 13)


## Il tasto di [param azione] da mettere in una frase: «il tasto destro» con il mouse, «LT» col joypad.
static func _tasto_in_frase(azione: StringName) -> String:
	var k := Tasti.in_frase(azione)
	return Lingua.t("il %s") % k if not Tasti.usa_joypad() and Tasti.primo(azione).length() > 3 else k


## La lettera nel tasto disegnato (per i test).
func tasto_mostrato() -> String:
	return _tasto_lettera.text if _comando.visible else ""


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
	_prompt = _label(root, 0.56, 20)
	# il disegno del gesto col tasto accanto, sotto il mirino
	_comando = HBoxContainer.new()
	_comando.anchor_left = 0.5
	_comando.anchor_right = 0.5
	_comando.anchor_top = 0.61
	_comando.anchor_bottom = 0.61
	_comando.offset_left = -80
	_comando.offset_right = 80
	_comando.offset_top = -42
	_comando.offset_bottom = 42
	_comando.alignment = BoxContainer.ALIGNMENT_CENTER
	_comando.add_theme_constant_override("separation", 0)
	_comando.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_comando.visible = false
	root.add_child(_comando)
	_gesto = TextureRect.new()
	_gesto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gesto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_gesto.custom_minimum_size = Vector2(84, 84)
	_gesto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_comando.add_child(_gesto)
	_tasto = TextureRect.new()
	_tasto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tasto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tasto.custom_minimum_size = Vector2(42, 42)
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
