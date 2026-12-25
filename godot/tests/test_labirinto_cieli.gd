extends Node
## Il labirinto dei cieli dipinti (LabirintoCieli), col corpo vero del giocatore: dall'approdo alla porta del personale per la strada
## giusta; la grata non si passa; ognuno dei quattro anelli sbagliati riporta al suo incrocio passando accanto alla buca; ai lati non si
## esce; ogni foglio sta su una quinta, guarda chi arriva e si vede dal centro della cella prima del bivio.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_labirinto_cieli.gd
const SCENA := "res://tests/scene/fiume_gioco_prova.tscn"
var _ok := 0
var _ko := 0
var p: Player
var casa: Node3D


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, cosa: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  %s %s" % ["ok  " if c else "FAIL", cosa])


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Cammina per i punti (coordinate del fiume); "" se arriva, se no dove si è fermato.
func _vai(punti: Array, secondi := 12.0) -> String:
	for q: Vector3 in punti:
		var arrivato := false
		for i in int(secondi * 60.0):
			var qui := casa.to_local(p.global_position)
			if Vector2(qui.x - q.x, qui.z - q.z).length() < 0.25:
				arrivato = true
				break
			var g := casa.to_global(q)
			p.look_at_point(Vector3(g.x, p.get_eye_position().y, g.z))
			Input.action_press(&"move_forward")
			await get_tree().physics_frame
		if not arrivato:
			Input.action_release(&"move_forward")
			return "fermo in %s andando a %s" % [casa.to_local(p.global_position).snappedf(0.01), q.snappedf(0.01)]
	Input.action_release(&"move_forward")
	await _passi(5)
	return ""


## La strada fra due celle: dal centro al centro, girando attorno alla buca.
func _strada(celle: Array) -> Array:
	var out := []
	for i in celle.size():
		var c := LabirintoCieli.centro(celle[i])
		if LabirintoCieli.BOCCAPORTI.has(celle[i]):
			var b: Vector2 = LabirintoCieli.BOCCAPORTI[celle[i]]
			for v: int in [-1, 1]:      # (dal lato da cui si viene, l'angolo libero, il lato verso cui si va)
				var altra := LabirintoCieli.centro(celle[clampi(i + v, 0, celle.size() - 1)])
				var d := altra - c
				var q := c - Vector3(signf(b.x), 0, signf(b.y)) * 0.62
				if v == -1:
					if absf(d.x) > 0.1:
						out.append(Vector3(c.x + signf(d.x) * 0.62, c.y, q.z))
					else:
						out.append(Vector3(q.x, c.y, c.z + signf(d.z) * 0.62))
					out.append(q)
				elif absf(d.x) > 0.1:
					out.append(Vector3(c.x + signf(d.x) * 0.62, c.y, q.z))
				else:
					out.append(Vector3(q.x, c.y, c.z + signf(d.z) * 0.62))
		else:
			out.append(c)
		# (fra C3 e C4 c'è in mezzo la quinta che nasconde i fogli di J2: si passa ai lati)
		if i + 1 < celle.size() and celle[i] == "C3" and celle[i + 1] == "C4":
			var m := (c + LabirintoCieli.centro("C4")) * 0.5 + Vector3((LabirintoCieli.NASCONDE + LabirintoCieli.LX) * 0.25, 0, 0)
			out.append_array([m + Vector3(0, 0, 0.45), m - Vector3(0, 0, 0.45)])
	return out


func _run() -> void:
	GameState.save_to_disk = false
	LabirintoCieli.attivo = true
	get_tree().change_scene_to_file(SCENA)
	await _passi(5)
	while GameState.player == null or not is_instance_valid(GameState.player):
		await get_tree().physics_frame
	p = GameState.player
	casa = get_tree().current_scene.get_node(^"Fiume")
	await _passi(30)
	var lab: LabirintoCieli = casa.get(&"labirinto")
	check(lab != null, "il labirinto c'è")
	var approdo := Vector3(-38.2, 0.0, 0.6)
	var porta := Vector3(-40.4, 0.0, 0.0)
	p.teleport(casa.to_global(approdo), 0.0, 0.0)
	await _passi(20)
	check(await _vai([porta], 3.0) != "", "dall'approdo alla porta non si passa: c'è la grata")
	p.teleport(casa.to_global(LabirintoCieli.centro("C1") + Vector3.UP * 0.05), 0.0, 0.0)
	await _passi(20)
	check(await _vai([LabirintoCieli.centro("D1") - Vector3(0.62, 0, 0.62)], 3.0) != "", "prima dell'incrocio la strada è una sola: il rientro è chiuso dal fondale")
	p.teleport(casa.to_global(approdo), 0.0, 0.0)
	await _passi(20)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var sotto := {"sotto": 0, "vicina": INF, "dritto": 0, "sopra": -INF}
	var guarda := func() -> void:
		var f := lab.finale
		if f.lei and f.lei.visible and f._su > 0.95:
			sotto.sotto += 1
			var o: Vector3 = lab.to_local(f._sk.global_transform * f._sk.get_bone_global_pose(f._osso).origin)
			var q := lab.to_local(p.global_position)
			sotto.vicina = minf(sotto.vicina, Vector2(o.x - q.x, o.z - q.z).length())
			# (il viso è nello schermo di chi cammina guardando dritto? misurato negli scatti: fino a 32 gradi in giù)
			if o.z > q.z and rad_to_deg(atan2(p.get_eye_position().y - lab.to_global(o).y, o.z - q.z)) < 32.0:
				sotto.dritto += 1
			sotto.sopra = maxf(sotto.sopra, o.y + LeiSottoIPiedi.SPORGE)
	get_tree().physics_frame.connect(guarda)
	var suono := {"passi": 0, "nocche": 0, "presto": 0}
	p.footstep.connect(func(_s: StringName, _b: bool, _f: float) -> void:
		if lab.finale._in_scena:
			suono.passi += 1)
	lab.finale.nocche.connect(func() -> void:
		suono.nocche += 1
		if lab.finale._t_dentro < LeiSottoIPiedi.SILENZIO:
			suono.presto += 1)
	var su := [Vector3(-34.5, 0, -2.2)] + _strada(LabirintoCieli.STRADA) + [Vector3(-40.1, 0, -5.9), Vector3(-40.1, 0, -3.0), porta]
	var da := Time.get_ticks_msec()
	var f0 := Engine.get_physics_frames()
	var esito := await _vai(su)
	check(esito == "", "la strada giusta, dall'approdo alla porta in %.0f s %s" % [(Engine.get_physics_frames() - f0) / 60.0, esito])
	get_tree().physics_frame.disconnect(guarda)
	check(suono.nocche >= 3 and suono.presto == 0 and suono.nocche < suono.passi, "tre secondi di niente, poi le nocche a ogni passo (%s)" % str(suono))
	check(sotto.sotto > 120 and sotto.vicina < 2.0, "nel corridoio finale lei ti nuota sotto (%d fotogrammi, il viso fino a %.2f m dai piedi)" % [sotto.sotto, sotto.vicina])
	check(sotto.dritto >= 30, "e il viso lo vede anche chi guarda dritto (%d fotogrammi)" % sotto.dritto)
	check(sotto.sopra < LabirintoCieli.PALCO - 0.04, "e il viso resta sotto le sbarre (%.2f m, griglia a %.2f)" % [sotto.sopra, LabirintoCieli.PALCO])
	await _passi(200)
	check(not lab.finale.lei.visible and not GameState.is_dying, "scesi, lei non c'è più, e non ti ha preso")
	check(absf(casa.to_local(p.global_position).y) < 0.05, "giù dalla scala, al piano della porta")
	# il primo incrocio come lo sbaglia chi si fida: dal varco lei arriva, si torna, il falso cambia e il fondale sale
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	p.teleport(casa.to_global(LabirintoCieli.centro("C2") + Vector3.UP * 0.05), 0.0, 0.0)
	await _passi(20)
	var chiamata := [false]
	check(lab.lei != null, "gli incroci di racconto ci sono, con lei sotto la griglia")
	if lab.lei == null:
		Game.esci(1)
		return
	lab.lei.arriva.connect(func(_q: Vector3) -> void: chiamata[0] = true)
	var esito_1 := await _vai(_strada(["C2", "D2", "D1", "C1"]))
	check(chiamata[0], "sull'anello sbagliato lei arriva sotto la buca %s" % esito_1)
	check(lab.fondali.all(func(f: Node3D) -> bool: return f.has_meta(&"su")), "passati gli incroci, i quattro rientri sono aperti")
	lab.lei.abilitata = false
	for i in 4:
		var a: Array = LabirintoCieli.ANELLI[i]
		p.teleport(casa.to_global(LabirintoCieli.centro(a[0]) + Vector3.UP * 0.05), 0.0, 0.0)
		await _passi(20)
		var alto := casa.to_local(p.global_position).y
		p.teleport(casa.to_global(LabirintoCieli.centro(a[0]) + Vector3.UP * 0.05), 0.0, 0.0)
		await _passi(20)
		esito = await _vai(_strada(a + [a[0]]))
		check(esito == "" and absf(alto - LabirintoCieli.PALCO) < 0.05, "l'anello sbagliato %d (%s) riporta all'incrocio %s" % [i + 1, " ".join(a), esito])
	# il bambino dietro la grata sta in piedi sulla griglia, non sull'acqua: sotto ogni sua scarpa c'è una barra vera
	var barre: Array = (lab.get_node(^"Griglia") as MultiMeshInstance3D).get_meta(&"trasformazioni")
	var bimbo := casa.find_child("BambinoDelNo", true, false) as Node3D
	check(bimbo != null, "il bambino del quarto incrocio c'è")
	if bimbo:
		var q := lab.to_local(bimbo.global_position)
		var sotto_i_piedi := barre.filter(func(b: Transform3D) -> bool: return AABB(b.origin - b.basis.get_scale() * 0.5, b.basis.get_scale()).grow(0.05).has_point(Vector3(q.x, b.origin.y, q.z))).size()
		check(sotto_i_piedi > 0 and absf(q.y - LabirintoCieli.PALCO) < 0.02, "e ha la griglia sotto i piedi (%d barre, a %.3f m)" % [sotto_i_piedi, q.y])
	# la luce di lei che gira sotto la griglia si accende davvero, senza che la chiami nessuno
	lab.lei.abilitata = true
	p.teleport(casa.to_global(LabirintoCieli.centro("D5") + Vector3.UP * 0.05), 0.0, 0.0)
	var rosa := 0.0
	for i in 60 * 14:
		await get_tree().physics_frame
		var l := lab.lei.get(&"_luce") as OmniLight3D
		if l and l.is_visible_in_tree() and l.global_position.distance_to(p.global_position) < 5.0:
			rosa = maxf(rosa, l.light_energy)
	check(rosa > 2.0, "la luce di lei gira sotto i piedi (energia fino a %.1f)" % rosa)
	lab.lei.lascia()
	lab.lei.abilitata = false
	var spazio := lab.get_world_3d().direct_space_state
	# da J1 non si vedono i fogli di J2, da nessun punto della sua cella
	var visti := 0
	for nome: String in ["FoglioVero", "FoglioFalso"]:
		var m2 := lab.incroci[1].get_node(nome) as Marker3D
		for ix in 5:
			for iz in 5:
				var o := lab.incroci[0].global_position + lab.global_basis * Vector3(-0.8 + 0.4 * ix, 1.6, -0.8 + 0.4 * iz)
				if spazio.intersect_ray(PhysicsRayQueryParameters3D.create(o, m2.global_position + m2.global_basis.z * 0.03)).is_empty():
					visti += 1
	check(visti <= 10, "da J1 i fogli di J2 non si vedono, se non dagli angoli della cella (%d sguardi su 50)" % visti)
	for n in lab.incroci:
		for nome: String in ["FoglioVero", "FoglioFalso", "Foglio"]:
			var m := n.get_node_or_null(nome) as Marker3D
			if m == null:
				continue
			var dietro := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(m.global_position + m.global_basis.z * 0.05, m.global_position - m.global_basis.z * 0.05))
			var occhio := n.global_position + m.global_basis.z * (0.8 if n.name == "Incrocio2" else 2.2) + Vector3.UP * 1.6
			var vista := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(occhio, m.global_position + m.global_basis.z * 0.03))
			check(not dietro.is_empty() and vista.is_empty(), "%s/%s: sulla quinta, e chi arriva lo vede" % [n.name, nome])
	LabirintoCieli.attivo = false
	check(not GameState.is_dying, "chi sbaglia non muore")
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)
