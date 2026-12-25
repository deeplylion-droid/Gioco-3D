extends Node
## La foto ricordo: inventa partite e stampa le foto, da guardare. La faccia del giocatore non si vede mai.
## Uso (con lo schermo finto): ... --script res://tests/run.gd -- res://tests/serpentone/test_foto_ricordo.gd <cartella> [quante]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var f := FotoRicordo.new()
	add_child(f)
	for i in int(a[2]) if a.size() > 2 else 2:
		f.dati = {"sguardo": rng.randf_range(-60, 60) if i > 0 else 12.0, "su": rng.randf_range(-15, 20), "parete": rng.randf_range(-0.7, 0.7) if i > 0 else 0.25,
				"acqua": rng.randf(), "colore": Color(0.35, 0.75, 0.95) if i % 3 < 2 else Color(1.0, 0.35, 0.6), "corda": 22.0, "seme": rng.randi() % 1000}
		var im := await f.scatta()
		if im == null:
			print("  FALLITO nessuna foto")
			continue
		im.save_png("%s/foto_%02d.png" % [a[1], i])
		print("scatto %d ms foto %d %s" % [Time.get_ticks_msec(), i, f.dati])
	get_tree().quit()
