extends "res://tests/aggiorna_risorse_risalita.gd"
## Rifà i campioni delle stanze di sopra e copia i due file nella cartella data (nei giri su GitHub tornano coi registri).


func _exit_tree() -> void:
	var dove := OS.get_cmdline_user_args()[1]
	for f: String in [ELENCO, CAMPIONI]:
		print("copia ", f, " ", error_string(DirAccess.copy_absolute(ProjectSettings.globalize_path(f), dove.path_join(f.get_file()))))
