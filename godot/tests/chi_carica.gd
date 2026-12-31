extends "res://tests/misura_attesa.gd"
## Strumento: chi legge dei file sul thread principale (load) dal titolo alla sala, mentre i thread caricano. Ognuno di questi si può fermare
## per sempre: se il file, o uno di quelli che usa, lo sta leggendo un thread che a sua volta aspetta il principale, nessuno dei due va avanti
## (docs/tecnico/thread/LEGGIMI.md, sesta regola). Stampa la riga di codice che chiama e i file.
## Uso: godot [--headless] --path godot --script res://tests/run.gd -- res://tests/chi_carica.gd [cartella] [preset] [--misura=320x180] [--solo-caricamento]


class Spia extends ResourceFormatLoader:
	var chi := {}
	var durante := {}
	var _domande := {}

	## Chi chiede solo se un file c'è, o l'elenco di una cartella: non legge niente.
	func _domanda(r: Dictionary) -> bool:
		var riga := "%s:%d" % [r["source"], r["line"]]
		if not _domande.has(riga):
			var testo := FileAccess.get_file_as_string(r["source"]).get_slice("\n", int(r["line"]) - 1)
			_domande[riga] = ["exists(", "list_directory(", "get_dependencies("].any(func(q: String) -> bool: return testo.contains(q))
		return _domande[riga]

	func _get_recognized_extensions() -> PackedStringArray:
		return PackedStringArray()

	func _handles_type(_type: StringName) -> bool:
		return false

	func _get_resource_type(_path: String) -> String:
		return ""

	func _recognize_path(path: String, _type: StringName) -> bool:
		if OS.get_thread_caller_id() == OS.get_main_thread_id() and not path.begins_with("res://.godot/"):
			var pila := get_stack()
			if pila.size() < 2 or _domanda(pila[1]):
				return false
			var s := pila.slice(1, 4).map(func(r: Dictionary) -> String: return "%s:%d" % [String(r["source"]).get_file(), r["line"]])
			var k := " < ".join(s)
			if not chi.has(k):
				chi[k] = []
			chi[k].append(path)
			if Game.caricamenti_in_corso():
				durante[k] = int(durante.get(k, 0)) + 1
		return false


var _spia := Spia.new()
var _finito := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--misura="):
			var m := a.trim_prefix("--misura=").split("x")
			get_window().size = Vector2i(int(m[0]), int(m[1]))
	ResourceLoader.add_resource_format_loader(_spia, true)
	tree_exiting.connect(func() -> void: ResourceLoader.remove_resource_format_loader(_spia))
	super()


## Con --solo-caricamento si smette quando la schermata di caricamento ha finito (col renderer software il resto dura mezz'ora).
func _process(_delta: float) -> void:
	var c := get_tree().current_scene
	if _finito or c == null or c.scene_file_path != "res://scenes/ui/caricamento.tscn" or not OS.get_cmdline_user_args().has("--solo-caricamento"):
		return
	var a: Variant = c.get(&"_anticipo")
	var r: Variant = c.get(&"_riscaldamento")
	if is_instance_valid(a) and a.finito and is_instance_valid(r) and r.concluso:
		_finito = true
		_memoria("a schermata finita")
		Game.esci(0)


func _memoria(quando: String) -> void:
	super(quando)
	print("CARICA — fin qui, %s:" % quando)
	for k: String in _spia.chi:
		print("CARICA %4d file, %4d con i thread al lavoro   %s   %s" % [_spia.chi[k].size(), int(_spia.durante.get(k, 0)), k,
				" ".join((_spia.chi[k] as Array).slice(0, 40).map(func(p: String) -> String: return p.trim_prefix("res://")))])
	_spia.chi = {}
	_spia.durante = {}
	if quando != "nel gioco":
		return
	# (chi non è ancora in memoria a gioco cominciato: se poi lo legge il principale, si compila lì)
	var fuori := PackedStringArray()
	_senza_memoria("res://scripts", fuori)
	_senza_memoria("res://addons", fuori)
	print("CARICA — script non ancora compilati a gioco cominciato: %d\n  %s" % [fuori.size(), "\n  ".join(fuori)])


func _senza_memoria(dove: String, out: PackedStringArray) -> void:
	for f in ResourceLoader.list_directory(dove):
		if f.ends_with("/"):
			_senza_memoria(dove.path_join(f), out)
		elif f.ends_with(".gd") and not ResourceLoader.has_cached(dove.path_join(f)):
			out.append(dove.path_join(f).trim_prefix("res://"))
