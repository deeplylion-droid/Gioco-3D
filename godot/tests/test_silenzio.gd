extends Node
## Il silenzio vero prima che lei esca: 200 avvisi di AcquaDiLei con la nave che parla. Dalla luce all'uscita nessun
## rumore della nave; nel SILENZIO il bus Ambiente sotto -18 dB entro 0,2 s, fino a quando esce; poi la nave torna.
## E la nave parla solo agli estremi del rollio, a 14-30 s, e mai quando il Regista la vuole zitta.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_silenzio.gd [quante]

const RUMORI := [&"nave_gemito", &"nave_scricchiolio", &"nave_tic", &"nave_colpo_lontano", &"sirena_lontana"]
var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func _conta() -> int:
	var n := 0
	for r in RUMORI:
		n += int(Audio.conteggio.get(r, 0))
	return n


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var arg := OS.get_cmdline_user_args()
	var quante := int(arg[1]) if arg.size() > 1 else 200
	var p: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	add_child(p)
	p.set_physics_process(false)
	await _passi(10)
	GameState.player = p
	# (dalla 0.7.0 i volumi li muove il Missaggio con le sue manopole, non i bus; e la nave geme col suo respiro, RespiroNave,
	# che vuole muri veri e ha la sua prova, test_respiro_nave: qui si provano i rumori di riserva, quelli della nave ferma)
	Audio.respiro.attivo = false
	await _passi(60)
	var base := _fondo()
	var a := AcquaDiLei.new()
	a.set_physics_process(false)          # le fasi le cambia la prova, coi suoi tempi
	add_child(a)
	a.set_physics_process(false)
	var rumori := 0
	var forti := 0
	var parlato := 0
	for i in quante:
		a._cambia(AcquaDiLei.Fase.ARRIVA)
		var n := _conta()
		await _passi(20)
		a._cambia(AcquaDiLei.Fase.SPEGNE)
		await _passi(10)
		a._cambia(AcquaDiLei.Fase.SILENZIO)
		for k in 30:
			await _passi(1)
			if k >= 12 and _fondo() - base > -18.0:
				forti += 1
		rumori += _conta() - n
		a._cambia(AcquaDiLei.Fase.ESCE)
		await _passi(5)
		a._cambia(AcquaDiLei.Fase.CALMA)
		n = _conta()
		await _passi(randi_range(20, 90))
		parlato += _conta() - n
	check(rumori == 0, "%d avvisi: nessun rumore della nave dalla luce all'uscita (%d)" % [quante, rumori])
	check(forti == 0, "nel silenzio la nave tace sempre entro 0,2 s (%d fotogrammi forti)" % forti)
	check(parlato > 0, "fra un avviso e l'altro la nave parla ancora (%d)" % parlato)
	a.queue_free()
	# (quanto ci mette a tornare dipende da dov'era il Missaggio all'ultimo avviso: due secondi a volte non bastavano, CI del
	# 25 dicembre; l'importante è che torni)
	var attesa := 0
	while absf(_fondo() - base) >= 0.1 and attesa < 1800:
		await _passi(10)
		attesa += 10
	check(absf(_fondo() - base) < 0.1, "alla fine il volume torna quello di prima (%.1f dB dopo %.1f s)" % [_fondo() - base, attesa / 60.0])

	print("La nave col rollio, dieci minuti")
	var tempi := []
	var prima := _conta()
	for i in 36000:
		await get_tree().physics_frame
		if _conta() != prima:
			prima = _conta()
			tempi.append(i / 60.0)
	var minimo := INF
	for i in range(1, tempi.size()):
		minimo = minf(minimo, tempi[i] - tempi[i - 1])
	check(tempi.size() >= 16 and tempi.size() <= 42 and minimo >= 13.9, "%d rumori in 10 minuti (erano un centinaio), mai a meno di %.1f s" % [tempi.size(), minimo])
	Audio.nave(false, -6.0)
	prima = _conta()
	await _passi(3600)
	check(_conta() == prima and absf(_fondo() - base + 6.0) < 0.2, "in attesa: un minuto senza un rumore, i fondi 6 dB sotto")
	Audio.nave(true)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)


## Quanto è giù il fondo della stanza rispetto al suo livello (dB).
func _fondo() -> float:
	return Audio.missaggio.livello(&"Fondo")


func _passi(k: int) -> void:
	for i in k:
		await get_tree().process_frame


func check(cond: bool, what: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", what)
	else:
		_no += 1
		printerr("  FALLITO ", what)
