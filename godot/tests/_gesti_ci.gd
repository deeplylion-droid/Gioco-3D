extends "res://tools/lei_gesti.gd"
## Solo per un giro su GitHub: rifà i gesti, poi con quelli prova il corpo e rifà i campioni, e porta i file fra gli scatti.


func _init() -> void:
	var dove := OS.get_cmdline_user_args()[0]
	for f: String in [GESTI, SEGNI]:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(f), dove.path_join(f.get_file()))
	for t: String in ["squadre/jilly_corpo/test_corpo_lei.gd", "squadre/jilly_corpo/test_petto_coperto.gd", "aggiorna_campioni_tunnel.gd"]:
		var fuori := []
		var esce := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "60",
				"--script", "res://tests/run.gd", "--", "res://tests/" + t], fuori, true)
		print("== %s: esce %d\n%s" % [t, esce, fuori[0]])
	for f: String in ["res://assets/ambiente/sottomarino/materiali_campione.tres", "res://tools/lei_gesti.gd.uid"]:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(f), dove.path_join(f.get_file()))
