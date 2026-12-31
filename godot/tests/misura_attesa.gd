extends Node
## Quanto si aspetta: dall'avvio del programma al titolo che si vede, e da «Nuova partita» (lo spot saltato appena parte) al primo fotogramma
## in cui si vede il gioco. Per ogni tratto anche il fotogramma più lungo e il nero più lungo. Lanciato in due versioni del gioco, sulla
## stessa macchina, dà numeri da mettere accanto.
## Uso: godot [--headless] --path godot --script res://tests/run.gd -- res://tests/misura_attesa.gd [cartella] [preset]
##   (senza --fixed-fps: i tempi sono quelli veri)

const TITOLO := "res://scenes/ui/menu_principale.tscn"
const SALA := "res://scenes/sala_principale.tscn"
const LIMITE_MS := 1500000
## Quello che serve solo al titolo: da «Nuova partita» in poi non deve restare in memoria.
const SOLO_TITOLO: Array[String] = ["res://assets/menu/medusa_titolo.glb", "res://assets/menu/medusa_titolo_capelli.tres", "res://assets/menu/medusa_titolo_ruvidezza.jpg"]

var _prima := 0
var _peggiore := 0
var _nero := 0
var _nero_max := 0


func _ready() -> void:
	_run.call_deferred()


## Un fotogramma, contando quanto dura e da quanto lo schermo è nero.
func _fotogramma() -> void:
	await get_tree().process_frame
	var ora := Time.get_ticks_msec()
	var dt := ora - _prima
	_prima = ora
	_peggiore = maxi(_peggiore, dt)
	var davanti := get_tree().root.get_node_or_null(^"SogliaCaricamento") as CanvasLayer
	var nero := Dissolvenza.presente(get_tree()) and Dissolvenza.di(get_tree()).opacita() > 0.98 \
			and (davanti == null or davanti.get_child_count() == 0 or not (davanti.get_child(0) as Control).visible)
	_nero = _nero + dt if nero else 0
	_nero_max = maxi(_nero_max, _nero)


func _fino_a(cosa: String, vero: Callable, da: int) -> int:
	_peggiore = 0
	_nero_max = 0
	var t := Time.get_ticks_msec()
	while not vero.call() and Time.get_ticks_msec() - t < LIMITE_MS:
		await _fotogramma()
	var ora := Time.get_ticks_msec()
	print("MISURA %-34s %7d ms (da qui %7d) fotogramma più lungo %6d, nero di fila %6d%s" % [cosa, ora - da, ora - t, _peggiore, _nero_max,
			"" if vero.call() else "  NON ARRIVATO"])
	return ora


## Che cosa del titolo è ancora in memoria, e quanta memoria video è occupata (col renderer vero).
func _memoria(quando: String) -> void:
	var ci_sono := SOLO_TITOLO.filter(func(p: String) -> bool: return ResourceLoader.has_cached(p))
	print("MEMORIA %-20s del titolo in memoria: %d su %d %s; texture %.0f MB, vertici %.0f MB" % [quando, ci_sono.size(), SOLO_TITOLO.size(),
			ci_sono.map(func(p: String) -> String: return p.get_file()), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1e6])


func _run() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	if a.size() > 1:
		Grafica.applica_preset(a[1])
	print("MISURA %-34s %7d ms" % ["il motore e i globali sono pronti", Time.get_ticks_msec()])
	_prima = Time.get_ticks_msec()
	get_tree().change_scene_to_file(TITOLO)
	var c_e := func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == TITOLO
	await _fino_a("il titolo c'è", c_e, 0)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		print("MISURA %-34s %7d ms" % ["il titolo, primo fotogramma", Time.get_ticks_msec()])
	await _fino_a("il titolo si vede tutto", func() -> bool: return Dissolvenza.schermo_libero(get_tree()), 0)
	_memoria("al titolo")
	var t0 := Time.get_ticks_msec()
	get_tree().current_scene.call(&"nuova_partita")
	await _fino_a("nuova partita: lo spot parte", func() -> bool: return _spot() != null, t0)
	_spot().call(&"_fine")
	await _fino_a("la schermata di caricamento", func() -> bool:
		var s := get_tree().current_scene
		return s != null and s.scene_file_path == "res://scenes/ui/caricamento.tscn", t0)
	_memoria("al caricamento")
	# (dentro la schermata: quando è pronto ognuno dei pezzi che aspetta, chi li ha)
	var c := get_tree().current_scene
	var visti := {}
	var chiesta: Variant = Game.get(&"_richiesto_ms")
	if chiesta is Dictionary and chiesta.has(SALA):
		print("MISURA %-34s %7d ms" % ["  la sala è stata chiesta", int(chiesta[SALA]) - t0])
	var pezzi := {
		"  la sala è letta": func() -> bool: return ResourceLoader.has_cached(SALA) or ResourceLoader.load_threaded_get_status(SALA) == ResourceLoader.THREAD_LOAD_LOADED,
		"  i suoi pezzi sono pronti": func() -> bool: return is_instance_valid(c) and is_instance_valid(c.get(&"_anticipo")) and bool(c.get(&"_anticipo").finito),
		"  gli shader sono pronti": func() -> bool: return is_instance_valid(c) and is_instance_valid(c.get(&"_riscaldamento")) and bool(c.get(&"_riscaldamento").concluso),
	}
	await _fino_a("la sala è entrata", func() -> bool:
		for nome: String in pezzi:
			if not visti.has(nome) and pezzi[nome].call():
				visti[nome] = true
				print("MISURA %-34s %7d ms" % [nome, Time.get_ticks_msec() - t0])
		var s := get_tree().current_scene
		return s != null and s.scene_file_path == SALA and is_instance_valid(GameState.player), t0)
	await _fino_a("il gioco si comincia a vedere", func() -> bool:
		return Dissolvenza.presente(get_tree()) == false or Dissolvenza.di(get_tree()).opacita() < 0.98 and get_tree().root.get_node_or_null(^"SogliaCaricamento") == null, t0)
	await _fino_a("il gioco si vede tutto", func() -> bool: return Dissolvenza.schermo_libero(get_tree()), t0)
	if a.size() > 0 and a[0] != "" and DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(a[0])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[0].path_join("primo_fotogramma.jpg"), 0.9)
	_memoria("nel gioco")
	print("MISURA: finito")
	Game.esci(0)


func _spot() -> Node:
	for n in get_tree().root.get_children():
		if n is LettoreSpot and not n.is_queued_for_deletion():
			return n
	return null
