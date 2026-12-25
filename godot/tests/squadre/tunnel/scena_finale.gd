extends RefCounted
## La stanza del finale da sola (il pezzo di tunnel dell'approdo, il portello, i bambini, lei), col giocatore già dentro:
## per gli scatti e per il test della partitura, senza il resto del gioco.

## [param da]: i pezzi di tunnel da qui in poi (m), coi loro lumi se [param con_mare].
static func costruisci(albero: SceneTree, con_mare := false, da := 520.0) -> SalaSottomarino:
	var radice := Node3D.new()
	radice.name = "ZonaSola"
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	albero.root.add_child(radice)
	albero.current_scene = radice
	var pl := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	radice.add_child(pl)
	GameState.player = pl
	var sala := SalaSottomarino.new()
	sala.name = "SalaSottomarino"
	radice.add_child(sala)
	sala._coda = sala._passi()
	var tieni := [&"_pezzo_sezioni", &"_pezzo_fine", &"_testa", &"_fine", &"_fine_luci", &"_portello", &"_lampada", &"_lei_crea", &"_bambino_finale",
			&"_partitura_crea", &"crea_culla", &"_nebbia_viola"]
	while not sala._coda.is_empty():
		var c: Callable = sala._coda.pop_front()
		var m := c.get_method()
		if m == &"_pezzo" and float(c.get_bound_arguments()[1]) < da:
			continue
		if con_mare and (m == &"_luci" or (m in [&"_lampada_gabbia", &"_oblo"] and float(c.get_bound_arguments()[1]) > da)):
			c.call()
			continue
		if m in tieni or m == &"_pezzo" or (con_mare and (m == &"_mare_fuori" or c.get_object() is MareFuori or c.get_object() is MareEntra)) or c.get_object() is SottomarinoArrediA2 \
				or (c.is_custom() and m == &"") or m == &"<anonymous lambda>":
			c.call()
	sala.costruita = true
	sala.attivo = true
	pl.teleport(sala._al(sala.punto(sala.lunghezza()) + sala.direzione(sala.lunghezza()) * 1.6, sala.destra(sala.lunghezza()),
			Vector2(0.0, sala.piano + SalaSottomarino.SOGLIA + 0.05)))
	pl.look_at_point(sala._oblo_chiuso())
	return sala
