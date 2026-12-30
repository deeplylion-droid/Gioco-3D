extends Node
## Dove passa il tempo da «Nuova partita» al primo passo. Tre modi:
##   gioco (di serie): la schermata di caricamento vera, poi la sala; scrive quando finiscono il thread, gli shader, la creazione
##     della sala, e ogni fotogramma sopra 100 ms con quello che è successo intanto;
##   pezzi: la sala si carica qui un file alla volta (quanto costa ognuno), poi si crea e si mette in scena, col tempo del _ready di
##     ogni figlio e di ogni script sotto quelli lunghi.
##   menu: dal lancio allo spot e al menu;
##   titolo: come gioco, ma con la sala che si è già caricata mentre si guardava il titolo (PrecaricaSala), e 8 secondi di spot.
## Con «60» in fondo i fotogrammi vanno a 60 al secondo, come su un monitor vero (senza schermo volano, e i lavori divisi a pezzi sembrano brevi).
## Uso: senza schermo con prova.sh, o col renderer vero in una riga di tools/ci/scatti.txt:
##   avvio || misura_avvio.gd | {} gioco        avvio-pezzi || misura_avvio.gd | {} pezzi
## Il tempo del renderer software non vale per una scheda vera: valgono il disco, i conti e i _ready. Scrive <cartella>/avvio.txt.

const SALA := "res://scenes/sala_principale.tscn"

var cartella := ""
var _righe := PackedStringArray()
var _t0 := Time.get_ticks_msec()
var _prima := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _dici(s: String) -> void:
	var p := ""
	if DisplayServer.get_name() != "headless":
		# (col renderer software i secondi non valgono: valgono i fotogrammi e le pipeline)
		p = "  [f %d, pipeline %d+%d, che fermano %d]" % [Engine.get_process_frames(), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH),
				Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)]
	_righe.append("%8.2f s  %s%s" % [(Time.get_ticks_msec() - _t0) / 1000.0, s, p])
	print(_righe[-1])


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1] if a.size() > 1 else "user://"
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	if a.has("60"):
		Engine.max_fps = 60      # (senza schermo i fotogrammi volano: così i lavori divisi a pezzi durano quanto su un monitor a 60 Hz)
	var accensione := Time.get_ticks_msec()
	await get_tree().process_frame
	_t0 = Time.get_ticks_msec()
	_dici("il motore e gli autoload erano pronti %d ms dopo il lancio" % accensione)
	if a.size() > 2 and a[2] == "pezzi":
		await _pezzi()
	elif a.size() > 2 and a[2] == "menu":
		for scena: String in [ProjectSettings.get_setting("application/run/main_scene"), "res://scenes/ui/menu_principale.tscn"]:
			await _apri(scena)
	else:
		if a.size() > 2 and a[2] == "titolo":
			await _titolo()
		await _gioco()
	DirAccess.make_dir_recursive_absolute(cartella)
	var f := FileAccess.open(cartella.path_join("avvio.txt"), FileAccess.WRITE)
	f.store_string("\n".join(_righe) + "\n")
	f.close()
	if DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join("primo_passo.jpg"), 0.9)
	Game.esci()


## Apre [param scena] e dice quanto ci mette a mostrarsi, e i fermi dei primi due secondi.
func _apri(scena: String) -> void:
	var t := Time.get_ticks_usec()
	var ps := load(scena) as PackedScene
	_dici("%s: letta in %.0f ms" % [scena.get_file(), (Time.get_ticks_usec() - t) / 1000.0])
	t = Time.get_ticks_usec()
	get_tree().change_scene_to_packed(ps)
	await get_tree().process_frame
	await get_tree().process_frame
	_dici("%s: in scena dopo altri %.0f ms" % [scena.get_file(), (Time.get_ticks_usec() - t) / 1000.0])
	for i in 120:
		t = Time.get_ticks_usec()
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		if ms > 40.0:
			_dici("  fotogramma %d: %.0f ms" % [i, ms])


## Quello che succede mentre si guarda il titolo e poi lo spot.
func _titolo() -> void:
	var P: GDScript = load("res://scripts/ui/menu/precarica_sala.gd")
	P.set(&"anche_nelle_prove", true)
	P.call(&"comincia", get_tree(), 0.01)
	await get_tree().process_frame
	var p := get_tree().root.get_node(^"PrecaricaSala")
	var peggiore := 0.0
	while not p.call(&"pronta"):
		var t := Time.get_ticks_usec()
		var prima_c: Array = (p.get(&"chieste") as Array).duplicate()
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		peggiore = maxf(peggiore, ms)
		if ms > 40.0:
			_dici("  titolo, fotogramma di %.0f ms: in lettura %s, arrivati %s" % [ms, prima_c.slice(0, 5).map(func(r: String) -> String: return r.get_file()),
					prima_c.filter(func(r: String) -> bool: return not r in (p.get(&"chieste") as Array)).map(func(r: String) -> String: return r.get_file())])
	_dici("dal titolo sono già letti %d file (il fotogramma più lungo: %.0f ms)" % [p.call(&"quante_pronte"), peggiore])
	P.call(&"comincia", get_tree())
	var t1 := Time.get_ticks_usec()
	await p.call(&"a_schermo_nero")
	_dici("a schermo nero: %.0f ms" % ((Time.get_ticks_usec() - t1) / 1000.0))
	t1 = Time.get_ticks_usec()
	var prima := Time.get_ticks_usec()
	peggiore = 0.0
	while Time.get_ticks_usec() - t1 < 8000000 or not (p.get(&"_campioni") as Array).is_empty():
		await get_tree().process_frame
		peggiore = maxf(peggiore, (Time.get_ticks_usec() - prima) / 1000.0)
		prima = Time.get_ticks_usec()
	_dici("finito lo spot (il fotogramma più lungo: %.0f ms)" % peggiore)
	_t0 = Time.get_ticks_msec()


func _gioco() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/caricamento.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	var schermata := get_tree().current_scene
	var risc: Node = null
	for c in schermata.get_children():
		if c is RiscaldamentoShader:
			risc = c
	_dici("schermata di caricamento a schermo")
	var fatto := {}
	var tanti := 0
	var lunghi := 0
	var peggiore := 0.0
	var dopo := 0
	_prima = Time.get_ticks_usec()
	while Time.get_ticks_msec() - _t0 < 1500000:
		await get_tree().process_frame
		var ora := Time.get_ticks_usec()
		var ms := (ora - _prima) / 1000.0
		_prima = ora
		tanti += 1
		var scena := get_tree().current_scene
		var dove := "caricamento"
		var coda: Variant = load("res://scripts/game/coda_sala.gd").get(&"attiva") if ResourceLoader.exists("res://scripts/game/coda_sala.gd") else false
		if coda and not fatto.has("coda"):
			fatto["coda"] = true
			_dici("comincia a entrare la sala, a pezzi (fotogramma %d)" % tanti)
		if not coda and fatto.has("coda") and not fatto.has("entrata"):
			fatto["entrata"] = true
			_dici("la sala è entrata tutta (fotogramma %d)" % tanti)
		if not fatto.has("thread") and is_instance_valid(schermata) and float(schermata.get(&"_vero_sala")) >= 1.0:
			fatto["thread"] = true
			_dici("la sala è caricata dal thread")
		if not fatto.has("shader") and is_instance_valid(risc) and bool(risc.get(&"concluso")):
			fatto["shader"] = true
			_dici("shader delle zone preparati")
		var anticipo := get_tree().root.get_node_or_null(^"AnticipoSala")
		if anticipo and bool(anticipo.get(&"finito")) and not fatto.has("anticipo"):
			fatto["anticipo"] = true
			_dici("i conti della sala sono fatti (AnticipoSala)")
		if is_instance_valid(schermata) and float(schermata.get(&"avanzamento")) >= 1.0 and not fatto.has("barra"):
			fatto["barra"] = true
			_dici("la barra è in fondo")
		if scena and scena.scene_file_path == SALA:
			dove = "sala"
			if not fatto.has("sala"):
				fatto["sala"] = true
				_dici("la sala è in scena (il fotogramma del cambio: %.0f ms)" % ms)
			dopo += 1
			var p := GameState.player
			if p and is_instance_valid(p) and p.input_enabled and not fatto.has("passo"):
				fatto["passo"] = dopo
				_dici("il giocatore ha i comandi, %d fotogrammi dopo" % dopo)
			var libero: Variant = load("res://scripts/ui/menu/dissolvenza.gd") if ResourceLoader.exists("res://scripts/ui/menu/dissolvenza.gd") else null
			if libero and not fatto.has("libero") and fatto.has("passo") and bool((libero as GDScript).call(&"schermo_libero", get_tree())):
				fatto["libero"] = true
				_dici("lo schermo è libero (fotogramma %d)" % tanti)
			if fatto.has("passo") and dopo >= int(fatto["passo"]) + 240:
				break
		if ms > 100.0:
			lunghi += 1
			peggiore = maxf(peggiore, ms)
			if lunghi <= 80:
				_dici("  fermo di %.0f ms (%s, fotogramma %d)" % [ms, dove, dopo])
	_dici("fine: %d fotogrammi sopra 100 ms, il peggiore %.0f ms" % [lunghi, peggiore])


func _pezzi() -> void:
	var t := Time.get_ticks_usec()
	var tenuti := []
	var tempi := []
	for riga in ResourceLoader.get_dependencies(SALA):
		var p := riga.get_slice("::", 2) if riga.contains("::") else riga
		var t1 := Time.get_ticks_usec()
		tenuti.append(load(p))
		tempi.append([(Time.get_ticks_usec() - t1) / 1000.0, p])
	tempi.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	_dici("i file della sala, uno alla volta: %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	for q: Array in tempi.slice(0, 30):
		_dici("    %8.0f ms  %s" % q)
	t = Time.get_ticks_usec()
	var ps := load(SALA) as PackedScene
	_dici("la scena: %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	t = Time.get_ticks_usec()
	var s := ps.instantiate()
	_dici("instantiate: %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	# ogni nodo con uno script segna quando il suo _ready è finito: la differenza dal segno prima è il suo lavoro (e dei figli senza script)
	var segni := []
	for n in [s] + s.find_children("*", "", true, false):
		if n.get_script() or n.get_parent() == s:
			n.ready.connect(func() -> void: segni.append([Time.get_ticks_usec(), String(s.get_path_to(n)) if n != s else ".", n]))
	t = Time.get_ticks_usec()
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	_dici("in scena (_enter_tree e _ready di tutti): %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	var per := []
	var prima := t
	for g: Array in segni:
		per.append([(int(g[0]) - prima) / 1000.0, g[1]])
		prima = g[0]
	per.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for q: Array in per.slice(0, 40):
		_dici("    %8.0f ms  %s" % q)
	for i in 40:
		var t1 := Time.get_ticks_usec()
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t1) / 1000.0
		if ms > 30.0:
			_dici("  fotogramma %d: %.0f ms" % [i, ms])
