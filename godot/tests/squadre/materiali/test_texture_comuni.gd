extends Node
## CI: {"nome": "Una texture sola per tutti i modelli che usano la stessa immagine"}
## 1. l'elenco non ha catene (una copia che rimanda a un'altra copia) e quella che resta esiste;
## 2. nessun modello importato usa ancora una copia: tutti puntano alla texture comune.
## 3. non ci sono copie identiche nuove (tools/texture_comuni.py controlla).

const ELENCO := "res://addons/esportazione/texture_comuni.json"


func _ready() -> void:
	var errori := 0
	var copie: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ELENCO))
	var cartelle := {}
	for c: String in copie:
		cartelle[c.get_base_dir()] = true
		if copie.has(copie[c][0]) or not ResourceLoader.exists(copie[c][0]):
			errori += 1
			printerr("ERRORE  catena o texture che manca: ", c, " -> ", copie[c][0])
	var modelli: Array[String] = []
	_cerca(modelli, "res://assets")
	var usi := 0
	for m in modelli:
		for d in ResourceLoader.get_dependencies(m):
			var p := d.get_slice("::", 2) if d.contains("::") else d
			if copie.has(p) and (not FileAccess.file_exists(p) or FileAccess.get_md5(p) == copie[p][1]):
				errori += 1
				printerr("ERRORE  %s usa ancora la sua copia %s (python3 tools/texture_comuni.py rinfresca, poi --import)" % [m, p.get_file()])
			usi += int(copie.values().any(func(v: Array) -> bool: return v[0] == p))
	if usi == 0:
		errori += 1
		printerr("ERRORE  nessun modello usa le texture comuni: il plugin non e' passato")
	var detto := []
	var esito := OS.execute("python3", [ProjectSettings.globalize_path("res://").path_join("../tools/texture_comuni.py"), "controlla"], detto, true)
	print("".join(detto).strip_edges())
	errori += int(esito != 0)
	print("TEXTURE COMUNI: %d copie, %d usi, %s" % [copie.size(), usi, "TUTTO BENE" if errori == 0 else "%d ERRORI" % errori])
	get_tree().quit(1 if errori else 0)


func _cerca(out: Array[String], dir: String) -> void:
	for d in DirAccess.get_directories_at(dir):
		if not dir.path_join(d).contains("proposte"):
			_cerca(out, dir.path_join(d))
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["glb", "gltf"]:
			out.append(dir.path_join(f))
