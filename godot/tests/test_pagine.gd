extends Node
## Riparti da qui e il salvataggio di riserva (interfaccia, punto 11): una pagina per zona, la prima di ogni partita; l'album è
## l'unione delle partite; un salvataggio rotto si riprende dalla copia. I file veri di chi gioca non si toccano.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/test_pagine.gd

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _istantanea(ordine: int, punto: String, polaroid: Array) -> Dictionary:
	return {"version": GameState.SAVE_VERSION, "scene": "res://tests/scene/prova_vuota.tscn", "checkpoint": punto, "order": ordine,
		"player": {"position": [1.0, 0.0, 2.0], "yaw": 0.5, "inventory": {}, "water": 3.0}, "objects": {}, "removed": [],
		"collectibles": {"polaroid": polaroid}, "luci": 2, "time": 1000.0}


func _pulisci(c: String) -> void:
	for f in DirAccess.get_files_at(c):
		DirAccess.remove_absolute(c + f)


func _run() -> void:
	Game.pause_on_focus_loss = false
	Pagine.cartella = "user://prova_pagine/"
	_pulisci(Pagine.cartella)
	Traguardi.attivi = false
	var salva := GameState.save_to_disk
	GameState.save_to_disk = true

	print("Le pagine")
	check(Pagine.elenco().is_empty() and not Pagine.finito(), "all'inizio niente")
	check(Pagine.zona_di(-100) == &"interni" and Pagine.zona_di(110) == &"fiume" and Pagine.zona_di(148) == &"pozze" and Pagine.zona_di(610) == &"tunnel"
			and Pagine.zona_di(-1000) == &"", "ogni ordine ha la sua zona")
	Interfaccia.memoria["partita"] = "a"
	check(not Pagine.segna(_istantanea(-1000, "inizio", [])), "l'inizio non è una pagina")
	check(Pagine.segna(_istantanea(100, "Fiume/1", ["p01"])), "il primo salvataggio del fiume è la sua pagina")
	check(not Pagine.segna(_istantanea(110, "Fiume/2", ["p01"])), "il secondo no")
	check(Pagine.segna(_istantanea(145, "Pozze/1", ["p01", "p02"])), "le pozze hanno la loro")
	check(Pagine.elenco() == [&"fiume", &"pozze"], "in ordine di storia %s" % [Pagine.elenco()])
	Interfaccia.memoria["partita"] = "b"
	check(Pagine.segna(_istantanea(110, "Fiume/2", ["p05"])), "una partita nuova riscrive la pagina")
	check(int(Pagine.ripresa(&"fiume")["order"]) == 110, "e si riparte da quella nuova")

	print("L'album di tutte le partite")
	GameState.reset_progress()
	for p in ["p01", "p03"]:
		GameState.collect(&"polaroid", StringName(p))
	GameState.reset_progress()
	GameState.collect(&"polaroid", &"p07")
	check(Pagine.album() == ["p01", "p03", "p07"], "l'unione di due partite %s" % [Pagine.album()])
	var r: Array = Pagine.ripresa(&"pozze")["collectibles"]["polaroid"]
	check(r == ["p01", "p02", "p03", "p07"], "ripartendo le Polaroid trovate ci sono tutte %s" % [r])
	check(Pagine.segna_fine() == 1 and Pagine.finito() and Pagine.segna_fine() == 2, "le fini si contano")
	check(Pagine.album().size() == 3, "e l'album resta")
	var prova := _istantanea(200, "Torre/1", [])
	prova["partenza_prova"] = "torre"
	check(not Pagine.segna(prova), "le partenze di prova non scrivono pagine")
	var f := FileAccess.open(Pagine.cartella + "pozze.json", FileAccess.WRITE)
	f.store_string("{rotto")
	f.close()
	check(Pagine.elenco() == [&"fiume"], "una pagina rotta non si vede")

	print("La schermata")
	var album := (load("res://scenes/ui/album_polaroid.tscn") as PackedScene).instantiate()
	add_child(album)
	for i in 3:
		await get_tree().process_frame
	var b := album.find_child("RipartiDaQui", true, false) as Button
	check(b != null, "a capitolo finito, nell'album c'è «Riparti da qui»")
	if b:
		b.pressed.emit()
		for i in 3:
			await get_tree().process_frame
		var s := get_tree().root.find_children("*", "SchermataPagine", true, false)
		check(s.size() == 1 and (s[0] as SchermataPagine).pagine().size() == 1 and get_viewport().gui_get_focus_owner() == (s[0] as SchermataPagine).pagine()[0],
				"le pagine, col fuoco sulla prima")
		(s[0] as SchermataPagine).pagine()[0].pressed.emit()
		await get_tree().process_frame
		var d := (s[0] as Node).get(&"_domanda") as CanvasLayer
		check(d != null and get_viewport().gui_get_focus_owner() == d.get(&"voce_no"), "prima si chiede, col fuoco su No")
		(s[0] as SchermataPagine).chiudi()
	album.queue_free()
	await get_tree().process_frame

	print("Il salvataggio di riserva")
	var c_vera := FileAccess.get_file_as_bytes(GameState.SAVE_PATH) if FileAccess.file_exists(GameState.SAVE_PATH) else PackedByteArray()
	var r_vera := FileAccess.get_file_as_bytes(GameState.RISERVA) if FileAccess.file_exists(GameState.RISERVA) else PackedByteArray()
	for p in [GameState.SAVE_PATH, GameState.RISERVA, GameState.SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	GameState.snapshot = _istantanea(10, "Sala/1", [])
	GameState._write_disk()
	check(not FileAccess.file_exists(GameState.RISERVA), "un salvataggio solo: niente riserva")
	GameState.snapshot = _istantanea(20, "Sala/2", [])
	GameState._write_disk()
	GameState._write_disk()
	f = FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	f.store_string("{\"version\": 2, \"sce")
	f.close()
	var d2 := GameState.salvataggio()
	check(String(d2.get("checkpoint", "")) == "Sala/1" and d2.has("di_riserva"), "rotto l'ultimo, si riprende da quello prima (%s)" % d2.get("checkpoint", ""))
	DirAccess.remove_absolute(GameState.SAVE_PATH)
	check(GameState.salvataggio().is_empty(), "senza salvataggio la riserva da sola non fa una partita")
	for x in [[GameState.SAVE_PATH, c_vera], [GameState.RISERVA, r_vera]]:
		if FileAccess.file_exists(x[0]):
			DirAccess.remove_absolute(x[0])
		if not (x[1] as PackedByteArray).is_empty():
			var o := FileAccess.open(x[0], FileAccess.WRITE)
			o.store_buffer(x[1])
			o.close()
	GameState.reset_progress()
	GameState.save_to_disk = salva
	_pulisci(Pagine.cartella)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
