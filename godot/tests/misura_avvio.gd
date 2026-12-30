extends Node
## Dove passa il tempo da «Nuova partita» al primo passo. Due modi:
##   gioco (di serie): la schermata di caricamento vera, poi la sala; scrive quando finiscono il thread, gli shader, la creazione
##     della sala, e ogni fotogramma sopra 100 ms con quello che è successo intanto;
##   pezzi: la sala si carica qui un file alla volta (quanto costa ognuno), poi si crea e si mette in scena, col tempo del _ready di
##     ogni figlio e di ogni script sotto quelli lunghi.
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
	_righe.append("%8.2f s  %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, s])
	print(_righe[-1])


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1] if a.size() > 1 else "user://"
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	await get_tree().process_frame
	_t0 = Time.get_ticks_msec()
	if a.size() > 2 and a[2] == "pezzi":
		await _pezzi()
	else:
		await _gioco()
	DirAccess.make_dir_recursive_absolute(cartella)
	var f := FileAccess.open(cartella.path_join("avvio.txt"), FileAccess.WRITE)
	f.store_string("\n".join(_righe) + "\n")
	f.close()
	if DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join("primo_passo.jpg"), 0.9)
	Game.esci()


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
	var lunghi := 0
	var peggiore := 0.0
	var dopo := 0
	_prima = Time.get_ticks_usec()
	while Time.get_ticks_msec() - _t0 < 1500000:
		await get_tree().process_frame
		var ora := Time.get_ticks_usec()
		var ms := (ora - _prima) / 1000.0
		_prima = ora
		var scena := get_tree().current_scene
		var dove := "caricamento"
		if not fatto.has("thread") and is_instance_valid(schermata) and float(schermata.get(&"_vero_sala")) >= 1.0:
			fatto["thread"] = true
			_dici("la sala è caricata dal thread")
		if not fatto.has("shader") and is_instance_valid(risc) and bool(risc.get(&"concluso")):
			fatto["shader"] = true
			_dici("shader delle zone preparati")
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
			if fatto.has("passo") and dopo >= int(fatto["passo"]) + 60:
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
