extends Node
## Scatti veloci della vetrata nelle pozze: solo la stanza, l'ambiente della sala e una camera all'altezza degli occhi.
## Uso (render.lock): ... --script res://tests/run.gd -- res://tests/collaudo/scatti_vetrata.gd <cartella> [viste] [prima] [preset]
## "giocatore": dagli occhi del giocatore vero, con la lancia. viste: ingresso,alto,porta,angolo,uno,due,tre,lei (senza: tutte). "prima" spegne la vetrata.

var cart := ""
var cam: Camera3D
var e: EnigmaPozze
var poz: Node3D
var g: Player


func _ready() -> void:
	_run.call_deferred()


func _aspetta(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _scatto(nome: String, da: Vector3, a: Vector3) -> void:
	if g:
		g.teleport(poz.to_global(Vector3(da.x, 0.05, da.z)), 0.0, 0.0)
		await get_tree().physics_frame
		g.look_at_point(poz.to_global(a))
		await _aspetta(8)
	else:
		cam.global_position = da
		cam.look_at(a)
	await _aspetta(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cart.path_join(nome + ".png"))
	print("SCATTO ", nome)


func _togli(c: String) -> void:
	for t: WaterTank in e.pozze_del_colore(c):
		t.drain_time = 0.4
		t.fill = e.pieno - 0.03
	await _aspetta(2)
	for i in 400:
		if c in e.tolti:
			break
		await get_tree().physics_frame


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	var viste := a[2] if a.size() > 2 else "ingresso,alto,porta,angolo,uno,due,tre,lei"
	VetrataPozze.attiva = not "prima" in a
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for p in ["basso", "medio", "alto"]:
		if p in a:
			Grafica.applica_preset(p)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var env := WorldEnvironment.new()
	env.environment = RiscaldamentoShader.ambiente()
	add_child(env)
	poz = (load("res://scenes/risalita/stanza_pozze.tscn") as PackedScene).instantiate() as Node3D
	add_child(poz)
	await get_tree().process_frame
	e = poz.find_child("EnigmaPozze", true, false) as EnigmaPozze
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.05
	add_child(cam)
	cam.make_current()
	if "giocatore" in a:
		g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
		add_child(g)
		await get_tree().process_frame
		GameState.player = g
		g.teleport(poz.to_global(Vector3(0, 0.05, 3.4)), 0.0, 0.0)
		g.add_item(&"zaino_pompa", 1, "Zaino-pompa")
		g.water_pack.set_equipped(true, false)
		g.camera.make_current()
		e.lei.prima_attesa = 1000.0
	await _aspetta(8)
	for v in viste.split(","):
		match v:
			"ingresso":
				await _scatto("1_ingresso", Vector3(0, 1.65, 3.7), Vector3(-0.2, 1.35, -1.0))
			"alto":
				await _scatto("2_guardi_su", Vector3(0.4, 1.65, 3.4), Vector3(0, 3.6, 0.6))
			"porta":
				await _scatto("3_verso_ingresso", Vector3(-3.3, 1.65, -3.3), Vector3(0.6, 0.6, 0.8))
			"angolo":
				await _scatto("4_angolo", Vector3(3.4, 1.65, 3.4), Vector3(-1.5, 1.5, -2.0))
			"uno":
				await _togli(WaterMix.TURCHESE)
				await _aspetta(8)
				await _scatto("5_uno_tolto", Vector3(0, 1.65, 3.7), Vector3(-0.2, 1.35, -1.0))
			"due":
				await _togli(WaterMix.VIOLA)
				await _aspetta(8)
				await _scatto("6_due_tolti", Vector3(0, 1.65, 3.7), Vector3(-0.2, 1.35, -1.0))
			"tre":
				await _togli(WaterMix.ARANCIONE)
				await _aspetta(8)
				await _scatto("7_risolto", Vector3(0, 1.65, 3.7), Vector3(-0.2, 1.35, -1.0))
			"lei":
				# la sua luce ferma sotto una pozza, vista dall'ingresso e guardando su
				var t := e.find_child("Pozza_1_1", false, false) as WaterTank
				var q := e.lei._sotto(t)
				print("SCATTO luce di lei: ", e.lei.acqua.percorri(PackedVector3Array([q, q + Vector3(0.001, 0, 0)]), 1.5, null, 0.0))
				await _aspetta(45)
				await _scatto("8_lei_sotto", Vector3(0, 1.65, 3.4), Vector3(-0.6, 1.9, -1.0))
			"cartolina":
				await _scatto("0_cartolina", Vector3(0.0, 1.65, 3.4), Vector3(-0.15, 1.55, -1.0))
	get_tree().quit()
