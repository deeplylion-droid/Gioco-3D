class_name AlbumPolaroid
extends Control
## L'album delle Polaroid, dal menu di pausa (scelta A dell'utente del 4 novembre, proposta enigmi-1; scena
## res://scenes/ui/album_polaroid.tscn, CanvasLayer di livello 100 come i comandi): le 16 Polaroid del capitolo in ordine,
## in due file da otto. Quelle trovate mostrano la foto e, scelte, si riaprono grandi come quando le hai raccolte;
## quelle che mancano sono cornici vuote, senza dire dove cercarle. Sopra, il contatore "n su 16".
## Si gira con le frecce, il mouse o il joypad; si chiude con "Indietro", Esc o B. Il salvataggio non cambia: legge
## le Polaroid raccolte da GameState (PolaroidPhoto.NOMI_RACCOLTA).

signal chiuso

const COLONNE := 8
## La cornice in pixel (le foto sono 1024 x 1245) e lo spazio fra l'una e l'altra.
const CORNICE := Vector2(108, 131)
const SPAZIO := 15
## La foto nera, a sinistra delle due file: non è fra le sedici. Più grande, perché la si tiene d'occhio.
const NERA_ALTA := 200.0
## Quando è cresciuta da quando l'hai guardata sta un po' storta, come se qualcuno l'avesse toccata. Nessuno lo spiega.
const NERA_STORTA := 0.055
## La foto dentro la carta bianca della Polaroid (in frazioni della carta, come nelle texture Pxx.jpg).
const FOTO_DENTRO := Rect2(0.051, 0.061, 0.896, 0.738)

var _cornici: Array[Button] = []
var _indietro: Button
var _conteggio: Label
var _visore: CanvasLayer
var _riparti: Button
var _nera: Button
## Le stampe fuori dalle sedici (FotoSpeciali): una fila sotto, solo se ce n'è.
var _speciali: Array[Button] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = StileMenu.tema()
	var fondo := ColorRect.new()
	fondo.color = Color(StileMenu.FONDO, 0.9)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	centro.add_child(col)

	var testa := HBoxContainer.new()
	testa.add_theme_constant_override("separation", 24)
	col.add_child(testa)
	var titolo := StileMenu.etichetta("POLAROID", StileMenu.oswald(600, 6), 40)
	testa.add_child(titolo)
	_conteggio = StileMenu.etichetta("", StileMenu.barlow(true), 22, StileMenu.TESTO_VOCE)
	_conteggio.name = "Conteggio"
	_conteggio.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_conteggio.size_flags_vertical = Control.SIZE_SHRINK_END
	testa.add_child(_conteggio)
	Lingua.segui(_conteggio, func(): _conteggio.text = Lingua.t("%d su %d") % [FotoSpeciali.conto(), PolaroidPhoto.NOMI_RACCOLTA.size()])
	col.add_child(_linea())
	var spazio := Control.new()
	spazio.custom_minimum_size.y = 14
	col.add_child(spazio)

	var griglia := GridContainer.new()
	griglia.name = "Cornici"
	griglia.columns = COLONNE
	griglia.add_theme_constant_override("h_separation", SPAZIO)
	griglia.add_theme_constant_override("v_separation", SPAZIO + 6)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 34)
	col.add_child(riga)
	if FotoNera.accesa:
		_nera = _foto_nera()
		riga.add_child(_nera)
	riga.add_child(griglia)
	for n in range(1, PolaroidPhoto.NOMI_RACCOLTA.size() + 1):
		var b := _cornice(n)
		griglia.add_child(b)
		_cornici.append(b)

	var stampe := FotoSpeciali.elenco()
	if not stampe.is_empty():
		var fila := HBoxContainer.new()
		fila.name = "Speciali"
		fila.alignment = BoxContainer.ALIGNMENT_CENTER
		fila.add_theme_constant_override("separation", SPAZIO + 8)
		col.add_child(fila)
		for id in stampe:
			var b := _speciale(id)
			fila.add_child(b)
			_speciali.append(b)
	var spazio2 := Control.new()
	spazio2.custom_minimum_size.y = 18
	col.add_child(spazio2)
	_indietro = StileMenu.voce("Indietro", 26)
	_indietro.name = "Indietro"
	_indietro.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_indietro.custom_minimum_size.x = 220
	_indietro.pressed.connect(chiudi)
	col.add_child(_indietro)
	# a capitolo finito, «Riparti da qui»: accanto a Indietro
	if Pagine.finito() and not Pagine.elenco().is_empty():
		_riparti = StileMenu.voce("Riparti da qui", 26)
		_riparti.name = "RipartiDaQui"
		_riparti.pressed.connect(_apri_pagine)
		var piede := HBoxContainer.new()
		piede.add_theme_constant_override("separation", 30)
		col.add_child(piede)
		_indietro.reparent(piede, false)
		piede.add_child(_riparti)
	_collega_focus()
	_cornici[0].grab_focus.call_deferred()


## La cornice della foto [param n]: un pulsante grande quanto la Polaroid, con la foto se è trovata, vuota se no.
func _cornice(n: int) -> Button:
	var b := Button.new()
	b.name = "Polaroid%02d" % n
	b.custom_minimum_size = CORNICE
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var vuoto := StyleBoxEmpty.new()
	for stato in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(stato, vuoto)
	# scelta: la barra rossa delle voci del menu, qui come un bordo attorno alla cornice
	b.add_theme_stylebox_override("focus", _scelta())
	b.mouse_entered.connect(func(): b.grab_focus())
	var trovata := PolaroidPhoto.trovata(n)
	b.set_meta(&"trovata", trovata)
	if trovata:
		var foto := TextureRect.new()
		foto.name = "Foto"
		foto.texture = PolaroidPhoto.texture_di(n)
		foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		foto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(foto)
		b.pressed.connect(_apri.bind(n))
	else:
		# la cornice vuota: la carta bianca della Polaroid, spenta, e dentro il riquadro della foto scuro
		var carta := Panel.new()
		carta.name = "Vuota"
		var sc := StyleBoxFlat.new()
		sc.bg_color = Color(0.85, 0.84, 0.8, 0.22)
		sc.set_corner_radius_all(2)
		carta.add_theme_stylebox_override("panel", sc)
		carta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		carta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(carta)
		var dentro := ColorRect.new()
		dentro.color = Color(0.02, 0.025, 0.03, 0.85)
		dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dentro.anchor_left = FOTO_DENTRO.position.x
		dentro.anchor_top = FOTO_DENTRO.position.y
		dentro.anchor_right = FOTO_DENTRO.end.x
		dentro.anchor_bottom = FOTO_DENTRO.end.y
		carta.add_child(dentro)
	return b


## La prima del mazzo, com'è adesso.
func _foto_nera() -> Button:
	var b := Button.new()
	b.name = "LaFotoNera"
	b.custom_minimum_size = Vector2(NERA_ALTA * 1024.0 / 1245.0, NERA_ALTA)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var vuoto := StyleBoxEmpty.new()
	for stato in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(stato, vuoto)
	b.add_theme_stylebox_override("focus", _scelta())
	b.mouse_entered.connect(func(): b.grab_focus())
	_rifai_nera(b)
	b.pressed.connect(func():
		if is_instance_valid(_visore):
			return
		_visore = PolaroidPhoto.VIEWER.new()
		_visore.set(&"nera", true)
		_visore.set(&"riprendi", false)
		_visore.set(&"livello", 105)
		_visore.tree_exited.connect(func():
			if is_instance_valid(b) and b.is_inside_tree():
				_rifai_nera(b)
				b.grab_focus())
		get_tree().root.add_child(_visore))
	return b


func _rifai_nera(b: Button) -> void:
	for c in b.get_children():
		b.remove_child(c)
		c.queue_free()
	var f := FotoNera.riquadro(NERA_ALTA)
	b.add_child(f)
	f.pivot_offset = f.custom_minimum_size * 0.5
	if FotoNera.sviluppo() - float(Interfaccia.memoria.get("nera_guardata", 0.0)) > 0.015:
		f.rotation = NERA_STORTA


static func _scelta() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = StileMenu.ROSSO
	s.set_border_width_all(3)
	s.set_expand_margin_all(5)
	s.set_corner_radius_all(2)
	return s


func _speciale(id: StringName) -> Button:
	var b := Button.new()
	b.name = "Stampa_" + String(id)
	b.custom_minimum_size = CORNICE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var vuoto := StyleBoxEmpty.new()
	for stato in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(stato, vuoto)
	b.add_theme_stylebox_override("focus", _scelta())
	b.mouse_entered.connect(func(): b.grab_focus())
	var t := TextureRect.new()
	t.texture = FotoSpeciali.texture(id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)
	b.pressed.connect(func():
		if is_instance_valid(_visore):
			return
		_visore = PolaroidPhoto.VIEWER.new()
		_visore.set(&"texture", t.texture)
		_visore.set(&"riprendi", false)
		_visore.set(&"livello", 105)
		_visore.tree_exited.connect(func():
			if is_instance_valid(b) and b.is_inside_tree():
				b.grab_focus())
		get_tree().root.add_child(_visore))
	return b


## La foto [param n] grande, come quando l'hai raccolta; chiusa, si torna all'album (il gioco resta in pausa).
func _apri(n: int) -> void:
	if is_instance_valid(_visore):
		return
	_visore = PolaroidPhoto.VIEWER.new()
	_visore.set(&"texture", PolaroidPhoto.texture_di(n))
	_visore.set(&"riprendi", false)
	_visore.set(&"livello", 105)
	var cornice := _cornici[n - 1]
	_visore.tree_exited.connect(func():
		if is_instance_valid(cornice) and cornice.is_inside_tree():
			cornice.grab_focus())
	get_tree().root.add_child(_visore)


## Il focus: frecce e croce del joypad girano fra le cornici (otto per fila) e da sotto si arriva a "Indietro".
func _collega_focus() -> void:
	var tot := _cornici.size()
	var file := ceili(float(tot) / COLONNE)
	for i in tot:
		var b := _cornici[i]
		var r := i / COLONNE
		var c := i % COLONNE
		var sx := _cornici[r * COLONNE + (c - 1 + COLONNE) % COLONNE]
		var dx := _cornici[mini(r * COLONNE + (c + 1) % COLONNE, tot - 1)]
		b.focus_neighbor_left = b.get_path_to(_nera if _nera and c == 0 else sx)
		b.focus_neighbor_right = b.get_path_to(dx)
		b.focus_neighbor_top = b.get_path_to(_cornici[i - COLONNE] if r > 0 else _indietro)
		b.focus_neighbor_bottom = b.get_path_to(_cornici[i + COLONNE] if r < file - 1 and i + COLONNE < tot else _indietro)
		b.focus_next = b.get_path_to(_cornici[i + 1] if i < tot - 1 else _indietro)
		b.focus_previous = b.get_path_to(_cornici[i - 1] if i > 0 else _indietro)
	if _nera:
		_nera.focus_neighbor_left = _nera.get_path_to(_nera)
		_nera.focus_neighbor_right = _nera.get_path_to(_cornici[0])
		_nera.focus_neighbor_top = _nera.get_path_to(_indietro)
		_nera.focus_neighbor_bottom = _nera.get_path_to(_indietro)
	_indietro.focus_neighbor_top = _indietro.get_path_to(_cornici[(file - 1) * COLONNE])
	_indietro.focus_neighbor_bottom = _indietro.get_path_to(_cornici[0])
	_indietro.focus_neighbor_left = _indietro.get_path_to(_indietro)
	_indietro.focus_neighbor_right = _indietro.get_path_to(_riparti if _riparti else _indietro)
	if _riparti:
		_riparti.focus_neighbor_left = _riparti.get_path_to(_indietro)
		_riparti.focus_neighbor_right = _riparti.get_path_to(_riparti)
		_riparti.focus_neighbor_top = _riparti.get_path_to(_cornici[(file - 1) * COLONNE + 3])
		_riparti.focus_neighbor_bottom = _riparti.get_path_to(_cornici[3])
	for i in _speciali.size():
		var b := _speciali[i]
		b.focus_neighbor_left = b.get_path_to(_speciali[maxi(i - 1, 0)])
		b.focus_neighbor_right = b.get_path_to(_speciali[mini(i + 1, _speciali.size() - 1)])
		b.focus_neighbor_top = b.get_path_to(_cornici[(file - 1) * COLONNE + 3 + i])
		b.focus_neighbor_bottom = b.get_path_to(_indietro)
	if not _speciali.is_empty():
		for i in range((file - 1) * COLONNE, tot):
			_cornici[i].focus_neighbor_bottom = _cornici[i].get_path_to(_speciali[0])
		_indietro.focus_neighbor_top = _indietro.get_path_to(_speciali[0])
	_indietro.focus_next = _indietro.get_path_to(_cornici[0])
	_indietro.focus_previous = _indietro.get_path_to(_cornici[tot - 1])


func _apri_pagine() -> void:
	if is_instance_valid(_visore):
		return
	_visore = SchermataPagine.new()
	_visore.tree_exited.connect(func():
		if is_instance_valid(_riparti) and _riparti.is_inside_tree():
			_riparti.grab_focus())
	get_tree().root.add_child(_visore)


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_visore):
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		chiudi()


## Le cornici, per i test.
func cornici() -> Array[Button]:
	return _cornici


func chiudi() -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(_visore):
		_visore.queue_free()
	chiuso.emit()
	if owner is CanvasLayer:
		owner.queue_free()
	else:
		queue_free()


func _linea() -> Control:
	var r := ColorRect.new()
	r.color = StileMenu.ROSSO
	r.custom_minimum_size = Vector2(64, 3)
	r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return r
