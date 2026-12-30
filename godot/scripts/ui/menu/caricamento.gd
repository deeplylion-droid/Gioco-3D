extends Control
## Schermata di caricamento: carica la sala principale in un thread (ResourceLoader a thread),
## con la barra di avanzamento, i comandi e un consiglio. Quando la sala è pronta lo schermo
## si scurisce, la sala entra in scena e appare con una dissolvenza dal nero.
## Dietro, Jilly che ti guarda dalla vasca, sbatte l'occhio e inclina la testa (richiesta dell'utente del 7 novembre):
## un video in ciclo registrato dal motore con il modello vero ([constant VIDEO_JILLY], fatto da
## scenes/ui/caricamento/registra_jilly.gd e tools/caricamento/jilly_video.sh). Un video e non il 3D: durante il
## caricamento non si disegna e non si compila niente di più, e in memoria c'è un fotogramma solo.

##
## Senza parole, senza tasti e senza percentuali (build di stupore, interfaccia 5). Chi continua vede svilupparsi la
## Polaroid del posto dove ha smesso (FotoSviluppo): lo sviluppo è la barra. Una partita nuova: la discesa lungo la nave, e in
## fondo Jilly dietro il vetro (Discesa); la profondità è la barra. [member senza_discesa]: Jilly, e basta. Oltre
## [constant ATTESA_VISTA] secondi un filo dice l'avanzamento vero, perché non sembri un blocco (dalla 0.8.2 dopo 5 secondi: dopo 50
## l'utente l'aveva già creduto bloccato). [member schermata_061]: comandi,
## consigli e percentuale come prima.

static var schermata_061 := false
static var senza_discesa := false
## Solo per i test: la soglia ([SogliaCaricamento]) anche verso una scena che non è la sala.
static var soglia_sempre := false
const ATTESA_VISTA := 5.0
## Quanto conta nella discesa la lettura della sala, e la preparazione dei suoi pezzi (AnticipoSala). Il resto sono i materiali, che
## finché si legge la sala vanno avanti insieme, e quando tutto è pronto hanno i secondi contati ([constant RiscaldamentoShader.CODA_S]).
const PESO_SALA := 0.50
const PESO_PEZZI := 0.15

const SCENA_SALA := "res://scenes/sala_principale.tscn"
const SCENA_TITOLO := "res://scenes/ui/menu_principale.tscn"
## Il video di Jilly dietro la schermata (Theora, in ciclo).
const VIDEO_JILLY := "res://assets/ui/caricamento/jilly_caricamento.ogv"
## Quanto è scuro il velo a sinistra, dietro i comandi e il consiglio (0..1).
const VELO_SINISTRA := 0.82

## La scena da caricare.
@export_file("*.tscn") var scena := SCENA_SALA
## Secondi minimi a schermo, per fare in tempo a leggere il consiglio.
@export var tempo_minimo := 2.5
## Frame da aspettare a schermo nero dopo l'ingresso della sala (shader, ombre, GI e sonde di riflesso: le tre della sala si
## disegnano una faccia per fotogramma, e sul renderer software fino al ventottesimo si leggevano non ancora pronte, a macchie
## bianche; docs/griglia/cand_070/sonde_primi_fotogrammi.jpg sul ramo lavoro/griglia).
@export var frame_di_assestamento := 30

## Consigli: tra graffe le azioni della InputMap, sostituite con i tasti veri.
const CONSIGLI := [
	"Lo zaino-pompa aspira l'acqua con il {suck} e la spruzza con il {spray}.",
	"Il getto d'acqua fa girare le turbine e preme i pulsanti anche da lontano.",
	"Serbatoio vuoto? Cerca una pozza o una vasca e aspira l'acqua.",
	"Cerca lo zaino-pompa alla postazione dei bagnini.",
	"Le Polaroid sparse per l'acquapark raccontano un pezzo di quello che è successo a bordo.",
	"Non serve salvare: il gioco lo fa da solo, spesso, mentre avanzi.",
	"La scena della morte si salta tenendo premuto {skip}.",
	"Con {pause} metti in pausa: da lì cambi la grafica e rivedi i comandi.",
	"Se il buio è troppo fitto o troppo chiaro, ricalibra la luminosità dalle opzioni.",
]

enum Fase { CARICAMENTO, INGRESSO, ERRORE }

var fase := Fase.CARICAMENTO
## Avanzamento mostrato (0..1): segue quello vero, ma senza scatti.
var avanzamento := 0.0

var _vero := 0.0
var _pacchetto: PackedScene
var _trascorso := 0.0
var _barra: ProgressBar
var _percento: Label
var _stato: Label
var _consiglio: Label
var _torna: Button
var _pausa_fuoco := true
var _foto: FotoSviluppo
var _discesa: Discesa
## Gli shader delle zone che si caricano a gioco avviato, creati e disegnati intanto (RiscaldamentoShader).
var _riscaldamento: RiscaldamentoShader
## I file e i calcoli che la sala farebbe entrando in scena, fatti intanto (AnticipoSala).
var _anticipo: AnticipoSala
## L'avanzamento del caricamento della sala (0..1), da solo.
var _vero_sala := 0.0
## Gli innesti della sala (innesti/LEGGIMI.md), caricati nel thread con lei.
var _innesti: Array = []
## Il video di Jilly (null se il file manca).
var _video: VideoStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pausa_fuoco = Game.pause_on_focus_loss
	Game.pause_on_focus_loss = false
	# Schermata 2D: senza grana e aberrazione il testo si legge meglio.
	Grafica.post_processing_visibile(false)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_costruisci()
	if scena == SCENA_SALA:
		OcchioVuoto.apri(get_tree())
		_riscaldamento = RiscaldamentoShader.new()
		add_child(_riscaldamento)
		if AnticipoSala.acceso:
			_anticipo = AnticipoSala.new()
			_anticipo.name = "AnticipoSala"
			get_tree().root.add_child.call_deferred(_anticipo)
		for zona in Innesti.ZONE_SALA:
			_innesti.append_array(Innesti.risorse(zona))
	var err := Game.carica_in_thread(scena, "PackedScene")
	if err != OK:
		_riserva()
	for r: String in _innesti:
		Game.carica_in_thread(r, "PackedScene")
	if Dissolvenza.presente(get_tree()):
		Dissolvenza.di(get_tree()).schiarisci(0.6)


func _exit_tree() -> void:
	Game.pause_on_focus_loss = _pausa_fuoco
	Grafica.post_processing_visibile(true)


func _unhandled_input(event: InputEvent) -> void:
	# Durante il caricamento Esc non apre la pausa; dopo un errore riporta al titolo.
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if fase == Fase.ERRORE:
			_torna_al_titolo()


func _process(delta: float) -> void:
	_trascorso += delta
	if fase != Fase.CARICAMENTO or Game.uscendo:
		return
	var p := []
	var st := Game.stato_thread(scena, p)
	if not p.is_empty():
		_vero_sala = maxf(_vero_sala, float(p[0]))
	match st:
		ResourceLoader.THREAD_LOAD_LOADED:
			_vero_sala = 1.0
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			if _pacchetto == null:
				_riserva()
			if _pacchetto == null:
				return
			st = ResourceLoader.THREAD_LOAD_LOADED
	# la barra: la sala e il riscaldamento degli shader insieme; si entra quando ci sono tutti e due
	_vero = _vero_sala
	if _riscaldamento:
		_vero = _vero_sala * 0.75 + _riscaldamento.avanzamento() * 0.25
		if not _riscaldamento.concluso:
			_vero = minf(_vero, 0.99)
	if _anticipo and not _anticipo.finito:
		_vero = minf(_vero, 0.99)
		if st == ResourceLoader.THREAD_LOAD_LOADED and _pacchetto == null:
			_pacchetto = ResourceLoader.load_threaded_get(scena) as PackedScene
		if _pacchetto:
			_anticipo.parti(_pacchetto)
	var innesti := _innesti.any(func(r: String) -> bool: return Game.stato_thread(r) == ResourceLoader.THREAD_LOAD_IN_PROGRESS)
	if innesti:
		_vero = minf(_vero, 0.99)
	if _riscaldamento and st == ResourceLoader.THREAD_LOAD_LOADED and not innesti and (_anticipo == null or _anticipo.finito):
		# (è rimasto solo lui: finisce in pochi secondi, e quello che manca lo fa dopo)
		_riscaldamento.basta_poco = true
	# Al massimo il 60% al secondo: la barra scorre senza salti.
	avanzamento = move_toward(avanzamento, _vero, delta * 0.6)
	_barra.value = avanzamento
	_barra.visible = schermata_061 or _trascorso > ATTESA_VISTA
	if _percento:
		_percento.text = "%d%%" % roundi(avanzamento * 100.0)
	if _foto:
		_foto.avanzamento = avanzamento
	if _discesa:
		_discesa.avanzamento = 1.0 if avanzamento >= 1.0 else minf(profondita(_vero_sala, _anticipo.avanzamento() if _anticipo else 1.0,
				_riscaldamento.avanzamento() if _riscaldamento else 1.0), 0.97)
	if st == ResourceLoader.THREAD_LOAD_LOADED and avanzamento >= 1.0 and _trascorso >= tempo_minimo and (_foto == null or _foto.finita()) \
			and (_discesa == null or _discesa.finita()):
		_entra()


## Quanto si è scesi: [param sala] letta, [param pezzi] preparati e [param materiali] fatti, 0-1.
static func profondita(sala: float, pezzi: float, materiali: float) -> float:
	return sala * PESO_SALA + pezzi * PESO_PEZZI + materiali * (1.0 - PESO_SALA - PESO_PEZZI)


## Riserva: se il caricamento nel thread non parte o fallisce, la sala si carica qui, di seguito
## (la barra si ferma un attimo). Solo se non riesce neanche così si mostra l'errore.
func _riserva() -> void:
	push_warning("Caricamento: il thread non ce la fa (%s), carico la sala subito" % scena)
	_pacchetto = load(scena) as PackedScene
	if _pacchetto == null:
		_errore("Il caricamento della sala non è riuscito.")
	else:
		_vero_sala = 1.0


func _entra() -> void:
	fase = Fase.INGRESSO
	_stato.text = "Pronto"
	var pacchetto := _pacchetto if _pacchetto else ResourceLoader.load_threaded_get(scena) as PackedScene
	if pacchetto == null:
		_errore("Il caricamento della sala non è riuscito.")
		return
	# (l'albero preso prima del cambio di scena: change_scene_to_packed toglie subito questa schermata dall'albero, e
	# dopo get_tree() è null. Prima la qualità automatica partiva con un albero null: al primo avvio di ogni giocatore
	# lo schermo restava nero e l'exe release andava in segfault entrando nella sala, collaudo della 0.3.22)
	var albero := get_tree()
	var velo := Dissolvenza.di(albero)
	var soglia: SogliaCaricamento = null
	if (scena == SCENA_SALA or soglia_sempre) and SogliaCaricamento.accesa and not schermata_061:
		# (niente nero: questa schermata resta davanti finché la sala è pronta davvero; il velo sotto è già nero)
		_barra.visible = false
		if _riscaldamento:
			_riscaldamento.queue_free()
		await albero.process_frame
		soglia = SogliaCaricamento.metti(albero, self)
		velo.nero()
	else:
		# Mentre la sala si prepara lo schermo resta nero, con una scritta per le attese lunghe.
		await velo.scurisci(0.7, "Preparazione della sala…" if schermata_061 else "")
	var si_sveglia := _foto != null
	Game.pause_on_focus_loss = _pausa_fuoco
	Game.capture_mouse()
	var prova := scena == SCENA_SALA and QualitaAutomatica.da_fare()
	# (i pezzi grossi della sala uno per fotogramma, a schermo ancora nero e tutto fermo; per chi continua lo stato salvato si rimette in
	# fondo alla fila, a sala finita)
	var a_pezzi := scena == SCENA_SALA and AnticipoSala.acceso and (CodaSala.anche_ripartenze or not GameState.is_restoring())
	if a_pezzi:
		var ferma := albero.paused
		albero.paused = true
		if soglia == null:
			# (come fa change_scene: questa schermata esce adesso, e si libera quando ha finito)
			albero.current_scene = null
			get_parent().remove_child(self)
		await CodaSala.entra(albero, pacchetto.instantiate(), CodaSala.MS_RIPARTENZA if GameState.is_restoring() else CodaSala.MS_NUOVA)
		if soglia:
			await soglia.pipeline()
		albero.paused = ferma
		if soglia == null:
			queue_free()
	else:
		albero.change_scene_to_packed(pacchetto)
	if soglia:
		await soglia.accendi()
	if prova:
		# (il primo avvio: la prova della qualità dietro la schermata, o lo schermo ancora nero, che poi si schiarisce da sé)
		var qualita := QualitaAutomatica.avvia(albero, frame_di_assestamento)
		qualita.sveglia = si_sveglia
		if soglia:
			qualita.finita.connect(soglia.via.unbind(1))
		return
	if si_sveglia:
		# (gli stessi fotogrammi di assestamento, a occhi chiusi; poi Interfaccia li apre)
		# (i fotogrammi li aspetta Interfaccia, che è statica: un await qui muore con questa schermata, tolta dal cambio di scena, e
		# lo schermo restava nero per sempre a ogni «Continua»; tests/test_strada_080.gd lo controlla)
		velo.chiudi_occhi()
		Interfaccia.svegliati(albero, maxi(frame_di_assestamento, 2))
		if soglia:
			soglia.via()
		return
	velo.schiarisci(1.6, frame_di_assestamento)
	if soglia:
		soglia.via()


func _errore(testo: String) -> void:
	fase = Fase.ERRORE
	_stato.text = testo
	_stato.visible = true
	_stato.add_theme_color_override("font_color", StileMenu.ROSSO.lightened(0.25))
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_torna.visible = true
	_torna.grab_focus()


func _torna_al_titolo() -> void:
	get_tree().change_scene_to_file(SCENA_TITOLO)


# --- Interfaccia --------------------------------------------------------------------------

func _costruisci() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = StileMenu.tema()
	var fondo := ColorRect.new()
	fondo.color = StileMenu.FONDO
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	if not schermata_061:
		if not GameState.riprende.is_empty():
			_foto = FotoSviluppo.nuova(int(GameState.riprende.get("notti", 0)) if GameState.riprende.get("dorme", false) else 0)
			add_child(_foto)
		elif _metti_video():
			# (più grande di prima: non c'è più niente a sinistra da lasciar leggere)
			var c := get_node(^"CorniceJilly") as Control
			c.pivot_offset = Vector2(size.x * 0.92, size.y * 0.5)
			c.scale = Vector2.ONE * 1.22
			if not senza_discesa:
				# (il video gira nascosto dietro: lo mostra la discesa, dentro il vetro)
				_discesa = Discesa.nuova(_video)
				add_child(_discesa)
		else:
			_metti_riflesso()
		_metti_minimo()
		return
	if _metti_video():
		_metti_velo()
	else:
		_metti_riflesso()
	_metti_testi()


## Jilly dietro la schermata: il video a tutto schermo, tagliato ai lati se lo schermo non è 16:9.
func _metti_video() -> bool:
	if not ResourceLoader.exists(VIDEO_JILLY):
		return false
	var stream := load(VIDEO_JILLY) as VideoStream
	if stream == null:
		return false
	var cornice := AspectRatioContainer.new()
	cornice.name = "CorniceJilly"
	cornice.ratio = 16.0 / 9.0
	cornice.stretch_mode = AspectRatioContainer.STRETCH_COVER
	cornice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cornice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cornice.clip_contents = true
	add_child(cornice)
	_video = VideoStreamPlayer.new()
	_video.name = "VideoJilly"
	_video.stream = stream
	_video.loop = true
	_video.expand = true
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cornice.add_child(_video)
	_video.play()
	return true


## Il velo scuro a sinistra, dietro i comandi e il consiglio, che sfuma verso Jilly; e un filo di buio in basso,
## dietro la barra.
func _metti_velo() -> void:
	for verso in [[Vector2(0, 0), Vector2(1, 0), VELO_SINISTRA, 0.0, 0.62], [Vector2(0, 1), Vector2(0, 0), 0.7, 0.0, 0.3]]:
		var t := TextureRect.new()
		var g := GradientTexture2D.new()
		g.gradient = Gradient.new()
		g.gradient.offsets = PackedFloat32Array([0.0, verso[4], 1.0])
		g.gradient.colors = PackedColorArray([Color(StileMenu.FONDO, verso[2]), Color(StileMenu.FONDO, verso[3]),
				Color(StileMenu.FONDO, 0.0)])
		g.fill_from = verso[0]
		g.fill_to = verso[1]
		g.width = 128
		g.height = 128
		t.texture = g
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(t)


## Senza il video: un riflesso d'acqua appena accennato in basso.
func _metti_riflesso() -> void:
	var riflesso := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 1.0])
	g.gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(StileMenu.CIANO.darkened(0.55), 0.22)])
	g.fill_from = Vector2(0, 0)
	g.fill_to = Vector2(0, 1)
	g.width = 4
	g.height = 128
	riflesso.texture = g
	riflesso.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	riflesso.stretch_mode = TextureRect.STRETCH_SCALE
	riflesso.anchor_top = 0.55
	riflesso.anchor_right = 1.0
	riflesso.anchor_bottom = 1.0
	add_child(riflesso)


## Quello che serve se qualcosa va storto (l'errore, «Torna al titolo») e il filo delle attese lunghe.
func _metti_minimo() -> void:
	_barra = ProgressBar.new()
	_barra.name = "Barra"
	_barra.max_value = 1.0
	_barra.step = 0.0
	_barra.show_percentage = false
	_barra.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_barra.offset_left = 84
	_barra.offset_right = -84
	_barra.offset_top = -40
	_barra.offset_bottom = -38
	_barra.visible = false
	add_child(_barra)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	col.offset_left = 84
	add_child(col)
	_stato = StileMenu.etichetta("", StileMenu.barlow(), 22, StileMenu.TESTO)
	_stato.name = "Stato"
	_stato.visible = false
	col.add_child(_stato)
	_torna = StileMenu.voce("Torna al titolo", 24)
	_torna.name = "TornaAlTitolo"
	_torna.visible = false
	_torna.pressed.connect(_torna_al_titolo)
	col.add_child(_torna)


func _metti_testi() -> void:
	var margini := MarginContainer.new()
	margini.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margini.add_theme_constant_override("margin_left", 84)
	margini.add_theme_constant_override("margin_right", 84)
	margini.add_theme_constant_override("margin_top", 62)
	margini.add_theme_constant_override("margin_bottom", 54)
	add_child(margini)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	margini.add_child(col)

	var testata := HBoxContainer.new()
	testata.add_theme_constant_override("separation", 14)
	# Il nome del gioco è provvisorio (GDD): nella testata solo il capitolo.
	testata.add_child(StileMenu.etichetta("CAPITOLO 1", StileMenu.oswald(600, 6), 26, StileMenu.TESTO_SPENTO))
	col.add_child(testata)
	var spazio := Control.new()
	# (con Jilly i testi stanno tutti a sinistra: meno spazio in alto, perché il consiglio non arrivi alla barra)
	spazio.custom_minimum_size.y = 26 if _video else 48
	col.add_child(spazio)

	var centro := HBoxContainer.new()
	centro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centro.add_theme_constant_override("separation", 80)
	col.add_child(centro)
	var sx := VBoxContainer.new()
	sx.add_theme_constant_override("separation", 14)
	sx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centro.add_child(sx)
	sx.add_child(_intestazione("COMANDI"))
	sx.add_child(SchermataComandi.crea_elenco(18, 8))
	var dx := VBoxContainer.new()
	dx.add_theme_constant_override("separation", 14)
	dx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dx.size_flags_stretch_ratio = 0.85
	if _video:
		# con Jilly a destra il consiglio va sotto i comandi, e la destra resta a lei
		var spazio_c := Control.new()
		spazio_c.custom_minimum_size.y = 16
		sx.add_child(spazio_c)
		sx.add_child(dx)
		var lei := Control.new()
		lei.name = "PostoJilly"
		lei.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lei.size_flags_stretch_ratio = 1.15
		lei.mouse_filter = Control.MOUSE_FILTER_IGNORE
		centro.add_child(lei)
	else:
		centro.add_child(dx)
	dx.add_child(_intestazione("CONSIGLIO"))
	var scelto: String = CONSIGLI.pick_random()
	_consiglio = StileMenu.etichetta("", StileMenu.barlow(), 23, StileMenu.TESTO)
	_consiglio.name = "Consiglio"
	_consiglio.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	Lingua.segui(_consiglio, func(): _consiglio.text = consiglio(scelto))
	_consiglio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_consiglio.custom_minimum_size.x = 470 if _video else 380
	dx.add_child(_consiglio)
	_torna = StileMenu.voce("Torna al titolo", 24)
	_torna.name = "TornaAlTitolo"
	_torna.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_torna.visible = false
	_torna.pressed.connect(_torna_al_titolo)
	dx.add_child(_torna)

	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 12)
	# Una lucina rossa che pulsa piano, come le luci d'emergenza: il gioco sta lavorando.
	var spia := Panel.new()
	var tondo := StyleBoxFlat.new()
	tondo.bg_color = StileMenu.ROSSO
	tondo.set_corner_radius_all(5)
	tondo.shadow_color = Color(StileMenu.ROSSO, 0.5)
	tondo.shadow_size = 6
	spia.add_theme_stylebox_override("panel", tondo)
	spia.custom_minimum_size = Vector2(10, 10)
	spia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	riga.add_child(spia)
	var pulsa := create_tween().set_loops()
	pulsa.tween_property(spia, ^"modulate:a", 0.2, 0.7).set_trans(Tween.TRANS_SINE)
	pulsa.tween_property(spia, ^"modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	_stato = StileMenu.etichetta("Caricamento della sala…", StileMenu.barlow(), 18, StileMenu.TESTO_SPENTO)
	_stato.name = "Stato"
	_stato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(_stato)
	_percento = StileMenu.etichetta("0%", StileMenu.oswald(500, 2), 20, StileMenu.CIANO)
	_percento.name = "Percento"
	riga.add_child(_percento)
	col.add_child(riga)
	var spazio2 := Control.new()
	spazio2.custom_minimum_size.y = 8
	col.add_child(spazio2)
	_barra = ProgressBar.new()
	_barra.name = "Barra"
	_barra.min_value = 0.0
	_barra.max_value = 1.0
	_barra.step = 0.0
	_barra.show_percentage = false
	_barra.custom_minimum_size.y = 4
	col.add_child(_barra)


## Il testo di un consiglio (nella lingua del gioco) con i tasti veri al posto delle azioni tra graffe.
static func consiglio(testo: String) -> String:
	testo = Lingua.t(testo)
	var i := testo.find("{")
	while i >= 0:
		var j := testo.find("}", i)
		var azione := testo.substr(i + 1, j - i - 1)
		var nomi := SchermataComandi.nomi_tasti([StringName(azione)])
		for k in nomi.size():
			# Dentro una frase "Tasto destro" diventa "tasto destro"; Spazio, E, Invio restano.
			var minuscolo := nomi[k].begins_with("Tasto ") or nomi[k].begins_with("Rotellina")
			nomi[k] = Lingua.t(nomi[k])
			if minuscolo:
				nomi[k] = nomi[k].to_lower()
		var o := " %s " % Lingua.t("o")
		var tasti := o.join(nomi) if nomi.size() <= 2 else ", ".join(nomi.slice(0, -1)) + o + nomi[-1]
		testo = testo.substr(0, i) + tasti + testo.substr(j + 1)
		i = testo.find("{")
	return testo


func _intestazione(testo: String) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.add_child(StileMenu.etichetta(testo, StileMenu.oswald(500, 5), 21, StileMenu.TESTO))
	var linea := ColorRect.new()
	linea.color = StileMenu.ROSSO
	linea.custom_minimum_size = Vector2(48, 2)
	linea.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(linea)
	return v
