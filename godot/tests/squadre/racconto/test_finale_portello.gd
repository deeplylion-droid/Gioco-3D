extends Node
## Il finale «Tutti giù per terra» dentro il tunnel vero: dallo schianto al titolo, nella stanza dopo il portello.
## Con lo schermo e una cartella in fondo scatta anche le fasi nella stanza vera.
## Uso: godot --headless --path godot --fixed-fps 20 --script res://tests/run.gd -- res://tests/squadre/racconto/test_finale_portello.gd

const LEVEL := "res://scenes/test/sottomarino_prova.tscn"
var _male := 0


func _ok(cond: bool, cosa: String) -> void:
	print("  %s    %s" % ["ok" if cond else "NO", cosa])
	if not cond:
		_male += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	FotoNera.ricordo = "user://foto_nera_prova.cfg"     # (mai il ricordo vero)
	DirAccess.remove_absolute(FotoNera.ricordo)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	get_tree().change_scene_to_file(LEVEL)
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and get_tree().current_scene:
			break
	for i in 10:
		await get_tree().physics_frame
	var sott := get_tree().current_scene.get_node("SalaSottomarino") as SalaSottomarino
	sott.costruisci()
	for i in 400:
		if GameState.player.input_enabled:
			break
		await get_tree().process_frame
	var p := GameState.player
	sott.lei_stato = SalaSottomarino.Lei.VIA
	var L := sott.lunghezza()
	var pos := sott.punto(L) + sott.direzione(L) * 1.0
	pos.y = sott.piano + SalaSottomarino.SOGLIA + 0.02
	p.teleport(pos)
	for i in 5:
		await get_tree().physics_frame
	var fine := [false]
	# (con lo schermo resta acceso solo quello che sta intorno alla stanza: tutto il livello non entra in memoria)
	if OS.get_cmdline_user_args().size() > 1:
		var centro := sott.punto(L) + sott.direzione(L) * 5.0 + Vector3.UP * (sott.piano + 4.0 - sott.punto(L).y)
		for g: VisualInstance3D in get_tree().current_scene.find_children("*", "VisualInstance3D", true, false):
			var ab := g.global_transform * g.get_aabb()
			if not p.is_ancestor_of(g) and (ab.get_center().distance_to(centro) > 9.0 and not ab.grow(-0.5).has_point(centro)):
				g.visible = false
	var fasi: Array = []
	sott.fine_demo.connect(func(): fine[0] = true)
	sott.chiudi_portello()
	var t := 0.0
	var guardato := false
	var a := OS.get_cmdline_user_args()
	var cartella := a[1] if a.size() > 1 else ""
	var scatti := {&"foglio": 5.0, &"girotondo": 6.0, &"giu": 2.6, &"barca": 1.6, &"foto": 5.0, &"quiete": 7.6, &"mani": 4.8, &"tocchi": 6.6, &"fotografia": 9.4}
	RenderingServer.render_loop_enabled = cartella == ""
	while not fine[0] and t < 190.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		var f: FinaleCulla = sott.partitura.culla if sott.partitura and sott.partitura.in_corso else sott._culla
		if f and is_instance_valid(f):
			f.da_solo = 3.0
			if f.fase != &"" and (fasi.is_empty() or fasi[-1] != f.fase):
				fasi.append(f.fase)
			if cartella != "" and scatti.has(f.fase):
				scatti[f.fase] -= get_process_delta_time()
				if scatti[f.fase] <= 0.0:
					scatti.erase(f.fase)
					await _scatta("%s/vero_%02d_%s.jpg" % [cartella, FinaleCulla.FASI.find(f.fase), f.fase])
			if f.fase == &"giu" and not guardato:
				guardato = true
				_stanza(f, p)
	_ok(fine[0], "si arriva al titolo in %.0f s" % t)
	_ok(FotoNera.finiti() == 1, "la partita conta come finita, una volta")
	DirAccess.remove_absolute(FotoNera.ricordo)
	# («fine» arriva nello stesso fotogramma del titolo: a volte non si fa in tempo a leggerla)
	_ok(fasi.slice(0, FinaleCulla.FASI.size()) == Array(FinaleCulla.FASI), "tutte le fasi: %s" % [fasi])
	print("test_finale_portello: ", "OK" if _male == 0 else "%d ERRORI" % _male)
	get_tree().quit(1 if _male else 0)


## La stanza vera ha le misure che il finale si aspetta.
func _stanza(f: FinaleCulla, p: Player) -> void:
	var sp := p.get_world_3d().direct_space_state
	var da := f.to_global(FinaleCulla.TU + Vector3(0, 2.2, 0))
	for r: Array in [["a destra", Vector3.RIGHT, FinaleCulla.MEZZA], ["a sinistra", Vector3.LEFT, FinaleCulla.MEZZA],
			["in fondo", Vector3.FORWARD, FinaleCulla.FONDO + FinaleCulla.TU.z], ["sopra", Vector3.UP, FinaleCulla.ALTA - 2.2], ["sotto", Vector3.DOWN, 2.2]]:
		var q := PhysicsRayQueryParameters3D.create(da, da + f.global_basis * (r[1] as Vector3) * 12.0, Layers.WORLD, [p.get_rid()])
		var h := sp.intersect_ray(q)
		var d := INF if h.is_empty() else da.distance_to(h.position)
		_ok(absf(d - float(r[2])) < 0.12, "muro %s a %.2f m (%.2f)" % [r[0], d, r[2]])
	_ok(f.to_local(p.global_position).distance_to(FinaleCulla.TU) < 0.25, "chi gioca è in mezzo al cerchio: %s" % f.to_local(p.global_position))


func _scatta(dove: String) -> void:
	RenderingServer.render_loop_enabled = true
	Engine.time_scale = 0.02
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	Engine.time_scale = 1.0
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_jpg(dove, 0.9)
