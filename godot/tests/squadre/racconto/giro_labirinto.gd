extends Node3D
## Il giro del labirinto senza fermarsi, dagli occhi di chi gioca: quanto tempo ogni foglio si legge camminando. Un foglio «si legge» quando la
## freccia si riconosce a quell'angolo dal centro dello sguardo (acutezza: 5 primi al centro, che crescono di 1 volta ogni 2,5 gradi; qui il doppio, per
## prudenza, e mai sotto un grado), sta nell'inquadratura e niente la copre, nemmeno la lancia. Con una cartella scatta anche, all'istante
## in cui si legge meglio. Solo il labirinto, con le sue luci (il fiume intero con llvmpipe non sta in memoria).
## Uso: [--fixed-fps 60] ... tests/run.gd -- res://tests/squadre/racconto/giro_labirinto.gd [cartella]

class Casa extends Node3D:
	var labirinto: LabirintoCieli

const GRADO := 1.0
const SGUARDO := 40.0
var p: Player
var s: IncrociLabirinto
var _dove := ""
var _letti := {}         # "n quale" -> [secondi, gradi più grandi]
var _scattati := {}


func _ready() -> void:
	_run.call_deferred()


func _scatta(nome: String) -> void:
	Engine.time_scale = 0.01
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_dove, nome], 0.92)
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = 1.0


func _guarda(n: int, delta: float) -> void:
	var cam := p.camera
	for quale: String in (["falso"] if n == 3 else ["vero", "falso"]):
		var f: FoglioBagnabile = s.strada.falsi.incroci[n][quale]
		var c := f.global_position - f.global_basis.y * FoglioBagnabile.A3.y * f.grande * 0.05
		var via := c - cam.global_position
		var faccia := f.global_basis.z.dot(-via.normalized())
		var gradi := rad_to_deg(FoglioBagnabile.A3.y * f.grande * 0.18 / via.length())
		var lato := rad_to_deg((-cam.global_basis.z).angle_to(via))
		if faccia < 0.35 or gradi < maxf(GRADO, 2.0 * 5.0 / 60.0 * (1.0 + lato / 2.5)) or lato > SGUARDO or not Vista.libero(cam.global_position, c + f.global_basis.z * 0.03, f):
			continue
		# (la lancia copre il quarto in basso a destra)
		var u := cam.unproject_position(c) / cam.get_viewport().get_visible_rect().size
		if u.x > 0.52 and u.y > 0.60:
			continue
		var k := "J%d %s" % [n, quale]
		var v: Array = _letti.get(k, [0.0, 0.0])
		_letti[k] = [v[0] + delta, maxf(v[1], gradi)]


func _vai(q: Vector3, n: int) -> void:
	for i in 400:
		var qui := p.global_position
		if Vector2(qui.x - q.x, qui.z - q.z).length() < 0.35:
			return
		# (lo sguardo va dove si cammina, all'altezza degli occhi, e gira come gira una persona)
		var via := Vector3(q.x - qui.x, 0, q.z - qui.z).normalized()
		var ora := -p.camera.global_basis.z
		ora.y = 0.0
		var nuovo := ora.normalized().slerp(via, 1.0 - exp(-7.0 / 60.0)) if ora.normalized().dot(via) > -0.98 else via
		p.look_at_point(p.get_eye_position() + nuovo * 4.0)
		Input.action_press(&"move_forward")
		await get_tree().physics_frame
		if n > 0:
			_guarda(n, 1.0 / 60.0)
			var c := StradaFalsi.centro(StradaFalsi.INCROCI[n].cella)
			if _dove != "" and not _scattati.has(n) and Vector2(p.global_position.x - c.x, p.global_position.z - c.z).length() < 1.15:
				_scattati[n] = true
				await _scatta("giro_j%d" % n)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_dove = a[1] if a.size() > 1 else ""
	RenderingServer.render_loop_enabled = _dove == ""
	GameState.save_to_disk = false
	Game.pause_on_focus_loss = false
	var amb := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.4, 0.5, 0.62)
	e.ambient_light_energy = 0.06
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	amb.environment = e
	add_child(amb)
	var casa := Casa.new()
	add_child(casa)
	casa.labirinto = LabirintoCieli.new()
	casa.labirinto.name = "Labirinto"
	casa.labirinto.casa = casa
	casa.add_child(casa.labirinto)
	await casa.labirinto.costruisci()
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	# (dai piedi della scala, come chi scende dalla ciambella)
	p.position = Vector3(StradaFalsi.centro(Vector2i(2, 1)).x, 0.05, LabirintoCieli.PIEDE + 0.9)
	add_child(p)
	var terra := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	terra.add_child(cs)
	add_child(terra)
	await get_tree().physics_frame
	s = (load("res://innesti/fiume/31_racconto_falsi.tscn") as PackedScene).instantiate() as IncrociLabirinto
	casa.add_child(s)
	GameState.luci = GameState.Luci.BLACKOUT
	for i in 30:
		await get_tree().physics_frame
	var g := StradaFalsi.GIUSTA
	var t0 := Engine.get_physics_frames()
	for i in g.size():
		var n := 0
		for k: int in StradaFalsi.INCROCI:
			var j := g.find(StradaFalsi.INCROCI[k].cella)
			if i == j - 1 or i == j or i == j + 1 or (k == 1 and i == 0):
				n = k
		await _vai(StradaFalsi.centro(g[i]), n)
	Input.action_release(&"move_forward")
	print("strada giusta senza fermarsi: %.1f s" % ((Engine.get_physics_frames() - t0) / 60.0))
	var male := 0
	for n: int in StradaFalsi.INCROCI:
		for quale: String in (["falso"] if n == 3 else ["vero", "falso"]):
			var v: Array = _letti.get("J%d %s" % [n, quale], [0.0, 0.0])
			print("  J%d %s: si legge per %.2f s, la freccia arriva a %.1f gradi" % [n, quale, v[0], v[1]])
			male += 1 if v[0] < 0.6 else 0
	print("giro_labirinto: ", "OK" if male == 0 else "%d fogli sotto 0,6 s" % male)
	get_tree().quit()
