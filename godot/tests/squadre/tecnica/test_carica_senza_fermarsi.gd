extends Node
## Mentre i thread leggono la sala, il thread principale non legge niente da solo. Un load() di un file che un thread sta leggendo (o che ne
## usa uno) aspetta senza rispondere a nessuno; se quel thread ha bisogno del principale, il gioco resta fermo per sempre: successo il 31
## dicembre a chi premeva «Nuova partita» appena vedeva il titolo e saltava lo spot (docs/tecnico/thread/LEGGIMI.md, sesta regola).
## La strada vera, dal titolo alla sala, con una spia fra i lettori del motore; se il principale si ferma lo dice un thread di guardia.
## Con --campioni solo le funzioni dei campioni: i file che leggono devono stare tutti in RiscaldamentoShader.file_dei_campioni().

const TITOLO := "res://scenes/ui/menu_principale.tscn"
const SALA := "res://scenes/sala_principale.tscn"
const FERMO_S := 60
## Il cuore delle zone lontane ([ZoneLontane]): la sala non le nomina, né lei né chi lei nomina. Se una ci torna, prima di entrare si ricompila
## tutta, e l'attesa si allunga di secondi (31 dicembre: 85.000 righe invece di 34.000).
const LONTANI: Array[String] = ["res://scripts/game/sala_torre.gd", "res://scripts/game/sala_inseguimento.gd", "res://scripts/serpentone/serpentone.gd",
	"res://scripts/game/sala_sottomarino.gd", "res://scripts/risalita/fiume_gioco.gd", "res://scripts/risalita/infermeria_gioco.gd",
	"res://scripts/risalita/stanza_pozze.gd", "res://scripts/show_quinte/quinte_show.gd", "res://scripts/show/vasca_show.gd",
	"res://scripts/risalita/deposito/deposito_premi.gd", "res://scripts/risalita/deposito/montacarichi.gd"]
var _ok := 0
var _ko := 0
var _battito := 0
var _prima := 0
var _fermo_piu_lungo := 0
var _guardia := Thread.new()
var _smetti := false
var _spia := Spia.new()


## Segna i file che il principale legge da solo: il motore la interroga per ogni file, prima dei lettori veri.
class Spia extends ResourceFormatLoader:
	var letti := {}
	var script_nel_pool := {}
	var sempre := false
	var _m := Mutex.new()
	var _solo_domande := {}

	func _get_recognized_extensions() -> PackedStringArray:
		return PackedStringArray()

	func _handles_type(_type: StringName) -> bool:
		return false

	func _get_resource_type(_path: String) -> String:
		return ""

	func _recognize_path(path: String, _type: StringName) -> bool:
		if path.ends_with(".gd") and WorkerThreadPool.get_caller_task_id() != -1:
			_m.lock()
			script_nel_pool[path] = true
			_m.unlock()
			return false
		if OS.get_thread_caller_id() != OS.get_main_thread_id() or path.begins_with("res://.godot/") or not (sempre or Game.caricamenti_in_corso()):
			return false
		var s := get_stack()
		if s.size() < 2:
			return false
		# (anche chi chiede solo se un file c'è, o l'elenco di una cartella, passa di qui: non legge niente)
		var riga := "%s:%d" % [s[1]["source"], s[1]["line"]]
		if not _solo_domande.has(riga):
			var testo := FileAccess.get_file_as_string(s[1]["source"]).get_slice("\n", int(s[1]["line"]) - 1)
			_solo_domande[riga] = ["exists(", "list_directory(", "get_dependencies("].any(func(q: String) -> bool: return testo.contains(q))
		if not _solo_domande[riga]:
			letti[path] = " < ".join(s.slice(1, 4).map(func(r: Dictionary) -> String: return "%s:%d" % [String(r["source"]).get_file(), r["line"]]))
		return false


func _ready() -> void:
	_guardia.start(func() -> void:
		var visto := -1
		var da := Time.get_ticks_msec()
		while not _smetti:
			OS.delay_msec(500)
			if _battito != visto:
				visto = _battito
				da = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - da > FERMO_S * 1000:
				printerr("  FALLITO il thread principale è fermo da %d s" % FERMO_S)
				OS.kill(OS.get_process_id()))
	_run.call_deferred()


func _process(_delta: float) -> void:
	_battito += 1
	var ora := Time.get_ticks_msec()
	_fermo_piu_lungo = maxi(_fermo_piu_lungo, ora - _prima)
	_prima = ora


func check(vero: bool, cosa: String) -> void:
	if vero:
		_ok += 1
		print("  ok  ", cosa)
	else:
		_ko += 1
		printerr("  FALLITO ", cosa)


func _elenca() -> String:
	return "\n".join(_spia.letti.keys().map(func(f: String) -> String: return "          %s   da %s" % [f, _spia.letti[f]]))


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	# (senza salvataggi: se no «Nuova partita» prima fa una domanda)
	for f: String in [GameState.SAVE_PATH, GameState.SAVE_PATH + ".tmp", GameState.RISERVA]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	ResourceLoader.add_resource_format_loader(_spia, true)
	if OS.get_cmdline_user_args().has("--campioni"):
		_campioni()
	else:
		await _strada()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	ResourceLoader.remove_resource_format_loader(_spia)
	_smetti = true
	_guardia.wait_to_finish()
	Game.esci(1 if _ko > 0 else 0)


func _campioni() -> void:
	print("I file dei campioni si sanno tutti prima")
	_spia.sempre = true
	var tenuti := []
	for f in RiscaldamentoShader.file_dei_campioni():
		tenuti.append(load(f))
	# (questi due si chiedono al thread da soli, quando servono)
	for f: String in [RiscaldamentoShader.MEDUSINE, RiscaldamentoShader.NAVE]:
		tenuti.append(load(f))
	_spia.letti.clear()
	for fonte: Callable in RiscaldamentoShader._fonti():
		tenuti.append(fonte.call())
	tenuti.append(RiscaldamentoShader.ambiente())
	for n in RiscaldamentoShader.effetti_campione():
		n.free()
	check(_spia.letti.is_empty(), "le funzioni dei campioni non leggono altro (se no va aggiunto a RiscaldamentoShader.ALTRI)\n%s" % _elenca())


func _strada() -> void:
	print("Dal titolo alla sala: «Nuova partita» premuta subito, spot saltato")
	get_tree().change_scene_to_file(TITOLO)
	await _fino_a(func() -> bool: return _scena() == TITOLO, 30.0)
	_spia.letti.clear()
	get_tree().current_scene.call(&"nuova_partita")
	var c_e := func(n: Node) -> bool: return n is LettoreSpot and not n.is_queued_for_deletion()
	await _fino_a(func() -> bool: return get_tree().root.get_children().any(c_e), 60.0)
	check(get_tree().root.get_children().any(c_e), "lo spot è partito")
	get_tree().root.get_children().filter(c_e)[0].call(&"_fine")
	await _fino_a(func() -> bool: return _scena() == "res://scenes/ui/caricamento.tscn", 60.0)
	check(_scena() == "res://scenes/ui/caricamento.tscn", "saltato lo spot, si apre la schermata di caricamento")
	var c := get_tree().current_scene
	var pronti := func() -> bool: return not is_instance_valid(c) or (c.get(&"_riscaldamento") != null and c.get(&"_riscaldamento").concluso and c.get(&"_anticipo").finito)
	await _fino_a(pronti, 240.0)
	check(pronti.call(), "la sala e gli shader sono pronti")
	check(_spia.letti.is_empty(), "mentre i thread leggevano, il principale non ha letto niente da solo\n%s" % _elenca())
	check(_spia.script_nel_pool.is_empty(), "nel pool non si è compilato nessuno script (settima regola) %s" % [_spia.script_nel_pool.keys()])
	await _fino_a(func() -> bool: return _scena() == SALA and is_instance_valid(GameState.player), 120.0)
	check(_scena() == SALA, "si entra in sala")
	var gia := LONTANI.filter(func(f: String) -> bool: return ResourceLoader.has_cached(f))
	check(gia.is_empty(), "la sala non ha compilato le zone lontane prima di entrare (chi le nomina? %s)" % [gia])
	# si gioca: le zone lontane si compilano in sottofondo, e il principale non ne compila nessuna
	await _fino_a(func() -> bool: return not CodaSala.attiva and get_tree().root.get_node_or_null(^"SogliaCaricamento") == null, 60.0)
	_spia.letti.clear()
	_spia.sempre = true
	_fermo_piu_lungo = 0
	var t := Time.get_ticks_msec()
	await _fino_a(func() -> bool: return LONTANI.all(func(f: String) -> bool: return ResourceLoader.has_cached(f)) and not Game.caricamenti_in_corso(), 120.0)
	check(LONTANI.all(func(f: String) -> bool: return ResourceLoader.has_cached(f)), "poi le zone lontane si compilano da sole (%.1f s, fotogramma più lungo %d ms)" % [
			(Time.get_ticks_msec() - t) / 1000.0, _fermo_piu_lungo])
	_spia.letti = _tieni(_spia.letti, func(f: String) -> bool: return f.get_extension() in CompilaScript.CON_SCRIPT)
	check(_spia.letti.is_empty(), "e intanto il principale non ha letto né script né scene da solo\n%s" % _elenca())
	check(_spia.script_nel_pool.is_empty(), "né li ha compilati il pool %s" % [_spia.script_nel_pool.keys()])


static func _tieni(d: Dictionary, quali: Callable) -> Dictionary:
	var out := {}
	for k: String in d:
		if quali.call(k):
			out[k] = d[k]
	return out


func _scena() -> String:
	return get_tree().current_scene.scene_file_path if get_tree().current_scene else ""


func _fino_a(vero: Callable, secondi: float) -> void:
	var t := Time.get_ticks_msec()
	while not vero.call() and Time.get_ticks_msec() - t < secondi * 1000.0:
		await get_tree().process_frame
