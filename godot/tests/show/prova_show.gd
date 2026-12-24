extends RefCounted
## La vasca dello show da sola, con l'ambiente della zona e (se serve) il giocatore vero: per le prove e gli scatti.

const AMBIENTE := "res://assets/env/sala_environment.tres"


static func crea(radice: Node, con_giocatore := true, tappa: StringName = &"bordo", spettacolo := false) -> VascaShow:
	GameState.save_to_disk = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	Game.pause_on_focus_loss = false
	var livello := Node3D.new()
	livello.name = "ProvaShow"
	radice.get_tree().root.add_child(livello)
	radice.get_tree().current_scene = livello
	var we := WorldEnvironment.new()
	we.environment = ambiente()
	livello.add_child(we)
	var v := VascaShow.new()
	v.name = "VascaShow"
	v.tappa_iniziale = tappa
	v.spettacolo = spettacolo
	livello.add_child(v)
	if con_giocatore:
		var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
		livello.add_child(p)
		var t := v.punto_tappa(tappa)
		p.teleport(t.origin, t.basis.get_euler().y, 0.0)
		if p.water_pack:
			p.water_pack.set_equipped(true, false)
			p.water_pack.set_tank_amount(1000.0)
	return v


static func ambiente() -> Environment:
	var e := (load(AMBIENTE) as Environment).duplicate() as Environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.16, 0.24, 0.42)
	e.ambient_light_energy = 0.10
	e.volumetric_fog_density = 0.012
	return e
