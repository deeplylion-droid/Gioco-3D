extends Node
## Le rapide, quello che deve lasciare a bocca aperta: i due lampi di giorno (la catena, poi il bambino che tira), l'orma ripassata, il
## momento troppo bello prima che il sole cada, l'ultimo lampo nel nero, le scaglie posate per terra, il tubo che gorgoglia.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_rapide_stupore.gd
var _ok := 0
var _ko := 0
var z: RapideGioco
var p: Player


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  ok  " if c else "  KO  ", msg)


func passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _al(q: Vector3, mira: Vector3) -> void:
	p.teleport(q)
	p.look_at_point(mira)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	z = (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate() as RapideGioco
	add_child(z)
	if z.tubo == null or z.tubo._mesh == null:
		await z.pronta
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	add_child(p)
	await passi(5)
	print("Le scaglie e il tubo")
	var n := z.scaglie.multimesh.instance_count
	var staccate := 0
	for q in z.scaglie._punti:
		if absf(q.y - z.guscio.a_terra(q.x, q.z, q.y + 0.4)) > 0.03:
			staccate += 1
	check(n > 200 and staccate == 0, "%d scaglie, staccate dalla roccia %d" % [n, staccate])
	var g := z.guscio.get_node_or_null(^"GommoneArenato") as Node3D
	var tocca := 0
	var vuoto := 0.0
	if g:
		for i in 24:
			var q := z.to_local(g.to_global(Vector3(cos(TAU * i / 24.0) * 1.15, -0.02, sin(TAU * i / 24.0) * 1.15)))
			var gap := q.y - z.guscio.a_terra(q.x, q.z, q.y + 1.0)
			tocca += 1 if gap < 0.01 else 0
			vuoto = maxf(vuoto, gap)
	check(g != null and tocca >= 12 and vuoto < 0.06, "il gommone arenato poggia: %d punti su 24, il piu' alto a %.1f cm, in %s" % [tocca, vuoto * 100.0, g.position.snapped(Vector3.ONE * 0.1) if g else "nessun posto"])
	var basso := INF
	for q in z.tubo.linea:
		basso = minf(basso, q.y - z.guscio.a_terra(q.x, q.z, q.y - 0.1))
	check(z.tubo.discese.size() == 4 and z.tubo.linea.size() > 8, "il tubo ha %d giunti e scende a %d pozze" % [z.tubo.linea.size(), z.tubo.discese.size()])
	print("L'orma")
	z.lezione.fatta = true
	_al(PiantaRapide.scoglio("R2") + Vector3.UP * 0.15, PiantaRapide.scoglio("R3"))
	await passi(20)
	check(z.orma.t >= 0.0, "dal secondo scoglio la scena parte")
	var punta := INF
	for i in 700:
		await get_tree().physics_frame
		if z.orma.t > 5.0 and z.orma.t < 8.0 and z.lei.braccia.dove.has(&"R"):
			punta = minf(punta, z.to_local(z.lei.braccia.dove[&"R"]).distance_to(z.orma._dove))
		if z.orma.fatta:
			break
	check(z.orma.fatta and punta < 0.30, "la mano arriva sull'orma (palmo a %.2f m) e se ne va" % punta)
	check(not z._in_scena, "e lascia libera la scena")
	print("I lampi")
	z.progresso = 2
	_al(Vector3(19.3, 0.1, -1.7), z.sole.luce.global_position)
	var visto := [0.0, 0.0]
	for i in 240:
		await get_tree().physics_frame
		visto[0] = maxf(visto[0], z.sole._lampo)
	check(z.lampi.fatti == 1 and visto[0] > 0.9, "il primo, guardando il sole")
	var spento := z.sole._lampo
	z.progresso = 5
	_al(Vector3(32.1, 1.2, 9.4), Vector3(20, 1, 9))
	await passi(200)
	check(z.lampi.fatti == 1 and spento < 0.01, "il secondo aspetta che si guardi")
	p.look_at_point(z.sole.luce.global_position)
	await passi(30)
	check(z.lampi.fatti == 2, "e poi arriva")
	print("Il momento prima, la caduta, il nero")
	p.teleport(Vector3(24.0, -2.2, 26.6))
	await passi(60)
	z.giro.comincia()
	var forte := 0.0
	var lucine := 0.0
	while z.giro.fase == GiroRapide.Fase.BELLO:
		await get_tree().physics_frame
		forte = maxf(forte, z.sole.forza)
		lucine = maxf(lucine, z.guscio._m_lucine[3].emission_energy_multiplier)
	check(forte > 1.5 and lucine > 4.0, "prima di cadere il sole cresce (%.2f) e le lucine sono tutte accese" % forte)
	await passi(45)
	check(z.guscio._m_lucine.all(func(m: StandardMaterial3D) -> bool: return m.emission_energy_multiplier < 0.01) and not z.sole.luce.visible, "tre quarti di secondo dopo è tutto spento")
	var ultimo := 0.0
	var posa := 0.0
	for i in 150:
		await get_tree().physics_frame
		if z.sole._lampo > ultimo:
			ultimo = z.sole._lampo
			posa = z.sole._sagoma.z
	check(ultimo > 0.9 and posa > 1.5, "nel nero l'ultimo lampo: è in piedi")
	print("Riduci i lampi")
	Grafica.valori["riduci_lampi"] = true
	z.sole.lampeggia(SoleFinto.POSA_TIRA)
	var massimo := 0.0
	var salto := 0.0
	var prima := 0.0
	for i in 100:
		await get_tree().process_frame
		massimo = maxf(massimo, z.sole._lampo)
		salto = maxf(salto, absf(z.sole._lampo - prima))
		prima = z.sole._lampo
	check(massimo < 0.5 and salto < 0.05, "un chiarore solo, lento (massimo %.2f, salto %.3f a fotogramma)" % [massimo, salto])
	print("TEST rapide stupore: %d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
