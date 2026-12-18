extends Node
## Test: su un PC lento le zone caricate a gioco avviato non fermano il gioco e la loro porta aspetta (scelta
## dell'utente del 25 ottobre, AttesaZone.MODO = PORTA). Il thread si rallenta apposta (Game.ritardo_thread_test:
## i caricamenti risultano finiti solo dopo [constant RITARDO] secondi), poi:
## - torre: gli acquari compaiono (la torre comincia a caricarsi) e subito dopo l'enigma è risolto. Il portone resta
##   chiuso in attesa finché la torre non è caricata, costruita e riscaldata; intanto nessun fotogramma sopra
##   [constant LIMITE_MS]; poi si apre da solo e dietro c'è la sala della torre completa.
## A tempo vero (senza --fixed-fps), come il thread. Il controllo dei fotogrammi misura il tempo d'orologio: se alla
## prima misura è l'unico a cadere, la sala si ricarica da capo e si rimisura l'attesa, fino a [constant RIPROVE]
## volte; vale la misura migliore (meno fotogrammi lunghi oltre i noti) e si stampano tutte. Un runner rallentato in
## quel momento non fa cadere il test (il 15 novembre: un solo fotogramma di 105 ms su 919); una regressione vera sì,
## perché resta in ogni misura. Gli altri controlli valgono alla prima misura.
## Per provare il controllo stesso: ATTESA_RITARDO=<ms>,<volte> allunga di <ms> un fotogramma dell'attesa nelle prime
## <volte> misure.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_attesa_zone.gd

const LEVEL := "res://scenes/sala_principale.tscn"
const RITARDO := 6.0
const LIMITE_MS := 100.0
## Quante volte si ricarica la sala e si rimisura se alla prima misura cade solo il controllo dei fotogrammi.
const RIPROVE := 3
## I passi noti della costruzione che da soli passano il limite (come i NOTI degli altri test): nome -> [motivo, data].
## Si stampano con la loro misura; ogni altro fotogramma sopra il limite fa fallire il test. Da togliere appena
## corretti: nessuna build esce così senza che il coordinatore lo sappia.
const NOTI := {
	"_lei_crea": ["MedusaAffacciata col rebuild del modello di lei in un passo: lei creata prima, con mascotte", "25 ottobre"],
}

var _ok := 0
var _ko := 0
var _ritardo_ms := 0.0
var _ritardo_volte := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _run() -> void:
	Game.pause_on_focus_loss = false
	if OS.has_environment("ATTESA_RITARDO"):
		var r := OS.get_environment("ATTESA_RITARDO").split(",")
		_ritardo_ms = float(r[0])
		_ritardo_volte = int(r[1]) if r.size() > 1 else 1
		print("(prova del controllo: nelle prime %d misure un fotogramma dell'attesa più lungo di %.0f ms)" % [_ritardo_volte, _ritardo_ms])
	var m := await _misura(true)
	if m.is_empty():
		_fine()
		return
	var misure: Array[Dictionary] = [m]
	if m.lunghi > m.noti and m.funziona:
		print("  (alla prima misura %d fotogrammi sopra %.0f ms oltre i noti: si ricarica la sala e si rimisura)" % [m.lunghi - m.noti, LIMITE_MS])
		for k in RIPROVE:
			var altra := await _misura(false)
			if altra.is_empty():
				break
			misure.append(altra)
			if altra.lunghi <= altra.noti:
				break
	var migliore: Dictionary = misure[0]
	for x in misure:
		if x.lunghi - x.noti < migliore.lunghi - migliore.noti:
			migliore = x
	var tutte := ""
	if misure.size() > 1:
		tutte = " (la migliore delle misure %s, con la sala ricaricata da capo)" % ", ".join(misure.map(
				func(x: Dictionary) -> String: return "%d sopra/%d noti, peggiore %.0f ms su %d" % [x.lunghi, x.noti, x.peggiore, x.n]))
	check(migliore.lunghi <= migliore.noti, "mentre aspetta nessun fotogramma sopra %.0f ms oltre i casi noti (%d sopra, %d noti; il peggiore %.0f ms su %d)%s" % [
			LIMITE_MS, migliore.lunghi, migliore.noti, migliore.peggiore, migliore.n, tutte])
	_fine()


func _fine() -> void:
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.ritardo_thread_test = 0.0
	Game.esci(1 if _ko > 0 else 0)


## Carica la sala, fa comparire gli acquari e risolvere l'enigma, e misura i fotogrammi mentre il portone aspetta la
## torre. Con [param prima] fa anche gli altri controlli (quelli delle misure ripetute si stampano soltanto).
## Ritorna {lunghi, noti, peggiore, n, attesa, funziona}, o {} se la sala non c'è.
func _misura(prima: bool) -> Dictionary:
	GameState.reset_progress()
	Game.ritardo_thread_test = RITARDO
	get_tree().change_scene_to_file(LEVEL)
	for i in 3:
		await get_tree().process_frame
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene \
				and get_tree().current_scene.scene_file_path == LEVEL:
			break
	var level := get_tree().current_scene
	for i in 30:
		await get_tree().process_frame
	if level == null or level.get(&"portone") == null:
		check(false, "la sala principale c'è, col portone della torre")
		return {}
	if prima:
		check(AttesaZone.MODO == AttesaZone.Modo.PORTA, "la scelta dell'utente: la porta aspetta la zona (MODO PORTA)")
		print("Torre: il portone aspetta la sala della torre")
	else:
		print("Torre, di nuovo con la sala ricaricata: il portone aspetta la sala della torre")
	var ritardo := _ritardo_volte > 0
	if ritardo:
		_ritardo_volte -= 1
	var portone := level.get(&"portone") as PortoneTorre
	var enigma := level.get_node_or_null(^"Gioco/EnigmaAcquari")
	if enigma:
		enigma.emit_signal(&"comparso")   # gli acquari compaiono: la torre comincia a caricarsi nel thread
	await get_tree().process_frame
	portone.apri_quando_pronta()          # e l'enigma è già risolto
	var chiuso := portone.in_attesa and not portone.in_movimento and not portone.is_aperto()
	if prima:
		check(chiuso, "subito dopo l'enigma il portone resta chiuso, in attesa della torre")
	var t0 := Time.get_ticks_msec()
	var prima_us := Time.get_ticks_usec()
	var peggiore := 0.0
	var lunghi := 0
	var n := 0
	while not portone.in_movimento and Time.get_ticks_msec() - t0 < 120000:
		await get_tree().process_frame
		if ritardo and n == 10:
			OS.delay_usec(int(_ritardo_ms * 1000.0))
		var ora := Time.get_ticks_usec()
		var ms := (ora - prima_us) / 1000.0
		prima_us = ora
		n += 1
		if n > 3:
			peggiore = maxf(peggiore, ms)
		if ms > LIMITE_MS and n > 3:
			lunghi += 1
			print("    fotogramma di %.0f ms dopo %.1f s di attesa" % [ms, (Time.get_ticks_msec() - t0) / 1000.0])
			# (coi tempi accesi: dove cadeva, il process e la fisica del fotogramma)
			if OS.has_environment("TORRE_TEMPI"):
				print("      fotogramma %d; segni: %s; process %.1f ms, fisica %.1f ms, oggetti %d, nodi %d" % [
						Engine.get_process_frames(), RiscaldamentoShader.segni_recenti(2) + " (l'ultimo: %s)" % str(Engine.get_meta(&"segno", "nessuno")),
						Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
						Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
						Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	var attesa := (Time.get_ticks_msec() - t0) / 1000.0
	var torre: Node = level.get(&"sala_torre")
	var noti := 0
	var ins: Node = torre.get(&"inseguimento") if torre else null
	if ins:
		for e in ins.get(&"passi_lunghi"):
			# (un passo noto da più di 30 ms, col resto del fotogramma e la fisica, può portarlo sopra il limite)
			if NOTI.has(e[0]) and float(e[1]) > 30.0:
				noti += 1
				print("  noto  %s: %.0f ms (%s, %s)" % [e[0], e[1], NOTI[e[0]][0], NOTI[e[0]][1]])
	var costruita: bool = torre != null and bool(torre.get(&"costruita")) and torre.visible
	if prima:
		check(portone.in_movimento, "poi il portone si apre da solo (dopo %.1f s)" % attesa)
		check(attesa >= RITARDO * 0.9, "e non prima che il thread (rallentato a %.0f s) abbia finito (%.1f s)" % [RITARDO, attesa])
		check(costruita, "quando si apre, dietro c'è la sala della torre costruita e visibile")
	else:
		print("  (rimisura: il portone si apre dopo %.1f s, torre costruita %s; %d fotogrammi sopra %.0f ms, %d noti, il peggiore %.0f ms su %d)" % [
				attesa, costruita, lunghi, LIMITE_MS, noti, peggiore, n])
	Game.ritardo_thread_test = 0.0
	return {lunghi = lunghi, noti = noti, peggiore = peggiore, n = n, attesa = attesa,
			funziona = chiuso and portone.in_movimento and attesa >= RITARDO * 0.9 and costruita}
