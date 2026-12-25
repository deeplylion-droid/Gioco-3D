extends RefCounted
## L'attesa comune dei test di racconto che partono dal livello vero (MenuProva.parti): finché il livello è quello giusto, con gli innesti montati e
## il giocatore pronto. Durante il caricamento c'è un'altra scena, e può avere un giocatore suo: guardare solo GameState.player inganna.
## Se dopo [param secondi] manca qualcosa dice che cosa e rende null: chi chiama finisce lì.


static func livello(da: Node, percorsi: Array, secondi := 90.0) -> Node:
	var albero := da.get_tree()
	var fine := Time.get_ticks_msec() + int(secondi * 1000.0)
	var mancano: Array = percorsi
	while Time.get_ticks_msec() < fine:
		await albero.process_frame
		var liv := albero.current_scene
		if liv == null or not liv.is_inside_tree():
			continue
		mancano = percorsi.filter(func(p: String) -> bool: return liv.get_node_or_null(NodePath(p)) == null)
		var g := GameState.player
		if mancano.is_empty() and g and is_instance_valid(g) and liv.is_ancestor_of(g) and g.input_enabled:
			for i in 60:
				await albero.physics_frame
			if albero.current_scene == liv:
				return liv
	print("  NO    il livello non è pronto dopo %.0f s: scena %s, mancano %s" % [secondi, albero.current_scene.name if albero.current_scene else "nessuna", mancano])
	return null
