class_name SchermataPagine
extends CanvasLayer
## Riparti da qui: le zone che hai visto, ognuna con la foto di quando ci sei arrivato. Si apre dall'album, a capitolo finito.
## Frecce, mouse e joypad; si chiude con «Indietro», Esc o B. Prima di ripartire si chiede, col fuoco su No.

signal chiuso

const COLONNE := 6
const CARTA := Vector2(168, 196)

var _voci: Array[Button] = []
var _domanda: CanvasLayer


func _ready() -> void:
	layer = 105
	process_mode = Node.PROCESS_MODE_ALWAYS
	var radice := Control.new()
	radice.name = "Pagine"
	radice.theme = StileMenu.tema()
	radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radice.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(radice)
	var fondo := ColorRect.new()
	fondo.color = Color(TreMani.NOTTE, 0.97)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radice.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radice.add_child(centro)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	centro.add_child(col)
	col.add_child(StileMenu.etichetta("RIPARTI DA QUI", StileMenu.oswald(600, 6), 40))
	var g := GridContainer.new()
	g.columns = COLONNE
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 18)
	col.add_child(g)
	for zona in Pagine.elenco():
		var b := _pagina(zona)
		g.add_child(b)
		_voci.append(b)
	var ind := StileMenu.voce("Indietro", 26)
	ind.name = "Indietro"
	ind.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ind.custom_minimum_size.x = 220
	ind.pressed.connect(chiudi)
	col.add_child(ind)
	(_voci[0] if not _voci.is_empty() else ind).grab_focus.call_deferred()


func pagine() -> Array[Button]:
	return _voci


func _pagina(zona: StringName) -> Button:
	var b := Button.new()
	b.name = "Pagina_" + String(zona)
	b.custom_minimum_size = CARTA
	b.accessibility_name = Lingua.t(Pagine.nome_di(zona))
	for stato in ["normal", "hover", "pressed", "hover_pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.87, 0.85, 0.78)
		s.set_corner_radius_all(2)
		b.add_theme_stylebox_override(stato, s)
	var scelta := StyleBoxFlat.new()
	scelta.draw_center = false
	scelta.set_border_width_all(3)
	scelta.set_expand_margin_all(5)
	TreMani.segui_accento(scelta, &"border_color", 1.0)
	b.add_theme_stylebox_override("focus", scelta)
	b.mouse_entered.connect(func(): b.grab_focus())
	var dentro := ColorRect.new()
	dentro.color = Color(0.05, 0.06, 0.06)
	dentro.position = Vector2(9, 10)
	dentro.size = Vector2(CARTA.x - 18, CARTA.x - 18)
	dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(dentro)
	var t := Pagine.foto_di(zona)
	if t:
		var f := TextureRect.new()
		f.texture = t
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dentro.add_child(f)
	var l := Label.new()
	l.text = Pagine.nome_di(zona)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(0.12, 0.12, 0.13))
	l.position = Vector2(4, CARTA.x - 4)
	l.size = Vector2(CARTA.x - 8, 26)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.pressed.connect(_chiedi.bind(zona, b))
	return b


func _chiedi(zona: StringName, b: Button) -> void:
	if is_instance_valid(_domanda):
		return
	_domanda = load("res://scripts/ui/menu/domanda_menu.gd").new("Riparti da qui?", Lingua.t("Le Polaroid restano. La partita di adesso si ferma all'ultimo salvataggio."))
	_domanda.layer = 106
	add_child(_domanda)
	_domanda.connect(&"risposta", func(si: bool):
		if not si:
			b.grab_focus.call_deferred()
			return
		_parti(zona))


func _parti(zona: StringName) -> void:
	await Game.aspetta_caricamenti(get_tree().current_scene)
	Game.set_paused(false)
	if Pagine.riparti(zona):
		chiudi()


func _unhandled_input(e: InputEvent) -> void:
	if is_instance_valid(_domanda) and not _domanda.is_queued_for_deletion():
		return
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		chiudi()


func chiudi() -> void:
	if not is_queued_for_deletion():
		chiuso.emit()
		queue_free()
