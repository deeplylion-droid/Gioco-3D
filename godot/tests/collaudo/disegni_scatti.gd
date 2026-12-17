extends Node
## Collaudo 0.5.0 (unione d7bad508): i disegni del bambino col cubo col renderer vero, uno per processo (la sala a
## pezzi: parti_sala.gd). DS:. Per il disegno scelto:
##   D1: Interni (il corridoio del risveglio); D2: Tecnici (dopo la sala pompe); D3: Sala, LuciSala e Gioco/StoriaD3 (a
##   destra della porta della torre); D4: la sala dell'inseguimento da sola (in cima alla scaletta del bacino); DF: la
##   Risalita da sola coi suoi corridoi (corridoio del fiume).
## Scatti, al buio com'è (blackout) e, per gli ravvicinati, anche con una lampadina di collaudo sulla camera (nel nome
## "_lampada"): dagli occhi in piedi a 3 m e a 1,2 m; i quattro angoli col nastro a 15 cm, di sbieco; radente lungo il
## muro dai due lati (il retro del foglio contro il muro); il pastello basso e vicino dai due lati e da sopra; le
## impronte da in piedi. Le immagini non sono schiarite.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 960x540 --script res://tests/run.gd --
##   res://tests/collaudo/disegni_scatti.gd <cartella> <D1|D2|D3|D4|DF>

const PARTI_SALA := preload("res://tests/collaudo/parti_sala.gd")
const INSEGUIMENTO := "res://scenes/sala/inseguimento/sala_inseguimento.tscn"
var cart := ""
var cam: Camera3D
var lamp: OmniLight3D
var ps


func _ready() -> void:
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _scatta(nome: String, da: Vector3, verso: Vector3, con_lampada := false) -> void:
	cam.global_position = da
	cam.look_at(verso, Vector3.UP if absf((verso - da).normalized().y) < 0.97 else Vector3.FORWARD)
	cam.make_current()
	lamp.visible = con_lampada
	if ps:
		ps.accendi(da, verso)
	RenderingServer.render_loop_enabled = true
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cart.path_join(nome + ("_lampada" if con_lampada else "") + ".jpg"), 0.9)
	print("DS: scatto %s%s" % [nome, "_lampada" if con_lampada else ""])


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	var quale := a[2] if a.size() > 2 else "D1"
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	var radice: Node3D
	match quale:
		"D1", "D2", "D3":
			ps = PARTI_SALA.new()
			var parti: Array = {"D1": ["Interni"], "D2": ["Tecnici"], "D3": ["Sala", "LuciSala", "Gioco/StoriaD3"]}[quale]
			radice = await ps.carica(get_tree(), parti)
		"D4":
			radice = Node3D.new()
			radice.name = "SoloInseguimento"
			get_tree().root.add_child(radice)
			_ambiente(radice)
			radice.add_child((load(INSEGUIMENTO) as PackedScene).instantiate())
		"DF":
			radice = Node3D.new()
			radice.name = "SoloRisalita"
			get_tree().root.add_child(radice)
			_ambiente(radice)
			var ris := (load("res://scenes/risalita/risalita.tscn") as PackedScene).instantiate() as Node3D
			radice.add_child(ris)
			var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
			radice.add_child(p)
			GameState.player = p
			await _fisica(10)
			ris.call(&"carica_subito")
			for i in 3000:
				await get_tree().process_frame
				if ris.get(&"fiume") != null:
					break
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _fisica(120)
	var d: DisegnoBambino = null
	for i in 600:
		d = radice.find_child("Storia" + quale, true, false) as DisegnoBambino
		if d:
			break
		await get_tree().process_frame
	if d == null:
		print("DS: %s non trovato" % quale)
		get_tree().quit(1)
		return
	if ps:
		ps.sempre.append(d)
	# il giocatore davanti al disegno, fermo (niente cadute nel vuoto delle parti caricate da sole: nessuna scena di morte
	# sopra gli scatti); l'HUD spento
	var pg := GameState.player
	if pg and is_instance_valid(pg):
		pg.teleport(d.global_position - Vector3.UP * d.altezza + d.global_basis.z * 1.5 + Vector3.UP * 0.05, 0.0, 0.0)
		pg.process_mode = Node.PROCESS_MODE_DISABLED
		pg.visible = false
		var hud := pg.get_node_or_null(^"HUD")
		if hud:
			hud.visible = false
	# il bambino del corridoio non serve
	for b in radice.find_children("Bambino*", "", true, false):
		b.set_process(false)
		b.set_physics_process(false)
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.01
	radice.add_child(cam)
	lamp = OmniLight3D.new()
	lamp.omni_range = 2.5
	lamp.light_energy = 0.6
	lamp.shadow_enabled = true
	cam.add_child(lamp)
	lamp.position = Vector3(0.1, 0.15, 0.0)
	# le misure sulle mesh vere (col renderer vero le mesh hanno i loro vertici; senza schermo no)
	if ps:
		ps.accendi(d.global_position, d.global_position)
	var dm = load("res://tests/collaudo/disegni_misure.gd").new()
	dm._misura(d, radice)
	dm.free()
	var c := d.global_position
	var z := d.global_basis.z.normalized()
	var x := d.global_basis.x.normalized()
	var m := d.misura()
	var piedi := c - Vector3.UP * d.altezza
	print("DS: %s in %s, normale %s, altezza %.2f, pastello %s, impronte %s" % [quale, c.snappedf(0.001), z.snappedf(0.01), d.altezza, d.pastello, d.impronte])
	# dagli occhi
	await _scatta("%s_1_occhi_3m" % quale, piedi + z * 3.0 + Vector3.UP * 1.6, c)
	await _scatta("%s_2_occhi_1m2" % quale, piedi + z * 1.2 + Vector3.UP * 1.6, c)
	await _scatta("%s_2_occhi_1m2" % quale, piedi + z * 1.2 + Vector3.UP * 1.6, c, true)
	# i quattro angoli col nastro, di sbieco
	var k := 0
	for sx in [-1.0, 1.0]:
		for sy in [1.0, -1.0]:
			var angolo: Vector3 = c + x * (m.x * 0.5 * sx) + Vector3.UP * (m.y * 0.5 * sy)
			var da: Vector3 = angolo + z * 0.12 + x * (0.06 * sx) + Vector3.UP * (0.05 * sy)
			await _scatta("%s_3_nastro_%d" % [quale, k], da, angolo, true)
			k += 1
	# radente lungo il muro, dai due lati
	for sx in [-1.0, 1.0]:
		var lato: Vector3 = c + x * (m.x * 0.5 + 0.45) * sx + z * 0.03
		await _scatta("%s_4_radente_%s" % [quale, "sx" if sx < 0 else "dx"], lato, c + z * 0.005, true)
	# il pastello
	var pa := d.get_node_or_null(^"Pastello") as Node3D
	if pa:
		var q := pa.global_position
		for v in [[x, "lato_a"], [-x, "lato_b"], [z, "davanti"]]:
			var dir: Vector3 = v[0]
			await _scatta("%s_5_pastello_%s" % [quale, v[1]], q + dir * 0.22 + Vector3.UP * 0.04, q + Vector3.UP * 0.005, true)
		await _scatta("%s_5_pastello_sopra" % quale, q + z * 0.15 + Vector3.UP * 0.35, q, true)
		await _scatta("%s_5_pastello_occhi" % quale, piedi + z * 1.0 + Vector3.UP * 1.6, q)
	# le impronte
	if d.impronte:
		var imp := d.find_children("Impronta*", "Decal", false, false)
		if not imp.is_empty():
			var meta := (imp[0] as Node3D).global_position.lerp((imp[-1] as Node3D).global_position, 0.5)
			var lungo := (imp[-1] as Node3D).global_position - (imp[0] as Node3D).global_position
			var fianco := lungo.cross(Vector3.UP).normalized()
			# (dal lato con più spazio, dentro la stanza: il primo giro, 1,4 m di lato a caso, finiva fuori dal corridoio del
			# fiume e vedeva il cielo dell'ambiente da dietro i muri)
			var sp := d.get_world_3d().direct_space_state
			var occ := meta + Vector3.UP * 1.6
			var libero := {}
			for sgn in [1.0, -1.0]:
				var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(occ, occ + fianco * sgn * 3.0, Layers.WORLD))
				libero[sgn] = 3.0 if h.is_empty() else occ.distance_to(h.position)
			var lato: float = 1.0 if float(libero[1.0]) >= float(libero[-1.0]) else -1.0
			var dist := minf(1.4, float(libero[lato]) * 0.8)
			print("DS: impronte, occhi dal lato %+.0f a %.2f m (spazio libero %.2f / %.2f m)" % [lato, dist, libero[1.0], libero[-1.0]])
			await _scatta("%s_6_impronte_occhi" % quale, occ + fianco * lato * dist, meta)
			await _scatta("%s_6_impronte_vicine" % quale, (imp[0] as Node3D).global_position + fianco * 0.4 + Vector3.UP * 0.35, (imp[0] as Node3D).global_position, true)
	print("DS: finito")
	get_tree().quit()


func _ambiente(dove: Node) -> void:
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	dove.add_child(we)
