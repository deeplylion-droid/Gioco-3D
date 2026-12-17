extends Node
## Collaudo 0.5.0 (unione d7bad508): lo squalo nel fiume lento col renderer vero (tests/scene/fiume_gioco_prova.tscn:
## il fiume del gioco col giocatore vero sulla ciambella, l'ambiente della sala e il blackout; paratie 1 e 3 a sinistra).
## Tre posti: "chiaro" (gli ultimi metri prima della paratia 1, coi cartelli verdi), "buio" (a metà del tratto dopo),
## "curva" (lo squalo nella curva più stretta del giro). In ognuno la ciambella si ferma e lo squalo è tenuto a 3, 6 e
## 12 m mentre segue, poi nell'attacco a 6 e 3 m (com'è nel gioco: l'emersione e la testa fuori). Per ogni momento
## (QS:): dagli occhi (il giocatore si gira a guardarlo), radente (una camera 12 cm sopra il pelo, 1,6 m di lato: la
## scia sul pelo, la pinna che esce), dall'alto (2,2 m sopra, 1,5 m di lato: il corpo dentro il fondo o le sponde). In
## più l'imbarco (calmo) e il morso dagli occhi.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 960x540 --fixed-fps 60 --script res://tests/run.gd --
##   res://tests/collaudo/squalo_scatti.gd <cartella> [posti separati da virgola]

const S := SqualoFiume.Stato
var cart := ""
var cam2: Camera3D
var fiume: FiumeLento
var sq: SqualoFiume
var p: Player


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
	print("QS: scatto %s" % nome)


func _da(nome: String, da: Vector3, verso: Vector3) -> void:
	cam2.global_position = da
	cam2.look_at(verso, Vector3.UP)
	cam2.make_current()
	await _scatta(nome)
	p.camera.make_current()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1] if a.size() > 1 else OS.get_user_data_dir()
	var posti := (a[2] if a.size() > 2 else "chiaro,buio,curva").split(",")
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	get_tree().change_scene_to_file("res://tests/scene/fiume_gioco_prova.tscn")
	for i in 3000:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene:
			p = GameState.player
			break
	await _fisica(10)
	var level := get_tree().current_scene
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	level.add_child(we)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	fiume = level.get_node(^"Fiume/FiumeLento") as FiumeLento
	sq = fiume.squalo as SqualoFiume
	(fiume.get_node(^"Paratia1") as ParatiaFiume).a_destra = false
	(fiume.get_node(^"Paratia3") as ParatiaFiume).a_destra = false
	for i in 400:
		if p.input_enabled:
			break
		await get_tree().process_frame
	cam2 = Camera3D.new()
	cam2.fov = 60.0
	cam2.near = 0.03
	level.add_child(cam2)
	p.camera.make_current()
	Grafica.imposta("fov", 75.0)
	p.teleport((level.get_node(^"Fiume/Marker/Imbarco") as Node3D).global_position, 0.0, 0.0)
	await get_tree().physics_frame
	fiume.sali(p)
	await _fisica(120)
	await _scatta("0_imbarco_calmo")
	print("QS: imbarco: squalo %s, visibile %s" % [S.find_key(sq.stato), sq.squalo.visible])
	RenderingServer.render_loop_enabled = false
	# la curva più stretta del giro (fra i tratti giusti): dove la direzione gira di più in 6 m
	var curva := _curva_piu_stretta()
	print("QS: curva più stretta: %s a %.1f m (%.0f gradi in 6 m)" % [curva[0].name if curva[0] else "-", curva[1], curva[2]])
	var fatti := {}
	for i in 60 * 400:
		await get_tree().physics_frame
		if fiume.arrivato:
			break
		var t := fiume.tratto
		if t == null or t == fiume.imbarco:
			continue
		if sq.stato == S.ASSENTE:
			continue
		if posti.has("chiaro") and not fatti.has("chiaro") and t.paratia != null and fiume.s > t.lunghezza() - 12.0 and not t.ramo_sbagliato:
			fatti["chiaro"] = true
			await _posto("chiaro")
		elif posti.has("buio") and fatti.has("chiaro") and not fatti.has("buio") and t.paratia == null and not t.ramo_sbagliato and fiume.s > t.lunghezza() * 0.5:
			fatti["buio"] = true
			await _posto("buio")
		elif posti.has("curva") and not fatti.has("curva") and curva[0] == t and fiume.s > curva[1] + 6.0:
			fatti["curva"] = true
			await _posto("curva")
		if fatti.size() >= posti.size():
			break
	# il morso, dagli occhi
	if posti.has("morso"):
		RenderingServer.render_loop_enabled = false
		sq.set(&"_prossimo", 0.0)
		for i in 60 * 60:
			await get_tree().physics_frame
			if sq.stato == S.MORSO:
				break
		for k in 3:
			await _fisica(9)
			await _scatta("9_morso_%d" % k)
	print("QS: posti fatti %s" % [fatti.keys()])
	print("QS: finito")
	get_tree().quit()


func _curva_piu_stretta() -> Array:
	var meglio: TrattoFiume = null
	var ms := 0.0
	var mg := 0.0
	for t in fiume.find_children("*", "TrattoFiume", true, false):
		var tf := t as TrattoFiume
		if tf.ramo_sbagliato or tf == fiume.imbarco:
			continue
		var s0 := 6.0
		while s0 < tf.lunghezza() - 6.0:
			var g := rad_to_deg(tf.direzione(s0 - 3.0).angle_to(tf.direzione(s0 + 3.0)))
			if g > mg:
				mg = g
				meglio = tf
				ms = s0
			s0 += 1.0
	return [meglio, ms, mg]


func _posto(dove: String) -> void:
	print("QS: %s: tratto %s a %.1f/%.1f m, squalo %s" % [dove, fiume.tratto.name, fiume.s, fiume.tratto.lunghezza(), S.find_key(sq.stato)])
	if sq.stato == S.ASSENTE:
		sq.comincia()
		await _fisica(60 * 3)
	fiume.set_physics_process(false)
	sq.distanza_min = 1.0
	# (se stava caricando o attaccando: di nuovo a seguire, e un secondo perché la testa torni sotto e la scia si rifaccia)
	if sq.stato != S.SEGUE:
		sq._cambia(S.SEGUE)
		sq.call(&"_anima", SqualoFiume.ANIM_NUOTA)
		sq.set(&"_prossimo", 999.0)
		await _fisica(90)
	for d in [3.0, 6.0, 12.0]:
		sq.set_physics_process(true)
		sq._cambia(S.SEGUE)
		sq.call(&"_anima", SqualoFiume.ANIM_NUOTA)
		sq.set(&"_affondo", 0.0)
		sq.set(&"_prossimo", 999.0)
		sq.distanza = d
		sq.dietro = d
		await _fisica(30)
		sq.set_physics_process(false)
		await _fisica(20)
		await _tre(dove, "segue_%02dm" % int(d), false)
	for d in [6.0, 3.0]:
		sq.set_physics_process(true)
		sq.dietro = sq.distanza_attacco
		sq._cambia(S.ATTACCO)
		sq.call(&"_anima", SqualoFiume.ANIM_EMERGE)
		var ap := sq.get(&"_anim") as AnimationPlayer
		if ap:
			ap.queue(SqualoFiume.ANIM_ATTACCO)
		for i in 60 * 5:
			await get_tree().physics_frame
			if sq.stato != S.ATTACCO or (sq.dietro <= d and sq._t >= 0.25):
				break
		sq.set_physics_process(false)
		await _tre(dove, "attacco_%dm" % int(d), true)
	# respinto e urto: va giù (affondo fino a 0,9 m) appena dietro la ciambella: il corpo e il fondo
	for cosa in ["respinto", "urto"]:
		sq.set_physics_process(true)
		sq.dietro = 2.5
		sq._cambia(S.RESPINTO if cosa == "respinto" else S.URTO)
		sq.call(&"_anima", SqualoFiume.ANIM_RESPINTO, 0.05)
		for af in [0.4, 0.9]:
			for i in 60 * 3:
				await get_tree().physics_frame
				if float(sq.get(&"_affondo")) >= af - 0.01:
					break
			sq.set_physics_process(false)
			await _tre(dove, "%s_affondo_%02d" % [cosa, int(af * 10)], false)
			sq.set_physics_process(true)
	sq.set_physics_process(true)
	sq._cambia(S.SEGUE)
	sq.call(&"_anima", SqualoFiume.ANIM_NUOTA)
	sq.distanza = 12.0
	sq.distanza_min = 4.0
	sq.riparti(true)
	fiume.set_physics_process(true)
	RenderingServer.render_loop_enabled = false


func _tre(dove: String, cosa: String, attacco: bool) -> void:
	var q := sq.squalo.global_position
	var muso := sq.get(&"_muso") as Node3D
	var guarda := muso.global_position if attacco and muso else q + Vector3.UP * 0.15
	p.look_at_point(guarda)
	await _fisica(2)
	var cp := p.camera.global_position
	print("QS: %s %s: squalo a %.2f m dalla camera (dietro %.2f), origine %s, pelo della guida %.3f, scia %s" % [dove, cosa, q.distance_to(cp), sq.dietro,
			q.snappedf(0.001), (fiume.dietro(sq.dietro)).y, (sq.get(&"_scia") as Node3D).global_position.snappedf(0.001)])
	# il corpo (le mesh dello squalo, posa di adesso) contro il fondo e le sponde
	var corpo := AABB()
	var primo := true
	for mi in sq.squalo.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh and m.is_visible_in_tree():
			var bb := m.global_transform * m.get_aabb()
			corpo = bb if primo else corpo.merge(bb)
			primo = false
	var sp := sq.get_world_3d().direct_space_state
	var hf := sp.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.0, q + Vector3.DOWN * 3.0, Layers.WORLD))
	var lat := sq.squalo.global_basis.x.normalized()
	var hs := sp.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.05, q + Vector3.UP * 0.05 + lat * 3.0, Layers.WORLD))
	var hd := sp.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.05, q + Vector3.UP * 0.05 - lat * 3.0, Layers.WORLD))
	print("QS: %s %s: corpo (AABB) giù fino a y %.2f, fondo a y %s (margine %s); affondo %.2f; sponde a %s / %s m, AABB largo %.2f x %.2f" % [dove, cosa, corpo.position.y,
			"%.2f" % hf.position.y if not hf.is_empty() else "-", "%+.2f" % (corpo.position.y - hf.position.y) if not hf.is_empty() else "-", float(sq.get(&"_affondo")),
			"%.2f" % q.distance_to(hs.position) if not hs.is_empty() else "-", "%.2f" % q.distance_to(hd.position) if not hd.is_empty() else "-", corpo.size.x, corpo.size.z])
	await _scatta("%s_%s_occhi" % [dove, cosa])
	var lato := sq.squalo.global_basis.x.normalized()
	lato.y = 0.0
	lato = lato.normalized()
	var pelo := fiume.dietro(sq.dietro).y
	await _da("%s_%s_radente" % [dove, cosa], Vector3(q.x, pelo + 0.12, q.z) + lato * 1.6, Vector3(q.x, pelo + 0.05, q.z))
	await _da("%s_%s_alto" % [dove, cosa], q + lato * 1.5 + Vector3.UP * 2.2, q + Vector3.DOWN * 0.2)
	RenderingServer.render_loop_enabled = false
