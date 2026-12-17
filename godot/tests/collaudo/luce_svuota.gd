extends Node
## Collaudo 0.5.0 (unione d7bad508): la luce rosa che gira sotto le pozze mentre si comincia a svuotare un colore, col
## renderer vero, nella stanza delle pozze vera costruita a pezzi (come luce_pozze.gd). LS:. Lei sveglia, non letale;
## tolto il turchese (la luce gira), il giocatore in piedi sulla passerella; quando la luce passa sotto una pozza viola si
## comincia a svuotare il viola (EnigmaPozze._comincia, come l'aspirazione). Per 3 s di gioco, ogni 6 fotogrammi: dove sta la
## luce, quanto è accesa, sotto che pozza (colore, piena, si svuota); scatto dagli occhi quando è accesa sotto una pozza
## che si svuota o vuota, e uno ogni 30 fotogrammi.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 960x540 --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/luce_svuota.gd <cartella>

var cart := ""
var e: EnigmaPozze
var g: Player
var _f0 := 0


func _ready() -> void:
	_run.call_deferred()


func _tg() -> float:
	return (Engine.get_physics_frames() - _f0) / 60.0


func _scatta(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cart.path_join(nome + ".jpg"), 0.9)
	print("LS: scatto %s" % nome)


func _pozza(q: Vector3) -> Array:
	for t: WaterTank in e.pozze():
		var l := t.to_local(q)
		if absf(l.x) <= t.inner_size.x * 0.5 and absf(l.z) <= t.inner_size.z * 0.5:
			var c := String(t.get_meta(&"colore_pozza", ""))
			var st := "piena"
			if c in e.svuotando:
				st = "si svuota"
			elif c in e.tolti or t.fill < e.pieno - 0.05:
				st = "vuota" if t.fill < 0.05 else "non piena"
			return [t, c, st]
	return [null, "", "sotto il grigliato"]


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var env := WorldEnvironment.new()
	env.environment = RiscaldamentoShader.ambiente()
	add_child(env)
	var poz := (load("res://scenes/risalita/stanza_pozze.tscn") as PackedScene).instantiate() as Node3D
	poz.name = "StanzaPozze"
	poz.set(&"costruzione_a_pezzi", true)
	add_child(poz)
	await poz.call(&"costruisci_a_pezzi")
	e = poz.find_child("EnigmaPozze", true, false) as EnigmaPozze
	g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(g)
	await get_tree().process_frame
	GameState.player = g
	g.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	g.water_pack.set_equipped(true, false)
	g.camera.make_current()
	Grafica.imposta("fov", 75.0)
	var lei := e.lei
	lei.letale = false
	lei.acqua.letale = false
	lei.acqua.prima_volta_dimostrativa = false
	lei.prima_attesa = 0.5
	# in piedi sulla passerella sud, guardando le pozze (20 gradi in giù)
	g.teleport(e.to_global(Vector3(0, 0.05, 3.35)), 0.0, 0.0)
	await get_tree().physics_frame
	g.look_at_point(g.camera.global_position + (e.global_position - g.global_position).normalized() * 2.0 + Vector3.DOWN * 0.73)
	# tolto il turchese: lei si sveglia
	e.call(&"_comincia", "turchese")
	for i in 60 * 15:
		await get_tree().physics_frame
		if "turchese" in e.tolti:
			break
	print("LS: tolto il turchese %s; LeiPozze %s" % ["turchese" in e.tolti, lei.nome_fase()])
	RenderingServer.render_loop_enabled = false
	var partito := false
	for i in 60 * 120:
		await get_tree().physics_frame
		var l := AcquaDiLei._luce
		if l == null or not l.is_visible_in_tree() or l.light_energy < 0.3:
			continue
		var pz := _pozza(l.global_position)
		if pz[1] == "viola" and lei.acqua.fase == AcquaDiLei.Fase.LONTANA:
			partito = true
			break
	if not partito:
		print("LS: la luce non passa sotto il viola")
		get_tree().quit()
		return
	RenderingServer.render_loop_enabled = true
	_f0 = Engine.get_physics_frames()
	var l0 := AcquaDiLei._luce
	print("LS: la luce è sotto %s (viola), energia %.2f: comincia a svuotarsi il viola" % [_pozza(l0.global_position)[0].name, l0.light_energy])
	await _scatta("0_luce_sotto_il_viola_prima")
	e.call(&"_comincia", "viola")
	var n := 0
	var male := 0
	while _tg() < 3.0:
		await get_tree().physics_frame
		n += 1
		var l := AcquaDiLei._luce
		var acc := l != null and l.is_visible_in_tree() and l.light_energy > 0.01
		var pz := _pozza(l.global_position)
		var brutta: bool = acc and (pz[2] == "si svuota" or pz[2] == "vuota" or pz[2] == "non piena")
		if brutta:
			male += 1
		if n % 6 == 0 or brutta:
			print("LS: +%.2f s luce %s, energia %.2f, sotto %s %s %s, motore %s, LeiPozze %s" % [_tg(), "accesa" if acc else "spenta", l.light_energy,
					pz[0].name if pz[0] else "-", pz[1], pz[2], AcquaDiLei.Fase.keys()[lei.acqua.fase], lei.nome_fase()])
		if brutta or n % 30 == 0:
			await _scatta("%s_%03d_%s" % ["accesa_sotto_viola" if brutta else "dopo", n, pz[0].name if pz[0] else "grigliato"])
	print("LS: fotogrammi con la luce accesa sotto una pozza che si svuota o vuota: %d su %d" % [male, n])
	print("LS: finito")
	get_tree().quit()
