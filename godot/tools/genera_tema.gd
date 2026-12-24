extends SceneTree
## Scrive res://ui/tema/tema.tres da TreMani.tema(): il tema di tutto il gioco ([gui] theme/custom in project.godot).
## Da rifare quando cambia TreMani: godot --headless --path godot --script res://tools/genera_tema.gd
## (test_interfaccia_stile.gd controlla che il file e il codice dicano la stessa cosa.)

func _initialize() -> void:
	var err := ResourceSaver.save(TreMani.tema(), "res://ui/tema/tema.tres")
	print("tema.tres: ", error_string(err))
	quit(0 if err == OK else 1)
