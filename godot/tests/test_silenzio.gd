extends Node
## Il silenzio prima che lei esca: 60 avvisi di AcquaDiLei con la nave che parla. Dalla luce all'uscita nessun rumore della nave; nel
## SILENZIO il bus Ambiente sotto -40 dB entro 0,2 s, fino a quando esce; poi il fondo torna e la nave ricomincia. Prima del blackout il
## Regista non la zittisce mai: fa come nella 0.6.1.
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
	var quante := int(arg[1]) if arg.size() > 1 else 60
	# (una scena ci vuole: i rumori della nave cominciano a contare quando cambia)
	var scena := Node3D.new()
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	var p: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	scena.add_child(p)
	p.set_physics_process(false)
	await _passi(10)
	GameState.player = p
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _passi(60)
	var base := _fondo()
	var a := AcquaDiLei.new()
	add_child(a)
	a.set_physics_process(false)          # le fasi le cambia la prova, coi suoi tempi
	var rumori := 0
	var forti := 0
	var parlato := 0
	for i in quante:
		_spingi()
		a._cambia(AcquaDiLei.Fase.ARRIVA)
		var n := _conta()
		await _passi(20)
		a._cambia(AcquaDiLei.Fase.SPEGNE)
		await _passi(10)
		a.silenzio = 0.5
		a._cambia(AcquaDiLei.Fase.SILENZIO)
		for k in 30:
			await _passi(1)
			if k >= 12 and _fondo() - base > -40.0:
				forti += 1
		rumori += _conta() - n
		a._cambia(AcquaDiLei.Fase.ESCE)
		await _passi(5)
		a._cambia(AcquaDiLei.Fase.CALMA)
		n = _conta()
		await _passi(90)
		parlato += _conta() - n
	check(rumori == 0, "%d avvisi: nessun rumore della nave dalla luce all'uscita (%d)" % [quante, rumori])
	check(forti == 0, "nel silenzio il fondo tace sempre entro 0,2 s (%d fotogrammi forti)" % forti)
	check(parlato > quante / 2, "fra un avviso e l'altro la nave parla ancora (%d)" % parlato)
	a.queue_free()
	await _passi(180)
	check(absf(_fondo() - base) < 0.1, "alla fine il volume torna quello di prima (%.1f dB)" % (_fondo() - base))

	print("Prima del blackout")
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	Regista.attivo = true
	Regista._metti(Regista.Stato.ATTESA)
	Regista._nave()
	var prima := _conta()
	_spingi()
	await _passi(10)
	check(_conta() > prima, "in attesa la nave parla lo stesso")
	Regista.attivo = false
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)


## Tutti i rumori a caso della nave sono dovuti adesso.
func _spingi() -> void:
	for k in Audio._prossimo_evento.keys():
		Audio._prossimo_evento[k] = 0.0


func _fondo() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Ambiente"))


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
