extends Node
## CI: {"nome": "La memoria della nave: niente macchie senza causa"}
## La memoria della nave: niente macchie senza causa. Per ogni volume cotto:
## - in cima a ogni colonna di ruggine sui muri c'e' una sorgente vera, sopra, entro 60 cm di lato (i rivoli si spostano scendendo);
## - i muri bagnati sono pochi (sotto il 15%): il vuoto fa parte del disegno;
## - i bordi del volume sono asciutti (se no il filtro li stira fuori).
##   godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/materiali/test_memoria_causa.gd

func _ready() -> void:
	var errori := 0
	for f in DirAccess.get_files_at("res://addons/superfici/memorie"):
		f = f.trim_suffix(".remap")
		if not f.ends_with(".tres"):
			continue
		var m: MemoriaZona = load("res://addons/superfici/memorie/" + f)
		var cartella := ProjectSettings.globalize_path("res://").path_join("../assets_src/superfici/memoria/")
		var file := cartella + f.get_basename() + "_cause.json"        # un volume per zona, o uno per stanza della stessa zona
		if not FileAccess.file_exists(file):
			file = cartella + f.get_basename().get_slice("_", 0) + "_cause.json"
		if not FileAccess.file_exists(file):   # (senza questo il test restava fermo fino al limite di tempo)
			print("NO  manca %s\nMEMORIA: 1 ERRORI" % file)
			get_tree().quit(1)
			return
		var cause: Array = JSON.parse_string(FileAccess.get_file_as_string(file))
		var d := m.dimensioni
		var v := m.misura / Vector3(d)
		var dati := m.fette.get_data()
		var senza := 0
		var ferro := 0
		var bagnati := 0
		var bordi := 0
		for z in d.z:
			for y in d.y:
				for x in d.x:
					var i := ((z * d.y + y) * d.x + x) * 4
					if x == 0 or y == 0 or z == 0 or x == d.x - 1 or y == d.y - 1 or z == d.z - 1:
						bordi += int(dati[i] + dati[i + 1] + dati[i + 2] > 0)
					bagnati += int(dati[i] > 77)
					var p := m.minimo + (Vector3(x, y, z) + Vector3.ONE * 0.5) * v
					if dati[i + 1] > 90 and p.y > 0.75:   # sotto c'e' l'umido che risale dalle pozze
						ferro += 1
						var ok := false
						for c in cause:
							ok = ok or Vector2(c["p"][0] - p.x, c["p"][2] - p.z).length() < 0.6 and c["p"][1] > p.y - 0.2
						senza += int(not ok)
		var parte := 100.0 * bagnati / (d.x * d.y * d.z)
		var bene := senza == 0 and bordi == 0 and parte < 15.0 and ferro > 0
		errori += int(not bene)
		print("%s %s: ferro %d celle, senza causa %d, celle bagnate %.1f%%, bordi sporchi %d" % ["ok " if bene else "NO ", f, ferro, senza, parte, bordi])
	print("MEMORIA: ", "TUTTO BENE" if errori == 0 else "%d ERRORI" % errori)
	get_tree().quit(1 if errori else 0)
