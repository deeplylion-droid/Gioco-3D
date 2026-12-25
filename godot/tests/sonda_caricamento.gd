extends Node
## Quanto si ferma il gioco dal «Nuova partita» al risveglio: titolo vero, vetro, spot (saltato), caricamento, sala. Stampa i fotogrammi lunghi
## e i momenti. Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/sonda_caricamento.gd [soglia_ms=60]

const TITOLO := "res://scenes/ui/menu_principale.tscn"
const CARICAMENTO := "res://scenes/ui/caricamento.tscn"
const SALA := "res://scenes/sala_principale.tscn"
var _soglia := 60.0
var _prima := 0
var _t0 := 0
var _dove := ""
var _somma := {}
var _lunghi := {}
var _n := {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("soglia_ms="):
			_soglia = float(a.trim_prefix("soglia_ms="))
	process_mode = Node.PROCESS_MODE_ALWAYS
	_t0 = Time.get_ticks_msec()
	_prima = Time.get_ticks_usec()
	_run.call_deferred()


func _process(_d: float) -> void:
	var ora := Time.get_ticks_usec()
	var ms := (ora - _prima) / 1000.0
	_prima = ora
	var s := get_tree().current_scene
	var qui := s.scene_file_path.get_file() if s else "(nessuna: la sala entra)"
	if qui != _dove:
		print("%7d ms  --- %s" % [Time.get_ticks_msec() - _t0, qui])
		_dove = qui
	_n[qui] = int(_n.get(qui, 0)) + 1
	if ms > _soglia:
		_somma[qui] = float(_somma.get(qui, 0.0)) + ms
		_lunghi[qui] = int(_lunghi.get(qui, 0)) + 1
		var r: RiscaldamentoShader = s.get(&"_riscaldamento") if s and &"_riscaldamento" in s else null
		var a: Node = get_tree().root.get_node_or_null(^"AnticipoSala")
		print("%7d ms  fotogramma di %.0f ms  %s" % [Time.get_ticks_msec() - _t0, ms, "riscaldamento %d/%d %s, anticipo %s, sala %.2f" % [r.fatti, r.totale, r.pezzo,
				a.get(&"finito") if a else "-", float(s.get(&"_vero_sala"))] if r else ""])


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	get_tree().change_scene_to_file(TITOLO)
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != TITOLO:
		await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame
	get_tree().current_scene.call(&"_avvia_nuova_partita")
	var spot: LettoreSpot = null
	while spot == null:
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			if n is LettoreSpot:
				spot = n
	print("%7d ms  --- spot" % (Time.get_ticks_msec() - _t0))
	await get_tree().create_timer(3.0).timeout
	spot.call(&"_fine")
	var t1 := Time.get_ticks_msec()
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != SALA:
		await get_tree().process_frame
		if Time.get_ticks_msec() - t1 > 240000:
			print("FERMO: la sala non arriva")
			break
	print("%7d ms  sala in scena, %.1f s dopo lo spot" % [Time.get_ticks_msec() - _t0, (Time.get_ticks_msec() - t1) / 1000.0])
	while not Dissolvenza.schermo_libero(get_tree()) and Time.get_ticks_msec() - t1 < 240000:
		await get_tree().process_frame
	print("%7d ms  si vede, %.1f s dopo lo spot" % [Time.get_ticks_msec() - _t0, (Time.get_ticks_msec() - t1) / 1000.0])
	for k in _n:
		print("  %s: %d fotogrammi, %d lunghi (%.1f s in tutto)" % [k, _n[k], _lunghi.get(k, 0), float(_somma.get(k, 0.0)) / 1000.0])
	Game.esci(0)
