extends Node
## La pausa in cui l'acqua sale (build di stupore, interfaccia 2): si apre e si riprende (pulsante, Esc, Start), lei viene
## solo dopo il blackout e ai tempi scritti, un tasto la fa arretrare di un gradino, «Rimani» una volta per partita e con la
## stessa funzione, niente male al giocatore, «Pausa tranquilla» senza di lei, e la domanda prima di uscire.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_pausa_vetro.gd

var _ok := 0
var _ko := 0
var _p: Pausa


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		print("  KO    ", cosa)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _premi(k: Key) -> void:
	for giu in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = giu
		Input.parse_input_event(e)
		await _frames(2)


func _run() -> void:
	Grafica.salva_su_disco = false
	GameState.save_to_disk = false
	await _frames(3)
	_p = Game.get_node(^"PauseOverlay") as Pausa
	var morti := [0]
	GameState.player_died.connect(func(_c): morti[0] += 1)

	print("Si apre e si riprende")
	await _premi(KEY_ESCAPE)
	check(get_tree().paused and _p.visible, "Esc mette in pausa")
	await _frames(30)
	check(float(_p.get(&"_livello")) >= 1.0, "in mezzo secondo l'acqua ha coperto lo schermo")
	check(_p.voce(&"riprendi").has_focus(), "il fuoco è su Riprendi")
	_p.voce(&"riprendi").pressed.emit()
	await _frames(4)
	check(get_tree().paused, "mentre l'acqua cala il gioco è ancora fermo")
	await _frames(24)
	check(not get_tree().paused and not _p.visible, "a schermo libero riparte")
	await _frames(130)
	check(not (_p.get_node(^"Acqua") as CanvasLayer).visible, "dopo le gocce non resta niente da disegnare")
	Game.set_paused(true)
	await _frames(2)
	Game.set_paused(false)
	check(not get_tree().paused and not _p.visible, "chi toglie la pausa da codice la toglie subito")

	print("Prima del blackout è sola acqua")
	Game.set_paused(true)
	_p.velocita = 20.0
	await _frames(300)
	check(_p.gradino == 0, "dopo cento secondi lei non è venuta")
	Game.set_paused(false)

	print("Dopo il blackout viene lei")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	_p.velocita = 1.0
	Game.set_paused(true)
	await _frames(25)
	for x in [[12.0, 1], [25.0, 2], [45.0, 3]]:
		_p.fermo = float(x[0]) - 0.1
		check(_p.gradino == int(x[1]) - 1, "a %.0f secondi meno un attimo non ancora" % x[0])
		await _frames(10)
		check(_p.gradino == int(x[1]), "a %.0f secondi il gradino %d" % x)
	_p.velocita = 8.0
	await _frames(100)
	check(float(_p.get(&"_occhio")) > 0.95, "l'occhio è contro il vetro")
	_p.velocita = 1.0
	await _premi(KEY_DOWN)
	check(_p.gradino == 2 and _p.fermo < 45.0, "un tasto la fa arretrare di un gradino")
	check(float(_p.get(&"_occhio")) > 0.8, "ma piano, non di colpo")
	_p.voce(&"riprendi").grab_focus()
	_p.fermo = 74.9
	await _frames(100)
	check(_p.gradino == 4 and _p.voce(&"riprendi").text == "RIMANI", "al settantacinquesimo «Rimani» (%s)" % _p.voce(&"riprendi").text)
	check(_p.voce(&"riprendi").accessibility_name == "Riprendi", "per chi ascolta lo schermo resta Riprendi")
	_p.voce(&"riprendi").pressed.emit()
	await _frames(30)
	check(not get_tree().paused, "e «Rimani» riprende il gioco")
	Game.set_paused(true)
	await _frames(25)
	_p.fermo = 74.9
	await _frames(100)
	check(_p.gradino == 4 and _p.voce(&"riprendi").text == "RIPRENDI", "una volta sola per partita")
	Game.set_paused(false)
	check(Pausa.mescola_parola("RESUME", "REMAIN", 0.5) == "REMUME" and Pausa.mescola_parola("RESUME", "REMAIN", 1.0) == "REMAIN", "in inglese Remain, una lettera alla volta")

	print("Pausa tranquilla")
	Pausa.tranquilla = true
	Game.set_paused(true)
	await _frames(25)
	_p.fermo = 80.0
	await _frames(10)
	check(_p.gradino == 0, "solo l'acqua")
	Pausa.tranquilla = false
	Game.set_paused(false)
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)

	print("Il resto")
	check(Game.da_quanto(40.0) == "Hai salvato 40 secondi fa." and Game.da_quanto(600.0) == "Hai salvato 10 minuti fa.", "dice da quanto hai salvato")
	Tasti.nota(_joy())
	Input.joy_connection_changed.emit(0, false)
	await _frames(2)
	check(not get_tree().paused, "senza un giocatore in scena un joypad staccato non mette in pausa")
	check(morti[0] == 0, "in pausa non è morto nessuno")
	Interfaccia.memoria = {"rimani": true}
	var i := Game.get_node(^"Interfaccia")
	var d: Dictionary = i.call(&"save_state")
	Interfaccia.memoria = {"gesto": 2}
	i.call(&"load_state", d)
	check(Interfaccia.memoria == {"gesto": 2, "rimani": true}, "una ripartenza non fa dimenticare")
	GameState.reset_progress()
	check(Interfaccia.memoria.is_empty(), "una partita nuova sì")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)


func _joy() -> InputEvent:
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_A
	b.pressed = true
	return b
