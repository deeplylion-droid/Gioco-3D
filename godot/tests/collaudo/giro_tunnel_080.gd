extends "res://tests/squadre/tunnel/giro_mare.gd"
## Collaudo 0.8.0 (squadra interfaccia, che il tunnel non l'ha costruito): tutta la strada dagli occhi del giocatore, arredi
## compresi, un punto ogni PASSO metri: davanti, e giù ai piedi. Poi la stazione, punto per punto, e i suoi oggetti da vicino.
## Uso: tools/scatto_sicuro.sh res://tests/collaudo/giro_tunnel_080.gd cartella=/tmp/x [luce=1] [parte=strada|stazione] [passo=24]


func _run() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var cartella: String = o.get("cartella", "/tmp/giro_tunnel")
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset(o.get("preset", "alto"))
	RenderingServer.render_loop_enabled = false       # mentre costruisce niente disegno: con tutto il tunnel llvmpipe passa i 12,5 GB
	await _carica([], true)
	sala.set_physics_process(false)
	sala.ferma_gommoni(0.0)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	Nave.attiva = true
	Nave.ferma(7.0)
	if o.get("luce", "0") == "1":
		var l := OmniLight3D.new()
		l.omni_range = 16.0
		l.light_energy = 1.3
		l.omni_attenuation = 0.8
		cam.add_child(l)
	var da_s := float(o.get("da", "8")) if o.get("parte", "strada") == "strada" else 190.0
	var a_s := float(o.get("a", "556")) if o.get("parte", "strada") == "strada" else 215.0
	_tieni_attorno(da_s, a_s, float(o.get("raggio", "34")))
	RenderingServer.render_loop_enabled = true
	var viste := {}
	if o.get("parte", "strada") == "strada":
		var passo := float(o.get("passo", "24"))
		var i := 0
		var s := float(o.get("da", "8"))
		while s < float(o.get("a", "556")):
			var u := -4.9 if i % 2 == 0 else 4.9
			viste["s%03d_a_avanti" % int(s)] = [s, u, 1.6, s + 13.0, u * 0.25, 1.7, 78.0]
			viste["s%03d_b_giu" % int(s)] = [s, u, 1.6, s + 3.6, u * 0.55, 0.0, 78.0]
			i += 1
			s += passo
		for nome: String in viste:
			_vai(viste[nome])
			await _foto(cartella, nome)
	else:
		var st := sala.find_children("*", "StazioneTunnel", true, false)[0] as StazioneTunnel
		var p := StazioneTunnel.strada()
		for i in p.size():
			var occhi: Vector3 = p[i] + Vector3.UP * (0.85 if st.nel_collo(p[i]) else 1.6)
			var verso: Vector3 = (p[i + 1] if i + 1 < p.size() else p[i] + (p[i] - p[i - 1])) - p[i]
			verso.y = 0.0
			for g: float in [0.0, 90.0, -90.0]:
				cam.fov = 78.0
				cam.look_at_from_position(occhi, occhi + verso.normalized().rotated(Vector3.UP, deg_to_rad(g)) * 2.0 + Vector3.DOWN * 0.35)
				await _foto(cartella, "st%d_%d" % [i, int(g)])
		var centro := Vector3(StazioneTunnel.MX - 2.4, StazioneTunnel.Y + 1.6, StazioneTunnel.CZ)
		for v: Array in [["vasca", Vector3(StazioneTunnel.VASCA.x, StazioneTunnel.Y + 0.45, StazioneTunnel.VASCA.y)],
				["panca", Vector3(StazioneTunnel.PANCA.x, StazioneTunnel.Y + 0.4, StazioneTunnel.PANCA.y)], ["quadro", StazioneTunnel.QUADRO],
				["davanzale", StazioneTunnel.bordo(PI * 0.35, 0.85)], ["davanzale2", StazioneTunnel.bordo(PI * 0.62, 0.85)], ["cima", centro + Vector3(-0.5, 3.0, 0.3)]]:
			var c: Vector3 = v[1]
			var da := centro if v[0] != "quadro" else c + Vector3(-1.5, 0.05, 0.4)
			if da.distance_to(c) > 1.5 and v[0] != "cima":
				da = c + (da - c).normalized() * 1.5
			cam.fov = 60.0
			cam.look_at_from_position(da, c, Vector3.UP if v[0] != "cima" else Vector3.LEFT)
			await _foto(cartella, "vicino_" + v[0])
	print("SCATTI: finito")
	OS.kill(OS.get_process_id())


func _foto(cartella: String, nome: String) -> void:
	giocatore.global_position = cam.global_position - Vector3(0, 1.6, 0)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.9)
	print("salvato ", nome, " cam ", cam.global_position.snapped(Vector3.ONE * 0.1), " ", Time.get_ticks_msec())


## Fuori dallo scenario tutto quello che sta a più di [param raggio] m dal tratto (llvmpipe non prepara le sue pipeline).
func _tieni_attorno(da: float, a: float, raggio: float) -> void:
	var punti: Array[Vector3] = []
	var s := da
	while s <= a:
		punti.append(sala.punto(s))
		s += 4.0
	var via := 0
	var restano := 0
	for g: GeometryInstance3D in sala.find_children("*", "GeometryInstance3D", true, false):
		var b := (g.global_transform * g.get_aabb()).abs()
		var vicino := false
		for p in punti:
			var q := p.clamp(b.position, b.end)
			if Vector2(q.x - p.x, q.z - p.z).length() < raggio:
				vicino = true
				break
		if vicino:
			restano += 1
		else:
			RenderingServer.instance_set_scenario(g.get_instance(), RID())
			via += 1
	print("salvataggio di memoria: via ", via, ", restano ", restano)
