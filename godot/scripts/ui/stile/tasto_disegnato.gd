class_name TastoDisegnato
extends CenterContainer
## Un tasto disegnato a pastello, del dispositivo che si sta usando: la lettera nel quadratino, il bottone tondo del joypad,
## il mouse. Cambia da sé se si passa dalla tastiera al joypad. Con azioni vuote: guardarsi intorno (mouse o levetta destra).

const CARTELLI := "res://assets/ui/cartelli/"

var azioni: Array = []
var alto := 50.0
var _joy := false
var _marca := 0
var _testo := ""


static func nuovo(quali: Array, altezza := 50.0) -> TastoDisegnato:
	var t := TastoDisegnato.new()
	t.azioni = quali
	t.alto = altezza
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t._rifai()
	return t


func _process(_delta: float) -> void:
	if Tasti.usa_joypad() != _joy or _joy and Tasti.marca() != _marca:
		_rifai()


## Quello che c'è scritto (o il disegno: «mouse_destro»), per i test.
func testo() -> String:
	return _testo


func _rifai() -> void:
	for c in get_children():
		c.queue_free()
	_joy = Tasti.usa_joypad()
	_marca = Tasti.marca()
	if azioni.is_empty():
		_testo = "RS" if _joy else "mouse"
		add_child(_scritto(_testo, true) if _joy else _mouse(""))
		return
	if not _joy:
		for e in InputMap.action_get_events(azioni[0]):
			if e is InputEventMouseButton:
				_testo = "mouse_destro" if (e as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT else "mouse_sinistro"
				add_child(_mouse(_testo))
				return
			if e is InputEventKey:
				break
	var nomi := PackedStringArray()
	for a in azioni:
		var n := Tasti.nomi_italiani([a], _joy)
		if not n.is_empty() and not nomi.has(Lingua.t(n[0])):
			nomi.append(Lingua.t(n[0]))
	_testo = " ".join(nomi) if nomi.size() > 1 else ("" if nomi.is_empty() else nomi[0])
	# (la forma si cerca col nome italiano: tradotta non sarebbe più la stessa parola)
	var primo := Tasti.nomi_italiani([azioni[0]], _joy)
	add_child(_scritto(_testo, _joy and (_testo.length() <= 2 or _forma(primo)), primo[0] if nomi.size() == 1 and _forma(primo) else ""))


static func _forma(nomi: PackedStringArray) -> bool:
	return not nomi.is_empty() and SegnoJoypad.FORME.has(nomi[0])


func _scritto(nome: String, tondo: bool, forma := "") -> Control:
	var t: Control
	if tondo:
		var r := TextureRect.new()
		r.texture = DisegniComandi.texture("tasto_tondo")
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.custom_minimum_size = Vector2(alto, alto)
		t = r
	else:
		var n := NinePatchRect.new()
		n.texture = DisegniComandi.texture("tasto_piccolo")
		for lato in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			n.set_patch_margin(lato, 16)
		n.custom_minimum_size = Vector2(maxf(alto, 30.0 + 11.0 * nome.length()), alto)
		t = n
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var segno := SegnoJoypad.per(forma, alto * 0.44)
	if segno:
		segno.accessibility_name = nome
		t.add_child(segno)
		segno.position = Vector2(alto, alto) * 0.28
		segno.size = segno.custom_minimum_size
		return t
	var l := Label.new()
	l.text = nome
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", TreMani.BARLOW_FORTE)
	l.add_theme_font_size_override("font_size", 22 if nome.length() <= 3 else TreMani.MINIMO)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(l)
	return t


func _mouse(quale: String) -> Control:
	var r := TextureRect.new()
	r.texture = DisegniComandi.texture(quale if quale != "" else "mouse")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(alto * 1.3, alto * 1.15)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
