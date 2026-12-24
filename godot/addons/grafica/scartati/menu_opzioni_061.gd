# Il menu delle opzioni fino alla 0.6.1 (nove schede tecniche). Per tornare: il file va al posto di menu_opzioni.gd.
# class_name MenuOpzioni
extends Control
## Menu delle opzioni grafiche, costruito da codice. Ogni modifica passa per
## l'autoload Grafica: si applica subito e si salva in user://settings.cfg.
## Uso: var m := MenuOpzioni.new(); add_child(m)  (meglio dentro un CanvasLayer
## con layer 100, sopra il post-processing). Segnale "chiuso" quando si esce.
## Lo stile è quello delle parole della nave (TreMani).

signal chiuso

var _controlli := {}          # chiave -> controllo
var _preset: OptionButton
## «scelto in automatico: …» sotto il preset, finché il giocatore non lo cambia (QualitaAutomatica).
var _automatico: Label
var _nota_aa: Label
var _calibrazione: CalibrazioneLuminosita
var _pulsante_calibra: Button
var _tabs: TabContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = _crea_tema()
	var sfondo := ColorRect.new()
	sfondo.color = Color(0, 0, 0, 0.55)
	sfondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sfondo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var pannello := PanelContainer.new()
	pannello.custom_minimum_size = Vector2(880, 620)
	centro.add_child(pannello)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	pannello.add_child(col)

	var testa := HBoxContainer.new()
	var titolo := Label.new()
	# (solo «Opzioni»: nel menu ci sono anche i comandi e l'audio, collaudo della 0.3.22)
	titolo.text = "Opzioni"
	titolo.add_theme_font_override("font", TreMani.oswald(600, 4))
	titolo.add_theme_font_size_override("font_size", 32)
	titolo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(titolo)
	var lp := Label.new()
	lp.text = "Preset"
	testa.add_child(lp)
	_preset = OptionButton.new()
	for n in ["Basso", "Medio", "Alto", "Ultra", "Personalizzato"]:
		_preset.add_item(n)
	_preset.set_item_disabled(4, true)
	_preset.custom_minimum_size.x = 180
	_preset.item_selected.connect(func(i): if i < 4: Grafica.applica_preset(Grafica.PRESET_NOMI[i]))
	testa.add_child(_preset)
	col.add_child(testa)
	_automatico = Label.new()
	_automatico.name = "SceltoInAutomatico"
	_automatico.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_automatico.add_theme_font_size_override("font_size", TreMani.MINIMO)
	_automatico.modulate = Color(1, 1, 1, 0.7)
	col.add_child(_automatico)
	Lingua.segui(_automatico, _aggiorna_automatico)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_tabs)
	# i titoli delle schede sono i nomi dei nodi: si traducono qui (anche la scheda dell'audio, che arriva dopo)
	_tabs.child_entered_tree.connect(func(_c): _titoli_schede.call_deferred())
	Lingua.segui(_tabs, _titoli_schede)

	var t := _scheda("Schermo")
	_lingua(t)
	_scelta(t, "Modalità", "modalita_finestra", ["Finestra", "Schermo intero", "Schermo intero esclusivo"])
	var ris: Array[String] = []
	for r in Grafica.RISOLUZIONI:
		ris.append("%d × %d" % [r.x, r.y])
	_scelta(t, "Risoluzione (in finestra)", "risoluzione", ris)
	_scelta(t, "Sincronia verticale (VSync)", "vsync", ["No", "Sì", "Adattiva", "Mailbox"])
	_scelta(t, "Limite FPS", "limite_fps", ["Nessuno", "30", "60", "120", "144", "165", "240"],
		[0, 30, 60, 120, 144, 165, 240])
	_cursore(t, "Campo visivo (FOV)", "fov", 50, 90, 1, "%d°")

	t = _scheda("Resa")
	_cursore(t, "Scala di rendering", "scala_rendering", 0.5, 1.0, 0.01, "%d%%", 100.0)
	_scelta(t, "Upscaler", "upscaler", ["Bilineare", "AMD FSR 1.0", "AMD FSR 2.2"])
	_cursore(t, "Nitidezza FSR", "nitidezza_fsr", 0.0, 2.0, 0.05, "%d%%", 50.0, true)
	_scelta(t, "Antialiasing", "antialiasing", ["No", "FXAA", "SMAA (nitido)", "TAA (morbido)", "MSAA 2×", "MSAA 4×", "MSAA 8×"])
	_nota_aa = Label.new()
	_nota_aa.add_theme_color_override("font_color", TreMani.CREMA_SPENTA)
	_nota_aa.add_theme_font_size_override("font_size", TreMani.MINIMO)
	_nota_aa.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(_nota_aa)
	_scelta(t, "Qualità delle texture", "qualita_texture", ["Bassa", "Media", "Alta"])

	t = _scheda("Luci e ombre")
	_scelta(t, "Ombre", "ombre", ["Minime", "Basse", "Medie", "Alte", "Ultra"])
	_scelta(t, "Illuminazione globale", "gi", ["No", "VoxelGI", "SDFGI"])
	_scelta(t, "Nebbia", "nebbia", ["Semplice", "Volumetrica", "Volumetrica alta"])
	_spunta(t, "Nebbia viola", "nebbia_viola")
	_scelta(t, "Riflessi (SSR)", "ssr", ["No", "Bassi", "Medi", "Alti"])
	_scelta(t, "Occlusione ambientale (SSAO)", "ssao", ["No", "Bassa", "Media", "Alta", "Ultra"])
	_scelta(t, "Luce indiretta (SSIL)", "ssil", ["No", "Bassa", "Media", "Alta", "Ultra"])
	_scelta(t, "Particelle", "particelle", ["Poche", "Medie", "Tutte"])

	t = _scheda("Immagine")
	_cursore(t, "Esposizione", "esposizione", 0.5, 2.0, 0.05, "%.2f")
	_cursore(t, "Contrasto", "contrasto", 0.8, 1.3, 0.01, "%.2f")
	_cursore(t, "Saturazione", "saturazione", 0.5, 1.3, 0.01, "%.2f")
	_scelta(t, "Color grading", "color_grading", Grafica.GRADING)
	_spunta(t, "Bagliore (glow)", "glow")
	_spunta(t, "Grana della pellicola", "grana")
	_spunta(t, "Vignettatura", "vignetta")
	_spunta(t, "Aberrazione cromatica", "aberrazione")
	_scelta(t, "Profondità di campo", "profondita_campo", ["Mai", "Solo nelle scene", "Sempre"])
	_spunta(t, "Gocce sugli occhi", "gocce_occhi")
	_spunta(t, "Riduci i lampi (fotosensibilità)", "riduci_lampi")
	_spunta(t, "Forme sui colori", "forme_colori")

	t = _scheda("Controlli")
	_cursore(t, "Sensibilità del mouse", "sensibilita_mouse", 0.2, 3.0, 0.05, "%.2f")
	_cursore(t, "Sensibilità della levetta", "sensibilita_levetta", 0.3, 3.0, 0.05, "%.2f")
	_spunta(t, "Inverti l'asse Y", "inverti_y")
	_spunta(t, "Vibrazione", "vibrazione")
	_spunta(t, "Oscillazione della camera", "oscillazione_camera")

	t = _scheda("Luminosità")
	_cursore(t, "Luminosità (gamma)", "luminosita", 0.6, 1.8, 0.01, "%.2f")
	var b := Button.new()
	b.name = "CalibraLuminosita"
	b.text = "Calibra la luminosità…"
	b.pressed.connect(apri_calibrazione)
	t.add_child(b)
	_pulsante_calibra = b

	var piede := HBoxContainer.new()
	piede.alignment = BoxContainer.ALIGNMENT_END
	piede.add_theme_constant_override("separation", 10)
	var rip := Button.new()
	rip.text = "Ripristina predefiniti"
	rip.pressed.connect(Grafica.ripristina_predefiniti)
	piede.add_child(rip)
	var chiudi := Button.new()
	chiudi.text = "Chiudi"
	chiudi.custom_minimum_size.x = 120
	chiudi.pressed.connect(chiudi_menu)
	piede.add_child(chiudi)
	col.add_child(piede)

	Grafica.impostazione_cambiata.connect(func(_k, _v): _aggiorna())
	_aggiorna()
	chiudi.grab_focus.call_deferred()


## Sulla barra delle schede le frecce (e la croce del joypad) cambiano scheda: prima la freccia destra portava il
## focus su Preset, e con tastiera e joypad alle schede dopo la prima (Audio compresa) non si arrivava.
func _input(event: InputEvent) -> void:
	if not visible or _tabs == null or _calibrazione != null:
		return
	var barra := _tabs.get_tab_bar()
	if get_viewport().gui_get_focus_owner() != barra:
		return
	var passo := 0
	if event.is_action_pressed("ui_right", true):
		passo = 1
	elif event.is_action_pressed("ui_left", true):
		passo = -1
	if passo != 0:
		_tabs.current_tab = clampi(_tabs.current_tab + passo, 0, _tabs.get_tab_count() - 1)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel") and _calibrazione == null:
		chiudi_menu()
		get_viewport().set_input_as_handled()


func chiudi_menu() -> void:
	chiuso.emit()
	# Se è la scena .tscn (CanvasLayer + Control), si chiude tutta.
	if owner is CanvasLayer:
		owner.queue_free()
	else:
		queue_free()


func apri_calibrazione() -> void:
	_calibrazione = CalibrazioneLuminosita.new()
	_calibrazione.chiusa.connect(func():
		_calibrazione = null
		_aggiorna()
		# chiusa in ogni modo (B, Esc, Conferma), il fuoco torna su «Calibra la luminosità…»: senza, col joypad nelle
		# opzioni non si muoveva più niente (collaudo della 0.3.22)
		if is_instance_valid(_pulsante_calibra) and _pulsante_calibra.is_visible_in_tree():
			_pulsante_calibra.grab_focus.call_deferred()
		elif _tabs:
			_tabs.get_tab_bar().grab_focus.call_deferred()
	)
	add_child(_calibrazione)


## I titoli delle schede nella lingua del gioco.
func _titoli_schede() -> void:
	for i in _tabs.get_tab_count():
		_tabs.set_tab_title(i, tr(String(_tabs.get_tab_control(i).name)))


## La scelta della lingua (in cima alla prima scheda): ogni lingua col suo nome, che non si traduce.
func _lingua(c: Control) -> void:
	var o := OptionButton.new()
	o.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	o.get_popup().auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for n in Lingua.NOMI:
		o.add_item(n)
	o.selected = Lingua.LINGUE.find(Lingua.lingua)
	o.custom_minimum_size.x = 260
	o.item_selected.connect(func(i): Lingua.imposta(Lingua.LINGUE[i]))
	_riga(c, "Lingua").add_child(o)


## Mostra una scheda (0..5), utile per gli screenshot.
func mostra_scheda(i: int) -> void:
	_tabs.current_tab = i


# --- Costruzione delle righe ---------------------------------------------------

func _scheda(nome: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nome
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	_tabs.add_child(sc)
	return v


func _riga(contenitore: Control, titolo: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = titolo
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	contenitore.add_child(h)
	return h


func _scelta(c: Control, titolo: String, chiave: String, voci: Array, valori: Array = []) -> void:
	var o := OptionButton.new()
	for v in voci:
		o.add_item(v)
	o.custom_minimum_size.x = 260
	o.item_selected.connect(func(i): Grafica.imposta(chiave, valori[i] if valori else i))
	o.set_meta("valori", valori)
	_riga(c, titolo).add_child(o)
	_controlli[chiave] = o


func _cursore(c: Control, titolo: String, chiave: String, minimo: float, massimo: float, passo: float,
		formato: String, scala_testo := 1.0, inverti := false) -> void:
	var h := _riga(c, titolo)
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = massimo
	s.step = passo
	s.custom_minimum_size = Vector2(200, 0)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := Label.new()
	l.custom_minimum_size.x = 120 if chiave == "fov" else 60
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(v):
		var reale: float = (massimo + minimo - v) if inverti else v
		l.text = _testo(chiave, formato, v * scala_testo)
		if chiave == "fov" or chiave == "limite_fps":
			Grafica.imposta(chiave, roundf(reale))
		else:
			Grafica.imposta(chiave, reale))
	s.set_meta("inverti", inverti)
	s.set_meta("etichetta", l)
	s.set_meta("formato", formato)
	s.set_meta("scala_testo", scala_testo)
	h.add_child(s)
	h.add_child(l)
	_controlli[chiave] = s
	# il testo (il FOV ha "orizz." dentro) cambia subito anche quando cambia la lingua, non solo quando si muove il cursore
	Lingua.segui(l, func(): l.text = _testo(chiave, formato, s.value * scala_testo))


## Testo accanto al cursore; il FOV mostra anche i gradi orizzontali.
func _testo(chiave: String, formato: String, v: float) -> String:
	if chiave == "fov":
		return tr("%d° (%d° orizz.)") % [roundi(v), roundi(Grafica.fov_orizzontale(v))]
	return formato % v


func _spunta(c: Control, titolo: String, chiave: String) -> void:
	var b := CheckButton.new()
	b.toggled.connect(func(v): Grafica.imposta(chiave, v))
	_riga(c, titolo).add_child(b)
	_controlli[chiave] = b


func _aggiorna() -> void:
	var nome: String = Grafica.valore("preset")
	_preset.set_block_signals(true)
	_preset.select(Grafica.PRESET_NOMI.find(nome) if nome in Grafica.PRESET_NOMI else 4)
	_preset.set_block_signals(false)
	_aggiorna_automatico()
	for chiave in _controlli:
		var c: Control = _controlli[chiave]
		var v: Variant = Grafica.valore(chiave)
		c.set_block_signals(true)
		if c is OptionButton:
			var valori: Array = c.get_meta("valori")
			(c as OptionButton).select(valori.find(v) if valori else int(v))
		elif c is HSlider:
			var s := c as HSlider
			s.value = (s.max_value + s.min_value - float(v)) if s.get_meta("inverti") else float(v)
			(s.get_meta("etichetta") as Label).text = _testo(chiave, String(s.get_meta("formato")), s.value * float(s.get_meta("scala_testo")))
		elif c is CheckButton:
			(c as CheckButton).button_pressed = bool(v)
		c.set_block_signals(false)
	var up := int(Grafica.valore("upscaler"))
	var scala := float(Grafica.valore("scala_rendering"))
	(_controlli["nitidezza_fsr"] as Control).get_parent().visible = up != 0
	var nota := ""
	if up == 2:
		nota = "FSR 2 fa anche da antialiasing temporale: TAA, FXAA e SMAA non servono. Al 100% di scala è usato solo come antialiasing."
	elif up == 1 and scala >= 1.0:
		nota = "FSR 1 ha effetto solo con la scala di rendering sotto il 100%."
	_nota_aa.text = nota
	_nota_aa.visible = nota != ""


## «scelto in automatico: …» solo se il preset di adesso è quello scelto dalla prova (e il giocatore non l'ha cambiato).
func _aggiorna_automatico() -> void:
	var auto := String(Grafica.valore("scelta_automatica"))
	_automatico.visible = auto != "" and auto == String(Grafica.valore("preset"))
	if _automatico.visible:
		_automatico.text = tr("scelto in automatico: %s") % tr(auto.capitalize())


## Il tema di tutto il gioco (TreMani): la mano della nave. Quello neutro della 0.6.1 è in scartati/tema_opzioni_061.gd.
func _crea_tema() -> Theme:
	return TreMani.tema()
