extends Node
## Scatti dei gesti di lei nelle pozze (GestiPozze) dagli occhi del giocatore, in blackout col gioco vero.
## Uso (render.lock): ... --script res://tests/run.gd -- res://tests/collaudo/scatti_gesti_pozze.gd <cartella> [gesti,separati]
## Gesti: sandali, cerca, applauso, offre.

const F := AcquaDiLei.Fase
var g: Player
var e: EnigmaPozze
var acqua: AcquaDiLei
var cart := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	DirAccess.make_dir_recursive_absolute(cart)
	var quali: Array = (a[2] if a.size() > 2 else "sandali,cerca,applauso,offre").split(",")
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	preload("res://scripts/game/stato_storia.gd").agnellino_pozze = true
	var env := WorldEnvironment.new()
	env.environment = RiscaldamentoShader.ambiente()
	add_child(env)
	var poz := (load("res://scenes/risalita/stanza_pozze.tscn") as PackedScene).instantiate() as Node3D
	add_child(poz)
	await get_tree().process_frame
	e = poz.get_node(^"EnigmaPozze") as EnigmaPozze
	acqua = e.lei.acqua
	g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(g)
	await get_tree().process_frame
	GameState.player = g
	g.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	g.water_pack.set_equipped(true, false)
	g.camera.make_current()
	for h in get_tree().root.find_children("HUD", "CanvasLayer", true, false):
		(h as CanvasLayer).visible = false
	e.lei.prima_attesa = 100000.0
	acqua.pausa_dopo = 0.1
	acqua.avviso = 1.0
	acqua.spegnimento = 0.2
	acqua.silenzio = 0.2
	acqua.prima_volta_dimostrativa = "sandali" in quali
	_buio(true)
	for t: WaterTank in e.pozze_del_colore(WaterMix.VIOLA):
		t.drain_time = 0.2
		t.fill = e.pieno - 0.03
	for i in 600:
		if WaterMix.VIOLA in e.tolti:
			break
		await get_tree().physics_frame
	if "sandali" in quali:
		await _metti(Vector3(1.9, 0, 3.3), Vector3(3.2, 0.0, 0.0))
		g.teleport(e.to_global(Vector3(-3.35, 0.05, -1.0)), 0.0, 0.0)
		var m := e.lei.gesti._marker_sandali
		var dav := e.to_local(m.global_position) + e.global_basis.inverse() * m.global_basis.z * 0.2
		await _metti(dav + Vector3(0.3, 0, 1.5), dav + Vector3(0, 0.05, 0))
		await _scatta("sandali_prima")
		acqua.chiama(m)
		await _tempi("sandali", [1.65, 2.5, 3.2])
	if "cerca" in quali:
		acqua.prima_volta_dimostrativa = false
		await _metti(Vector3(0, 0, 3.6), Vector3(0, 0.0, 2.65))
		acqua.chiama(e.lei.uscita_di(e.get_node(^"Pozza_2_4") as WaterTank))
		await _tempi("cerca", [0.6, 1.0, 1.9, 2.6])
	if "applauso" in quali:
		await _metti(Vector3(0, 0, 3.35), Vector3(0, 0.25, 0.0))
		e.call(&"_fine_ricarica")
		await _fase(F.ESCE)
		await _dopo("applauso", [0.55, 1.1, 1.5, 2.45])
		await _fase(F.LONTANA)
	if "offre" in quali:
		await _metti(Vector3(-0.2, 0, -3.35), Vector3(1.1, 0.0, -2.7))
		e.stato = EnigmaPozze.Stato.RISOLTO
		print("SCATTO offri ", e.lei.gesti.offri())
		var qui := e.to_local(e.lei.gesti._marker_porta.global_position)
		await _metti(qui + Vector3(0.95, 0, -0.75), qui + Vector3(0, 0.12, -0.1))
		await _fase(F.SU)
		await _dopo("offre", [1.8])
	get_tree().quit()


## Le uscite: ESCE per intero, poi i tempi contati da SU.
func _tempi(nome: String, t: Array) -> void:
	await _fase(F.SU)
	await _dopo(nome, t)
	await _fase(F.LONTANA)


func _dopo(nome: String, tempi: Array) -> void:
	var t := 0.0
	for q: float in tempi:
		while t < q:
			await get_tree().physics_frame
			t += 1.0 / 60.0
		await _scatta("%s_%.1f" % [nome, q])


func _buio(si: bool) -> void:
	g.camera.cull_mask = 0 if si else 0xFFFFF


func _fase(f: F) -> void:
	for i in 1500:
		if acqua.fase == f:
			return
		await get_tree().physics_frame


func _metti(q: Vector3, guarda: Vector3) -> void:
	g.teleport(e.to_global(q) + Vector3(0, 0.05, 0), 0.0, 0.0)
	for i in 20:
		await get_tree().physics_frame
	g.look_at_point(e.to_global(guarda))
	for i in 20:
		await get_tree().physics_frame


func _scatta(nome: String) -> void:
	_buio(false)
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cart.path_join(nome + ".png"))
	print("SCATTO %s fase %s gesto %s" % [nome, F.find_key(acqua.fase), e.lei.gesti.gesto])
	_buio(true)
