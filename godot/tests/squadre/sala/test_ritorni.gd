extends Node
## I quattro passaggi della sala (RitorniSala): niente cambia nel quadro o a meno di 60° dallo sguardo; dopo la prima acqua
## versata le due paperelle giganti guardano chi gioca e c'è una barchetta dove era fermo; a miscuglio riuscito la paperella
## dei fogli è sulla soglia del portone. Le paperelle grandi stanno in piedi sulla spiaggia, e tornando a prima del blackout tutto torna com'era.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/sala/test_ritorni.gd

const LEVEL := "res://scenes/sala_principale.tscn"

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	_ok += 1 if c else 0
	_ko += 0 if c else 1
	print("  ok  " if c else "  FALLITO  ", msg)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _guarda(p: Player, da: Vector3, verso: Vector3) -> void:
	p.teleport(da, atan2(da.x - verso.x, da.z - verso.z))
	await _fisica(40)


func _muso(n: Node3D) -> Vector3:
	return n.global_basis.z.normalized()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	Engine.set_meta(&"precarica_torre_spento", true)
	OrdineSala.gioco = true
	get_tree().change_scene_to_file(LEVEL)
	for i in 600:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == LEVEL and GameState.player and is_instance_valid(GameState.player):
			break
	await _fisica(30)
	var level := get_tree().current_scene
	var o := level.get_node(^"Gioco/Ordine") as OrdineSala
	var r := level.get_node(^"Gioco/Ritorni") as RitorniSala
	var e := level.get_node(^"Gioco/EnigmaAcquari") as EnigmaAcquari
	var misto := e.get_node(^"AcquarioMisto") as WaterTank
	var p := GameState.player as Player
	# (il risveglio nel corridoio tiene ferma la telecamera: si aspetta che finisca)
	for i in 1500:
		if p.input_enabled:
			break
		await get_tree().process_frame
	var papera := level.find_child("ogg_paperella_gigante_0", true, false) as Node3D
	var prima := papera.global_transform
	e.set_physics_process(false)

	print("--- 2. il ritorno al buio")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _fisica(10)
	check(o.papere.size() == 2 and o.fermacarte != null, "due paperelle giganti e una sui fogli")
	for x in o.papere:
		var suoi: Array[RID] = []
		for c: CollisionObject3D in x.find_children("*", "CollisionObject3D", true, false):
			suoi.append(c.get_rid())
		var giu := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(x.global_position + Vector3.UP, x.global_position + Vector3.DOWN, Layers.WORLD, suoi))
		var punto: Vector3 = x.global_transform * Vector3(0.0, (x as MeshInstance3D).get_aabb().position.y, 0.0)
		check(not giu.is_empty() and punto.distance_to(giu["position"]) < 0.01 and x.global_basis.y.normalized().dot(giu["normal"]) > 0.99,
				"%s sta in piedi sullo scivolo della spiaggia (%s, %s)" % [x.name, punto, giu])
	await _fisica(30)
	check(not r.papere_girate and r.barchetta == null and not r.fermacarte_via, "senza acqua versata non cambia niente")

	print("--- 3. tra gli acquari")
	var li := Vector3(11.3, 0.05, -18.6)
	await _guarda(p, li, Vector3(0, 0, -10.5))
	misto.fill = 0.1
	await _fisica(60)
	check(not r.papere_girate and r.barchetta == null, "guardando le paperelle non si girano")
	await _guarda(p, li, Vector3(11.3, 0, -22))
	await _fisica(40)
	check(r.papere_girate, "guardando l'acquario, alle spalle si girano")
	for x in o.papere:
		check(_muso(x).dot((p.global_position - x.global_position).slide(Vector3.UP).normalized()) > 0.95, "%s guarda chi gioca" % x.name)
	check(r.barchetta == null, "la barchetta non compare addosso a chi gioca")
	await _guarda(p, Vector3(4.0, 0.05, -15.0), Vector3(-10, 0, -15))
	await _fisica(40)
	check(r.barchetta != null and Vector2(r.barchetta.global_position.x - li.x, r.barchetta.global_position.z - li.z).length() < 0.5
			and absf(r.barchetta.global_position.y) < 0.06, "dove era fermo c'è una barchetta, per terra")

	print("--- 4. verso il portone")
	e.stato = EnigmaAcquari.Stato.RISOLTO
	await _guarda(p, Vector3(11.3, 0.05, -18.6), RitorniSala.SOGLIA)
	await _fisica(40)
	check(not r.fermacarte_via, "guardando il portone la paperella non compare")
	await _guarda(p, Vector3(11.3, 0.05, -18.6), Vector3(11.3, 0, -22))
	await _fisica(40)
	check(r.fermacarte_via and o.fermacarte.global_position.distance_to(RitorniSala.SOGLIA) < 0.3, "guardando l'acquario è già sulla soglia")
	var fb := o.fermacarte.global_transform * o.fermacarte.get_aabb()
	check(absf(fb.position.y) < 0.01, "poggia per terra (%.3f)" % fb.position.y)

	print("--- indietro")
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	await _fisica(20)
	check(papera.global_transform.is_equal_approx(prima) and not r.papere_girate and r.barchetta == null and not r.fermacarte_via, "ripartendo da prima, tutto com'era")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
