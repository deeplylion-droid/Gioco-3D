extends Node
## Scatti delle quinte dello show dagli occhi del giocatore, con la zona da sola (la sala intera non entra in memoria).
## Uso: xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720
##        --script res://tests/run.gd -- res://tests/scatti_show_quinte.gd <cartella> <nomi separati da virgole> [preset]

var out := ""
var zona: QuinteShow
var p: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[1]
	var nomi: PackedStringArray = a[2].split(",")
	DirAccess.make_dir_recursive_absolute(out)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[3] if a.size() > 3 else "alto")
	var r := Node3D.new()
	r.name = "ProvaQuinte"
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	r.add_child(we)
	Grafica.applica_tutto() if Grafica.has_method(&"applica_tutto") else null
	zona = (load("res://scenes/show_quinte/quinte_show.tscn") as PackedScene).instantiate()
	zona.position = QuinteShow.ORIGINE
	r.add_child(zona)
	if OS.get_environment("SENZA_TEATRO") != "":
		zona.set_physics_process(false)
		for c: Node in [zona.dietro, zona.sipario, zona.recita, zona.regola, zona.teatro]:
			c.free()
	if OS.get_environment("SENZA_CAMERINI") != "":
		# (per stare nella memoria del renderer software: solo il teatro)
		zona.set_physics_process(false)
		zona.camerini.set_process(false)
		for c in zona.camerini.get_children():
			c.free()
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	r.add_child(p)
	zona.stato_recita = 2
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await fotogrammi(4)
	for n in nomi:
		if has_method(StringName("_" + n)):
			await call(StringName("_" + n))
	print("SCATTI FINITI")
	get_tree().quit()


func fotogrammi(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func metti(locale: Vector3, guarda: Vector3) -> void:
	p.teleport(zona.to_global(locale) + Vector3(0, 0.03, 0))
	p.look_at_point(zona.to_global(guarda))


func secondi(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout


func scatto(nome: String, attesa := 10) -> void:
	if OS.get_environment("LUCI") != "":
		for n in get_tree().root.find_children("*", "Light3D", true, false):
			var l := n as Light3D
			if l.is_visible_in_tree() and l.light_energy > 0.001:
				print("  luce %s e=%.2f c=%s ombra=%s mask=%x" % [str(l.get_path()).right(70), l.light_energy, l.light_color.to_html(false), l.shadow_enabled, l.light_cull_mask])
	await fotogrammi(attesa)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out.path_join(nome + ".jpg"), 0.92)
	print("scatto %s %d ms" % [nome, Time.get_ticks_msec()])
	var ombre := 0
	var luci := 0
	for n in zona.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if l.is_visible_in_tree() and l.light_energy > 0.001:
			luci += 1
			ombre += int(l.shadow_enabled)
	print("  costo %s: %d draw call, %d k triangoli, %d luci (%d con ombra), texture %d MB" % [nome,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			luci, ombre, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) >> 20])


func _platea() -> void:
	zona.regola.faro.punta(zona.to_global(TeatroOmbre.passerella(0.75) + Vector3(0, 1, 0)), true)
	zona.regola.comincia(0)
	metti(Vector3(0.4, TeatroOmbre.PLATEA, 12.6), Vector3(0, 1.6, TeatroOmbre.TELO_Z))
	await scatto("platea", 24)


func _segni() -> void:
	for i in 3:
		zona.regola.comincia(i)
		metti(TeatroOmbre.passerella(OmbraEsca.SEGNI[i]), Vector3(zona.regola.x_ombra(zona.to_global(TeatroOmbre.passerella(OmbraEsca.SEGNI[i]))) * 0.75, 1.6, TeatroOmbre.TELO_Z))
		await secondi(1.6)
		await scatto("segno_%s" % ["a", "b", "c"][i], 12)


func _volo() -> void:
	# la pianta, a luci accese (solo per controllo)
	var o := DirectionalLight3D.new()
	o.rotation = Vector3(-1.2, 0.5, 0)
	zona.add_child(o)
	var c := Camera3D.new()
	c.fov = 75
	zona.add_child(c)
	c.position = Vector3(7.8, 7.0, 14.8)
	c.look_at(zona.to_global(Vector3(-1.5, 0, 0)))
	c.make_current()
	await scatto("volo", 12)
	c.position = Vector3(-7.8, 5.5, -7.2)
	c.look_at(zona.to_global(Vector3(3, 0, -4)))
	await scatto("volo_retro", 6)
	c.queue_free()
	o.queue_free()
	(p.get_node(^"Head/Camera3D") as Camera3D).make_current()


## Il segno A visto e il C, brevi (dopo la prima volta gli shader sono in cache).
func _a() -> void:
	await _un_segno(0)


func _b() -> void:
	await _un_segno(1)


func _c() -> void:
	await _un_segno(2)


func _un_segno(i: int) -> void:
	var g := zona.regola
	var q := TeatroOmbre.passerella(OmbraEsca.SEGNI[i])
	metti(q, Vector3(g.x_ombra(zona.to_global(q)) * 0.72, 1.5, TeatroOmbre.TELO_Z))
	g.comincia(i)
	await fisica(100)
	await scatto("segno_%s" % ["a", "b", "c"][i], 4)


## Tempo di gioco senza disegnare: con la scheda finta ogni fotogramma costa secondi (anche il riflesso dell'acqua).
func fisica(n: int) -> void:
	disegna(false)
	Engine.time_scale = 4.0
	for i in n / 4:
		await get_tree().physics_frame
	Engine.time_scale = 1.0
	disegna(true)


var _viste := {}


func disegna(si: bool) -> void:
	get_viewport().disable_3d = not si
	if is_instance_valid(zona.teatro):
		zona.teatro.acqua.process_mode = Node.PROCESS_MODE_INHERIT if si else Node.PROCESS_MODE_DISABLED
	for v in get_tree().root.find_children("*", "SubViewport", true, false):
		var sv := v as SubViewport
		if si and _viste.has(sv):
			sv.render_target_update_mode = _viste[sv]
		elif not si and sv.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			_viste[sv] = sv.render_target_update_mode
			sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if si:
		_viste.clear()


func _sfilata() -> void:
	var g := zona.regola
	g.comincia(2)
	metti(TeatroOmbre.passerella(OmbraEsca.SEGNI[2]), Vector3(0, 1.4, TeatroOmbre.TELO_Z))
	await fisica(260)
	g.passo_faro = 10.4
	metti(TeatroOmbre.passerella(10.4), Vector3(-0.2, 1.3, TeatroOmbre.TELO_Z))
	await fisica(70)
	await scatto("sfilata", 4)


## Lo spettacolo dalla sedia da grandi: un fotogramma per ogni secondo chiesto in SECONDI (variabile d'ambiente).
func _recita() -> void:
	metti(Vector3(0, TeatroOmbre.PLATEA, 11.6), Vector3(0, 2.7, TeatroOmbre.TELO_Z))
	(p.get_node(^"Head/Camera3D") as Camera3D).fov = 54.0
	var tempi := OS.get_environment("SECONDI")
	for s in (tempi if tempi != "" else "20,60").split(","):
		if not zona.recita.in_corso:
			zona.recita.comincia(maxf(0.0, float(s) - 1.0))
		else:
			zona.recita.t = float(s) - 1.0
		if float(s) > 51.0:
			var l := zona.regola.lei
			l.solo_ombra_calda = true
			l.altezza_fissa = -0.75
			l._altezza = -0.75
			l.anima("tirata" if float(s) > 82.3 and float(s) < 84.0 else "abbraccio", 0.0)
			l.vieni(0.0, 0.1)
		await fisica(60)
		await scatto("recita_%s" % s, 3)


## Il sipario bagnato: 0 (asciutto coi cartoni), 0,4, 0,9, 1,5, 2,4, aperto.
func _sipario() -> void:
	var g := zona.regola
	metti(SiparioBagnato.POSTO, Vector3(0, 1.72, TeatroOmbre.TELO_Z))
	g.faro.punta(g._mira(p.global_position), true)
	g.comincia(3)
	g.faro.accendi()
	zona.sipario.chiama(false)
	zona.sipario.comincia()
	await fisica(60 * 8)
	if OS.get_environment("SOLO") == "":
		await scatto("sipario_0", 3)
	await fisica(60 * 5)
	var fatti := {}
	for i in 60 * 5:
		disegna(false)
		if zona.sipario.fase < SiparioBagnato.Fase.CEDE:
			zona.sipario.bersaglio.receive_water(0.03, zona.sipario.boa.global_position, Vector3.FORWARD)
		await get_tree().physics_frame
		for s: float in ([1.6] if OS.get_environment("SOLO") != "" else [0.4, 0.9, 1.5, 2.4, 2.9]):
			if zona.sipario._dal_colpo >= s and not fatti.has(s):
				fatti[s] = true
				disegna(true)
				zona.sipario.set_process(false)
				await scatto("sipario_%s" % s, 5)
				zona.sipario.set_process(true)
	if OS.get_environment("SOLO") != "":
		return
	disegna(true)
	await scatto("sipario_aperto", 3)


func mondo(da: Vector3, a: Vector3) -> void:
	metti(da - QuinteShow.ORIGINE, a - QuinteShow.ORIGINE)


## I camerini, dagli occhi del giocatore.
func _camerini() -> void:
	mondo(Vector3(-18.9, 0, 40.3), Vector3(-22.5, 1.2, 42.4))
	await fisica(90)
	await scatto("cam_vestibolo", 3)
	mondo(Vector3(-24.0, 0, 42.1), Vector3(-30.0, 1.05, 42.0))
	await fisica(90)
	await scatto("cam_corridoio", 3)
	mondo(Vector3(-33.6, 0, 42.6), Vector3(-37.5, 1.75, 40.6))
	await fisica(60)
	await scatto("cam_buio", 3)
	zona.camerini.specchio.accendi()
	await fisica(260)
	await scatto("cam_acceso", 3)
	mondo(Vector3(-36.6, 0, 40.9), Vector3(-36.2, 1.45, 39.0))
	await fisica(60)
	await scatto("cam_specchio", 3)


## Solo lo specchio e i ricambi, con la lancia abbassata.
func _specchio() -> void:
	zona.camerini.specchio.accendi()
	mondo(Vector3(-37.4, 0, 41.2), Vector3(-36.2, 1.40, 39.0))
	await fisica(260)
	await scatto("specchio_1", 3)
	mondo(Vector3(-37.9, 0, 42.6), Vector3(-40.4, 1.35, 42.7))
	await fisica(40)
	await scatto("specchio_2", 3)


## I camerini un posto per volta (tutti insieme finiscono la memoria del renderer software): SOLO=cam_tana, cam_costumi...
func _camerini2() -> void:
	zona.camerini.specchio.accendi()
	var solo := OS.get_environment("SOLO")
	if solo in ["", "cam_ricambi"]:
		mondo(Vector3(-36.6, 0, 41.8), Vector3(-40.4, 1.4, 41.6))
		await fisica(200)
		await scatto("cam_ricambi", 3)
	if solo in ["", "cam_costumi"]:
		mondo(Vector3(-36.0, 0, 41.6), Vector3(-34.6, 1.2, 44.6))
		await fisica(200)
		await scatto("cam_costumi", 3)
	if solo in ["", "cam_foresta"]:
		mondo(Vector3(-33.9, 0, 46.3), Vector3(-39.0, 1.35, 46.35))
		await fisica(200)
		await scatto("cam_foresta", 3)
	if solo in ["", "cam_tana"]:
		mondo(Vector3(-41.6, 0, 46.9), Vector3(-46.5, 0.75, 47.7))
		await fisica(200)
		await scatto("cam_tana", 3)
	if solo in ["", "cam_carta"]:
		mondo(Vector3(-45.6, 0, 46.45), Vector3(-45.4, 0.5, 47.3))
		await fisica(200)
		await scatto("cam_carta", 3)
	if solo in ["", "cam_macchina"]:
		mondo(Vector3(-46.6, 0, 47.6), Vector3(-51.6, 1.0, 46.3))
		await fisica(200)
		await scatto("cam_macchina", 3)


## La presa in ombra: 0,5 1,2 2,0 s, sul secondo tratto.
func _presa() -> void:
	var g := zona.regola
	GameState._ripartenza_in_corso = true
	g.comincia(1)
	metti(TeatroOmbre.passerella(6.4), Vector3(0, 1.0, TeatroOmbre.TELO_Z))
	await fisica(8)
	g.faro.spegni(false)
	g.acqua._cambia(AcquaDiLei.Fase.PRESA)
	g.acqua.scena.comincia()
	for s: float in [0.6, 1.3, 2.1]:
		disegna(false)
		while g.acqua.scena._t < s:
			await get_tree().physics_frame
		disegna(true)
		await scatto("presa_%s" % s, 4)


## Lei che esce dalla fossa: solo una sagoma orlata di rosa.
func _fossa() -> void:
	var g := zona.regola
	g.ruba = false
	metti(TeatroOmbre.passerella(OmbraEsca.SEGNI[1]), Vector3(0.9, 1.5, TeatroOmbre.TELO_Z))
	await fisica(8)
	g.letale = false
	g.stato = OmbraEsca.Stato.FERMO
	g.lei.vattene(0.01)
	await fisica(120)
	# (la fine dell'ombra rubata: il telo acceso e vuoto, lei davanti)
	g.faro.accendi()
	g.faro.punta(p.global_position + Vector3(RubaOmbra.LUCE_DOVE.x, 1.12 + RubaOmbra.LUCE_DOVE.y, 0), true)
	print("chiamata: ", g.acqua.chiama(g._davanti))
	disegna(false)
	var t := 0
	while g.acqua.fase != AcquaDiLei.Fase.SU and t < 900:
		t += 1
		await get_tree().physics_frame
	disegna(true)
	var ru := RubaOmbra.new()
	ru._acceso = 1.0
	ru._nel_palmo(g, p, 0.0)
	await scatto("fossa_su", 4)


## Dietro il telo, a sipario aperto: la teglia rosa, i contorni al muro, le orme che salgono la scala.
func _dietro() -> void:
	zona.sipario.gia_aperto()
	zona.dietro.accendi(true)
	metti(Vector3(-0.6, 0, -5.4), Vector3(2.4, 0.8, -8.0))
	await fisica(60)
	await scatto("dietro_scala", 4)
	metti(Vector3(-0.6, 0, -4.6), Vector3(-3.4, 1.4, -8.2))
	await fisica(30)
	await scatto("dietro_muro", 4)


## Controllo: dentro la stanza gemella, con una camera libera (nel gioco non ci si va).
func _gemella() -> void:
	mondo(Vector3(-37.4, 0, 41.2), Vector3(-36.2, 1.40, 39.0))
	await fisica(60)
	var c := Camera3D.new()
	c.fov = 62
	zona.add_child(c)
	c.global_position = Vector3(-34.0, 1.5, 36.2)
	c.look_at(Vector3(-34.0, 1.3, 31.0))
	c.make_current()
	await scatto("gemella_porta", 3)
	c.queue_free()


## Quanto costa ogni gruppo del camerino: si spegne uno alla volta e si rilegge il conto dei triangoli.
func _conto() -> void:
	zona.camerini.specchio.accendi()
	mondo(Vector3(-37.4, 0, 41.2), Vector3(-36.2, 1.40, 39.0))
	await fisica(260)
	await _leggi("tutto")
	for n: Node3D in [zona.camerini.specchio, zona.camerini.get_node("CamerinoStella"), zona.camerini.get_node("CamerinoStella/CostumiCamerino"), p]:
		n.visible = false
		await _leggi(String(n.name))
		n.visible = true


func _leggi(che: String) -> void:
	await fotogrammi(3)
	await RenderingServer.frame_post_draw
	print("  conto %7d k  %4d  %s" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), che])


## L'ombra rubata, un fotogramma per ogni secondo chiesto in SECONDI (più «su»: lei fuori dall'acqua, sempre).
func _rubata() -> void:
	var g := zona.regola
	metti(TeatroOmbre.passerella(OmbraEsca.SEGNI[1]), Vector3(2.6, 1.3, TeatroOmbre.TELO_Z))
	await fisica(30)
	g.comincia(1)
	disegna(false)
	var voluti := []
	for q in OS.get_environment("SECONDI").split(",", false):
		voluti.append(float(q))
	var t := 0.0
	while g.stato != OmbraEsca.Stato.RUBATA:
		await get_tree().physics_frame
	while g.stato == OmbraEsca.Stato.RUBATA:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if not voluti.is_empty() and t >= float(voluti[0]):
			disegna(true)
			await scatto("rubata_%.1f" % float(voluti.pop_front()), 3)
			disegna(false)
		if g.acqua.fase == AcquaDiLei.Fase.SU and g._rubata._su > 0.9:
			disegna(true)
			await scatto("rubata_su", 3)
			return


## Il riflesso che alza la mano, e poi che se ne va verso i costumi.
func _riflesso() -> void:
	var s := zona.camerini.specchio
	s.accendi()
	mondo(Vector3(-37.2, 0, 41.2), Vector3(-36.4, 1.45, 39.0))
	disegna(false)
	await fisica(200)
	s._giacca.fase = GemellaGiacca.Fase.COPIA
	s._giacca._corpo.visible = true
	while s._giacca.fase != GemellaGiacca.Fase.MANO or s._giacca._t < 1.2:
		await get_tree().physics_frame
	disegna(true)
	await scatto("riflesso_mano", 3)
	disegna(false)
	while s._giacca.fase != GemellaGiacca.Fase.VA or s._giacca._t < 1.6:
		await get_tree().physics_frame
	disegna(true)
	await scatto("riflesso_va", 3)


## La quinta che sale, giù e a metà, dal pianerottolo.
func _quinta() -> void:
	zona.sipario.gia_aperto()
	zona.dietro.accendi(true)
	metti(Vector3(2.9, 1.5, -7.45), Vector3(5.4, 3.5, -8.0))
	await fisica(60)
	await scatto("quinta_giu", 4)
	AttesaZone.pronta(&"vasca_show")
	metti(Vector3(3.6, 1.95, -7.45), Vector3(5.6, 3.6, -8.1))
	await fisica(56)
	await scatto("quinta_su", 4)


## Lo specchio la seconda volta: il riflesso di spalle. E i nastri da vicino.
func _spalle() -> void:
	var s := zona.camerini.specchio
	s.accendi()
	mondo(Vector3(-37.2, 0, 41.2), Vector3(-36.4, 1.45, 39.0))
	await fisica(200)
	s._giacca.fase = GemellaGiacca.Fase.ANDATA
	s._giacca.uscito()
	await fisica(30)
	await scatto("riflesso_spalle", 3)
	mondo(Vector3(-34.6, 0, 43.2), Vector3(-34.9, 1.5, 44.2))
	await fisica(60)
	await scatto("nastri_vicino", 3)


## Dalla porta della platea, prima dello spettacolo: che cosa chiama.
func _ingresso() -> void:
	zona.set_physics_process(false)
	zona.stato_recita = 0
	zona.regola.faro.spegni(false)
	metti(Vector3(6.6, TeatroOmbre.PLATEA, 14.6), Vector3(1.5, 1.6, TeatroOmbre.TELO_Z))
	await fisica(90)
	await scatto("ingresso", 6)
