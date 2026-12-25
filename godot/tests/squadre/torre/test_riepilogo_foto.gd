extends Node
## CI: {"nome": "Torre: le tre foto del riepilogo, ieri, stanotte e una nera (0.8.1)"}
## La foto nera finita, quella del flash e una mai scattata. Chi ha saltato il flash trova il posto vuoto coi suoi angolini. Nessuna
## scritta in più. Con SCATTO=<cartella> salva le due pagine (col display).

var _ko := 0


func ok(c: bool, cosa: String) -> void:
	print("  ok    " if c else "  FALLITO ", cosa)
	if not c:
		_ko += 1


func _ready() -> void:
	get_tree().current_scene = self
	GameState.tempo_gioco = 6432.0
	GameState.morti_totali = 5
	var aveva := Interfaccia.memoria.duplicate()
	Interfaccia.memoria.erase("foto_scivoli")
	var r := RiepilogoCapitolo.mostra(self)
	await _aspetta(8.0)
	_pagina(r, false)
	await _scatta("vuoto")
	r.free()
	var file := FotoSpeciali.CARTELLA + "scivoli.jpg"
	var prima := FileAccess.get_file_as_bytes(file) if FileAccess.file_exists(file) else PackedByteArray()
	var carta := Image.load_from_file(OS.get_environment("CARTA")) if OS.has_environment("CARTA") else Image.create(1024, 1245, false, Image.FORMAT_RGB8)
	FotoSpeciali.tieni(&"scivoli", carta)
	r = RiepilogoCapitolo.mostra(self)
	await _aspetta(8.0)
	_pagina(r, true)
	await _scatta("tre")
	r.free()
	# (la stampa di chi gioca su questo computer torna com'era)
	if prima.is_empty():
		DirAccess.remove_absolute(file)
	else:
		FileAccess.open(file, FileAccess.WRITE).store_buffer(prima)
	Interfaccia.memoria = aveva
	print("RISULTATO: ", "tutto a posto" if _ko == 0 else "%d falliti" % _ko)
	get_tree().quit(1 if _ko > 0 else 0)


func _pagina(r: RiepilogoCapitolo, flash: bool) -> void:
	var cosa := "col flash" if flash else "senza il flash"
	ok(r.posti.size() == 3 and r.posti.all(func(p): return p.has_node(^"Angolini") and p.modulate.a > 0.99), "%s: tre posti con gli angolini" % cosa)
	ok(r.posti[0].has_node(^"Foto") and r.posti[2].has_node(^"Foto"), "%s: ieri e la nera ci sono" % cosa)
	ok(r.posti[1].has_node(^"Foto") == flash, "%s: il posto di stanotte %s" % [cosa, "ha la foto" if flash else "è vuoto"])
	var quanto := func(i: int) -> float: return ((r.posti[i].get_node(^"Foto").get_child(0) as TextureRect).material as ShaderMaterial).get_shader_parameter(&"sviluppo")
	ok(quanto.call(0) == 1.0 and quanto.call(2) == 0.0, "%s: ieri è finita, l'altra non è mai stata scattata" % cosa)
	ok(r.posti.all(func(p): return p.find_children("*", "Label", true, false).is_empty()), "%s: niente scritte sulle foto" % cosa)
	ok(r.righe.size() == 4 and r.pronto_al_tasto(), "%s: le quattro righe di sempre" % cosa)
	var destra := r.righe.map(func(l: Label): return l.get_global_rect().end.x).max() as float
	var schermo := get_viewport().get_visible_rect()
	for p in r.posti:
		var q := (p as Control).get_global_transform() * Rect2(Vector2.ZERO, p.size)
		ok(schermo.encloses(q) and q.position.x > destra + 12.0, "%s: %s sta nello schermo e non copre le righe" % [cosa, p.name])


func _aspetta(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _scatta(nome: String) -> void:
	if not OS.has_environment("SCATTO"):
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/riepilogo_%s.png" % [OS.get_environment("SCATTO"), nome])
