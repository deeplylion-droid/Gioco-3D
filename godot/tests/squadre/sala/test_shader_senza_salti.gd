extends Node
## Negli shader niente «continue» nei cicli: il Vulkan software (llvmpipe) non ne esce più e il fotogramma non finisce mai
## (24 dicembre: la sala, da Superfici con l'acqua, water_body_at). Niente «while» e niente cicli con un limite che non sia
## una costante o un parametro limitato dal codice: una scheda vera bloccherebbe il driver. Si scrive if/else.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/sala/test_shader_senza_salti.gd

func _ready() -> void:
	var visti := 0
	var male := PackedStringArray()
	var salto := RegEx.create_from_string("\\bcontinue\\s*;|\\bwhile\\s*\\(")
	var cartelle: Array[String] = ["res://"]
	while not cartelle.is_empty():
		var c: String = cartelle.pop_back()
		for d in DirAccess.get_directories_at(c):
			if not d.begins_with("."):
				cartelle.append(c.path_join(d))
		for f in DirAccess.get_files_at(c):
			if f.get_extension() in ["gdshader", "gdshaderinc", "glsl"]:
				visti += 1
				var righe := FileAccess.get_file_as_string(c.path_join(f)).split("\n")
				for i in righe.size():
					if salto.search(righe[i].get_slice("//", 0)):
						male.append("%s:%d" % [c.path_join(f), i + 1])
	var ok := visti > 50 and male.is_empty()
	print("  %s  nessun continue o while in %d shader %s" % ["ok" if ok else "FALLITO", visti, " ".join(male)])
	print("RISULTATO: %d controlli ok, %d falliti" % [1 if ok else 0, 0 if ok else 1])
	get_tree().quit(0 if ok else 1)
