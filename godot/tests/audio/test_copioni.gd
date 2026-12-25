extends Node
## I momenti chiave: ogni copione di copioni.json usa suoni, quadri e bus che ci sono, è in ordine, e ogni riga parte al suo
## istante (entro un fotogramma, a 60 al secondo); da metà valgono i quadri e non i suoni passati; la sigla muore al posto del do.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/audio/test_copioni.gd
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, m: String) -> void:
	_ok += int(c)
	_ko += int(not c)
	print("  ok  " if c else "  FALLITO ", m)


func _run() -> void:
	Audio.salva_su_disco = false
	var c: Node = Audio.copioni
	for nome: String in c.dati:
		var t := -1.0
		var bene := true
		for r: Dictionary in c.dati[nome]:
			bene = bene and float(r["t"]) >= t
			t = float(r["t"])
			if r["fai"] == "suona":
				bene = bene and Audio.Catalogo.SUONI.has(StringName(r["nome"]))
			if r["fai"] == "quadro":
				bene = bene and Audio.missaggio.dati["quadri"].has(r["nome"])
			if r.has("bus"):
				bene = bene and AudioServer.get_bus_index(StringName(r["bus"])) > 0
			if not bene:
				print("    ", nome, " ", r)
				break
		check(bene, "copione %s: suoni e quadri ci sono, in ordine (%.1f s)" % [nome, t])
	for f in Audio.missaggio.dati["base"]:
		check(AudioServer.get_bus_index(StringName(f)) > 0, "bus %s" % f)
	await get_tree().process_frame

	print("Gli istanti")
	var orologio := [0.0]
	var peggio := [0.0]
	var viste := [0]
	c.istante.connect(func(_n, _cosa, t: float) -> void:
		viste[0] += 1
		peggio[0] = maxf(peggio[0], absf(orologio[0] - t)))
	Audio.copione(&"pompe", {"altoparlanti": [Vector3(0, 2, -4), Vector3(0, 2, -14)], "vasca": Vector3(0, 0, 3)})
	while c.in_corso.has(&"pompe"):
		await get_tree().process_frame
		orologio[0] += 1.0 / 60.0
	check(viste[0] == (c.dati["pompe"] as Array).size(), "tutte le righe (%d)" % viste[0])
	check(peggio[0] <= 0.034, "ognuna al suo istante (%.0f ms al peggio)" % (peggio[0] * 1000.0))
	check(Audio.conteggio.get(&"lei_settima_sbagliata", 0) == 1, "e lei ci prova, mezzo tono sopra")
	check(not Audio.missaggio.ha_quadro(&"festa"), "la festa è finita")
	check(c._scafo.size() == 3 and c._scafo[1].tono > c._scafo[0].tono, "lo scafo resta appeso su sol si re")
	Audio.copione(&"show_do", {}, 3.0)
	await get_tree().create_timer(3.5, true).timeout
	check(is_equal_approx(c._scafo[1].tono, Audio.Spartito.tono(48, 43)) and Audio.conteggio.get(&"nota_campana", 0) == 0,
			"nello show il si sale al do (da metà: i suoni passati no)")
	check(Audio.Spartito.settima(get_tree()) == 85, "la settima è un do diesis")
	Audio.Spartito.trova(get_tree())
	check(Audio.Spartito.settima(get_tree()) == 84, "finché non la suoni tu: poi è un do")

	print("I viaggi")
	var p: Node3D = Audio.viaggia(&"colpi_tubo", PackedVector3Array([Vector3.ZERO, Vector3(4, 0, 0), Vector3(4, 0, 4)]), 6.0)
	for i in 60:
		await get_tree().process_frame
	check(p.global_position.distance_to(Vector3(4, 0, 2)) < 0.3, "il rumore corre nel tubo (%s)" % p.global_position)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Audio.ferma_tutto()
	get_tree().quit(1 if _ko else 0)
