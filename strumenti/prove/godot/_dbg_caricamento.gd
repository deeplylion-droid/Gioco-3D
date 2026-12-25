extends Node
## La schermata di caricamento vera, con la sala vera nel thread e il riscaldamento degli shader: quanto dura, quanto durano i
## fotogrammi, se la discesa va mai all'indietro o a scatti, e uno scatto ogni tanto. Si ferma prima di entrare nella sala (su
## llvmpipe non ci sta in memoria). Uso: con lo schermo finto: ... -- res://tests/prova_caricamento_vero.gd <cartella> [preset]


func _ready() -> void:
	_run.call_deferred()


func _memoria() -> float:
	# (un file di /proc dice di essere lungo zero: si legge una riga alla volta)
	var f := FileAccess.open("/proc/meminfo", FileAccess.READ)
	for i in 6:
		var r := f.get_line() if f else ""
		if r.begins_with("MemAvailable"):
			return float(r.split(":")[1].strip_edges().split(" ")[0]) / 1048576.0
	return 99.0


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var cartella: String = a[1] if a.size() > 1 else ""
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	GameState.save_to_disk = false
	Grafica.applica_preset(a[2] if a.size() > 2 and a[2] != "" else "alto")
	GameState.riprende = {}
	var c := (load("res://scenes/ui/caricamento.tscn") as PackedScene).instantiate()
	add_child(c)
	var schermo := cartella != "" and DisplayServer.get_name() != "headless"
	if schermo:
		DirAccess.make_dir_recursive_absolute(cartella)
	var d: Discesa = c.get(&"_discesa")
	print("RISULTATO discesa presente: ", d != null)
	var t0 := Time.get_ticks_msec()
	var prima := t0
	var tempi := PackedInt32Array()
	var salto := 0.0
	var indietro := 0
	var f := 0.0
	var prossimo := 0.0
	while d and not d.finita():
		await get_tree().process_frame
		var ora := Time.get_ticks_msec()
		tempi.append(ora - prima)
		prima = ora
		indietro += 1 if d.fondo < f else 0
		salto = maxf(salto, d.fondo - f)
		f = d.fondo
		if ora - t0 > prossimo:
			prossimo += 2000.0
			print("RISULTATO %5.1f s: vero %.2f (sala %.2f), fondo %.2f, %.1f GB liberi, pipeline canvas %d mesh %d superfici %d disegno %d spec %d" % [(ora - t0) / 1000.0, c.get(&"_vero"), c.get(&"_vero_sala"), f, _memoria(),
					Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE),
					Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)])
		if schermo and int(f * 8.0) > int((f - d._vel * 0.0) * 8.0) - 1 and not DirAccess.dir_exists_absolute(cartella + "/no") and not FileAccess.file_exists(cartella + "/vero_%d.jpg" % int(f * 8.0)):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(cartella + "/vero_%d.jpg" % int(f * 8.0), 0.9)
			prima = Time.get_ticks_msec()
		if _memoria() < 1.8:
			print("RISULTATO fermato: memoria quasi finita")
			break
		if ora - t0 > int(OS.get_environment("LIMITE_MS")):
			print("RISULTATO fermato a 75 s (llvmpipe disegna i materiali decine di volte più piano di una scheda vera)")
			break
		if int(c.get(&"fase")) != 0:
			break
	c.set_process(false)
	var ordinati := Array(tempi)
	ordinati.sort()
	print("RISULTATO finita in %.1f s, %d fotogrammi, mediana %d ms, 99%% %d ms, peggiore %d ms, sopra 100 ms: %d; all'indietro %d, passo più lungo %.3f" % [
			(Time.get_ticks_msec() - t0) / 1000.0, tempi.size(), ordinati[ordinati.size() / 2], ordinati[int(ordinati.size() * 0.99)], ordinati[-1],
			ordinati.filter(func(x): return x > 100).size(), indietro, salto])
	get_tree().quit()
