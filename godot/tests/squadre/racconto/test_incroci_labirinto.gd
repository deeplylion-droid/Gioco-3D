extends Node
## I disegni falsi dentro il labirinto vero (LabirintoCieli): i fogli stanno sulle quinte e ci stanno interi, chi sbaglia la fa arrivare alla
## buca e ritrova il foglio cambiato, al quarto incrocio il bambino fa di no, e nessuno muore.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/racconto/test_incroci_labirinto.gd [cartella: anche gli scatti]
const SCENA := "res://tests/scene/fiume_gioco_prova.tscn"
var _male := 0
var _cartella := ""
var p: Player
var casa: Node3D


func _ready() -> void:
	_run.call_deferred()


func _ok(c: bool, cosa: String) -> void:
	print("  ok    " if c else "  NO    ", cosa)
	if not c:
		_male += 1


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Mette chi gioca nella cella, voltato verso [param verso] (cella).
func _qui(cella: Vector2i, verso: Vector3, passi := 4) -> void:
	var c := StradaFalsi.centro(cella)
	p.teleport(casa.to_global(Vector3(c.x, LabirintoCieli.PALCO + 0.02, c.z)), 0.0, 0.0)
	p.look_at_point(casa.to_global(verso))
	await _passi(passi)


func _scatta(nome: String) -> void:
	if _cartella.is_empty():
		return
	Engine.time_scale = 0.02
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_cartella, nome], 0.9)
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = 1.0


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		_cartella = args[1]
		RenderingServer.render_loop_enabled = false
	GameState.save_to_disk = false
	LabirintoCieli.attivo = true
	get_tree().change_scene_to_file(SCENA)
	await _passi(5)
	while GameState.player == null or not is_instance_valid(GameState.player):
		await get_tree().physics_frame
	p = GameState.player
	casa = get_tree().current_scene.get_node(^"Fiume")
	await _passi(30)
	GameState.luci = GameState.Luci.BLACKOUT
	var s := casa.get_node_or_null(^"31_racconto_falsi") as IncrociLabirinto
	_ok(s != null and s.strada != null and s.no != null, "gli incroci sono montati nel labirinto")
	if s == null or s.strada == null:
		get_tree().quit(1)
		return
	var falsi := s.strada.falsi
	var spazio := casa.get_world_3d().direct_space_state
	for n: int in falsi.incroci:
		for quale: String in ["vero", "falso"]:
			var f: FoglioBagnabile = falsi.incroci[n][quale]
			var m := FoglioBagnabile.A3 * f.grande * 0.5 + Vector2(0.02, 0.02)
			var sopra := 0
			for a: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var q := f.to_global(Vector3(a.x * m.x, a.y * m.y, 0.0))
				var r := PhysicsRayQueryParameters3D.create(q + f.global_basis.z * 0.10, q - f.global_basis.z * 0.03, Layers.WORLD)
				var u := spazio.intersect_ray(r)
				if not u.is_empty() and (u.position as Vector3).distance_to(q) < 0.02:
					sopra += 1
			_ok(sopra == 4, "J%d %s: tutto sulla quinta (%d angoli su 4)" % [n, quale, sopra])
	var luce: OmniLight3D
	if not _cartella.is_empty():
		luce = OmniLight3D.new()     # (la luce del labirinto la fa fiume: qui una sola, da scatto)
		luce.light_color = Color(1.0, 0.86, 0.66)
		luce.light_energy = 1.4
		luce.omni_range = 7.0
		add_child(luce)
	var morti := [0]
	var visti: Array[int] = []
	var quinte: Array[int] = []
	s.strada.sbagliato.connect(func(n: int): visti.append(n))
	s.strada.quinta.connect(func(n: int): quinte.append(n))
	var cambiati: Array[int] = []
	falsi.cambiato.connect(func(n: int): cambiati.append(n))
	for n: int in StradaFalsi.INCROCI:
		var i: Dictionary = StradaFalsi.INCROCI[n]
		var foglio: FoglioBagnabile = falsi.incroci[n].falso
		var mira := casa.to_local(foglio.global_position)
		var k: int = StradaFalsi.GIUSTA.find(i.cella)
		await _qui(StradaFalsi.GIUSTA[k - 1], mira)
		if luce:
			luce.global_position = casa.to_global(StradaFalsi.centro(i.cella) + Vector3(0, 3.3, 0))
			await _scatta("j%d_arrivo" % n)
		await _qui(i.cella, mira, 10)
		if n == 4:
			var detto := [false]
			s.no.detto.connect(func(): detto[0] = true)
			for t in 420:
				await get_tree().physics_frame
				if detto[0]:
					break
			_ok(detto[0], "J4: il bambino fa di no")
			await _scatta("j4_no")
		var buca := casa.to_local((s.acqua.punti_uscita[n - 1] as Node3D).global_position)
		for a: Vector2i in i.anello:
			await _qui(a, buca, 6)
			if luce:
				luce.global_position = casa.to_global(StradaFalsi.centro(a) + Vector3(0, 3.3, 0))
		_ok(s.acqua.fase != AcquaDiLei.Fase.LONTANA, "J%d: lei arriva alla buca" % n)
		var su := false
		for t in 900:
			await get_tree().physics_frame
			if not su and s.acqua.fase == AcquaDiLei.Fase.SU:
				su = true
				await _passi(20)
				await _scatta("j%d_buca" % n)
			if GameState.is_dying:
				morti[0] += 1
				break
			if su and s.acqua.fase == AcquaDiLei.Fase.LONTANA:
				break
		_ok(su, "J%d: la mano cerca" % n)
		await _qui(i.rientro, mira)
		await _qui(i.cella, mira)
		if luce:
			luce.global_position = casa.to_global(StradaFalsi.centro(i.cella) + Vector3(0, 3.3, 0))
			await _scatta("j%d_dopo" % n)
	_ok(visti == [1, 2, 3, 4] and cambiati == [1, 2, 3, 4], "ogni errore cambia il suo foglio: %s %s" % [visti, cambiati])
	_ok(quinte == [1, 2, 3, 4], "i rientri si aprono: %s" % [quinte])
	_ok(morti[0] == 0, "nessuno muore")
	LabirintoCieli.attivo = false
	print("test_incroci_labirinto: ", "OK" if _male == 0 else "%d NO" % _male)
	Game.esci(1 if _male else 0)
