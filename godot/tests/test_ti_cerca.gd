extends Node
## «Ti cerca» nella sala vera (jilly-mente, 4):
## 1. la fila: sette giocattoli grandi, appoggiati, che non entrano in niente, con la strada libera lungo la vasca;
## 2. chi si mette dietro i giocattoli non viene visto mai, e alla fossa lei è di buon umore (esito non_trovato);
## 3. chi cammina allo scoperto viene visto: la prima volta il giocattolo si sposta, la seconda c'è l'avviso intero;
## 4. chi la spruzza mentre gioca la offende: testa dritta, la fila cade senza sprofondare (esito tradita).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_ti_cerca.gd

const LEVEL := "res://scenes/sala_principale.tscn"
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _livello() -> LeiSalaAlBuio:
	GameState.reset_progress()
	get_tree().change_scene_to_file(LEVEL)
	for i in 900:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == LEVEL and GameState.player and is_instance_valid(GameState.player):
			break
	await _fisica(20)
	var b := get_tree().current_scene.find_child("LeiSalaAlBuio", true, false) as LeiSalaAlBuio
	b.lei_sbuca.abilitata = false
	return b


## Dietro il giocattolo [param g], dalla parte opposta all'uscita [param q].
func _dietro(g: Node3D, q: Node3D) -> Vector3:
	var via := ((g.global_position - q.global_position) * Vector3(1, 0, 1)).normalized()
	var m: Vector3 = g.get_meta(&"misure")
	return g.global_position + via * (minf(m.x, m.z) * 0.5 + 0.5)


func _verso(p: Player, meta: Vector3, v: float) -> void:
	var d := (meta - p.global_position) * Vector3(1, 0, 1)
	var passo := minf(d.length(), v / 60.0)
	var q := p.global_position + (d.normalized() * passo if d.length() > 0.001 else Vector3.ZERO)
	q.y = 0.05
	p.teleport(q)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	TiCerca.gioco = true
	var b := await _livello()
	var c := b.cerca
	var p := GameState.player as Player
	p.teleport(Vector3(-15.0, 0.05, 30.0))
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _fisica(5)

	print("1. La fila")
	check(c.fila.size() == 7 and c.galla != null, "sette giocattoli in fila e uno a galla (%d)" % c.fila.size())
	var spazio := c.get_world_3d().direct_space_state
	var dentro := ""
	var sospesi := ""
	for g: StaticBody3D in c.fila:
		var cs := g.get_children().filter(func(n: Node) -> bool: return n is CollisionShape3D)[0] as CollisionShape3D
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cs.shape
		q.exclude = [g.get_rid()]
		q.collision_mask = Layers.WORLD | Layers.PROPS
		q.transform = Transform3D(g.global_basis * 0.97, g.global_position + Vector3.UP * 0.03)
		for u in spazio.intersect_shape(q, 4):
			dentro += " %s in %s" % [g.name, (u.collider as Node).name]
		# (con la mesh che si vede, non con la forma semplificata, che può stare un dito più su o più giù)
		var giu := INF
		var mi := g.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D)[0] as MeshInstance3D
		for v in mi.mesh.get_faces():
			giu = minf(giu, (mi.global_transform * v).y)
		if absf(giu) > 0.005:
			sospesi += " %s %.3f" % [g.name, giu]
	check(dentro == "", "nessuno entra in un'altra cosa%s" % dentro)
	check(sospesi == "", "tutti appoggiati a terra%s" % sospesi)
	var stretto := INF
	for g: Node3D in c.fila:
		if g.global_position.z < 7.0:
			var cs := g.get_children().filter(func(n: Node) -> bool: return n is CollisionShape3D)[0] as CollisionShape3D
			for v in (cs.shape as ConvexPolygonShape3D).points:
				stretto = minf(stretto, -16.0 - (g.global_transform * v).x)
	check(stretto >= 0.9, "lungo la vasca restano %.2f m liberi" % stretto)

	print("2. Chi si nasconde")
	p.teleport(_dietro(c.fila[0], b._punti[2]))
	Input.action_press(&"crouch")
	var uscite := [0]
	c.affiorata.connect(func(_q: Node3D) -> void: uscite[0] += 1)
	var t := 0.0
	var tappa := 0
	var piu_accesa := 0.0
	while t < 120.0 and c.stato != TiCerca.Stato.FINITO:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if c.stato == TiCerca.Stato.SOTTO and c._t < 0.02:
			tappa = mini(1 + uscite[0], 6)
		if c.stato in [TiCerca.Stato.SOTTO, TiCerca.Stato.FUORI] and c._uscita:
			_verso(p, _dietro(c.fila[tappa], c._uscita), 1.7 if c.stato == TiCerca.Stato.FUORI else 3.4)
		if c.faro:
			piu_accesa = maxf(piu_accesa, c.faro.light_energy)
		if uscite[0] >= 5:
			break
	check(uscite[0] >= 4 and piu_accesa > 10.0, "affiora %d volte in %.0f s, il faro si accende" % [uscite[0], t])
	check(c.volte_trovato == 0, "dietro i giocattoli non ti trova mai (%d)" % c.volte_trovato)
	for i in 600:
		await get_tree().physics_frame
		if c.smetti():
			break
	check(c.esito == &"non_trovato", "esito: %s" % c.esito)
	Input.action_release(&"crouch")

	print("3. Chi cammina allo scoperto")
	b = await _livello()
	c = b.cerca
	p = GameState.player as Player
	p.teleport(Vector3(-15.0, 0.05, 30.0))
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _fisica(5)
	b.letale = false
	var spinti: Array = []
	c.giocattolo_spinto.connect(func(i: int) -> void: spinti.append(i))
	var prima := c.fila[2].global_position
	var allo_scoperto := Vector3(-14.9, 0.05, 11.2)
	p.teleport(allo_scoperto)
	var volte: Array = []
	c.trovato.connect(func(n: int) -> void: volte.append(n))
	var avviso := -1.0
	var da := -1.0
	t = 0.0
	while t < 80.0 and avviso < 0.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if c.stato != TiCerca.Stato.RIDE:
			p.teleport(allo_scoperto)
		if b.acqua.fase == AcquaDiLei.Fase.ARRIVA and da < 0.0:
			da = t
		if b.acqua.fase == AcquaDiLei.Fase.ESCE and da >= 0.0:
			avviso = t - da
	check(volte.size() >= 1, "allo scoperto ti trova (%s)" % [volte])
	check(spinti.size() >= 1, "la prima volta l'onda sposta un giocattolo (%s, %.1f m)" % [spinti, c.fila[2].global_position.distance_to(prima)])
	check(avviso >= 3.45, "la seconda sale con l'avviso intero (%.2f s)" % avviso)

	print("4. Chi la spruzza mentre gioca")
	b = await _livello()
	c = b.cerca
	p = GameState.player as Player
	p.teleport(Vector3(-15.0, 0.05, 30.0))
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _fisica(5)
	p.teleport(_dietro(c.fila[0], b._punti[2]))
	t = 0.0
	while t < 30.0 and c.stato != TiCerca.Stato.FUORI:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	await _fisica(100)
	b.acqua._su_getto(1.0, Vector3.ZERO, Vector3.FORWARD)
	check(c.tradita and not Lei.gioca(), "offesa: non gioca più")
	await _fisica(360)
	var caduti := 0
	var male := ""
	for g: Node3D in c.fila:
		if g.has_meta(&"terra"):
			caduti += 1
			var cs := g.get_children().filter(func(n: Node) -> bool: return n is CollisionShape3D)[0] as CollisionShape3D
			var giu := INF
			for v in (cs.shape as ConvexPolygonShape3D).points:
				giu = minf(giu, (g.global_transform * v).y)
			if absf(giu) > 0.02:
				male += " %s %.2f" % [g.name, giu]
	check(caduti >= 5 and male == "", "la fila cade (%d) e resta appoggiata%s" % [caduti, male])
	check(c.esito == &"tradita", "esito: %s" % c.esito)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
