extends Node
## Autoload "Game": pausa con Esc e cattura del mouse.
## Esc mette in pausa e libera il mouse: dal menu di pausa si riprende, si aprono le opzioni
## grafiche (addon grafica) o si esce. Al primo avvio: preset Alto (la calibrazione della luminosità al primo avvio
## non c'è più, richiesta dell'utente del 7 novembre: si apre dalle opzioni, scheda Luminosità).
## F3 mostra FPS, tempo del fotogramma e preset.

signal paused_changed(is_paused: bool)

## Mette in pausa da solo quando la finestra perde il fuoco.
@export var pause_on_focus_loss := true
## Tasti di prova: F1 = demo della sala principale, F2 = scena di prova delle meccaniche.
## Solo nelle build di debug (editor e prove): nella Release si passa dal menu.
@export var debug_scene_keys := OS.is_debug_build()

## Secondi massimi che esci() aspetta un caricamento nel thread (se il pool di thread si blocca).
const ATTESA_MASSIMA := 30.0
## Quanto si aspetta in tutto, anche se la coda dei thread si muove ancora ([method aspetta_caricamenti]).
const ATTESA_ULTIMA := 900.0
## Dopo quanti secondi di attesa dei caricamenti, prima di un cambio di scena, si mostra la spia del caricamento.
const ATTESA_SPIA := 1.5
## Il nome della scena vuota fra un livello e l'altro (cambia_scena_in_due_tempi).
const SCENA_VUOTA := &"CambioDiScena"
const SCENE_DEMO := "res://scenes/sala_principale.tscn"
const SCENE_TEST := "res://scenes/test/test_level.tscn"
const SCENE_TITLE := "res://scenes/ui/menu_principale.tscn"
const SCENE_CONTROLS := "res://scenes/ui/comandi.tscn"
## L'album delle Polaroid (dal menu di pausa; scelta A dell'utente del 4 novembre, proposta enigmi-1).
const SCENE_ALBUM := "res://scenes/ui/album_polaroid.tscn"

## Al primo avvio (nessun user://settings.cfg) parte con questo preset dell'addon grafica.
@export var first_run_preset := "alto"

var _overlay: CanvasLayer
## I caricamenti nel thread chiesti con carica_in_thread() in questa partita: all'uscita si aspetta che
## finiscano, e poi ancora un po'.
var _caricamenti: PackedStringArray = []
## Vero da quando esci() è partito: chi aspetta un caricamento nel thread non lo rifà.
var uscendo := false
## Quando sono finiti gli ultimi caricamenti nel thread (ms e fotogramma), per aspetta_caricamenti().
var _caricamenti_vivi := false
var _fine_caricamenti_ms := -100000
var _fine_caricamenti_f := -100000
## Vero mentre return_to_title() aspetta i caricamenti: un secondo clic non riparte.
var tornando_al_titolo := false
var _had_focus := false
var _menu_layer: CanvasLayer
var _resume_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().physics_frame.connect(_su_fisica)
	get_tree().process_frame.connect(_su_process_frame)
	# (il segno della sessione aperta: rimasto dalla volta prima vuol dire una chiusura di colpo, e il titolo propone
	# l'avvio sicuro; si cancella all'uscita normale)
	AvvioSicuro.all_avvio()
	AvvioSicuro.torna_a_vulkan(get_tree())
	# Il joypad che si stacca mentre lo si usa mette in pausa.
	Input.joy_connection_changed.connect(_joypad_cambiato)
	# La X della finestra passa da esci() (NOTIFICATION_WM_CLOSE_REQUEST in _notification).
	get_tree().auto_accept_quit = false
	_build_overlay()
	capture_mouse()
	var first_run := not FileAccess.file_exists("user://settings.cfg")
	if first_run and not is_automated():
		Grafica.applica_preset(first_run_preset)
		# (al primo avvio la qualità la sceglie la prova automatica, entrando nella sala: QualitaAutomatica)
		Grafica.valori["qualita_provata"] = false
	# Contatore delle prestazioni (F3), spento all'avvio.
	add_child(load("res://scripts/ui/fps_counter.gd").new())
	# Aberrazione cromatica più leggera di quella dell'addon (frange colorate ai bordi).
	var post := Grafica.get_node_or_null(^"PostProcessing")
	if post and post.get_child_count() > 0 and post.get_child(0) is CanvasItem:
		var m := (post.get_child(0) as CanvasItem).material as ShaderMaterial
		if m:
			m.set_shader_parameter(&"forza_aberrazione", 0.0014)
	# La qualità dell'acqua segue il preset grafico.
	Grafica.impostazione_cambiata.connect(func(_k, _v): _sync_water_quality())
	_sync_water_quality()


## Solo per i test (un PC lento): i caricamenti nel thread risultano finiti solo dopo questi secondi dalla richiesta.
var ritardo_thread_test := 0.0
var _richiesto_ms := {}


## Quante scene e mesh si danno insieme al caricamento nel thread: i thread del pool meno due. Un caricamento che trova uno shader ancora
## da compilare tiene fermo quello shader finché il pool non l'ha compilato; se tutti i thread del pool sono caricamenti che vogliono lo
## stesso shader, nessuno resta a compilarlo e il gioco si ferma per sempre, principale compreso (docs/tecnico/thread/LEGGIMI.md, quinta
## regola; visto il 25 dicembre con 4 thread e la cache degli shader vuota). Le altre aspettano in fila.
var insieme := maxi(1, _thread_del_pool() - 2)
## Le richieste in attesa, [percorso, tipo], nell'ordine in cui sono arrivate, e quante volte è stato chiesto ogni percorso.
var _in_fila: Array = []
var _volte := {}
## I percorsi della fila già dati al thread e non ancora finiti: quando (ms).
var _dati := {}
## Un file che resta in caricamento più di così non tiene più il suo posto: gli altri vanno avanti.
const POSTO_MS := 20000
## Gli script delle scene si compilano prima, in un thread solo: vedi CompilaScript.
var _compila := CompilaScript.new()


static func _thread_del_pool() -> int:
	var n := int(ProjectSettings.get_setting("threading/worker_pool/max_threads", -1))
	return n if n > 0 else OS.get_processor_count()


## Vero per i file che possono contenere mesh e materiali: solo quelli possono aspettare uno shader.
static func _con_shader(percorso: String, tipo: String) -> bool:
	return tipo != "VoxelGIData" and percorso.get_extension().to_lower() in ["tscn", "scn", "glb", "gltf", "res", "tres", "obj", "mesh", "material"]


## Quanti file si possono dare adesso al thread. Chi è in caricamento da più di [constant POSTO_MS] non tiene più il suo posto, ma un thread del
## pool resta libero comunque: con la coda piena di pipeline (4 thread, la torre appena vista) i posti scadevano uno dopo l'altro e si arrivava a
## 19 caricamenti insieme.
func _posti() -> int:
	var attivi := 0
	for p: String in _dati.keys():
		if ResourceLoader.load_threaded_get_status(p) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_dati.erase(p)
		elif Time.get_ticks_msec() - int(_dati[p]) <= POSTO_MS:
			attivi += 1
	return mini(insieme - attivi, maxi(1, _thread_del_pool() - 1) - _dati.size())


## Dà al thread le richieste in fila che hanno già gli script compilati, finché ce ne stanno.
func _manda_avanti() -> void:
	var posti := _posti()
	var k := 0
	while k < _in_fila.size():
		# (si chiede per tutti, anche a posti finiti: intanto gli script si compilano)
		if not _compila.pronto(_in_fila[k][0]) or posti <= 0:
			k += 1
			continue
		posti -= 1
		var e: Array = _in_fila.pop_at(k)
		for i in int(_volte[e[0]]):
			ResourceLoader.load_threaded_request(e[0], e[1])
		_volte.erase(e[0])
		_dati[e[0]] = Time.get_ticks_msec()


## Compila adesso, nel thread degli script, quello che serve a [param percorsi]: chi li chiederà uno per volta non aspetta ogni volta.
func prepara_gli_script(percorsi: Array) -> void:
	for p: String in percorsi:
		_compila.pronto(p)


## Vero quando gli script di [param percorsi] sono compilati. Se no li mette in lista nel loro thread: si richiede al fotogramma dopo. Chi usa
## una zona senza nominarla la guarda prima di un load() del suo script, che se no la compilerebbe qui, a gioco fermo.
func script_pronti(percorsi: Array) -> bool:
	var si := true
	for p: String in percorsi:
		si = _compila.pronto(p) and si
	return si


## Gli script di [param percorsi] non ancora compilati non servono più: chi se ne va non li aspetta.
func lascia_gli_script(percorsi: Array) -> void:
	_compila.lascia(percorsi)


func _chiedi_al_thread(percorso: String, tipo: String) -> Error:
	if _volte.has(percorso):
		_volte[percorso] += 1
		return OK
	if not (_con_shader(percorso, tipo) or percorso.get_extension() == "gd") or ResourceLoader.has_cached(percorso) \
			or ResourceLoader.load_threaded_get_status(percorso) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return ResourceLoader.load_threaded_request(percorso, tipo)
	_volte[percorso] = 1
	_in_fila.append([percorso, tipo])
	_manda_avanti()
	return OK


## ResourceLoader.load_threaded_request, ricordando il percorso, per esci(), e non più di [member insieme] scene per volta: finché è in fila,
## [method stato_thread] dice «in corso» (ResourceLoader no: lo stato si chiede sempre di qui). Mentre si esce non comincia niente
## (ERR_UNAVAILABLE): un caricamento partito durante l'attesa di esci() resterebbe a metà all'uscita.
func carica_in_thread(percorso: String, tipo := "") -> Error:
	if uscendo:
		return ERR_UNAVAILABLE
	var err := _chiedi_al_thread(percorso, tipo)
	if err == OK and not _caricamenti.has(percorso):
		_caricamenti.append(percorso)
	if err == OK and not _richiesto_ms.has(percorso):
		_richiesto_ms[percorso] = Time.get_ticks_msec()
	if err == OK:
		_caricamenti_vivi = true
	return err


## Lo stato di un caricamento chiesto con [method carica_in_thread], come ResourceLoader.load_threaded_get_status.
## Con [member ritardo_thread_test] (solo i test: un PC lento) risulta in corso finché non è passato quel ritardo
## dalla richiesta. In [param progresso], se c'è, quanto è avanti (0-1).
func stato_thread(percorso: String, progresso := []) -> ResourceLoader.ThreadLoadStatus:
	if _volte.has(percorso):
		return ResourceLoader.THREAD_LOAD_IN_PROGRESS
	var st := ResourceLoader.load_threaded_get_status(percorso, progresso)
	if ritardo_thread_test > 0.0 and st == ResourceLoader.THREAD_LOAD_LOADED \
			and Time.get_ticks_msec() - int(_richiesto_ms.get(percorso, 0)) < ritardo_thread_test * 1000.0:
		return ResourceLoader.THREAD_LOAD_IN_PROGRESS
	return st


## L'inizio del fotogramma in corso (µs): la prima fisica del fotogramma o, se non ce n'è, il process_frame. Per chi
## lavora a pezzi e non vuole sommarsi a un fotogramma già pesante (il tunnel entrava nello stesso fotogramma della zona
## degli acquari: 15-27 ms di fisica dei corpi nuovi prima del suo primo passo; sonda del tunnel del 9 novembre).
var _inizio_fotogramma := 0
var _in_fisica := false


func _joypad_cambiato(_d: int, collegato: bool) -> void:
	if not collegato and Tasti.usa_joypad() and is_instance_valid(GameState.player) and not get_tree().paused:
		set_paused(true)


func _su_fisica() -> void:
	if not _in_fisica:
		_in_fisica = true
		_inizio_fotogramma = Time.get_ticks_usec()


func _su_process_frame() -> void:
	if not _in_fisica:
		_inizio_fotogramma = Time.get_ticks_usec()
	_in_fisica = false


## I millisecondi passati dall'inizio del fotogramma in corso (fisica compresa).
func ms_nel_fotogramma() -> float:
	return (Time.get_ticks_usec() - _inizio_fotogramma) / 1000.0


func _process(_delta: float) -> void:
	if not _in_fila.is_empty():
		_manda_avanti()
	_compila.avanti()
	if not _segni.is_empty():
		_raccogli_segni()
	# l'ultimo caricamento nel thread è appena finito: da qui aspetta_caricamenti() conta 1 s e 30 fotogrammi
	if _caricamenti_vivi and not _si_carica():
		_caricamenti_vivi = false
		_fine_caricamenti_ms = Time.get_ticks_msec()
		_fine_caricamenti_f = Engine.get_process_frames()


## Vero se uno dei caricamenti chiesti con carica_in_thread() è ancora in corso nel thread, o se si compila uno script.
func caricamenti_in_corso() -> bool:
	return _compila.occupato() or _si_carica()


## Chi si sta caricando adesso, per i registri: i file in mano ai thread, quelli in fila, e se si compilano script.
func chi_si_carica() -> String:
	var out: PackedStringArray = []
	for percorso in _caricamenti:
		if ResourceLoader.load_threaded_get_status(percorso) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			out.append(percorso.trim_prefix("res://"))
	for e: Array in _in_fila:
		out.append("in fila: " + String(e[0]).trim_prefix("res://"))
	if _compila.occupato():
		out.append("script: " + _compila.a_che_punto())
	return ", ".join(out)


## Quanto manca ai caricamenti nel thread: i file, meno la parte già letta. Finché cambia qualcuno ci lavora.
func _manca() -> float:
	var out := float(_in_fila.size())
	var letto := []
	for percorso in _caricamenti:
		if ResourceLoader.load_threaded_get_status(percorso, letto) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			out += 1.0 - (float(letto[0]) if not letto.is_empty() else 0.0)
	return out


static func _niente() -> void:
	pass


## I compiti vuoti messi in fondo alla coda dei thread ([method aspetta_caricamenti]) si ritirano quando sono passati.
var _segni: Array[int] = []


func _raccogli_segni() -> void:
	for id: int in _segni.duplicate():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_segni.erase(id)


func _si_carica() -> bool:
	if not _in_fila.is_empty():
		return true
	for percorso in _caricamenti:
		if ResourceLoader.load_threaded_get_status(percorso) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return true
	return false


## Prima di liberare il livello (ogni cambio di scena o ricarica: GameState.respawn, return_to_title): il livello
## [param sala] si ferma (non comincia altro) e si aspetta, fotogramma per fotogramma, che i caricamenti nel thread siano
## finiti e che il livello non abbia lavori a metà ([param sala].lavori_in_corso(): la torre che si prepara nascosta), al
## massimo [param massimo] s da quando niente si muove più; poi ancora [param disegnati] fotogrammi disegnati. I risultati restano a chi li ha
## chiesti: la sala ricaricata li richiede e li trova pronti. Dopo [constant ATTESA_SPIA] s si vede che il gioco sta caricando (nero e la
## spia della schermata di caricamento) finché la scena non cambia. Restituisce i secondi di attesa.
## Con un caricamento ancora in corso il livello non si cambia mai, per quanto lento sia: quello nuovo chiede gli stessi file sul thread
## principale, e se il thread che li legge ha bisogno del principale si fermano tutti e due per sempre. Succedeva nella 0.9.0 su un PC con 4 thread,
## morendo appena arrivati nella torre: davanti ai file del tunnel c'erano in coda più di 800 pipeline da compilare, e dopo 60 s si ripartiva lo
## stesso (docs/tecnico/thread/LEGGIMI.md, nona regola). Un file è davvero fermo quando non avanza e la coda dei thread è già andata oltre di lui: lo
## dice un compito vuoto messo in fondo. Dopo [constant ATTESA_ULTIMA] s si va avanti comunque.
## Crash della v0.3.14 dopo il primo spavento (25 ottobre): quando lei ti prende alla fossa la torre si sta ancora caricando
## nel thread (da quando si apre la serranda), e la sala veniva liberata e ricaricata, di seguito sul thread principale,
## mentre il thread caricava le risorse della torre.
func aspetta_caricamenti(sala: Node = null, massimo := ATTESA_MASSIMA, disegnati := 2) -> float:
	if is_instance_valid(sala):
		sala.process_mode = Node.PROCESS_MODE_DISABLED
	var t0 := Time.get_ticks_msec()
	var spia: CanvasLayer = null
	# Dopo un caricamento grande appena finito (o un lavoro della sala) il livello si libera solo dopo altri 30 fotogrammi
	# e 1 s, come in esci(): subito dopo, Godot si fermava o abortiva (CI di lavoro/godot 58cc633). Con la sequenza di morte
	# intera (5 s) la sala si ricaricava proprio quando la torre aveva appena finito di caricarsi e si preparava nascosta;
	# saltandola (1 s) la torre era ancora a metà, e l'utente dice che crasha solo senza saltarla.
	var occupato := Time.get_ticks_msec() - _fine_caricamenti_ms < 1000 or Engine.get_process_frames() - _fine_caricamenti_f < 30
	var libero_ms := -1
	var libero_f := 0
	var segno := -1
	var mancava := -1.0
	var vivo := t0
	while Time.get_ticks_msec() - vivo < massimo * 1000.0 and Time.get_ticks_msec() - t0 < maxf(massimo, ATTESA_ULTIMA) * 1000.0:
		var lavori := is_instance_valid(sala) and sala.has_method(&"lavori_in_corso") and bool(sala.call(&"lavori_in_corso"))
		var carica := _si_carica()
		if carica:
			if segno < 0:
				segno = WorkerThreadPool.add_task(_niente, false, "Game: in fondo alla coda")
			var manca := _manca()
			if manca != mancava or not WorkerThreadPool.is_task_completed(segno):
				mancava = manca
				vivo = Time.get_ticks_msec()
		if lavori or carica:
			occupato = true
			libero_ms = -1
		elif _compila.occupato():
			# (chi compila uno script non tocca il livello: si aspetta che finisca, senza il secondo in più)
			libero_ms = -1
		else:
			if libero_ms < 0:
				libero_ms = Time.get_ticks_msec()
				libero_f = Engine.get_process_frames()
			if not occupato or (Time.get_ticks_msec() - libero_ms >= 1000 and Engine.get_process_frames() - libero_f >= 30):
				break
		if spia == null and Time.get_ticks_msec() - t0 >= ATTESA_SPIA * 1000.0:
			spia = _mostra_attesa()
		await get_tree().process_frame
	if _si_carica():
		push_warning("Si cambia livello con un caricamento fermo da %.0f s: %s" % [(Time.get_ticks_msec() - vivo) / 1000.0, chi_si_carica()])
	if segno >= 0:
		_segni.append(segno)
	var attesa := (Time.get_ticks_msec() - t0) / 1000.0
	if spia:
		_togli_attesa(spia, get_tree().current_scene)
	for i in disegnati:
		# (senza renderer, nei test headless, frame_post_draw non arriva)
		if DisplayServer.get_name() == "headless":
			await get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw
	return attesa


## Cambia scena senza tenere insieme il livello vecchio e quello nuovo (richiesta del coordinatore del 25 ottobre, per le
## schede da 4 GB: la sala da sola ne usa 2,2-2,4): prima una scena vuota per qualche fotogramma, finché il livello vecchio
## è liberato del tutto, anche nel renderer (2 fotogrammi e 2 frame_post_draw), poi [param pacchetto]. In un tempo solo la
## scena nuova si costruiva mentre la vecchia c'era ancora: memoria video della sala ridotta da 1789 a 2427 MB, in due tempi
## al più 1887 (docs/report/crash_spavento). Chi la chiama tiene lo schermo nero.
func cambia_scena_in_due_tempi(pacchetto: PackedScene) -> void:
	# i file che la sala legge entrando li ha già in memoria quella che se ne va: si tengono fino a quella nuova, che se no li rilegge
	# tutti dal disco (non costano memoria: li usano tutte e due, e non ci sono mai insieme)
	var a_pezzi := CodaSala.anche_ripartenze and pacchetto.resource_path == GameState.SCENA_SALA
	var tenuti: Array[Resource] = []
	if a_pezzi:
		for f: String in (load("res://scripts/game/anticipo_elenco.gd") as GDScript).get_script_constant_map()[&"FILE"]:
			if ResourceLoader.has_cached(f):
				tenuti.append(load(f))
	var vuota := Node.new()
	vuota.name = SCENA_VUOTA
	var pacchetto_vuoto := PackedScene.new()
	pacchetto_vuoto.pack(vuota)
	vuota.free()
	get_tree().change_scene_to_packed(pacchetto_vuoto)
	for i in 2:
		await get_tree().process_frame
	for i in 2:
		if DisplayServer.get_name() == "headless":
			await get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw
	if uscendo:
		return
	if a_pezzi and get_tree().current_scene:
		# (a pezzi, come entrando dalla schermata di caricamento: tutta insieme erano 1-2 s fermi)
		var albero := get_tree()
		var ferma := albero.paused
		albero.paused = true
		albero.current_scene.queue_free()
		albero.current_scene = null
		await CodaSala.entra(albero, pacchetto.instantiate(), CodaSala.MS_RIPARTENZA)
		albero.paused = ferma
		tenuti.clear()
		return
	get_tree().change_scene_to_packed(pacchetto)


## Nero sopra tutto, con la lucina rossa che pulsa e la scritta della schermata di caricamento.
func _mostra_attesa() -> CanvasLayer:
	var l := CanvasLayer.new()
	l.name = "AttesaCaricamenti"
	l.layer = 119
	l.process_mode = Node.PROCESS_MODE_ALWAYS
	var nero := ColorRect.new()
	nero.color = Color.BLACK
	nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.add_child(nero)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 12)
	riga.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	riga.grow_vertical = Control.GROW_DIRECTION_BEGIN
	riga.offset_left = 84
	riga.offset_bottom = -54
	nero.add_child(riga)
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
	var pulsa := spia.create_tween().set_loops()
	pulsa.tween_property(spia, ^"modulate:a", 0.2, 0.7).set_trans(Tween.TRANS_SINE)
	pulsa.tween_property(spia, ^"modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	riga.add_child(StileMenu.etichetta("Caricamento…", StileMenu.barlow(), 18, StileMenu.TESTO_SPENTO))
	get_tree().root.add_child(l)
	return l


## La spia dell'attesa resta finché la scena non è cambiata (al massimo 10 s, se poi la scena non cambia).
func _togli_attesa(spia: CanvasLayer, scena: Node) -> void:
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(spia) and Time.get_ticks_msec() - t0 < 10000:
		var ora := get_tree().current_scene
		if not is_instance_valid(scena) or (ora != null and ora != scena):
			break
		await get_tree().process_frame
	if is_instance_valid(spia):
		spia.queue_free()


## Chiude il gioco. Se in questa partita c'è stato un caricamento nel thread (la torre in precarica, il
## livello dalla schermata di caricamento), prima ne aspetta la fine (di tutti, ricontrollati a ogni fotogramma)
## e poi lascia girare il gioco ancora almeno 30 fotogrammi e 1 s: una risorsa grande che ha appena finito di caricare, se Godot smonta tutto
## subito, lo fa fermare per sempre o abortire (CI di lavoro/godot 58cc633: "Aborted" 12 s dopo la fine
## di test_acquari; in prova: 2 fotogrammi dopo la fine no, 30 sì). Se un caricamento non finisce mai,
## dopo ATTESA_MASSIMA esce lo stesso; una seconda richiesta (la X di nuovo) esce subito.
func esci(codice := 0) -> void:
	if uscendo:
		_chiudi(codice)
		return
	uscendo = true
	# (quelli in fila non cominciano più)
	_in_fila.clear()
	_volte.clear()
	_compila.smetti()
	AvvioSicuro.all_uscita()
	GameState.salva_contatori()
	# (di netto non serve: il processo finisce lì, coi caricamenti dov'erano. Dal titolo, che carica la sala, si esce subito)
	if not _caricamenti.is_empty() and not _esce_di_netto(codice):
		# Fotogramma per fotogramma, senza bloccare il thread principale con load_threaded_get() (in prova
		# bloccare non bastava: Godot si fermava lo stesso all'uscita). Si riguardano tutti i caricamenti a ogni
		# giro, finché nessuno è in corso da almeno 30 fotogrammi e 1 s: anche quelli partiti durante l'attesa
		# (CI di lavoro/godot 2a4f4a8a: test_tappa8, lei ti prende, la sala ripartiva mentre si usciva e
		# richiedeva la torre; ora carica_in_thread e il respawn non partono più, ma si aspetta lo stesso).
		var t0 := Time.get_ticks_msec()
		var aspettati := {}
		var t1 := t0
		var f := 0
		while Time.get_ticks_msec() - t0 < ATTESA_MASSIMA * 1000.0:
			var in_corso := _compila.occupato()
			if in_corso:
				aspettati["gli script"] = true
			for percorso in _caricamenti:
				var stato := ResourceLoader.load_threaded_get_status(percorso)
				if stato == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					in_corso = true
					aspettati[percorso] = true
				elif stato == ResourceLoader.THREAD_LOAD_LOADED:
					ResourceLoader.load_threaded_get(percorso)
			if in_corso:
				t1 = Time.get_ticks_msec()
				f = 0
			elif f >= 30 and Time.get_ticks_msec() - t1 >= 1000:
				break
			await get_tree().process_frame
			f += 1
		if not aspettati.is_empty():
			print("Uscita: aspettati %d caricamenti nel thread (%.1f s)" % [aspettati.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	# (le impostazioni appena cambiate si scrivono a fine fotogramma)
	await get_tree().process_frame
	_chiudi(codice)


## Nel gioco esportato il processo si chiude di netto, senza la pulizia finale del motore: lì, ogni tanto, la memoria
## risulta rovinata e il giocatore vedrebbe un errore uscendo (codice 134: docs/tecnico/codice_134.md). A questo punto è
## già tutto sul disco. Spento, si esce come sempre.
static var uscita_netta := true
## Solo per test_uscita_netta: di netto anche senza essere il gioco esportato.
static var forza_uscita_netta := false


## Di netto solo per chi gioca: non nei test, nelle prove con argomenti (la CI legge il codice d'uscita), con un codice
## d'errore, né quando il gioco deve ripartire da solo (l'avvio sicuro: lo fa la chiusura normale).
func _esce_di_netto(codice: int) -> bool:
	if codice != 0 or OS.is_restart_on_exit_set():
		return false
	return forza_uscita_netta or uscita_netta and OS.has_feature("template") and not is_automated() \
			and DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().is_empty()


func _chiudi(codice: int) -> void:
	# (chi salva con un attimo di ritardo, mentre si muove un cursore: adesso)
	if Audio._salvataggio_pendente > 0.0:
		Audio.salva_impostazioni()
	if Grafica._salvataggio_pendente:
		Grafica.salva()
	if not _esce_di_netto(codice):
		get_tree().quit(codice)
		return
	AudioServer.set_bus_mute(0, true)
	AvvioSicuro.all_uscita()
	if OS.kill(OS.get_process_id()) != OK:
		get_tree().quit(codice)


func _sync_water_quality() -> void:
	var wm := get_node_or_null(^"/root/WaterManager")
	if wm == null:
		return
	var preset: String = str(Grafica.valore("preset"))
	wm.set(&"quality", {"basso": 0, "medio": 1}.get(preset, 2))


## Vero nelle prove automatiche (test e screenshot lanciati con --script).
static func is_automated() -> bool:
	return not come_nel_gioco and OS.get_cmdline_args().has("--script")


## Vero solo nella prova della strada intera (tests/test_strada_080.gd): anche se gira con --script, tutto quello che di solito si
## spegne nei test (il Regista, «Ti cerca», i gesti delle mani, il risveglio) resta acceso come per chi gioca.
static var come_nel_gioco := false


func open_options() -> void:
	if is_instance_valid(_menu_layer):
		return
	_overlay.visible = false
	_menu_layer = load("res://addons/grafica/menu_opzioni.tscn").instantiate()
	add_child(_menu_layer)
	var menu := _menu_layer.get_node(^"Menu")
	menu.chiuso.connect(func():
		_menu_layer = null
		if get_tree().paused:
			_overlay.visible = true
			_resume_button.grab_focus.call_deferred())


## L'album delle Polaroid (dal menu di pausa), come i comandi.
func open_album() -> void:
	if is_instance_valid(_menu_layer):
		return
	_overlay.visible = false
	_menu_layer = load(SCENE_ALBUM).instantiate()
	add_child(_menu_layer)
	_menu_layer.get_node(^"Album").connect(&"chiuso", func():
		_menu_layer = null
		if get_tree().paused:
			_overlay.visible = true
			_resume_button.grab_focus.call_deferred())


## Schermata dei comandi (dal menu di pausa), come le opzioni.
func open_controls() -> void:
	if is_instance_valid(_menu_layer):
		return
	_overlay.visible = false
	_menu_layer = load(SCENE_CONTROLS).instantiate()
	add_child(_menu_layer)
	_menu_layer.get_node(^"Comandi").connect(&"chiuso", func():
		_menu_layer = null
		if get_tree().paused:
			_overlay.visible = true
			_resume_button.grab_focus.call_deferred())


## Dal menu di pausa al titolo (e da solo, finita la demo): i progressi in memoria si azzerano (il salvataggio su disco
## resta). Prima che il livello si liberi i caricamenti nel thread finiscono (aspetta_caricamenti), col gioco ancora in pausa.
func return_to_title() -> void:
	if tornando_al_titolo:
		return
	tornando_al_titolo = true
	# Una sequenza di morte in corso non deve ricaricare il livello dopo.
	for n in GameState.get_children():
		if n is DeathSequence:
			n.queue_free()
	ZoneLontane.lascia()
	await aspetta_caricamenti(get_tree().current_scene)
	if uscendo:
		tornando_al_titolo = false
		return
	# (nero subito: il titolo entra dal nero; in mezzo la scena vuota, così la sala è liberata prima che il titolo si carichi)
	Dissolvenza.di(get_tree()).nero()
	set_paused(false)
	# (i contatori della partita su disco prima di azzerare: Continua li ritrova)
	GameState.salva_contatori()
	GameState.reset_progress()
	await cambia_scena_in_due_tempi(load(SCENE_TITLE) as PackedScene)
	# (fino al cambio di scena fatto: una ripartenza che finisce di aspettare adesso non ricarica il livello)
	await get_tree().process_frame
	await get_tree().process_frame
	tornando_al_titolo = false


func capture_mouse() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func release_mouse() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func is_paused() -> bool:
	return get_tree().paused


func set_paused(value: bool) -> void:
	if get_tree().paused == value:
		return
	get_tree().paused = value
	_overlay.visible = value
	if value:
		release_mouse()
		_resume_button.grab_focus.call_deferred()
	else:
		if is_instance_valid(_menu_layer):
			_menu_layer.queue_free()
			_menu_layer = null
		capture_mouse()
	paused_changed.emit(value)


## F1 e F2 (build di debug): come gli altri cambi di scena, prima i caricamenti nel thread finiscono.
func _scena_di_prova(scena: String) -> void:
	await aspetta_caricamenti(get_tree().current_scene)
	set_paused(false)
	get_tree().change_scene_to_file(scena)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if debug_scene_keys and key and key.pressed and not key.echo and (key.keycode == KEY_F1 or key.keycode == KEY_F2):
		get_viewport().set_input_as_handled()
		_scena_di_prova(SCENE_DEMO if key.keycode == KEY_F1 else SCENE_TEST)
		return
	if is_instance_valid(_menu_layer):
		return  # il menu delle opzioni gestisce da solo Esc
	if event.is_action_pressed("pause"):
		if get_tree().paused and not _overlay.visible:
			return  # in pausa per altro (Polaroid)
		set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and not get_tree().paused:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			capture_mouse()
			get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	# (anche le uscite che non passano da esci(), per esempio get_tree().quit() nelle prove)
	AvvioSicuro.all_uscita()
	_compila.chiudi()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		esci()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_had_focus = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and pause_on_focus_loss and _had_focus:
		if is_inside_tree() and not get_tree().paused and DisplayServer.get_name() != "headless":
			set_paused(true)


func _build_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.name = "PauseOverlay"
	_overlay.layer = 100
	_overlay.visible = false
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	center.add_child(col)
	var label := Label.new()
	label.text = "PAUSA"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 34)
	col.add_child(label)
	_resume_button = _menu_button(col, "Riprendi", func(): set_paused(false))
	_menu_button(col, "Polaroid", open_album)
	_menu_button(col, "Opzioni", open_options)
	_menu_button(col, "Comandi", open_controls)
	_menu_button(col, "Torna al titolo", return_to_title)
	_menu_button(col, "Esci dal gioco", func(): esci())


func _menu_button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(280, 46)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(action)
	parent.add_child(b)
	return b
