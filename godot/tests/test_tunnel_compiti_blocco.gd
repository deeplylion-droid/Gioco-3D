extends Node
## Test: il tunnel non si congela mai aspettando i suoi compiti nel thread (diagnosi di ambienti-1 del 17 dicembre sulla
## Prova su Vulkan: primo_avvio dalla torre fermo per sempre durante la costruzione a pezzi del tunnel).
## I compiti nel thread (le facce degli arredi, FACCE_NEL_THREAD, e l'involucro della lampada a gabbia) chiedono gli
## array delle mesh al RenderingServer, che li dà solo quando il thread principale gira: se il thread principale li
## aspetta fermo (WorkerThreadPool.wait_for_task_completion) prima che siano finiti, si aspettano a vicenda. Succedeva
## solo col pool occupato (pipeline al primo avvio, PC lento): qui l'ordine cattivo si forza con
## SalaSottomarino.ritardo_compiti_test (ogni compito aspetta prima di cominciare).
## Tre casi, ognuno con un limite di tempo controllato da un altro thread: se il thread principale si blocca, il test
## scrive FALLITO e chiude il processo invece di restare appeso.
## 1. aspetta_facce con i compiti non ancora finiti (come la tartaruga o il pesce di vetroresina in un passo);
## 2. il tunnel esce dalla scena con i compiti non finiti, facce e involucri (morte, ripartenza o uscita dal gioco
##    durante la costruzione): _exit_tree;
## 3. la costruzione a pezzi vera del tunnel coi compiti in ritardo arriva in fondo.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_tunnel_compiti_blocco.gd

## Il ritardo di ogni compito nel thread (ms).
const RITARDO := 600
## Il limite di ogni caso (s): molto più del necessario; oltre, il thread principale è bloccato.
const LIMITE := 90

var _ok := 0
var _ko := 0
var _guardia := Thread.new()
var _scadenza := 0
var _caso := ""
var _finito := false


func _ready() -> void:
	_guardia.start(_sorveglia)
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		print("  KO    ", cosa)


## Nel thread della guardia: se un caso supera il suo limite il thread principale è fermo; scrive e chiude.
func _sorveglia() -> void:
	while not _finito:
		OS.delay_msec(250)
		var ora := Time.get_ticks_msec()
		if _scadenza > 0 and ora > _scadenza:
			print("  KO    BLOCCATO: il thread principale è fermo da più di %d s in: %s" % [LIMITE, _caso])
			print("RISULTATO: %d controlli ok, %d falliti (bloccato)" % [_ok, _ko + 1])
			OS.kill(OS.get_process_id())
			return


func _inizia(caso: String) -> void:
	_caso = caso
	print(caso)
	_scadenza = Time.get_ticks_msec() + LIMITE * 1000


func _fine_caso() -> void:
	_scadenza = 0


## Aspetta a fotogrammi (il thread principale gira) che tutti i compiti di [param t] siano finiti.
func _aspetta_compiti(t: SalaSottomarino) -> int:
	var f := 0
	while f < 60 * 30 and (t.facce_in_corso() or t._involucri_lavori.any(func(l): return not WorkerThreadPool.is_task_completed(l.compito))):
		await get_tree().process_frame
		f += 1
	return f


func _run() -> void:
	SalaSottomarino.ritardo_compiti_test = RITARDO

	# (CASO=1, 2 o 3 per uno solo)
	var solo := OS.get_environment("CASO")
	if solo in ["", "1"]:
		await _caso1()
	if solo in ["", "2"]:
		await _caso2()
	if solo in ["", "3"]:
		await _caso3()
	SalaSottomarino.ritardo_compiti_test = 0
	_finito = true
	_guardia.wait_to_finish()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)


## 1. aspetta_facce coi compiti non finiti
func _caso1() -> void:
	_inizia("caso 1: aspetta_facce coi compiti delle facce non ancora finiti")
	var t := SalaSottomarino.new()
	add_child(t)
	t._costruendo = true
	t._avvia_involucri()
	var n := (load("res://assets/fiume_lento/tartaruga.glb") as PackedScene).instantiate()
	var mesh_n: Array = n.find_children("*", "MeshInstance3D", true, false).map(func(mi): return (mi as MeshInstance3D).mesh)
	var in_corso := mesh_n.filter(func(m): return t._facce_lavori.has(m) and not WorkerThreadPool.is_task_completed((t._facce_lavori[m] as SalaSottomarino._LavoroFacce).compito)).size()
	var t0 := Time.get_ticks_usec()
	t.aspetta_facce(n)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	_fine_caso()
	check(in_corso > 0, "all'inizio i compiti delle facce della tartaruga erano in corso (%d)" % in_corso)
	check(mesh_n.all(func(m): return not t._facce_lavori.has(m)), "aspetta_facce torna, coi compiti della tartaruga finiti (%.0f ms)" % ms)
	n.free()
	_inizia("caso 1: fine dei compiti rimasti")
	var f := await _aspetta_compiti(t)
	_fine_caso()
	t._costruendo = false
	remove_child(t)
	check(f < 60 * 30 and SalaSottomarino.compiti_in_corso() == 0, "poi gli altri compiti finiscono girando i fotogrammi e si chiudono (%d fotogrammi)" % f)
	t.free()


## 2. il tunnel esce dalla scena coi compiti non finiti
func _caso2() -> void:
	var t0 := 0
	var ms := 0.0
	var f := 0
	_inizia("caso 2: il tunnel esce dalla scena coi compiti delle facce e degli involucri non finiti")
	var t2 := SalaSottomarino.new()
	add_child(t2)
	t2._costruendo = true
	t2._avvia_involucri()
	var facce := t2._facce_lavori.size()
	var involucri := t2._involucri_lavori.size()
	t0 = Time.get_ticks_usec()
	remove_child(t2)
	ms = (Time.get_ticks_usec() - t0) / 1000.0
	_fine_caso()
	check(facce > 0 and involucri > 0, "c'erano compiti in corso: %d facce, %d involucri" % [facce, involucri])
	check(SalaSottomarino.compiti_in_corso() == 0 and t2._facce_lavori.is_empty() and t2._involucri_lavori.is_empty(),
			"uscito dalla scena, i compiti sono finiti e chiusi senza bloccarsi (%.0f ms, col ritardo di prova di %d ms per compito)" % [ms, RITARDO])
	t2.free()



## 3. la costruzione a pezzi vera, coi compiti in ritardo
func _caso3() -> void:
	var t0 := 0
	_inizia("caso 3: la costruzione a pezzi del tunnel coi compiti in ritardo")
	var s := SalaSottomarino.new()
	get_tree().root.add_child(s)
	var lungo := [0.0]
	var tf := [Time.get_ticks_usec()]
	var conta := func():
		var ora := Time.get_ticks_usec()
		lungo[0] = maxf(lungo[0], (ora - tf[0]) / 1000.0)
		tf[0] = ora
	get_tree().process_frame.connect(conta)
	SalaSottomarino.attese_non_finiti = 0
	t0 = Time.get_ticks_usec()
	await s.costruisci_a_pezzi(6.0)
	get_tree().process_frame.disconnect(conta)
	_fine_caso()
	check(SalaSottomarino.attese_non_finiti == 0, "nella costruzione a pezzi i passi trovano i compiti già finiti: il thread principale non li aspetta mai dentro un passo (%d attese)" % SalaSottomarino.attese_non_finiti)
	check(SalaSottomarino.compiti_in_corso() == 0, "e alla fine nessun compito resta aperto (%d)" % SalaSottomarino.compiti_in_corso())
	check(s.costruita, "la costruzione arriva in fondo (%.1f s; fotogramma più lungo %.0f ms, senza schermo)" % [(Time.get_ticks_usec() - t0) / 1e6, lungo[0]])
	s.queue_free()
	await get_tree().process_frame
