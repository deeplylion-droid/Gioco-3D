extends Node3D
## Il labirinto dei cieli coi disegni falsi, senza il fiume attorno (il fiume intero con llvmpipe non sta in memoria): arrivo, buca, ritorno.
## Uso: ... --script res://tests/run.gd -- res://tests/squadre/racconto/scatto_labirinto.gd <cartella> [no: solo il gesto]


class Casa extends Node3D:
	var labirinto: LabirintoCieli


var p: Player
var _dove := ""
var _luce: OmniLight3D


func _ready() -> void:
	_run.call_deferred()


func _qui(cella: Vector2i, verso: Vector3, indietro := 0.0, passi := 4) -> void:
	var c := StradaFalsi.centro(cella)
	c.y = LabirintoCieli.PALCO + 0.02
	c -= (verso - c).slide(Vector3.UP).normalized() * indietro
	p.teleport(c, 0.0, 0.0)
	p.look_at_point(verso)
	_luce.position = StradaFalsi.centro(cella) + Vector3(0, 3.4, 0)
	for i in passi:
		await get_tree().physics_frame


func _scatta(nome: String) -> void:
	Engine.time_scale = 0.01
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_dove, nome], 0.9)
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = 1.0


func _run() -> void:
	_dove = OS.get_cmdline_user_args()[1]
	RenderingServer.render_loop_enabled = false
	GameState.save_to_disk = false
	var amb := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.4, 0.5, 0.62)
	e.ambient_light_energy = 0.10
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	amb.environment = e
	add_child(amb)
	var casa := Casa.new()
	add_child(casa)
	casa.labirinto = LabirintoCieli.new()
	casa.labirinto.name = "Labirinto"
	casa.add_child(casa.labirinto)
	casa.labirinto.costruisci()
	_luce = OmniLight3D.new()
	_luce.light_color = Color(1.0, 0.86, 0.66)
	_luce.light_energy = 1.2
	_luce.omni_range = 7.0
	add_child(_luce)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	p.position = StradaFalsi.centro(Vector2i(2, 1)) + Vector3.UP * 1.1
	add_child(p)
	await get_tree().physics_frame
	var s := (load("res://innesti/fiume/31_racconto_falsi.tscn") as PackedScene).instantiate() as IncrociLabirinto
	casa.add_child(s)
	GameState.luci = GameState.Luci.BLACKOUT
	if OS.get_cmdline_user_args().has("no"):
		# solo il gesto del quarto incrocio, con le luci del labirinto: il foglio, te, e i tre no
		_luce.visible = false
		var falso := s.strada.falsi.incroci[4].falso as Node3D
		await _qui(StradaFalsi.INCROCI[4].cella, (falso.global_position + s.cubo.global_position + Vector3.UP * 0.7) * 0.5, 0.6)
		var prima := 0.0
		for quando: float in [0.8, 1.7, 2.15, 2.45, 2.75, 3.05]:
			while s.no._t < quando and prima <= s.no._t:
				prima = s.no._t
				await get_tree().process_frame
			await _scatta("no_%03d" % int(quando * 100))
		get_tree().quit()
		return
	for n: int in [1, 3, 4]:
		var i: Dictionary = StradaFalsi.INCROCI[n]
		var mira := (s.strada.falsi.incroci[n].falso as Node3D).global_position
		if n != 1:
			var k: int = StradaFalsi.GIUSTA.find(i.cella)
			await _qui(StradaFalsi.GIUSTA[k - 1], (s.cubo.global_position + Vector3.UP * 0.9) if n == 4 else mira)
			await _scatta("j%d_arrivo" % n)
		await _qui(i.cella, mira)
		if n == 4:
			var detto := [false]
			await _qui(i.cella, (mira + s.cubo.global_position + Vector3.UP * 0.9) * 0.5, 0.7)
			for t in 90:
				await get_tree().physics_frame
			await _scatta("j4_no")
		var buca := (s.acqua.punti_uscita[n - 1] as Node3D).global_position
		for a: Vector2i in i.anello:
			await _qui(a, buca)
		if n == 3:
			await _qui(i.cella, mira)
			await _scatta("j3_dopo")
			continue
		var c := StradaFalsi.centro(i.anello[-1])
		p.teleport(Vector3(c.x - 0.62 * signf(buca.x - c.x), LabirintoCieli.PALCO + 0.02, c.z - 0.75), 0.0, 0.0)
		p.look_at_point(buca + Vector3(0, 0.1, 0.3))
		for t in 600:
			await get_tree().physics_frame
			if s.acqua.fase == AcquaDiLei.Fase.SU:
				break
		await _scatta("j%d_buca" % n)
		for t in 600:
			await get_tree().physics_frame
			if s.acqua.fase == AcquaDiLei.Fase.LONTANA:
				break
	print("fatti")
	get_tree().quit()
