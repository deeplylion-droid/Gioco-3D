extends Node
## I salvataggi della 0.8 con le regole di prima, senza aprire la sala (con la sala: test_strada_080, che riparte da quattro di loro):
## 1. l'acqua di lei che avevi nella tanica o in una vasca è diventata acqua chiara, i colori degli enigmi restano;
## 2. quello che non è cambiato torna identico, e l'originale non si tocca;
## 3. lo zaino e il giocatore riprendono i loro dati senza le voci delle cose tolte.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/regole/test_salvataggi_08.gd

const CARTELLA := "res://tests/strada_080/"
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
		print("  ok   ", cosa)
	else:
		_ko += 1
		printerr("  FALLITO ", cosa)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	for n in [1, 2, 3, 4]:
		var d := JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + "dopo_%d.json" % n)) as Dictionary
		check(GameState.converti(d) == d, "dopo_%d torna com'era" % n)
	var s := JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + "dopo_3.json")) as Dictionary
	s["player"]["water_mix"] = {"lei": 0.6, "giallo": 0.2}
	s["player"]["water"] = 14.0
	s["objects"]["Piscina/Pozza"]["mix"] = {"lei": 1.0}
	var prima := s.duplicate(true)
	var c := GameState.converti(s)
	check(s == prima, "l'originale non cambia")
	check(c["player"]["water_mix"] == {"giallo": 0.2} and c["objects"]["Piscina/Pozza"]["mix"] == {}, "l'acqua di lei è acqua chiara (%s)" % [c["player"]["water_mix"]])
	check(c["objects"]["Gioco/EnigmaAcquari/AcquarioBlu"]["mix"] == {"blu": 1.0}, "gli acquari tengono il loro colore")
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(p)
	await get_tree().process_frame
	p.water_pack.set_equipped(true, false)
	p.water_pack.set_tank_amount(14.0)
	p.water_pack.set_water_mix(c["player"]["water_mix"])
	await get_tree().process_frame
	check(WaterMix.frazione(p.water_pack.water_mix, "giallo") == 0.2 and p.water_pack.water_mix.size() == 1, "e la tanica la mostra")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
