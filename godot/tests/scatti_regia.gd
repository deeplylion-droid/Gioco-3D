extends Node
## Scatti della regia dagli occhi del giocatore, con la sala a pezzi (parti_sala.gd: la sala intera non sta in memoria).
## ... scatti_regia.gd <cartella> <quale[,quale]>     quali: orme, girata, orso
## Sotto il render.lock, con almeno 13,5 GB liberi.

const PARTI := preload("res://tests/collaudo/parti_sala.gd")
var cartella := ""
var ps: RefCounted
var g: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"precarica_torre_spento", true)
	var a := OS.get_cmdline_user_args()
	cartella = a[1]
	Grafica.applica_preset(OS.get_environment("PRESET") if OS.get_environment("PRESET") != "" else "alto")
	for quale in a[2].split(","):
		await call(StringName("_" + quale))
	get_tree().quit()


func _carica(parti: Array, raggio := 22.0) -> Node3D:
	ps = PARTI.new()
	ps.raggio = raggio
	var r: Node3D = await ps.carica(get_tree(), parti)
	g = ps.giocatore
	g.camera.make_current()
	var regia := RegiaAttoUno.new()
	regia.name = "Regia"
	ps.sempre.append(regia)
	r.add_child(regia)
	for i in 5:
		await get_tree().process_frame
	return r


func _scatta(nome: String, attesa := 12) -> void:
	for i in attesa:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.93)
	print("SCATTO ", nome)


func _posa(dove: Vector3, guarda: Vector3) -> void:
	g.teleport(dove, 0.0)
	g.look_at_point(guarda)
	g.set_physics_process(false)
	ps.accendi(dove, guarda)


func _orme() -> void:
	var r: Node3D = await _carica(["Interni"], 9.0)
	(r.get_node(^"Interni") as Node3D).set(&"giocatore_proprio", false)
	var c := r.get_node(^"Regia/Colpo1Orme") as ColpoOrme
	for d in c._mie + c._sue:
		(d as Decal).set_meta(&"x", 1)
	c.scena_di_prova(g)
	g.set_physics_process(false)
	ps.accendi(g.global_position, g.global_position + Vector3(0, 0, 3))
	var occhi := g.global_position
	g.set_look(PI, deg_to_rad(-38.0))
	await _scatta("orme_1_prima", 14)
	g.set_look(0.0, 0.0)
	await get_tree().process_frame
	c.prova()
	g.set_look(PI, deg_to_rad(-38.0))
	await _scatta("orme_2_dopo", 10)
	g.global_position = occhi
	g.set_look(PI + 0.12, deg_to_rad(-62.0))
	await _scatta("orme_3_talloni", 10)


func _girata() -> void:
	var r: Node3D = await _carica(["Sala", "LuciSala", "Vasca", "Piscina"], 24.0)
	var c := r.get_node(^"Regia/Colpo2Girata") as ColpoGirata
	var acqua := r.get_node_or_null(^"Piscina/AcquaPozza") as Node3D
	c.piscina.vasca.fill = 0.0
	if acqua:
		acqua.visible = false
	_posa(Vector3(2.0, -2.2, 0.3), Vector3(1.2, 0.6, 7.8))
	await _scatta("girata_1_prima", 16)
	c.parte()
	await _scatta("girata_2_dopo", 10)
	g.camera.fov = 30.0
	await _scatta("girata_3_zoom", 8)


func _orso() -> void:
	var r: Node3D = await _carica(["Sala", "LuciSala"], 16.0)
	var orso := r.find_child("ogg_orsacchiotto_grande_10", true, false) as Node3D
	(orso.get_node(^"Seduto") as PosaAlternativa).metti(1)
	_posa(Vector3(7.6, 0.0, 0.2), Vector3(11.8, 0.7, 1.2))
	await _scatta("orso_vicino", 16)
	_posa(Vector3(4.0, -2.2, 0.0), Vector3(11.8, 0.8, 1.2))
	await _scatta("orso_dal_fondo", 10)


func _piedi() -> void:
	var r: Node3D = await _carica(["Sala", "Tecnici/Ambienti/Raccordo", "Tecnici/Logica/SerrandaMagazzino", "Tecnici/Logica/LettoreTessera"], 9.0)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var c := r.get_node(^"Regia/Colpo8Piedi") as ColpoPiedi
	c.scena_di_prova(g)
	g.set_physics_process(false)
	c.serranda.set_physics_process(false)
	ps.accendi(g.global_position, c.serranda.global_position)
	for k in 3:
		c._apri_a([0.22, 0.60, 0.60][k])
		if k == 2:
			c._si_girano()
		await _scatta("piedi_%d" % (k + 1), 14 if k == 0 else 8)
	c._via()
	c._apri_a(1.9)
	await _scatta("piedi_4_nessuno", 8)
