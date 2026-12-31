extends SceneTree
## Solo per i giri su GitHub: più prove senza schermo nello stesso lavoro. Ogni argomento è una riga: «script di godot/tests, spazio, i suoi argomenti».


func _init() -> void:
	for riga: String in OS.get_cmdline_user_args():
		var p := riga.split(" ", false)
		var a := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "60", "--script", "res://tests/" + p[0], "--"])
		a.append_array(p.slice(1))
		var fuori := []
		var esce := OS.execute(OS.get_executable_path(), a, fuori, true)
		print("== %s: esce %d\n%s" % [riga, esce, fuori[0]])
	quit()
