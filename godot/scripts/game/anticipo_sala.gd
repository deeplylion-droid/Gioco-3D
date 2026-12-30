class_name AnticipoSala
extends Node
## Il fotogramma in cui la sala entra in scena durava 3 s, tutto nero: leggeva 350 file dal disco e rifaceva collisioni, tabelle
## di colore e texture. Qui tutto questo succede prima, mentre la schermata è ancora su: i file si chiedono in un thread
## (AnticipoElenco), i calcoli vanno in un thread o uno per fotogramma, e restano nelle stesse cache che la sala usa entrando.
## Non cambia niente di come la sala si costruisce: se l'anticipo manca (i test, F9 senza schermata) fa tutto lei, come prima.
## Lo crea Caricamento; se ne va quando la sala è la scena. Indietro: AnticipoSala.acceso = false.

static var acceso := true
## Quanto lavoro (ms) si fa al massimo in un fotogramma, oltre al pezzo che si sta facendo.
const MS := 8.0
const STATUE := ["res://assets/models/mascotte/statua_squalo_A.glb", "res://assets/models/mascotte/statua_polpo_A.glb",
		"res://assets/models/mascotte/statua_polpo_B.glb"]
## Le mesh della sala da cui si fa una collisione: [nome, ferma anche da dietro].
const FORME := {"sala_struttura_gioco": true, "QUADRO_elettrico": false, "QUADRO_strumenti": false, "SALA_arredo": false, "SALA_tubi": false,
		"CAMERA_pozzo": false, "CAMERA_bocchette": false}
const SAGOME: Array[StringName] = [&"sbarre"]
## Le mesh che Posa e LookInterni interrogano coi raggi appena la sala entra.
const TRIANGOLI := ["sala_struttura_gioco", "sala_pareti_basse", "sala_pareti_alte", "sala_pavimento", "sala_obloi", "sala_lampade",
		"arrivo_bordi", "corridoio_statico", "scafo_ferro", "spogliatoi_statico", "spogliatoi_pelle", "stanzino_statico", "stanzino_pelle", "TURBINA_1",
		"FILTRO_1"]

var finito := false
var _pacchetto: PackedScene
var _chiesti: Array[String] = []
var _tenuti: Array[Resource] = []
## I calcoli da fare, [corsia, cosa], e quelli in corso nei thread, [compito, dopo, corsia]. Ne vanno fino a [constant INSIEME] insieme, ma chi
## scrive nella stessa cache ([constant IN_FILA]) uno dopo l'altro, e le forme dopo i triangoli: si leggono dalle stesse mesh.
var _pezzi: Array = []
var _lavori: Array = []
const INSIEME := 4
const IN_FILA: Array[StringName] = [&"forme", &"rumori"]
var _avviato := false
var _con_la_sala := false
## Quanti caricamenti insieme permette Game quando qui non si calcola niente.
var _insieme := Game.insieme
var _resta := 60      # fotogrammi, dopo l'ingresso


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var gi := DatiGI._servono()
	for f in AnticipoElenco.FILE:
		if (gi or not f.contains("/gi/")) and ResourceLoader.exists(f) and Game.carica_in_thread(f) == OK:
			_chiesti.append(f)


## La sala è letta: da adesso si possono preparare i pezzi che nascono dalle sue mesh.
func parti(pacchetto: PackedScene) -> void:
	_pacchetto = pacchetto


## Quanto manca, 0-1.
func avanzamento() -> float:
	return 1.0 if finito else 0.5 * _tenuti.size() / maxf(_tenuti.size() + _chiesti.size(), 1.0)


func _process(_delta: float) -> void:
	if finito:
		# (i file si tengono finché la sala non è entrata tutta: lasciati prima, li rileggeva dal disco)
		var ora := get_tree().current_scene
		if ora and ora.scene_file_path != "res://scenes/ui/caricamento.tscn" and not CodaSala.attiva:
			_resta -= 1
			if _resta <= 0:
				queue_free()
		return
	var t0 := Time.get_ticks_usec()
	for f in _chiesti.duplicate():
		var s := Game.stato_thread(f)
		if s == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_chiesti.erase(f)
		if s == ResourceLoader.THREAD_LOAD_LOADED:
			_tenuti.append(ResourceLoader.load_threaded_get(f))
		if Time.get_ticks_usec() - t0 > MS * 1000.0:
			return
	if not _chiesti.is_empty():
		return
	# (prima i calcoli che non hanno bisogno della sala, mentre lei si legge ancora)
	if not _avviato:
		_avviato = true
		_elenca()
		return
	if _pacchetto and not _con_la_sala:
		_con_la_sala = true
		_elenca_sala()
		return
	for e: Array in _lavori.duplicate():
		if WorkerThreadPool.is_task_completed(e[0]):
			WorkerThreadPool.wait_for_task_completion(e[0])
			_lavori.erase(e)
			if (e[1] as Callable).is_valid():
				(e[1] as Callable).call()
	# (chi legge una mesh aspetta il filo principale, e un caricamento può aspettare una pipeline: se tenessero tutti i thread, e il filo
	# principale aspettasse una pipeline anche lui, il gioco si fermerebbe per sempre. Con dei caricamenti in corso se ne fa uno per volta, e
	# quelli in più tolgono posto ai caricamenti che cominciano dopo: un thread resta sempre libero)
	var quanti := 1 if Game.caricamenti_in_corso() else clampi(_insieme, 1, INSIEME)
	var k := 0
	while k < _pezzi.size() and _lavori.size() < quanti and Time.get_ticks_usec() - t0 < MS * 1000.0:
		if _aspetta(_pezzi[k][0]):
			k += 1
			continue
		var p: Array = _pezzi.pop_at(k)
		_corsia = p[0]
		(p[1] as Callable).call()
	Game.insieme = maxi(1, _insieme - maxi(_lavori.size() - 1, 0))
	finito = _con_la_sala and _lavori.is_empty() and _pezzi.is_empty()


## Vero se un calcolo della corsia [param c] non può ancora partire.
func _aspetta(c: StringName) -> bool:
	if c in IN_FILA and _lavori.any(func(e: Array) -> bool: return e[2] == c):
		return true
	return c == &"forme" and (_lavori + _pezzi).any(func(e: Array) -> bool: return e[-1 if e.size() == 3 else 0] == &"triangoli")


## Chi esce a metà caricamento non aspetta il calcolo in corso, che finisce da solo: fra i calcoli c'è chi crea texture, e per quelle serve
## il thread principale. Aspettarlo da qui poteva bloccare il gioco.
func _exit_tree() -> void:
	Game.insieme = _insieme
	for e: Array in _lavori:
		if WorkerThreadPool.is_task_completed(e[0]):
			WorkerThreadPool.wait_for_task_completion(e[0])
	_lavori.clear()


## La corsia del calcolo che si sta facendo partire.
var _corsia := &""


## Un calcolo in un thread; [param dopo] mette da parte il risultato, nel fotogramma in cui è pronto.
func _in_thread(cosa: Callable, dopo: Callable) -> void:
	if OS.has_environment("CODA_TEMPI"):
		var nuda := cosa
		var corsia := _corsia
		cosa = func() -> void:
			var t := Time.get_ticks_usec()
			nuda.call()
			print("  anticipo %s: da %d ms, %.0f ms" % [corsia, t / 1000, (Time.get_ticks_usec() - t) / 1000.0])
	_lavori.append([WorkerThreadPool.add_task(cosa, true, "AnticipoSala"), dopo, _corsia])


func _elenca() -> void:
	for f: String in STATUE:
		var st := (load(f) as PackedScene).instantiate()
		for mi: MeshInstance3D in st.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh:
				_pezzi.append([&"forme", _forma.bind(String(mi.name), mi.mesh, false)])
		st.free()
	var cuore := (load(CuorePompe.DOVE + "cuore_pompe.glb") as PackedScene).instantiate()
	for mi: MeshInstance3D in cuore.find_children("INSEGNA*", "MeshInstance3D", true, false):
		_pezzi.append([&"forme", _forma.bind(String(mi.name), mi.mesh, false)])
	cuore.free()
	_pezzi.append([&"", _carattere])
	for v in ["Giallo", "Misto", "Blu"]:
		var seme := AcquarioVetro.seme("/root/SalaPrincipale/Gioco/EnigmaAcquari/Acquario%s/Vetro" % v)
		_pezzi.append([&"rumori", _in_thread.bind(RumoreTenuto.dai.bind(512, 0.06, 4, seme), Callable())])
	_pezzi.append([&"rumori", _in_thread.bind(RumoreTenuto.dai.bind(256, 0.05, 3), Callable())])
	_pezzi.append([&"", _lut])
	_pezzi.append([&"", _strati])
	for s in SAGOME:
		_pezzi.append([&"", _in_thread.bind(SagomeLuce.dai.bind(s), Callable())])


## I calcoli sulle mesh della sala: sono risorse del pacchetto, le stesse che avrà lei (la copia fuori scena si butta subito).
func _elenca_sala() -> void:
	var copia := _pacchetto.instantiate()
	for n: String in FORME:
		var mi := copia.find_child(n, true, false) as MeshInstance3D
		if mi and mi.mesh:
			_pezzi.append([&"forme", _forma.bind(n, mi.mesh, FORME[n])])
	var tri := []
	for n: String in TRIANGOLI:
		for mi: MeshInstance3D in copia.find_children(n, "MeshInstance3D", true, false):
			if mi.mesh and not Posa.ha_triangoli(mi.mesh) and not mi.mesh in tri:
				tri.append(mi.mesh)
	copia.free()
	for m: Mesh in tri:
		_pezzi.append([&"triangoli", _triangoli.bind(m)])


func _forma(nome: String, m: Mesh, doppia: bool) -> void:
	_in_thread(func() -> void: FormeTenute.pezzi(FormeTenute.leggera(nome, m, doppia)), Callable())


func _triangoli(m: Mesh) -> void:
	var esce := []
	_in_thread(func() -> void: esce.append(m.generate_triangle_mesh()), func() -> void: Posa.metti_triangoli(m, esce[0]))


## Il pallino di «● REC» non è nel nostro carattere: la prima volta il motore cerca fra quelli del sistema (80 ms).
func _carattere() -> void:
	var l := Label.new()
	l.text = "● REC"
	l.modulate.a = 0.0
	add_child(l)
	l.get_minimum_size()
	l.queue_free()


func _lut() -> void:
	var i := int(Grafica.valore("color_grading"))
	if i <= 0 or Grafica._lut_cache.has(i):
		return
	var esce := []
	_in_thread(func() -> void: esce.append(Grafica.crea_lut(i)), func() -> void: Grafica._lut_cache[i] = esce[0])


func _strati() -> void:
	_in_thread(Superfici._biblioteca, Callable())
