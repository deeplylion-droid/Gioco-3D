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
	p.teleport(casa.to_global(approdo), 0.0, 0.0)
	await _passi(20)
	var su := [Vector3(-34.5, 0, -2.2)] + _strada(LabirintoCieli.STRADA) + [Vector3(-40.1, 0, -5.9), Vector3(-40.1, 0, -3.0), porta]
	var da := Time.get_ticks_msec()
	var f0 := Engine.get_physics_frames()
	var esito := await _vai(su)
	check(esito == "", "la strada giusta, dall'approdo alla porta in %.0f s %s" % [(Engine.get_physics_frames() - f0) / 60.0, esito])
	check(absf(casa.to_local(p.global_position).y) < 0.05, "giù dalla scala, al piano della porta")
	# il primo incrocio come lo sbaglia chi si fida: dal varco lei arriva, si torna, il falso cambia e il fondale sale
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	p.teleport(casa.to_global(LabirintoCieli.centro("C2") + Vector3.UP * 0.05), 0.0, 0.0)
	await _passi(20)
	var chiamata := [false]
	lab.lei.arriva.connect(func(_q: Vector3) -> void: chiamata[0] = true)
	check(await _vai(_strada(["C2", "D2", "D1", "C1"]), 3.0) != "", "il primo anello è chiuso dal fondale finché non si torna")
	p.teleport(casa.to_global(LabirintoCieli.centro("C2") + Vector3.UP * 0.05), 0.0, 0.0)
	await _passi(20)
	chiamata[0] = chiamata[0] or lab.lei.fase != AcquaDiLei.Fase.LONTANA
	await _vai([LabirintoCieli.centro("D2")])
	await _passi(30)
	check(chiamata[0], "dal varco sbagliato lei arriva sotto la buca")
	await _vai([LabirintoCieli.centro("C2")])
	p.look_at_point(casa.to_global(LabirintoCieli.centro("C1") + Vector3.UP * 1.6))
	await _passi(40)
	check(lab.fondali[0].has_meta(&"su"), "tornati e girati dall'altra parte, il foglio cambia e il fondale sale")
	await _passi(160)
	lab.lei.abilitata = false
	for i in 4:
		var a: Array = LabirintoCieli.ANELLI[i]
		p.teleport(casa.to_global(LabirintoCieli.centro(a[0]) + Vector3.UP * 0.05), 0.0, 0.0)
		await _passi(20)
		var alto := casa.to_local(p.global_position).y
		if i > 0:
			var chiuso := await _vai(_strada(a + [a[0]]), 3.0)
			check(chiuso != "", "l'anello %d la prima volta è chiuso dal fondale" % (i + 1))
		lab.apri_fondale(i + 1)
		await _passi(160)
		p.teleport(casa.to_global(LabirintoCieli.centro(a[0]) + Vector3.UP * 0.05), 0.0, 0.0)
		await _passi(20)
		esito = await _vai(_strada(a + [a[0]]))
		check(esito == "" and absf(alto - LabirintoCieli.PALCO) < 0.05, "l'anello sbagliato %d (%s) riporta all'incrocio %s" % [i + 1, " ".join(a), esito])
	var spazio := lab.get_world_3d().direct_space_state
	for n in lab.incroci:
		for nome: String in ["FoglioVero", "FoglioFalso", "Foglio"]:
			var m := n.get_node_or_null(nome) as Marker3D
			if m == null:
				continue
			var dietro := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(m.global_position + m.global_basis.z * 0.05, m.global_position - m.global_basis.z * 0.05))
			var occhio := n.global_position + m.global_basis.z * 2.2 + Vector3.UP * 1.6
			var vista := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(occhio, m.global_position + m.global_basis.z * 0.03))
			check(not dietro.is_empty() and vista.is_empty(), "%s/%s: sulla quinta, e chi arriva lo vede" % [n.name, nome])
	LabirintoCieli.attivo = false
	print("\nRISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)
