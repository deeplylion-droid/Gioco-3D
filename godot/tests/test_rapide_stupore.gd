extends Node
## Le rapide, quello che deve lasciare a bocca aperta: i due lampi di giorno (la catena, poi il bambino che tira), l'orma ripassata, il
## momento troppo bello prima che il sole cada, l'ultimo lampo nel nero, le scaglie posate per terra, il tubo che gorgoglia, e il faro caduto
## che ogni tanto prova a ripartire. Mai più di tre colpi di luce al secondo, e con «riduci i lampi» solo chiarori lenti.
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


## Quante volte la luce sale di almeno un decimo dopo essere scesa di almeno un decimo, nel secondo peggiore.
func _colpi(v: Array[float]) -> int:
	var salite: Array[int] = []
	var basso := v[0]
	var alto := v[0]
	var su := false
	for i in v.size():
		if su:
			alto = maxf(alto, v[i])
			if v[i] < alto - 0.1:
				su = false
				basso = v[i]
		else:
			basso = minf(basso, v[i])
			if v[i] > basso + 0.1:
				su = true
				alto = v[i]
				salite.append(i)
	var peggio := 0
	for i in salite.size():
		var n := 0
		for j in range(i, salite.size()):
			n += int(salite[j] - salite[i] < 60)
		peggio = maxi(peggio, n)
	return peggio


## Le lampade d'emergenza accese: [quante rosse, la gabbia].
func _emergenza() -> Array:
	return [z.guscio._rosse.filter(func(l: OmniLight3D) -> bool: return l.visible and l.light_energy > 1.0).size(), z.guscio._gabbia.visible]


## Di giorno: da ogni passo della strada si vede almeno una lampada accesa, e fra una e l'altra non ci sono mai più di sedici metri.
func _lampade() -> void:
	check(_emergenza() == [4, true], "quattro rosse e la gabbia della pedana, accese %s" % [_emergenza()])
	var luci: Array = [z.guscio._gabbia]
	luci.append_array(z.guscio._rosse)
	luci.append_array(z.guscio._luci_torce)
	var vive := luci.filter(func(l: Light3D) -> bool: return l.visible).map(func(l: Light3D) -> Vector3: return l.global_position)
	var strada := PackedVector3Array([Vector3(0.7, 0, 0), Vector3(8.6, 0.6, 0.6)])
	for s in ["R1", "R2", "R3", "R4", "R5"]:
		strada.append(PiantaRapide.scoglio(s))
	for s in ["ALTA", "BASSA", "GOLA"]:
		strada.append_array(PiantaRapide.strada(s))
	var ciechi := []
	for q in strada:
		var occhi := z.to_global(q + Vector3.UP * 1.6)
		if not vive.any(func(v: Vector3) -> bool: return z.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(occhi, v, Layers.WORLD)).is_empty()):
			ciechi.append(q.snapped(Vector3.ONE * 0.1))
	check(ciechi.is_empty(), "da ogni passo della strada (%d) se ne vede almeno una; ciechi %s" % [strada.size(), ciechi])
	var lontane := 0.0
	for v: Vector3 in vive:
		var vicina := INF
		for w: Vector3 in vive:
			if w != v:
				vicina = minf(vicina, Vector2(w.x - v.x, w.z - v.z).length())
		lontane = maxf(lontane, vicina)
	check(lontane < 16.0, "la più sola ne ha un'altra a %.1f m" % lontane)
	# appese davvero: dietro ogni lampada c'è la roccia, o il palo
	var vuote := []
	for l: Node3D in z.guscio.find_children("Lampada*", "Node3D", false, false):
		vuote.append([String(l.name), snappedf(z.guscio.global_position.distance_to(l.global_position), 0.1)])
	check(vuote.size() == 5, "appese: %s" % [vuote])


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
	print("Le lampade")
	_lampade()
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
	var luce: Array[float] = []
	while z.giro.fase == GiroRapide.Fase.BELLO:
		await get_tree().physics_frame
		forte = maxf(forte, z.sole.forza)
		lucine = maxf(lucine, z.guscio._m_lucine.reduce(func(m: float, l: StandardMaterial3D) -> float: return minf(m, l.emission_energy_multiplier), INF))
		luce.append(z.sole.forza)
	check(forte > 1.5 and lucine > 2.5, "prima di cadere il sole cresce (%.2f) e le lucine che restano sono tutte accese" % forte)
	check(_colpi(luce) <= 3, "il tremito: al più %d colpi di luce in un secondo" % _colpi(luce))
	await passi(45)
	check(z.guscio._m_lucine.all(func(m: StandardMaterial3D) -> bool: return m.emission_energy_multiplier < 0.01) and not z.sole.luce.visible and _emergenza() == [0, false] and not z.sole._luce_luna.visible, "tre quarti di secondo dopo è tutto spento, le rosse e la gabbia comprese")
	var ultimo := 0.0
	var posa := 0.0
	for i in 150:
		await get_tree().physics_frame
		if z.sole._lampo > ultimo:
			ultimo = z.sole._lampo
			posa = z.sole._sagoma.z
	check(ultimo > 0.9 and posa > 1.5, "nel nero l'ultimo lampo: è in piedi")
	z.giro.set_physics_process(false)
	z.giro._notte(5.1)
	check(_emergenza() == [3, false], "con la corrente del cratere tornano le tre rosse, le due lampade dell'ingresso no")
	print("Il vulcano batte")
	var batte: Array[float] = []
	for i in 60 * 12:
		batte.append(GiroRapide.battito(i / 60.0))
	var piano: Array[float] = []
	for i in 60 * 12:
		piano.append(GiroRapide.battito(i / 60.0, true))
	var salto_piano := 0.0
	for i in range(1, piano.size()):
		salto_piano = maxf(salto_piano, absf(piano[i] - piano[i - 1]))
	check(batte.max() > 0.95 and batte.min() < 0.01 and _colpi(batte) <= 2, "due colpi e una pausa: al più %d al secondo, e fra uno e l'altro è buio (%.3f)" % [_colpi(batte), batte.min()])
	check(piano.max() < 0.55 and salto_piano < 0.03, "con «riduci i lampi» sale e scende piano (massimo %.2f, salto %.3f a fotogramma)" % [piano.max(), salto_piano])
	z.giro._batti(0.0)
	var riposo := z.giro.luce_gola.light_energy
	z.giro._batti(1.0)
	var colpo := z.giro.luce_gola.light_energy
	z.sole._metti_prova(0.5)
	z.giro._batti(1.0)
	var zitto := z.giro.luce_gola.light_energy
	z.sole._metti_prova(0.0)
	check(colpo > riposo * 2.0 and is_equal_approx(zitto, riposo), "nel colpo la gola si accende (da %.1f a %.1f), e mentre il faro riparte il vulcano aspetta" % [riposo, colpo])
	print("Gli occhi al buio")
	z.sole.occhi = 0.0
	z.sole._al_buio = 0.0
	await passi(60)
	var subito := z.sole._luce_luna.light_energy
	await passi(300)
	var abituati := z.sole._luce_luna.light_energy
	z.sole._metti_prova(1.0)
	await passi(3)
	z.sole._metti_prova(0.0)
	await passi(2)
	var accecati := z.sole._luce_luna.light_energy
	check(subito < SoleFinto.LUNA * 0.3 and abituati > SoleFinto.LUNA * 0.95 and accecati < SoleFinto.LUNA * 0.3,
			"dal boccaporto entra la notte: dopo un secondo %.2f, dopo sei %.2f, e dopo un colpo di luce di nuovo %.2f" % [subito, abituati, accecati])
	print("Il faro caduto prova a ripartire")
	z.sole.metti(SoleFinto.SU_DI_NUOVO, 1.0)
	await passi(3)
	check(not z.sole.luce.visible and z.sole._prova == 0.0, "caduto, è spento: nessuna luce")
	for secondi: float in [0.8, 1.5]:
		luce.clear()
		z.sole.prova(secondi)
		var acceso := 0
		for i in 150:
			await get_tree().physics_frame
			luce.append(z.sole._prova)
			acceso += int(z.sole._prova > 0.02)
		check(luce.max() > 0.95 and z.sole._prova == 0.0 and absf(acceso / 60.0 - secondi) < 0.15, "un colpo di %.1f s: si accende e muore (%.2f s)" % [secondi, acceso / 60.0])
		check(_colpi(luce) <= 3, "al più %d colpi di luce in un secondo" % _colpi(luce))
	z.giro.fase = GiroRapide.Fase.FATTO
	z._t_prova = 0.0
	z._prove = 0
	p.teleport(Vector3(4.0, 3.75, -8.6))
	p.look_at_point(Vector3(-20.0, 4.0, -8.0))
	var quando: Array[float] = []
	var viste := 0
	z.sole.prova_iniziata.connect(func(_s: float) -> void: quando.append(Engine.get_physics_frames() / 60.0))
	var da := Engine.get_physics_frames() / 60.0
	for i in 60 * 95:
		await get_tree().physics_frame
		viste += int(z.lei.modello.visible)
	# (il giro di prova può finire nel mezzo di un colpo: lo si lascia morire. E da qui il faro non riparte più da solo, le prove dopo lo comandano loro)
	z._t_prova = -1000.0
	while z.sole._prova > 0.0:
		await get_tree().physics_frame
	await passi(110)
	var pause := range(1, quando.size()).map(func(i: int) -> float: return quando[i] - quando[i - 1])
	check(quando.size() >= 3 and quando[0] - da < RapideGioco.PRIMA_PROVA + 0.5, "la prima volta entro %.0f s anche a chi non guarda, poi %d volte in un minuto e mezzo" % [RapideGioco.PRIMA_PROVA, quando.size()])
	check(pause.all(func(x: float) -> bool: return x > 24.0 and x < 41.0), "fra una e l'altra %s s" % [pause.map(func(x: float) -> int: return int(x))])
	check(viste > 30 and not z.lei.modello.visible, "lei si vede solo nel colpo di luce (%.1f s in tutto)" % (viste / 60.0))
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
	z.sole.lampo(0.0)
	z.sole.prova(1.2)
	massimo = 0.0
	salto = 0.0
	prima = 0.0
	for i in 200:
		await get_tree().process_frame
		massimo = maxf(massimo, z.sole._prova)
		salto = maxf(salto, absf(z.sole._prova - prima))
		prima = z.sole._prova
	check(massimo > 0.4 and massimo < 0.55 and salto < 0.03 and prima == 0.0, "anche il faro: metà e lento (massimo %.2f, salto %.3f a fotogramma)" % [massimo, salto])
	print("TEST rapide stupore: %d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
