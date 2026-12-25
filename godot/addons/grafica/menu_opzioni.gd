class_name MenuOpzioni
extends Control
## Le opzioni: cinque sezioni (Immagine, Controlli, Comodità, Gioco, Audio) sul 62% di sinistra; a destra il gioco è vivo,
## e quello che cambi lo vedi cambiare. La riga in basso dice cosa fa la voce scelta, e da una a tre gocce quanto pesa
## sulla scheda. La grafica passa per l'autoload Grafica, il resto per Preferenze: si applica subito e si salva da sé.
## Le regolazioni tecniche della 0.6.1 ci sono tutte, dentro «Avanzate». Il menu di prima: scartati/menu_opzioni_061.gd.
## Uso: var m := MenuOpzioni.new(); add_child(m)  (dentro un CanvasLayer con layer 100). Segnale "chiuso" quando si esce.

signal chiuso

## Cosa fa ogni voce, e quanto pesa (0-3 gocce).
const SPIEGA := {
	"modalita_finestra": ["Senza bordi si passa subito a un'altra finestra; esclusivo è un filo più veloce.", 0],
	"risoluzione": ["La grandezza della finestra. A schermo intero comanda lo schermo.", 2],
	"vsync": ["Toglie gli strappi orizzontali, con un attimo di ritardo in più.", 0],
	"limite_fps": ["Un tetto tiene la scheda più fresca e silenziosa.", 0],
	"fov": ["Quanto vedi ai lati. Se ti gira la testa, allargalo.", 1],
	"luminosita": ["Il simbolo nella calibrazione deve appena vedersi: il buio è parte del gioco.", 0],
	"risoluzione_dinamica": ["Se la scheda non ce la fa, il gioco abbassa da solo la risoluzione e poi la rialza.", 0],
	"scala_rendering": ["Disegna meno punti e poi ingrandisce: è quello che alleggerisce di più.", 3],
	"upscaler": ["Come si ingrandisce l'immagine quando la scala è sotto il 100%.", 1],
	"nitidezza_fsr": ["Quanto si ripassano i contorni dopo l'ingrandimento.", 0],
	"antialiasing": ["Toglie le scalette dai bordi.", 2],
	"qualita_texture": ["Quanto sono fini le superfici. Pesa sulla memoria della scheda.", 1],
	"ombre": ["Quante luci fanno ombra, e quanto è morbida.", 3],
	"gi": ["La luce che rimbalza sui muri e colora gli angoli.", 3],
	"nebbia": ["L'aria che prende la luce. Semplice è molto più leggera.", 2],
	"nebbia_viola": ["La nebbia viola nelle sue zone.", 1],
	"ssr": ["L'acqua e il ferro bagnato riflettono quello che c'è sullo schermo.", 2],
	"ssao": ["Il buio negli angoli e sotto gli oggetti.", 2],
	"ssil": ["Un po' di colore passa da un oggetto a quello vicino.", 2],
	"particelle": ["Gocce, vapore, scintille.", 1],
	"esposizione": ["Quanta luce entra negli occhi.", 0],
	"contrasto": ["La distanza fra il chiaro e lo scuro.", 0],
	"saturazione": ["Quanto sono forti i colori.", 0],
	"color_grading": ["Il colore di tutta l'immagine. Di serie cambia a ogni zona.", 0],
	"glow": ["Un alone attorno alle luci forti.", 1],
	"grana": ["Una grana fine, da pellicola.", 0],
	"vignetta": ["I bordi appena più scuri del centro.", 0],
	"aberrazione": ["I colori si separano appena, verso i bordi.", 0],
	"profondita_campo": ["Quello che è lontano dal fuoco si sfoca.", 1],
	"sensibilita_mouse": ["Quanto gira la testa col mouse.", 0],
	"sensibilita_levetta": ["Quanto gira la testa con la levetta.", 0],
	"zona_morta": ["Quanto si può spostare la levetta prima che conti. Se ti muovi da solo, alzala.", 0],
	"inverti_y": ["In su guarda in giù.", 0],
	"vibrazione": ["A zero il joypad sta fermo.", 0],
	"levette_scambiate": ["La levetta destra cammina e la sinistra guarda.", 0],
	"corsa": ["Tieni premuto, o premi una volta per cominciare e una per smettere.", 0],
	"abbassarsi": ["Tieni premuto, o premi una volta per cominciare e una per smettere.", 0],
	"getto": ["Tieni premuto, o premi una volta per cominciare e una per smettere.", 0],
	"aspira": ["Tieni premuto, o premi una volta per cominciare e una per smettere.", 0],
	"movimento_testa": ["Il passo, i colpi e la corsa che muovono la vista. A zero la vista sta ferma.", 0],
	"scia_tubi": ["La vista che si allunga nei tubi e nelle cadute.", 0],
	"movimento_mani": ["Quanto dondola quello che tieni in mano.", 0],
	"movimento_nave": ["Quanto si vede il mare: l'acqua, le lampade, le catene. Un terzo resta sempre.", 0],
	"gocce": ["Le gocce d'acqua sugli occhi. Vanno sempre dalla sua parte.", 0],
	"bordi": ["Quanto si scuriscono i bordi della vista.", 0],
	"riduci_lampi": ["Fulmini, neon e disturbi più deboli e senza sfarfallio.", 0],
	"meno_movimento": ["I disegni stanno fermi e gli occhi si chiudono senza giochi di luce.", 0],
	"mirino": ["Il puntino in mezzo allo schermo.", 0],
	"testo": ["La grandezza delle parole nei menu, negli avvisi e nelle didascalie.", 0],
	"didascalie": ["I suoni scritti, con la parte da cui arrivano.", 0],
	"forme_colori": ["Una forma accanto a ogni colore degli enigmi.", 0],
	"pausa_tranquilla": ["Mentre sei in pausa nessuno viene a vederti.", 0],
	"avvisi_lunghi": ["Disegni e avvisi restano sullo schermo più a lungo.", 0],
	"diretta": ["Per chi trasmette: un angolo per la webcam, picchi più bassi e «Torno subito» in pausa.", 0],
	"aiuti": ["I disegni che insegnano i gesti.", 0],
}
## Tieni o scatta: tutte uguali.
const SCATTO := ["Tieni premuto", "Premi una volta"]
## Le azioni nella tabella dei tasti (Rimappa.AZIONI).
const NOMI_AZIONI := {
	&"move_forward": "Avanti", &"move_back": "Tornare indietro", &"move_left": "A sinistra", &"move_right": "A destra",
	&"sprint": "Correre", &"crouch": "Abbassarsi", &"jump": "Saltare", &"interact": "Usare, raccogliere",
	&"copri": "Coprire la lanterna", &"guarda_dietro": "Guardare indietro", &"spray": "Zaino: spruzzare",
	&"suck": "Zaino: aspirare l'acqua",
}

var _controlli := {}          # chiave -> controllo
var _preset: OptionButton
## «scelto in automatico: …» sotto il preset, finché il giocatore non lo cambia (QualitaAutomatica).
var _automatico: Label
var _nota_aa: Label
var _calibrazione: CalibrazioneLuminosita
var _pulsante_calibra: Button
var _tabs: TabContainer
var _spiega: Label
var _gocce: Peso
var _avanzate: VBoxContainer
var _tasti := {}              # [azione, joypad] -> Button
## Il tasto che si sta scegliendo: [azione, joypad, pulsante], o vuoto.
var _aspetta := []
var _riga_scelta: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = _crea_tema()
	# il pannello sul 62% di sinistra; a destra non c'è niente: si vede il gioco
	var pannello := PanelContainer.new()
	pannello.name = "Pannello"
	pannello.anchor_right = 0.62
	pannello.anchor_bottom = 1.0
	add_child(pannello)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	pannello.add_child(col)

	var testa := HBoxContainer.new()
	var titolo := Label.new()
	# (solo «Opzioni»: nel menu ci sono anche i comandi e l'audio, collaudo della 0.3.22)
	titolo.text = "Opzioni"
	titolo.add_theme_font_override("font", TreMani.oswald(600, 4))
	titolo.add_theme_font_size_override("font_size", 32)
	titolo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(titolo)
	col.add_child(testa)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_tabs)
	# i titoli delle schede sono i nomi dei nodi: si traducono qui (anche la scheda dell'audio, che arriva dopo)
	_tabs.child_entered_tree.connect(func(_c): _titoli_schede.call_deferred())
	Lingua.segui(_tabs, _titoli_schede)

	_scheda_immagine(_scheda("Immagine"))
	_scheda_controlli(_scheda("Controlli"))
	_scheda_comodita(_scheda("Comodità"))
	_scheda_gioco(_scheda("Gioco"))

	# cosa fa la voce scelta, e quanto pesa
	var riga := HBoxContainer.new()
	riga.custom_minimum_size.y = 58
	_spiega = Label.new()
	_spiega.name = "Spiega"
	_spiega.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_spiega.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spiega.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_spiega.add_theme_color_override("font_color", TreMani.CREMA_SPENTA)
	riga.add_child(_spiega)
	_gocce = Peso.new()
	riga.add_child(_gocce)
	col.add_child(riga)

	var piede := HBoxContainer.new()
	piede.alignment = BoxContainer.ALIGNMENT_END
	piede.add_theme_constant_override("separation", 10)
	var rip := Button.new()
	rip.text = "Ripristina predefiniti"
	rip.pressed.connect(func():
		Preferenze.ripristina()
		Grafica.ripristina_predefiniti())
	piede.add_child(rip)
	var chiudi := Button.new()
	chiudi.text = "Chiudi"
	chiudi.custom_minimum_size.x = 120
	chiudi.pressed.connect(chiudi_menu)
	piede.add_child(chiudi)
	col.add_child(piede)

	Grafica.impostazione_cambiata.connect(func(_k, _v): _aggiorna())
	Preferenze.segui(self, _aggiorna)
	get_viewport().gui_focus_changed.connect(_su_fuoco)
	chiudi.grab_focus.call_deferred()


func _scheda_immagine(t: VBoxContainer) -> void:
	_preset = OptionButton.new()
	for n in ["Basso", "Medio", "Alto", "Ultra", "Personalizzato"]:
		_preset.add_item(n)
	_preset.set_item_disabled(4, true)
	_preset.custom_minimum_size.x = 260
	_preset.item_selected.connect(func(i): if i < 4: Grafica.applica_preset(Grafica.PRESET_NOMI[i]))
	_riga(t, "Qualità").add_child(_preset)
	_automatico = Label.new()
	_automatico.name = "SceltoInAutomatico"
	_automatico.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_automatico.add_theme_font_size_override("font_size", TreMani.MINIMO)
	_automatico.modulate = Color(1, 1, 1, 0.7)
	t.add_child(_automatico)
	Lingua.segui(_automatico, _aggiorna_automatico)
	_scelta(t, "Modalità", "modalita_finestra", ["Finestra", "Schermo intero", "Schermo intero esclusivo"])
	_cursore(t, "Campo visivo (FOV)", "fov", 50, 100, 1, "%d°")
	_cursore(t, "Luminosità (gamma)", "luminosita", 0.6, 1.8, 0.01, "%.2f")
	var b := Button.new()
	b.name = "CalibraLuminosita"
	b.text = "Calibra la luminosità…"
	b.pressed.connect(apri_calibrazione)
	t.add_child(b)
	_pulsante_calibra = b

	var apri := Button.new()
	apri.name = "Avanzate"
	apri.toggle_mode = true
	apri.text = "Avanzate"
	apri.alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.add_child(apri)
	_avanzate = VBoxContainer.new()
	_avanzate.add_theme_constant_override("separation", 8)
	_avanzate.visible = false
	t.add_child(_avanzate)
	apri.toggled.connect(func(v): _avanzate.visible = v)
	t = _avanzate
	var ris: Array[String] = []
	for r in Grafica.RISOLUZIONI:
		ris.append("%d × %d" % [r.x, r.y])
	_scelta(t, "Risoluzione (in finestra)", "risoluzione", ris)
	_scelta(t, "Sincronia verticale (VSync)", "vsync", ["No", "Sì", "Adattiva", "Mailbox"])
	_scelta(t, "Limite FPS", "limite_fps", ["Nessuno", "30", "60", "120", "144", "165", "240"],
		[0, 30, 60, 120, 144, 165, 240])
	_spunta(t, "Risoluzione dinamica", "risoluzione_dinamica")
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
	_scelta(t, "Ombre", "ombre", ["Minime", "Basse", "Medie", "Alte", "Ultra"])
	_scelta(t, "Illuminazione globale", "gi", ["No", "VoxelGI", "SDFGI"])
	_scelta(t, "Nebbia", "nebbia", ["Semplice", "Volumetrica", "Volumetrica alta"])
	_spunta(t, "Nebbia viola", "nebbia_viola")
	_scelta(t, "Riflessi (SSR)", "ssr", ["No", "Bassi", "Medi", "Alti"])
	_scelta(t, "Occlusione ambientale (SSAO)", "ssao", ["No", "Bassa", "Media", "Alta", "Ultra"])
	_scelta(t, "Luce indiretta (SSIL)", "ssil", ["No", "Bassa", "Media", "Alta", "Ultra"])
	_scelta(t, "Particelle", "particelle", ["Poche", "Medie", "Tutte"])
	_cursore(t, "Esposizione", "esposizione", 0.5, 2.0, 0.05, "%.2f")
	_cursore(t, "Contrasto", "contrasto", 0.8, 1.3, 0.01, "%.2f")
	_cursore(t, "Saturazione", "saturazione", 0.5, 1.3, 0.01, "%.2f")
	_scelta(t, "Color grading", "color_grading", Grafica.GRADING)
	_spunta(t, "Bagliore (glow)", "glow")
	_spunta(t, "Grana della pellicola", "grana")
	_spunta(t, "Vignettatura", "vignetta")
	_spunta(t, "Aberrazione cromatica", "aberrazione")
	_scelta(t, "Profondità di campo", "profondita_campo", ["Mai", "Solo nelle scene", "Sempre"])


func _scheda_controlli(t: VBoxContainer) -> void:
	_cursore(t, "Sensibilità del mouse", "sensibilita_mouse", 0.2, 3.0, 0.05, "%.2f")
	_cursore(t, "Sensibilità della levetta", "sensibilita_levetta", 0.3, 3.0, 0.05, "%.2f")
	_spunta(t, "Inverti l'asse Y", "inverti_y")
	_cursore(t, "Zona morta della levetta", "zona_morta", 0, 60, 5, "%d%%")
	_cursore(t, "Vibrazione", "vibrazione", 0, 100, 5, "%d%%")
	_spunta(t, "Scambia le levette", "levette_scambiate")
	_scelta(t, "Correre", "corsa", SCATTO)
	_scelta(t, "Abbassarsi", "abbassarsi", SCATTO)
	_scelta(t, "Zaino: spruzzare", "getto", SCATTO)
	_scelta(t, "Zaino: aspirare l'acqua", "aspira", SCATTO)
	var g := GridContainer.new()
	g.name = "Tasti"
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 6)
	t.add_child(g)
	for x in ["Tasti", "Tastiera e mouse", "Joypad"]:
		var l := Label.new()
		l.text = x
		l.add_theme_font_override("font", TreMani.oswald(500, 2))
		l.add_theme_color_override("font_color", TreMani.CREMA_SPENTA)
		l.custom_minimum_size.y = 40
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		g.add_child(l)
	for a in Rimappa.AZIONI:
		var l := Label.new()
		l.text = NOMI_AZIONI[a]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(l)
		for joypad: bool in [false, true]:
			var b := Button.new()
			b.name = "Tasto_%s_%s" % [a, "joypad" if joypad else "tastiera"]
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.custom_minimum_size.x = 190
			if joypad and a in Rimappa.SOLO_TASTIERA:
				b.disabled = true
				b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(_chiedi_tasto.bind(a, joypad, b))
			b.focus_entered.connect(func(): spiega("Premi, poi scegli il tasto nuovo. Se è già preso, i due si scambiano."))
			g.add_child(b)
			_tasti[[a, joypad]] = b
	Lingua.segui(g, _aggiorna_tasti)
	var serie := Button.new()
	serie.name = "TastiDiSerie"
	serie.text = "Rimetti i tasti di serie"
	serie.pressed.connect(func():
		Rimappa.ripristina()
		_aggiorna_tasti())
	t.add_child(serie)


func _scheda_comodita(t: VBoxContainer) -> void:
	_cursore(t, "Movimento della testa", "movimento_testa", 0, 100, 5, "%d%%")
	_cursore(t, "Movimento delle mani", "movimento_mani", 0, 100, 5, "%d%%")
	_cursore(t, "Movimento della nave", "movimento_nave", 0, 100, 5, "%d%%")
	_spunta(t, "Scia nei tubi", "scia_tubi")
	_cursore(t, "Gocce sugli occhi", "gocce", 0, 100, 5, "%d%%")
	_cursore(t, "Bordi scuri", "bordi", 0, 100, 5, "%d%%")
	_spunta(t, "Riduci i lampi (fotosensibilità)", "riduci_lampi")
	_spunta(t, "Meno movimento sullo schermo", "meno_movimento")
	_scelta(t, "Mirino", "mirino", ["Mai", "Quando serve", "Sempre"])
	_scelta(t, "Testo", "testo", ["100%", "125%", "150%"])
	_scelta(t, "Didascalie", "didascalie", ["No", "Solo i pericoli", "Tutte"])
	_spunta(t, "Forme sui colori", "forme_colori")
	_spunta(t, "Pausa tranquilla", "pausa_tranquilla")
	_spunta(t, "Avvisi più lunghi", "avvisi_lunghi")


func _scheda_gioco(t: VBoxContainer) -> void:
	_lingua(t)
	_scelta(t, "Aiuti", "aiuti", ["Mai", "Quando servono", "Tutti"])
	_scelta(t, "Diretta: angolo libero", "diretta", ["No", "In basso a sinistra", "In basso a destra", "In alto a sinistra", "In alto a destra"])
	_adesivi(t)


## I traguardi presi, come adesivi; quelli che mancano sono tondi vuoti. Il nome e come si prende stanno nella riga sotto.
func _adesivi(t: VBoxContainer) -> void:
	var l := Label.new()
	l.text = "Traguardi"
	l.add_theme_font_override("font", TreMani.oswald(500, 2))
	l.add_theme_color_override("font_color", TreMani.CREMA_SPENTA)
	l.custom_minimum_size.y = 44
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	t.add_child(l)
	var g := GridContainer.new()
	g.name = "Adesivi"
	g.columns = 7
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	t.add_child(g)
	for x in Traguardi.TUTTI:
		var preso := Traguardi.ha(x[0])
		var b := Button.new()
		b.name = "Adesivo_%s" % x[0]
		b.custom_minimum_size = Vector2(92, 92)
		b.accessibility_name = Lingua.t(x[1])
		var r := TextureRect.new()
		r.texture = Traguardi.immagine(x[0])
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# (quelli da prendere: l'ombra di un adesivo, senza svelare il disegno)
		r.modulate = Color.WHITE if preso else Color(0.0, 0.0, 0.0, 0.38)
		b.add_child(r)
		var dillo := func(): _scrivi(Lingua.t(x[1]) + ". " + Lingua.t(x[2]))
		b.focus_entered.connect(func(): dillo.call_deferred())
		b.mouse_entered.connect(dillo)
		g.add_child(b)


# --- I tasti ---------------------------------------------------------------------------------

func _chiedi_tasto(azione: StringName, joypad: bool, b: Button) -> void:
	_aspetta = [azione, joypad, b]
	b.text = Lingua.t("premi…")
	if joypad:
		_scrivi(Lingua.t("Premi un tasto del joypad. %s per lasciare com'è.") % Tasti.nome_evento(Rimappa.evento(&"pause", true)))
	else:
		spiega("Premi un tasto o un bottone del mouse. Esc per lasciare com'è.")


func _prendi_tasto(e: InputEvent) -> void:
	var joypad: bool = _aspetta[1]
	if e is InputEventMouseMotion or e.is_echo():
		return
	get_viewport().set_input_as_handled()
	if e is InputEventJoypadMotion:
		if absf((e as InputEventJoypadMotion).axis_value) < 0.6:
			return
	elif not e.is_pressed():
		return
	var lascia := not Rimappa.va_bene(e) and not e is InputEventJoypadMotion
	if not lascia and (Rimappa.scritto(e) == "" or Rimappa.del_joypad(e) != joypad):
		return
	var b: Button = _aspetta[2]
	var azione: StringName = _aspetta[0]
	_aspetta = []
	if lascia:
		spiega("")
	else:
		var altra := Rimappa.assegna(azione, e)
		if altra != &"":
			_scrivi(Lingua.t("Si sono scambiati: %s adesso è «%s».") % [Lingua.t(NOMI_AZIONI[altra]).strip_edges(),
				Tasti.nome_evento(Rimappa.evento(altra, joypad))])
		else:
			spiega("Salvato.")
	_aggiorna_tasti()
	b.grab_focus()


func _aggiorna_tasti() -> void:
	for k in _tasti:
		var b: Button = _tasti[k]
		var e := Rimappa.evento(k[0], k[1])
		b.text = Lingua.t("la levetta") if b.disabled else (Tasti.nome_evento(e) if e else "—")


# --- La riga che spiega ----------------------------------------------------------------------

func spiega(testo: String, peso := 0) -> void:
	_scrivi(Lingua.t(testo) if testo != "" else "", peso)


func _scrivi(testo: String, peso := 0) -> void:
	_spiega.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_spiega.text = testo
	_gocce.quante = peso


func _su_fuoco(c: Control) -> void:
	if not _aspetta.is_empty() or c == null or not is_ancestor_of(c) or _tasti.values().has(c):
		return
	# (il nome della voce scelta si accende: su un cursore il fuoco si vedeva appena)
	if is_instance_valid(_riga_scelta):
		_riga_scelta.remove_theme_color_override("font_color")
	_riga_scelta = c.get_parent().get_child(0) as Label if c.get_parent() is HBoxContainer else null
	if _riga_scelta:
		_riga_scelta.add_theme_color_override("font_color", TreMani.accento().lightened(0.45))
	var k: Variant = _controlli.find_key(c)
	if k != null and SPIEGA.has(k):
		spiega(SPIEGA[k][0], SPIEGA[k][1])
	else:
		spiega("")
	# la voce scelta resta in vista
	var sc := _tabs.get_current_tab_control() as ScrollContainer
	if sc and sc.is_ancestor_of(c):
		sc.ensure_control_visible.call_deferred(c)


func _exit_tree() -> void:
	if get_viewport().gui_focus_changed.is_connected(_su_fuoco):
		get_viewport().gui_focus_changed.disconnect(_su_fuoco)


## Sulla barra delle schede le frecce (e la croce del joypad) cambiano scheda: prima la freccia destra portava il
## focus su Preset, e con tastiera e joypad alle schede dopo la prima (Audio compresa) non si arrivava.
func _input(event: InputEvent) -> void:
	if not visible or _tabs == null or _calibrazione != null:
		return
	if not _aspetta.is_empty():
		_prendi_tasto(event)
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


## Mostra una scheda (0..4), utile per gli screenshot.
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
	o.item_selected.connect(func(i): _imposta(chiave, valori[i] if valori else i))
	o.set_meta("valori", valori)
	_col_mouse(o)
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
			_imposta(chiave, roundf(reale))
		else:
			_imposta(chiave, reale))
	_col_mouse(s)
	s.set_meta("inverti", inverti)
	s.set_meta("etichetta", l)
	s.set_meta("formato", formato)
	s.set_meta("scala_testo", scala_testo)
	h.add_child(s)
	h.add_child(l)
	_controlli[chiave] = s
	# il testo (il FOV ha "orizz." dentro) cambia subito anche quando cambia la lingua, non solo quando si muove il cursore
	Lingua.segui(l, func(): l.text = _testo(chiave, formato, s.value * scala_testo))


## Quasi tutte le voci sono di Grafica; quelle di Preferenze (comodità, tieni o scatta) hanno la precedenza.
static func _di_preferenze(chiave: String) -> bool:
	return Preferenze.BASE.has(StringName(chiave))


func _imposta(chiave: String, v: Variant) -> void:
	if _di_preferenze(chiave):
		Preferenze.imposta(StringName(chiave), int(v) if Preferenze.BASE[StringName(chiave)] is int else v)
	else:
		Grafica.imposta(chiave, v)


static func _valore(chiave: String) -> Variant:
	return Preferenze.valore(StringName(chiave)) if _di_preferenze(chiave) else Grafica.valore(chiave)


## Col mouse la spiegazione arriva passandoci sopra.
func _col_mouse(c: Control) -> void:
	c.mouse_entered.connect(func():
		var k: Variant = _controlli.find_key(c)
		if _aspetta.is_empty() and k != null and SPIEGA.has(k):
			spiega(SPIEGA[k][0], SPIEGA[k][1]))


## Testo accanto al cursore; il FOV mostra anche i gradi orizzontali.
func _testo(chiave: String, formato: String, v: float) -> String:
	if chiave == "fov":
		return tr("%d° (%d° orizz.)") % [roundi(v), roundi(Grafica.fov_orizzontale(v))]
	return formato % v


func _spunta(c: Control, titolo: String, chiave: String) -> void:
	var b := CheckButton.new()
	b.toggled.connect(func(v): _imposta(chiave, v))
	_col_mouse(b)
	_riga(c, titolo).add_child(b)
	_controlli[chiave] = b


func _aggiorna() -> void:
	if _nota_aa == null:
		return
	var nome: String = Grafica.valore("preset")
	_preset.set_block_signals(true)
	_preset.select(Grafica.PRESET_NOMI.find(nome) if nome in Grafica.PRESET_NOMI else 4)
	_preset.set_block_signals(false)
	_aggiorna_automatico()
	for chiave in _controlli:
		var c: Control = _controlli[chiave]
		var v: Variant = _valore(chiave)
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


## Quanto pesa sulla scheda: da una a tre gocce.
class Peso:
	extends Control
	var quante := 0:
		set(v):
			quante = v
			queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(66, 30)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if quante <= 0:
			return
		for i in 3:
			var c := Vector2(11 + 22 * i, 18)
			var p := PackedVector2Array()
			for k in 21:
				var a := TAU * k / 20.0
				p.append(c + Vector2(sin(a) * 7.0 * pow(absf(sin(a * 0.5)), 1.3), -cos(a) * 9.0))
			if i < quante:
				draw_colored_polygon(p.slice(0, 20), TreMani.accento())
			else:
				draw_polyline(p, TreMani.CREMA_SPENTA, 1.2, true)
