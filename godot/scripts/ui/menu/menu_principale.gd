extends Node3D
## Schermata del titolo, il "manifesto" del gioco: solo la statua della medusa sul monumento,
## nella nebbia, con i fari della galleria e i lampi lontani; la camera sale piano dal piedistallo
## fino al viso. Il nome del gioco è provvisorio (GDD), quindi non è scritto: sopra il menu c'è
## solo, in piccolo, "Capitolo 1 · demo <versione>". Voci: Continua (solo se c'è un salvataggio valido: riparte
## dall'ultimo checkpoint, GameState.continue_from_disk), Nuova partita (porta alla schermata di caricamento della sala), Opzioni
## (menu dell'addon grafica), Comandi, Esci. Mouse, tastiera e joypad (azioni ui_*). F9 apre il menu di prova
## nascosto (MenuProva: partire da una parte del capitolo), che non è fra le voci.
## Al primo avvio niente calibrazione della luminosità (richiesta dell'utente del 7 novembre): si apre dalle opzioni.

const SCENA_CARICAMENTO := "res://scenes/ui/caricamento.tscn"
const SCENA_COMANDI := "res://scenes/ui/comandi.tscn"
const SCENA_OPZIONI := "res://addons/grafica/menu_opzioni.tscn"
const DOMANDA := preload("res://scripts/ui/menu/domanda_menu.gd")
## Il logo del gioco, la A: l'insegna del parco rovinata (scelta dell'utente del 22 ottobre;
## originale in docs/concept/logo/, disegnato da assets_src/logo/logo_jilly.py).
const LOGO := preload("res://assets/ui/logo/logo_jilly_jubilee.png")
## Dove sta il logo, nelle coordinate dell'interfaccia (1280x720): in alto a sinistra, sopra capitolo e
## voci, come nella prova vista dall'utente (docs/concept/logo/titolo_a.jpg).
const LOGO_RETTANGOLO := Rect2(91, 30, 431, 225)

@export var camera: Camera3D
@export var statua: Node3D
@export var tempesta: Tempesta

## La messa in scena «Il vetro» (MenuScena, docs/visione/reparti/menu.md). Spenta: il titolo di prima, identico.
@export var messa_in_scena := true
## Il vetro che si rompe su «Nuova partita» (PassaggioMenu). Spento: la dissolvenza di prima.
@export var passaggio := true

@export_group("Camera")
## Secondi della salita dal piedistallo al viso; poi la camera resta sul viso e respira appena.
@export var durata_salita := 40.0
## Distanza orizzontale dalla statua: all'inizio e alla fine.
@export var raggio := Vector2(7.6, 5.4)
## Angolo intorno alla statua (radianti, 0 = proprio davanti): all'inizio e alla fine.
@export var angolo := Vector2(-0.34, 0.04)
## Altezza della camera: all'inizio e alla fine.
@export var altezza := Vector2(0.7, 2.55)
## Altezza del punto guardato: all'inizio (la statua intera, con la faccia già dentro lo schermo:
## riscontro del 18 ottobre, prima si partiva dai tentacoli con la testa tagliata) e alla fine (viso).
@export var altezza_sguardo := Vector2(3.3, 4.6)
## Spostamento laterale del punto guardato (m, negativo = a sinistra): la statua resta a
## destra dell'inquadratura e il menu a sinistra.
@export var spostamento := -1.35

var _t := 0.0
var _lampo_finale := false
var _avviato := false
var _menu: VBoxContainer
var _voci: Array[Button] = []
var _voce_nuova: Button
var _voce_opzioni: Button
var _voce_comandi: Button
var _testata: Control
var _logo: TextureRect
var _sottomenu: CanvasLayer
var _pausa_fuoco := true
## La messa in scena «Il vetro», se c'è.
var _scena: MenuScena
var _ultima_voce: Button
## La partenza da riga di comando (vedi [method _partenza_da_riga]) si guarda una volta sola, al primo titolo.
static var _riga_fatta := false
## Quello che il titolo ricorda, e la visita di questo avvio (MenuRegia).
static var _memoria: MenuMemoria
static var visita := &"normale"
## Per le prove, dove l'ora e il salvataggio non devono contare: normale, ritorno, alba, notte (vuota: quella vera).
static var visita_forzata := &""
## Il file di --registro-prova (vuoto: nessuno).
static var _registro_prova := ""


func _ready() -> void:
	# le cose delle altre squadre, a zona pronta (innesti/LEGGIMI.md)
	Innesti.monta_dopo(self, &"menu")
	# Nel titolo niente pausa (né con Esc né quando la finestra perde il fuoco) e mouse libero.
	_pausa_fuoco = Game.pause_on_focus_loss
	Game.pause_on_focus_loss = false
	Game.release_mouse()
	_costruisci_interfaccia()
	if messa_in_scena:
		_metti_in_scena()
	_aggiorna_camera(0.0)
	# Si entra dal nero (anche tornando dal gioco), con la sigla pulita.
	var velo := Dissolvenza.di(get_tree())
	velo.nero()
	# (con la messa in scena il nero lo fa già l'acqua: si emerge)
	velo.schiarisci(0.8 if messa_in_scena else 2.4, 2)
	_audio(&"ferma_tutto")
	_audio(&"musica_titolo")
	_voci[0].grab_focus.call_deferred()
	_partenza_da_riga.call_deferred()
	# l'ultima volta il gioco si è chiuso di colpo: prima di tutto la domanda dell'avvio sicuro (AvvioSicuro)
	if AvvioSicuro.da_chiedere():
		_chiedi_avvio_sicuro.call_deferred()


## Per le prove (il controllo "Prova su Vulkan" della CI, .github/workflows/prova_vulkan.yml, e il collaudo), dopo il --
## della riga di comando; senza questi argomenti non fa niente (tests/test_partenza_da_riga.gd):
## --partenza=<id>   parte subito da una partenza del menu di prova (MenuProva.PARTENZE: torre, inseguimento, tunnel...;
##                    inizio è la nuova partita, come il pulsante);
## --preset=<nome>   mette prima quel preset grafico;
## --muori-dopo=<s>  quei secondi dopo l'arrivo il giocatore muore (GameState.kill_player) e si riparte dal checkpoint,
##                   come la morte nelle vasche dopo la torre (crash della 0.3.17); il resto conta dal secondo arrivo;
## --morti=<n>       quante volte muore così (1): dopo ognuna una riga MEMORIA, per vedere se cresce;
## --resta=<s>       chiude il gioco quei secondi dopo l'arrivo (finita la schermata di caricamento e i caricamenti nel
##                   thread);
## --fotogrammi=<n> in più, sia per la morte sia per l'uscita, almeno quei fotogrammi di gioco (senza pausa) dall'arrivo:
##                   su llvmpipe dopo l'arrivo il gioco va a circa 1 fps e i secondi in tempo vero sarebbero pochi
##                   fotogrammi; le righe MUORE, RESTATO e PROVA dicono quanti ne ha fatti;
## --esci-dopo=<s>   chiude il gioco dopo quei secondi comunque;
## --registro-prova=<file>  scrive le righe PROVA anche in quel file, aperto e chiuso a ogni riga (il registro di Godot,
##                   se il gioco si chiude di colpo, può restare indietro).
## Ogni 5 s una riga coi fotogrammi di gioco, il picco della memoria video (a ogni fotogramma), la scena e il giocatore.
func _partenza_da_riga() -> void:
	if _riga_fatta:
		return
	_riga_fatta = true
	var partenza := ""
	var preset := ""
	var esci := 0.0
	var resta := 0.0
	var muori := -1.0
	var morti := 1
	var fotogrammi := 0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--partenza="):
			partenza = a.get_slice("=", 1)
		elif a.begins_with("--preset="):
			preset = a.get_slice("=", 1)
		elif a.begins_with("--esci-dopo="):
			esci = a.get_slice("=", 1).to_float()
		elif a.begins_with("--resta="):
			resta = a.get_slice("=", 1).to_float()
		elif a.begins_with("--muori-dopo="):
			muori = a.get_slice("=", 1).to_float()
		elif a.begins_with("--morti="):
			morti = maxi(1, a.get_slice("=", 1).to_int())
		elif a.begins_with("--fotogrammi="):
			fotogrammi = a.get_slice("=", 1).to_int()
		elif a.begins_with("--registro-prova="):
			_registro_prova = a.substr(17)
	if partenza == "" and esci <= 0.0 and resta <= 0.0:
		return
	# (nella prova non c'è nessuno davanti alla finestra: senza il fuoco il gioco andrebbe in pausa appena lasciato il
	# titolo, e la sequenza di morte, che si ferma con la pausa, non finirebbe; come nei test)
	_pausa_fuoco = false
	Game.pause_on_focus_loss = false
	if _registro_prova != "":
		var f := FileAccess.open(_registro_prova, FileAccess.WRITE)
		if f:
			f.close()
	if preset != "":
		Grafica.applica_preset(preset)
		_prova("PROVA: preset %s" % preset)
	var albero := get_tree()
	# lo stato: [quando si è arrivati (-1 non ancora), la scena dell'arrivo, quante volte si è già morti]
	var stato := [-1.0, 0, 0]
	# il picco della memoria video a ogni fotogramma, in tutto e dall'ultimo arrivo (le righe ogni 5 s non lo vedono)
	var picco := [0, 0]
	# i fotogrammi di gioco (l'albero non in pausa): in tutto e dall'ultimo arrivo
	var giocati := [0, 0]
	albero.process_frame.connect(func() -> void:
		if not albero.paused:
			giocati[0] = int(giocati[0]) + 1
			if float(stato[0]) >= 0.0:
				giocati[1] = int(giocati[1]) + 1
		var v := int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) >> 20
		picco[0] = maxi(int(picco[0]), v)
		if float(stato[0]) >= 0.0:
			picco[1] = maxi(int(picco[1]), v))
	var conta := Timer.new()
	conta.name = "PartenzaDaRiga"
	conta.wait_time = 5.0
	conta.process_mode = Node.PROCESS_MODE_ALWAYS
	conta.timeout.connect(func() -> void:
		var sc := albero.current_scene
		var g := albero.get_first_node_in_group(&"player") as Node3D
		var adesso := Time.get_ticks_msec() / 1000.0
		# arrivati: finita la schermata di caricamento, niente nel thread, il giocatore c'è; dopo una morte, nella sala
		# nuova (un'altra scena)
		if float(stato[0]) < 0.0 and sc and String(sc.name) != "Caricamento" and String(sc.name) != "MenuPrincipale" \
				and not Game.caricamenti_in_corso() and g and not GameState.is_dying \
				and (not bool(stato[2]) or sc.get_instance_id() != int(stato[1])):
			stato[0] = adesso
			stato[1] = sc.get_instance_id()
			picco[1] = 0
			giocati[1] = 0
			_prova("PROVA: ARRIVATO%s a %d s, giocatore a %s" % [" DOPO LA MORTE" if bool(stato[2]) else "", int(adesso),
					g.global_position])
		# (dalla seconda morte bastano pochi fotogrammi: serve solo che la zona sia tornata)
		if muori >= 0.0 and int(stato[2]) < morti and float(stato[0]) >= 0.0 and adesso - float(stato[0]) >= muori \
				and int(giocati[1]) >= (fotogrammi if int(stato[2]) == 0 else mini(fotogrammi, 60)):
			_prova_memoria(int(stato[2]))
			stato[2] = int(stato[2]) + 1
			stato[0] = -1.0
			GameState.kill_player(&"prova")
			_prova("PROVA: MUORE dopo %d fotogrammi di gioco (picco video dall'arrivo %d MB; giocatore %s, muore %s, in pausa %s)" % [
					int(giocati[1]), int(picco[1]), GameState.player != null and is_instance_valid(GameState.player), GameState.is_dying, albero.paused])
		if resta > 0.0 and float(stato[0]) >= 0.0 and (muori < 0.0 or int(stato[2]) >= morti) and adesso - float(stato[0]) >= resta \
				and int(giocati[1]) >= fotogrammi:
			_prova_memoria(int(stato[2]))
			_prova("PROVA: RESTATO %d s e %d fotogrammi di gioco dopo l'arrivo, esco; picco video in tutto %d MB, dall'arrivo %d MB" % [
					int(adesso - float(stato[0])), int(giocati[1]), int(picco[0]), int(picco[1])])
			albero.quit()
		_prova("PROVA t=%d scena=%s caricamenti=%s pos=%s fotogrammi=%d dall_arrivo=%d picco_video=%d MB video=%d MB texture=%d MB buffer=%d MB oggetti=%d fps=%d pipeline=%s" % [
				int(adesso), String(sc.name) if sc else "-", Game.caricamenti_in_corso(), g.global_position if g else "-",
				int(giocati[0]), int(giocati[1]), int(picco[0]),
				int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) >> 20,
				int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) >> 20,
				int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)) >> 20,
				int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Engine.get_frames_per_second()), _pipeline()]))
	albero.root.add_child(conta)
	conta.start()
	if esci > 0.0:
		albero.create_timer(esci, true, false, true).timeout.connect(func() -> void:
			_prova("PROVA: esco dopo %s s" % esci)
			albero.quit())
	if partenza == "inizio":
		# la nuova partita, come il pulsante del titolo (dalla schermata di caricamento vera: col profilo nuovo c'è anche
		# la prova della qualità automatica)
		_prova("PROVA: parto da inizio (nuova partita)")
		_avvia_nuova_partita()
	elif partenza != "":
		_prova("PROVA: parto da %s -> %s" % [partenza, MenuProva.parti(albero, partenza)])


## Le pipeline compilate finora: schermo/mesh/superfici/disegni/sottofondo.
static func _pipeline() -> String:
	return "%d/%d/%d/%d/%d" % [Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS),
			Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE),
			Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)]


static func _prova_memoria(morti: int) -> void:
	_prova("PROVA: MEMORIA dopo morti=%d video=%d MB texture=%d MB buffer=%d MB" % [morti,
			int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) >> 20,
			int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) >> 20,
			int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)) >> 20])


## Una riga PROVA: nel registro di Godot e, se c'è, nel file della prova (aperto e chiuso subito: resta anche se il gioco
## si chiude di colpo).
static func _prova(riga: String) -> void:
	print(riga)
	if _registro_prova == "":
		return
	var f := FileAccess.open(_registro_prova, FileAccess.READ_WRITE)
	if f:
		f.seek_end()
		f.store_line("%s %s" % [Time.get_time_string_from_system(), riga])
		f.close()


func _exit_tree() -> void:
	Game.pause_on_focus_loss = _pausa_fuoco


func _process(delta: float) -> void:
	_t += delta
	_aggiorna_camera(delta)
	if _scena:
		_scena.sospesa = is_instance_valid(_sottomenu) or _avviato
		# con lei al vetro le voci si attenuano appena: si leggono e rispondono sempre
		_menu.modulate.a = move_toward(_menu.modulate.a, 0.75 if _scena.regia.al_vetro() else 1.0, delta)
	if _scena == null and not _lampo_finale and _t > durata_salita * 0.93 and tempesta:
		# Quando la camera arriva al viso, un lampo vicino.
		_lampo_finale = true
		tempesta.lampo_ora(1.35, 0.7, PI * 0.8)
	if _avviato:
		return
	# Il mouse resta libero anche se qualcuno lo cattura.
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not is_instance_valid(_sottomenu) and get_viewport().gui_get_focus_owner() == null:
		_voci[0].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_sottomenu):
		return  # opzioni e comandi gestiscono da soli Esc
	# il menu di prova nascosto (F9, non è fra le voci né nei comandi): partire da una parte del capitolo
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).keycode == MenuProva.TASTO:
		get_viewport().set_input_as_handled()
		apri_prova()
		return
	# Nel titolo Esc non apre la pausa di Game.
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()


# --- Voci del menu ------------------------------------------------------------------------

## Nuova partita. Con un salvataggio valido prima la domanda "Ricominciare da capo?" (scelta A dell'utente del 25
## ottobre: il focus parte su No, e B o Esc valgono No); senza, si parte subito. Il salvataggio di prima si sostituisce
## solo al primo checkpoint vero (GameState.capture_snapshot).
func nuova_partita() -> void:
	if _avviato or is_instance_valid(_sottomenu):
		return
	if GameState.has_save():
		_chiedi_nuova_partita()
		return
	_avvia_nuova_partita()


func _chiedi_nuova_partita() -> void:
	var d: CanvasLayer = DOMANDA.new("Ricominciare da capo?", "Il salvataggio verrà sostituito")
	d.name = "DomandaNuovaPartita"
	_sottomenu = d
	add_child(d)
	_menu.visible = false
	_testata.visible = false
	_logo.visible = false
	d.connect(&"risposta", func(si: bool):
		_sottomenu = null
		if si:
			_avvia_nuova_partita()
			return
		_menu.visible = true
		_testata.visible = true
		_logo.visible = true
		_voce_nuova.grab_focus.call_deferred())


## La domanda dell'avvio sicuro (ritocco dell'utente del 4 novembre, scelta A), come quella della Nuova partita: il
## focus parte su "Avvio sicuro"; Esc o B valgono "Avvio normale". Con l'avvio sicuro e un altro driver il gioco si
## riavvia da solo; senza (fuori da Windows) resta qui con la qualità bassa.
func _chiedi_avvio_sicuro() -> void:
	if is_instance_valid(_sottomenu) or _avviato:
		return
	var d: CanvasLayer = DOMANDA.new("Avvio sicuro?", AvvioSicuro.nota(), "Avvio sicuro", "Avvio normale", true)
	d.name = "DomandaAvvioSicuro"
	_sottomenu = d
	add_child(d)
	_menu.visible = false
	_testata.visible = false
	_logo.visible = false
	d.connect(&"risposta", func(si: bool):
		_sottomenu = null
		if AvvioSicuro.rispondi(si, get_tree()):
			return
		_menu.visible = true
		_testata.visible = true
		_logo.visible = true
		_voci[0].grab_focus.call_deferred())


func _avvia_nuova_partita() -> void:
	if _avviato:
		return
	_avviato = true
	for v in _voci:
		v.disabled = true
	GameState.reset_progress()
	if _memoria and _memoria.capitolo_finito:
		# si ricomincia da capo: anche il titolo
		_memoria.capitolo_finito = false
		_memoria.scrivi()
	_audio(&"ferma_musica", [0.9])
	if _scena and _scena.visite:
		_scena.visite.abbassa()
	if _scena and passaggio:
		# il vetro si rompe e si affonda: il nero in fondo è già quello dello spot
		var rotto := PassaggioMenu.rompi(get_tree(), _scena)
		await rotto.finito
		Dissolvenza.di(get_tree()).nero()
		rotto.queue_free()
	else:
		await Dissolvenza.di(get_tree()).scurisci(0.9)
	# lo spot VHS della crociera (GDD, "Lo spot della crociera Jubilee"), poi il risveglio: si salta tenendo premuto un
	# tasto, alla fine il lettore passa da solo al caricamento. Il titolo sotto si ferma e non si disegna più.
	process_mode = Node.PROCESS_MODE_DISABLED
	visible = false
	AffondoNero.prepara(get_tree())
	OcchioVuoto.apri(get_tree())
	LettoreSpot.avvia(get_tree(), SCENA_CARICAMENTO)


## Continua dall'ultimo checkpoint salvato su disco, con la schermata di caricamento.
func continua() -> void:
	if _avviato or is_instance_valid(_sottomenu) or not GameState.has_save():
		return
	_avviato = true
	for v in _voci:
		v.disabled = true
	_audio(&"ferma_musica", [0.9])
	if _scena and _scena.visite:
		# lei si gira, e quando ti ha visto viene il nero
		var giro := _scena.visite.girati()
		if giro > 0.0:
			await get_tree().create_timer(giro + 0.25).timeout
	await Dissolvenza.di(get_tree()).scurisci(0.6)
	if not GameState.continue_from_disk():
		# (il salvataggio si è guastato nel frattempo: si resta nel titolo)
		_avviato = false
		for v in _voci:
			v.disabled = false
		Dissolvenza.di(get_tree()).schiarisci(0.6)


func apri_opzioni() -> void:
	_apri(SCENA_OPZIONI, ^"Menu", _voce_opzioni)


func apri_comandi() -> void:
	_apri(SCENA_COMANDI, ^"Comandi", _voce_comandi)


func esci() -> void:
	if _memoria:
		_memoria.uscito_da_esci = true
		_memoria.scrivi()
	Game.esci()


## Il menu di prova nascosto (MenuProva): sceglie da dove partire; "Inizio" è la nuova partita normale.
func apri_prova() -> void:
	if _avviato or is_instance_valid(_sottomenu):
		return
	var m := MenuProva.new()
	m.name = "MenuProva"
	_sottomenu = m
	add_child(m)
	_menu.visible = false
	m.chiuso.connect(func():
		_sottomenu = null
		_menu.visible = true
		_voci[0].grab_focus.call_deferred())
	m.scelta.connect(_parti_prova)


func _parti_prova(id: String) -> void:
	if is_instance_valid(_sottomenu):
		_sottomenu.queue_free()
	_sottomenu = null
	if id == "inizio":
		nuova_partita()
		return
	_avviato = true
	for v in _voci:
		v.disabled = true
	_audio(&"ferma_musica", [0.9])
	await Dissolvenza.di(get_tree()).scurisci(0.6)
	if not MenuProva.parti(get_tree(), id):
		# (il file non c'è: si resta nel titolo)
		_avviato = false
		for v in _voci:
			v.disabled = false
		_menu.visible = true
		Dissolvenza.di(get_tree()).schiarisci(0.6)


## Chiama l'autoload Audio (addons/audio) se c'è: il titolo funziona anche senza.
func _audio(metodo: StringName, argomenti := []) -> void:
	var audio := get_node_or_null(^"/root/Audio")
	if audio and audio.has_method(metodo):
		audio.callv(metodo, argomenti)


func _apri(scena: String, controllo: NodePath, voce: Button) -> void:
	if _avviato or is_instance_valid(_sottomenu):
		return
	_sottomenu = load(scena).instantiate()
	add_child(_sottomenu)
	# Sotto opzioni e comandi restano solo la statua e la nebbia.
	_menu.visible = false
	_testata.visible = false
	_logo.visible = false
	_sottomenu.get_node(controllo).connect(&"chiuso", func():
		_sottomenu = null
		_menu.visible = true
		_testata.visible = true
		_logo.visible = true
		voce.grab_focus.call_deferred())


## Le voci del menu (per i test e gli screenshot).
func voci() -> Array[Button]:
	return _voci


func sottomenu() -> CanvasLayer:
	return _sottomenu if is_instance_valid(_sottomenu) else null


func _metti_in_scena() -> void:
	_scena = MenuScena.new()
	_scena.name = "Scena"
	_scena.camera = camera
	_scena.statua = statua.get_node(^"Medusa") as MedusaStatue
	_scena.tempesta = tempesta
	_scena.sfondo = get_node_or_null(^"Sfondo") as MenuSfondo
	_scena.logo = _logo
	add_child(_scena)
	_scena.prepara(self)
	# la memoria: un'apertura per avvio del gioco, non per ogni ritorno al titolo
	if _memoria == null:
		_memoria = MenuMemoria.leggi()
		MenuMemoria.viva = _memoria
		var giorni := _memoria.apri(Time.get_unix_time_from_system())
		var caso := RandomNumberGenerator.new()
		caso.randomize()
		visita = MenuRegia.scegli_visita({"aperture": _memoria.aperture, "chiuso_male": AvvioSicuro.da_chiedere(),
				"giorni_via": giorni, "ultima": _memoria.ultima_visita}, caso)
		_memoria.uscito_da_esci = false
		_memoria.segna_visita(visita)
		_memoria.scrivi()
	# quello che è successo da poco vince, e si guarda ogni volta che si torna al titolo
	var ora_visita := MenuRegia.visita_di_stato({"chiuso_male": AvvioSicuro.da_chiedere(), "capitolo_finito": _memoria.capitolo_finito,
			"a_meta": GameState.has_save()})
	var di_notte := MenuRegia.notte(Time.get_datetime_dict_from_system()["hour"])
	if ora_visita == &"":
		ora_visita = visita
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--visita="):
			visita_forzata = StringName(a.get_slice("=", 1))
	if visita_forzata != &"":
		ora_visita = visita_forzata
		di_notte = visita_forzata == &"notte"
	_scena.ombra = 1.0 if _memoria.faccina else 0.0
	_scena.qualcuno_arriva = not GameState.has_save() and not _memoria.capitolo_finito and ora_visita != &"avvio_sicuro"
	_scena.regia.marea = ora_visita != &"avvio_sicuro"
	_scena.regia.evento.connect(func(nome: StringName):
		if nome == &"disegna" and not _memoria.faccina:
			_memoria.faccina = true
			_memoria.scrivi()
		elif nome == &"al_vetro":
			_memoria.volte_al_vetro += 1
			_memoria.scrivi())
	_scena.visita(ora_visita, di_notte and ora_visita != &"alba", [get_node(^"LuceEmergenzaSinistra"), get_node(^"LuceEmergenzaDestra")])
	for v in _voci:
		v.focus_entered.connect(func():
			_scena.voce_scelta(v.get_global_rect().get_center())
			if _ultima_voce and _ultima_voce != v and _menu.visible:
				_scena.goccia(v.name)
			_ultima_voce = v)
		v.pressed.connect(func(): _scena.goccia(v.name, true))


## Solo guardare: chi si muove e chi preme. Le voci ricevono tutto come sempre, nello stesso fotogramma.
func _input(event: InputEvent) -> void:
	if _scena == null or _avviato:
		return
	if event is InputEventMouseMotion:
		var m := event as InputEventMouseMotion
		if m.relative.length() > 0.5:
			_scena.puntatore(m.position, m.velocity.length())
	elif (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed() \
			and not event.is_echo():
		_scena.tocco()
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5:
		_scena.tocco()


## La messa in scena «Il vetro» (null con messa_in_scena spenta).
func scena() -> MenuScena:
	return _scena


# --- Camera -------------------------------------------------------------------------------

func _aggiorna_camera(_delta: float) -> void:
	if _scena or camera == null or statua == null:
		return
	var k := clampf(_t / maxf(durata_salita, 0.01), 0.0, 1.0)
	var s := k * k * (3.0 - 2.0 * k)
	# Finita la salita, un respiro appena percettibile.
	var dopo := maxf(_t - durata_salita, 0.0)
	var respiro := smoothstep(0.0, 6.0, dopo)
	var a := lerpf(angolo.x, angolo.y, s) + sin(dopo * 0.11) * 0.035 * respiro
	var h := lerpf(altezza.x, altezza.y, s) + sin(dopo * 0.23) * 0.06 * respiro
	var r := lerpf(raggio.x, raggio.y, s)
	var centro := statua.global_position
	var pos := centro + Vector3(sin(a) * r, h, cos(a) * r)
	var guarda := centro + Vector3(0.0, lerpf(altezza_sguardo.x, altezza_sguardo.y, s), 0.0)
	var avanti := guarda - pos
	avanti.y = 0.0
	guarda += avanti.normalized().cross(Vector3.UP) * spostamento
	camera.look_at_from_position(pos, guarda, Vector3.UP)


# --- Interfaccia --------------------------------------------------------------------------

func _costruisci_interfaccia() -> void:
	# La scritta piccola sotto il post-processing (livello 40): ha la grana della pellicola.
	var manifesto := CanvasLayer.new()
	manifesto.name = "Manifesto"
	manifesto.layer = 40
	add_child(manifesto)
	var fondo := Control.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	manifesto.add_child(fondo)
	# Ombra a sinistra, per leggere le voci sopra la scena.
	var ombra := TextureRect.new()
	ombra.texture = StileMenu.sfumatura(
		PackedColorArray([Color(0, 0, 0, 0.82), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.0)]),
		PackedFloat32Array([0.0, 0.42, 1.0]))
	ombra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ombra.stretch_mode = TextureRect.STRETCH_SCALE
	ombra.anchor_right = 0.6
	ombra.anchor_bottom = 1.0
	ombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.add_child(ombra)

	# Il logo, sotto il post-processing come la scritta piccola: prende la grana della pellicola.
	_logo = TextureRect.new()
	_logo.name = "Logo"
	_logo.texture = LOGO
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.position = LOGO_RETTANGOLO.position
	_logo.size = LOGO_RETTANGOLO.size
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.add_child(_logo)

	# Capitolo e versione, in piccolo, appena sopra le voci (allineati al loro testo).
	var testata := HBoxContainer.new()
	testata.name = "Testata"
	testata.position = Vector2(84, 270)
	testata.add_theme_constant_override("separation", 14)
	fondo.add_child(testata)
	_testata = testata
	var linea := ColorRect.new()
	linea.color = TreMani.accento()
	linea.custom_minimum_size = Vector2(72, 3)
	linea.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	testata.add_child(linea)
	var versione := StileMenu.etichetta("", StileMenu.barlow(), 18, StileMenu.TESTO_SPENTO)
	versione.name = "Versione"
	Lingua.segui(versione, func():
		versione.text = Lingua.t("Capitolo 1 · demo %s") % ProjectSettings.get_setting("application/config/version", ""))
	testata.add_child(versione)

	# Voci del menu sopra il post-processing (livello 100), nitide.
	var livello := CanvasLayer.new()
	livello.name = "Interfaccia"
	livello.layer = 100
	add_child(livello)
	var radice := Control.new()
	radice.name = "Radice"
	radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# I clic a vuoto si fermano qui: non arrivano a Game, che catturerebbe il mouse.
	radice.mouse_filter = Control.MOUSE_FILTER_STOP
	radice.theme = StileMenu.tema()
	livello.add_child(radice)
	_menu = VBoxContainer.new()
	_menu.name = "Menu"
	_menu.position = Vector2(56, 318)
	_menu.custom_minimum_size.x = 400
	_menu.add_theme_constant_override("separation", 4)
	radice.add_child(_menu)
	# Continua solo se c'è un salvataggio da cui ripartire: è la prima voce, sopra Nuova partita
	if GameState.has_save():
		_voci.append(_voce("Continua", "Continua", continua))
	_voce_nuova = _voce("NuovaPartita", "Nuova partita", nuova_partita)
	_voci.append(_voce_nuova)
	_voce_opzioni = _voce("Opzioni", "Opzioni", apri_opzioni)
	_voci.append(_voce_opzioni)
	_voce_comandi = _voce("Comandi", "Comandi", apri_comandi)
	_voci.append(_voce_comandi)
	if messa_in_scena:
		# posti fissi: le voci ogni 52 pixel da y 312, «Esci» sempre a 572, sotto il pelo dell'acqua
		_menu.position.y = 312
		_menu.add_theme_constant_override("separation", 52 - int(_voce_nuova.get_combined_minimum_size().y))
		var vuoto := Control.new()
		vuoto.name = "Vuoto"
		vuoto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var prima := _voci.size()
		# (sugli schermi più alti di 16:9 il pelo scende: «Esci» scende con lui)
		var posa := func():
			var piu := maxf(get_viewport().get_visible_rect().size.y - 720.0, 0.0)
			vuoto.custom_minimum_size.y = maxf(572.0 + piu * 0.8 - 312.0 - 52.0 * prima - _menu.get_theme_constant("separation"), 0.0)
		posa.call()
		get_viewport().size_changed.connect(posa)
		tree_exiting.connect(func(): get_viewport().size_changed.disconnect(posa))
		_menu.add_child(vuoto)
	_voci.append(_voce("Esci", "Esci", esci))
	StileMenu.collega_voci(_voci)


func _voce(nome: String, testo: String, azione: Callable) -> Button:
	var b := StileMenu.voce(testo)
	b.name = nome
	b.pressed.connect(azione)
	if messa_in_scena:
		b.set_meta(&"suono_suo", true)      # (suona d'acqua, MenuScena.goccia: né clic né ui_fuoco)
	_menu.add_child(b)
	return b
