extends Node
## CI: {"nome": "Script e scene chiesti insieme ai thread non si fermano a vicenda (12 thread nel pool)", "fps": 0, "thread": 12}
## Settima regola di docs/tecnico/thread/LEGGIMI.md: in Godot 4.7.2 chi compila uno script tiene chiuso il lucchetto degli script anche mentre
## aspetta una scena che lo script precarica, e chi sta leggendo quella scena può averne bisogno. Qui i due casi che si fermano quasi sempre,
## chiesti con Game.carica_in_thread. Con --come-prima si chiedono direttamente al motore, e si vede che la prova se ne accorge.

const DOVE := "user://prova_script/"
const SCENE := 200
const LIMITE_S := 20.0
var _ok := 0
var _ko := 0
var _come_prima := OS.get_cmdline_user_args().has("--come-prima")


func _ready() -> void:
	_run.call_deferred()


func check(vero: bool, cosa: String) -> void:
	if vero:
		_ok += 1
		print("  ok  ", cosa)
	else:
		_ko += 1
		printerr("  FALLITO ", cosa)


func _scrivi(nome: String, testo: String) -> void:
	var f := FileAccess.open(DOVE + nome, FileAccess.WRITE)
	f.store_string(testo)
	f.close()


func _scena(nome: String, altro := "") -> void:
	_scrivi(nome + ".gd", "extends Node\nvar x := 1\n")
	_scrivi(nome + ".tscn", "[gd_scene format=3]\n\n%s[ext_resource type=\"Script\" path=\"%s%s.gd\" id=\"1\"]\n\n[node name=\"S\" type=\"Node\"]\nscript = ExtResource(\"1\")\n" % [
			altro, DOVE, nome])


func _run() -> void:
	Game.pause_on_focus_loss = false
	DirAccess.make_dir_recursive_absolute(DOVE)
	# uno script che precarica tante scene, ognuna col suo script
	var righe := PackedStringArray(["extends Node"])
	for i in SCENE:
		_scena("s%d" % i)
		righe.append("const S%d := preload(\"%ss%d.tscn\")" % [i, DOVE, i])
	_scrivi("tante.gd", "\n".join(righe) + "\n")
	# una scena lunga da leggere, con lo script in fondo, e uno script che la precarica
	var lungo := PackedStringArray(["[gd_resource type=\"Resource\" format=3]\n"])
	for i in 4000:
		lungo.append("[sub_resource type=\"StandardMaterial3D\" id=\"m%d\"]\nroughness = 0.5\nmetallic = 0.5\n" % i)
	_scrivi("lungo.tres", "\n".join(lungo) + "\n[resource]\nmetadata/m = [%s]\n" % ", ".join(range(4000).map(func(i: int) -> String: return "SubResource(\"m%d\")" % i)))
	_scena("lunga", "[ext_resource type=\"Resource\" path=\"%slungo.tres\" id=\"0\"]\n" % DOVE)
	_scrivi("una.gd", "extends Node\nconst S := preload(\"%slunga.tscn\")\n" % DOVE)
	print("%d thread nel pool, due caricamenti insieme: %s" % [Game._thread_del_pool(), "sì" if Game._thread_del_pool() >= 7 else "no"])
	await _prova(["lunga.tscn", "una.gd"], "una scena e lo script che la precarica, chiesti insieme")
	await _prova(["tante.gd"], "uno script che precarica %d scene con uno script" % SCENE)
	for f in DirAccess.get_files_at(DOVE):
		DirAccess.remove_absolute(DOVE + f)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	if _ko > 0:
		OS.kill(OS.get_process_id())      # (con un thread fermo il motore non si chiude)
	Game.esci(0)


func _prova(nomi: Array, cosa: String) -> void:
	var t := Time.get_ticks_msec()
	for n: String in nomi:
		if _come_prima:
			ResourceLoader.load_threaded_request(DOVE + n)
		else:
			Game.carica_in_thread(DOVE + n)
	var mancano := func() -> Array: return nomi.filter(func(n: String) -> bool: return Game.stato_thread(DOVE + n) != ResourceLoader.THREAD_LOAD_LOADED)
	while not mancano.call().is_empty() and Time.get_ticks_msec() - t < LIMITE_S * 1000.0:
		await get_tree().process_frame
	check(mancano.call().is_empty(), "%s: arrivano (%.1f s%s)" % [cosa, (Time.get_ticks_msec() - t) / 1000.0, "" if mancano.call().is_empty() else ", fermi: %s" % [mancano.call()]])
	for n: String in nomi:
		if Game.stato_thread(DOVE + n) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(DOVE + n)
