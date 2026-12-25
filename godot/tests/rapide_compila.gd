extends SceneTree
## Compila gli script delle rapide (gli errori escono subito, senza aspettare una scena che non parte).
func _initialize() -> void:
	(func() -> void:
		for d in ["res://scripts/rapide/", "res://tests/"]:
			for f in DirAccess.get_files_at(d):
				if f.ends_with(".gd") and (d != "res://tests/" or "rapide" in f) and f != "rapide_compila.gd":
					load(d + f)
		quit()).call_deferred()
