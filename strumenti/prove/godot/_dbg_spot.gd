extends Node
## Locale: dal titolo vero allo spot col renderer vero; i fotogrammi più lunghi, e quando.
const TITOLO := "res://scenes/ui/menu_principale.tscn"
var t0 := 0


func _ready() -> void:
	_run.call_deferred()


func _spot() -> Node:
	for n in get_tree().root.get_children():
		if n is LettoreSpot and not n.is_queued_for_deletion():
			return n
	return null


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	OcchioVuoto.acceso = OS.get_environment("OCCHIO") != "0"
	Grafica.applica_preset("alto")
	get_tree().change_scene_to_file(TITOLO)
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != TITOLO:
		await get_tree().process_frame
	var i0 := Time.get_ticks_msec()
	var fr := 0
	while Time.get_ticks_msec() - i0 < 4000 or fr < 12:
		await get_tree().process_frame
		fr += 1
	print("RISULTATO titolo: %d fotogrammi in %.1f s" % [fr, (Time.get_ticks_msec() - i0) / 1000.0])
	get_tree().current_scene.call(&"_avvia_nuova_partita")
	t0 = Time.get_ticks_msec()
	var prima := Time.get_ticks_usec()
	var spot_da := -1
	var occhio_da := -1
	var lunghi := []
	while Time.get_ticks_msec() - t0 < 32000:
		await get_tree().process_frame
		var ora := Time.get_ticks_usec()
		var ms := (ora - prima) / 1000.0
		prima = ora
		var t := (Time.get_ticks_msec() - t0) / 1000.0
		var s := _spot()
		if s and spot_da < 0:
			spot_da = Time.get_ticks_msec()
			print("RISULTATO spot a %.2f s" % t)
		if occhio_da < 0 and get_tree().root.get_node_or_null(^"OcchioVuoto"):
			occhio_da = Time.get_ticks_msec()
			print("RISULTATO occhio a %.2f s" % t)
		lunghi.append([ms, t])
		if spot_da > 0 and Time.get_ticks_msec() - spot_da > 2500:
			break
	var dopo := lunghi.filter(func(x): return spot_da > 0 and x[1] * 1000.0 + t0 > spot_da)
	lunghi.sort_custom(func(a, b): return a[0] > b[0])
	dopo.sort_custom(func(a, b): return a[0] > b[0])
	print("RISULTATO occhio %s; i più lunghi: %s" % [OcchioVuoto.acceso, ", ".join(lunghi.slice(0, 8).map(func(x): return "%.0f ms a %.2f" % x))])
	print("RISULTATO nello spot %d fotogrammi, mediana %.0f ms; i più lunghi: %s" % [dopo.size(), dopo[dopo.size() / 2][0] if dopo else 0.0, ", ".join(dopo.slice(0, 6).map(func(x): return "%.0f ms a %.2f" % x))])
	# DOPO LO SPOT: i primi fotogrammi della schermata di caricamento, e quando se ne va il velo
	_spot().call(&"_fine")
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != "res://scenes/ui/caricamento.tscn":
		await get_tree().process_frame
	var c0 := Time.get_ticks_msec()
	var u := Time.get_ticks_usec()
	var righe := []
	var libero := -1.0
	while Time.get_ticks_msec() - c0 < 12000:
		await get_tree().process_frame
		var ora := Time.get_ticks_usec()
		righe.append("%.0f" % ((ora - u) / 1000.0))
		u = ora
		if libero < 0.0 and Dissolvenza.schermo_libero(get_tree()):
			libero = (Time.get_ticks_msec() - c0) / 1000.0
	print("RISULTATO caricamento: velo via a %.2f s; fotogrammi (ms): %s" % [libero, " ".join(righe.slice(0, 40))])
	Game.esci(0)
