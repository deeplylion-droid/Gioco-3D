extends Node
## Collaudo 0.5.0 (unione d7bad508): il bambino col cubo agli acquari col renderer vero (la sala a pezzi: Sala,
## LuciSala, Gioco/EnigmaAcquari; parti_sala.gd). BA:. Senza serranda e tappa 8 gli acquari ci sono e lei è andata
## via. Momenti: 1 compare (di spalle, poi ci si gira) e da lontano mentre guarda il disegno; 2 a 6 m quando gira la
## testa; 3 un attimo prima di scappare; 4 mentre scappa; il pastello per terra da in piedi e da vicino basso da tre lati,
## con la Polaroid 14 accanto (le impronte in pianta: si sovrappongono?). Numeri: distanza quando gira la testa, tempo
## fino alla fuga, pastello e pavimento, pastello e Polaroid 14.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 960x540 --fixed-fps 60 --script res://tests/run.gd --
##   res://tests/collaudo/acquari_scatti.gd <cartella>

const PARTI_SALA := preload("res://tests/collaudo/parti_sala.gd")
var cart := ""
var ps
var p: Player
var cam2: Camera3D
var _testa := -1
var _scappa := -1


func _ready() -> void:
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _scatta(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cart.path_join(nome + ".jpg"), 0.9)
	print("BA: scatto %s" % nome)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	ps = PARTI_SALA.new()
	var radice: Node3D = await ps.carica(get_tree(), ["Sala", "LuciSala", "Gioco/EnigmaAcquari"])
	p = ps.giocatore
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var e := radice.get_node(^"Gioco/EnigmaAcquari") as EnigmaAcquari
	var b := e.bambino_disegno
	if b == null:
		print("BA: niente bambino")
		get_tree().quit(1)
		return
	ps.sempre.append(b)
	b.bambino.alza_la_testa.connect(func(): _testa = Engine.get_physics_frames())
	b.bambino.scappa.connect(func(): _scappa = Engine.get_physics_frames())
	cam2 = Camera3D.new()
	cam2.fov = 55.0
	cam2.near = 0.01
	radice.add_child(cam2)
	var qui := b.global_position
	p.camera.make_current()
	Grafica.imposta("fov", 75.0)
	print("BA: bambino in %s, comparsi %s, tappa8 finita %s, pronto %s" % [qui.snappedf(0.01), e.comparsi, e.tappa8_finita(), b.pronto_se.call() if b.pronto_se.is_valid() else "-"])
	# 1. da lontano: prima di spalle (così può comparire), poi lo si guarda
	var lontano := Vector3(13.0, 0.0, -9.0)
	ps.accendi(lontano + Vector3.UP * 1.6, qui)
	RenderingServer.render_loop_enabled = false
	p.teleport(lontano, 0.0, 0.0)
	var in_vista_al_comparire := false
	var vis_prima := false
	for i in 600:
		p.look_at_point(lontano + (lontano - qui).normalized() * 5.0 + Vector3.UP * 1.6)
		await get_tree().physics_frame
		var vis := b.bambino.is_visible_in_tree()
		if vis and not vis_prima and p.camera.is_position_in_frustum(b.bambino.global_position + Vector3.UP * 0.8):
			in_vista_al_comparire = true
		vis_prima = vis
		if b.stato == BambinoSfuggita.Stato.GUARDA and i > 30:
			break
	print("BA: comparso: %s, sotto gli occhi %s, a %.1f m" % [BambinoSfuggita.Stato.find_key(b.stato), in_vista_al_comparire, Vector2(qui.x - lontano.x, qui.z - lontano.z).length()])
	p.look_at_point(qui + Vector3.UP * 1.0)
	await _fisica(4)
	await _scatta("1_da_lontano")
	# 2. a 6 m quando gira la testa (avvicinandosi da sud, guardandolo)
	var d := 7.5
	RenderingServer.render_loop_enabled = false
	while d > 3.0 and _testa < 0:
		p.teleport(qui + Vector3(0, 0, 1) * d, 0.0, 0.0)
		p.look_at_point(b.bambino.global_position + Vector3.UP * 0.9)
		await get_tree().physics_frame
		d -= 0.02
	print("BA: gira la testa a %.2f m" % d)
	await _fisica(12)
	p.look_at_point(b.bambino.global_position + Vector3.UP * 0.9)
	ps.accendi(p.get_eye_position(), qui)
	await _scatta("2_a_6m_gira_la_testa")
	# 3. un attimo prima di scappare, 4. mentre scappa
	RenderingServer.render_loop_enabled = false
	var prima := false
	for i in 60 * 4:
		p.look_at_point(b.bambino.global_position + Vector3.UP * 0.9)
		await get_tree().physics_frame
		var dt := (Engine.get_physics_frames() - _testa) / 60.0
		if not prima and _scappa < 0 and dt >= 0.8:
			prima = true
			await _scatta("3_prima_di_scappare")
			RenderingServer.render_loop_enabled = false
		if _scappa > 0 and Engine.get_physics_frames() - _scappa >= 20:
			break
	print("BA: dalla testa alla fuga %.2f s" % ((_scappa - _testa) / 60.0 if _scappa > 0 else -1.0))
	p.look_at_point(b.bambino.global_position + Vector3.UP * 0.9)
	await _scatta("4_scappa")
	# il pastello per terra
	RenderingServer.render_loop_enabled = false
	await _fisica(60 * 4)
	var pa := b.pastello
	var pol := e.get_node_or_null(^"Polaroid14") as Node3D
	if pa == null:
		print("BA: niente pastello per terra")
	else:
		var sp := pa.get_world_3d().direct_space_state
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(pa.global_position + Vector3.UP * 0.2, pa.global_position + Vector3.DOWN * 0.5, Layers.WORLD))
		var bp := _aabb(pa)
		var bq := _aabb(pol) if pol else AABB()
		var sovrapposti := pol != null and Rect2(Vector2(bp.position.x, bp.position.z), Vector2(bp.size.x, bp.size.z)).intersects(Rect2(Vector2(bq.position.x, bq.position.z), Vector2(bq.size.x, bq.size.z)))
		print("BA: pastello in %s, pavimento a %s, mesh giù fino a %.1f mm dal pavimento; Polaroid 14 in %s, distanza %.2f m, impronte in pianta sovrapposte %s; bambino %s" % [
				pa.global_position.snappedf(0.001), h.position.snappedf(0.001) if not h.is_empty() else "NON TROVATO",
				(bp.position.y - h.position.y) * 1000.0 if not h.is_empty() else NAN, pol.global_position.snappedf(0.001) if pol else "-",
				Vector2(pa.global_position.x - pol.global_position.x, pa.global_position.z - pol.global_position.z).length() if pol else -1.0,
				sovrapposti, BambinoSfuggita.Stato.find_key(b.stato)])
		var da := pa.global_position + Vector3(0.0, 0.0, 1.0) * 1.4
		p.teleport(Vector3(da.x, qui.y, da.z), 0.0, 0.0)
		await _fisica(4)
		p.look_at_point(pa.global_position)
		ps.accendi(p.get_eye_position(), pa.global_position)
		await _scatta("5_pastello_da_in_piedi")
		var q := pa.global_position
		for v in [["a", Vector3(1, 0, 0)], ["b", Vector3(-1, 0, 0)], ["c", Vector3(0, 0, 1)]]:
			cam2.global_position = q + (v[1] as Vector3) * 0.22 + Vector3.UP * 0.04
			cam2.look_at(q + Vector3.UP * 0.005, Vector3.UP)
			cam2.make_current()
			ps.accendi(cam2.global_position, q)
			await _scatta("6_pastello_vicino_%s" % v[0])
		if pol:
			var m := q.lerp(pol.global_position, 0.5)
			cam2.global_position = m + Vector3.UP * 0.9 + Vector3(0, 0, 0.3)
			cam2.look_at(m, Vector3.UP)
			cam2.make_current()
			await _scatta("7_pastello_e_polaroid_14")
	print("BA: finito")
	get_tree().quit()


func _aabb(n: Node3D) -> AABB:
	var a := AABB(n.global_position, Vector3.ZERO)
	var primo := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh and m.is_visible_in_tree():
			var b := m.global_transform * m.get_aabb()
			a = b if primo else a.merge(b)
			primo = false
	return a
