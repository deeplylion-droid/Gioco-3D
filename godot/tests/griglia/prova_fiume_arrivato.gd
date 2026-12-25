extends "res://tests/griglia/buchi_giunture.gd"
## Ripartendo oltre il fiume, FiumeLento.arrivato torna quello del salvataggio quando il fiume ha finito di costruirsi?


func _tratto(_nome: String, _v: Array) -> void:
	var prima := ""
	for f in 60 * 60:
		await get_tree().physics_frame
		var fi := level.get_node_or_null(^"Risalita/Fiume")
		var fl := fi.get_node_or_null(^"FiumeLento") if fi else null
		var ora := "fiume %s, in costruzione %s, arrivato %s" % ["c'è" if fi else "non c'è", fi in (GameState.get(&"_in_costruzione") as Array), fl.get(&"arrivato") if fl else "-"]
		if ora != prima:
			print("FIUME fotogramma %d: %s" % [f, ora])
			prima = ora
