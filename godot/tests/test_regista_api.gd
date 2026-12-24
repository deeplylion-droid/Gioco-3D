extends Node
## L'API comune del reparto regista: Vista, Audio.silenzio, permessi, zone, punti, pose, memoria.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_regista_api.gd

var _ok := 0
var _no := 0
var p: Player
var mondo: Node3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_to_disk = false
	mondo = Node3D.new()
	add_child(mondo)
	_scatola("Terra", Vector3(0, -0.5, 0), Vector3(60, 1, 60))
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	mondo.add_child(p)
	await _passi(20)
	p.camera.make_current()
	await _vista()
	await _silenzio()
	await _regista()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)


func _vista() -> void:
	print("Vista")
	var cubo := _mesh(Vector3(0, 1, -8), Vector3.ONE)
	p.set_look(0.0, 0.0)
	await _passi(3)
	check(Vista.vede(cubo), "davanti: lo vede")
	check(Vista.guarda(cubo.global_position, 12.0), "e lo guarda")
	p.set_look(PI, 0.0)
	await _passi(3)
	check(not Vista.vede(cubo), "alle spalle: no")
	# Il conto esatto: ruotando piano, appena un angolo del cubo è nell'inquadratura vera deve già rispondere sì.
	var sbagli := 0
	var visti := 0
	for i in 360:
		p.set_look(deg_to_rad(i), sin(i * 0.37) * 0.6)
		await _passi(1)
		var dentro := false
		for k in 8:
			dentro = dentro or p.camera.is_position_in_frustum(Vista.ingombro(cubo).get_endpoint(k))
		visti += int(dentro)
		sbagli += int(dentro and not Vista.vede(cubo))
	check(sbagli == 0 and visti > 20, "360 sguardi: mai inquadrato mentre risponde no (%d inquadrati, %d sbagli)" % [visti, sbagli])
	p.set_look(0.0, 0.0)
	var muro := _scatola("Muro", Vector3(0, 2, -4), Vector3(8, 6, 0.3))
	await _passi(3)
	check(not Vista.vede(cubo), "dietro un muro: no")
	check(Vista.vede(cubo, 8.0, false), "senza contare i muri: sì")
	muro.name = "vetro_vasca"
	check(Vista.vede(cubo), "dietro un vetro: sì")
	muro.name = "Muro"
	muro.add_to_group(Vista.GRUPPO_TRASPARENTE)
	check(Vista.vede(cubo), "dietro una rete nel gruppo: sì")
	muro.queue_free()
	var conta := Vista.FuoriVista.new(cubo)
	p.set_look(PI, 0.0)
	await _passi(2)
	for i in 10:
		conta.passo(0.1)
	check(is_equal_approx(conta.secondi, 1.0), "conta da quanto è fuori vista")
	cubo.queue_free()


func _silenzio() -> void:
	print("Silenzio")
	# (dal missaggio nuovo il silenzio chiude ogni bus del mondo: lo misura Audio.missaggio.livello)
	await _passi(30)
	Audio.silenzio(0.5)
	await _passi(12)
	for b in [&"Nave", &"Fondo", &"Effetti", &"Lei", &"Corpo"]:
		check(Audio.missaggio.livello(b) <= -55.0, "in 0,2 s tace: %s (%.1f dB)" % [b, Audio.missaggio.livello(b)])
	check(absf(Audio.missaggio.livello(&"Testa")) < 0.1, "il cuore no")
	await _passi(12)
	check(Audio.in_silenzio(), "dura mezzo secondo")
	await _passi(12)
	check(not Audio.in_silenzio(), "poi finisce")
	check(absf(Audio.missaggio.livello(&"Lei")) < 0.1 and Audio.missaggio.livello(&"Nave") < -10.0, "il colpo arriva intero, la nave torna piano")
	await _passi(270)
	check(absf(Audio.missaggio.livello(&"Nave")) < 0.1, "e torna com'era")


func _regista() -> void:
	print("Regista")
	check(not Regista.attivo and Regista.chiedi(&"bambino"), "nei test è spento e dice sempre di sì")
	Regista.attivo = true
	Regista.azzera()
	check(Regista.chiedi(&"bambino"), "acceso, in quiete: sì")
	Regista.fatto(&"prova_a", 3)
	await _passi(12)
	check(Regista.stato == Regista.Stato.RESPIRO and not Regista.chiedi(&"bambino"), "dopo uno spavento: no")
	check(Regista.visto(&"prova_a") and not Regista.visto(&"altro"), "si ricorda cosa è successo")
	Regista.azzera()
	Regista.copione(&"mia", true)
	await _passi(12)
	check(Regista.chiedi(&"mia") and not Regista.chiedi(&"lei"), "in una scena scritta risponde sì solo a lei")
	Regista.copione(&"altra", false)
	check(Regista.stato == Regista.Stato.COPIONE, "la chiude solo chi l'ha aperta")
	Regista.copione(&"mia", false)
	check(Regista.stato == Regista.Stato.QUIETE, "finita")

	var grande := ZonaRegista.crea(&"grande", Vector3(0, 2, 0), Vector3(40, 6, 40), 6.0)
	var angolo := ZonaRegista.crea(&"angolo", Vector3(10, 2, 0), Vector3(4, 6, 4), 1.0)
	angolo.riposo = true
	var cartolina := ZonaRegista.crea(&"vista", Vector3(-10, 2, 0), Vector3(4, 6, 4), 2.0)
	cartolina.cartolina = true
	for z in [grande, angolo, cartolina]:
		mondo.add_child(z)
	await _passi(10)
	check(Regista.zona == grande, "sa in che zona siamo")
	p.teleport(Vector3(10, 0.05, 0))
	await _passi(10)
	check(Regista.zona == angolo and not Regista.chiedi(&"lei"), "l'angolo di riposo vince e lì non succede niente")
	p.teleport(Vector3(-10, 0.05, 0))
	await _passi(10)
	check(Regista.stato == Regista.Stato.SILENZIO and Audio.in_silenzio(), "la cartolina: silenzio alla prima entrata")
	p.teleport(Vector3(0, 0.05, 0))
	await _passi(400)
	p.teleport(Vector3(-10, 0.05, 0))
	await _passi(10)
	check(Regista.stato != Regista.Stato.SILENZIO, "e solo alla prima")
	p.teleport(Vector3(0, 0.05, 0))
	await _passi(10)
	cartolina.queue_free()
	angolo.queue_free()

	print("Pose e punti")
	var sedia := _mesh(Vector3(0, 0.5, 6), Vector3.ONE)
	var pa := PosaAlternativa.new()
	pa.pose = [Transform3D(Basis(), Vector3(4, 0.5, 6))]
	sedia.add_child(pa)
	p.look_at_point(sedia.global_position)
	await _passi(3)
	check(not pa.cambia() and pa.indice == 0, "guardandola la sedia non si sposta")
	p.set_look(0.0, 0.0)
	await _passi(3)
	check(pa.cambia() and is_equal_approx(sedia.position.x, 4.0), "di spalle sì")
	var s := pa.save_state()
	pa.metti(0)
	pa.load_state(s)
	check(is_equal_approx(sedia.position.x, 4.0), "e resta dopo un checkpoint")
	var pt := PuntoRegista.crea(&"prova_punto", &"suono", 2)
	pt.position = Vector3(3, 1, -5)
	pt.condizione = func(): return true
	mondo.add_child(pt)
	var partiti := [0]
	pt.partito.connect(func(): partiti[0] += 1)
	check(pt.pronto(), "il punto è pronto a 6 m")
	check(await Regista.prova(&"prova_punto") and partiti[0] == 1, "prova() lo fa partire")
	check(p.global_position.distance_to(pt.global_position) < 5.0, "e ci porta il giocatore")
	check(not await Regista.prova(&"non_esiste"), "un evento che non c'è: falso")

	print("Memoria")
	var salvato: Dictionary = JSON.parse_string(JSON.stringify(Regista.save_state()))
	var tiro := Regista.caso(&"x").randi()
	Regista.fatto(&"dopo_il_checkpoint", 2)
	Regista.load_state(salvato)
	check(Regista.visto(&"dopo_il_checkpoint") and Regista.visto(&"prova_punto"), "morire non fa dimenticare")
	Regista.azzera()
	check(not Regista.visto(&"prova_punto"), "una partita nuova sì")
	Regista.load_state(salvato)
	check(Regista.visto(&"prova_punto") and Regista.caso(&"x").randi() == tiro, "Continua ritrova la memoria e il seme")
	check(&"/root/Regista" in GameState.get_tree().get_nodes_in_group(&"persist").map(func(n): return StringName(GameState.persist_key(n))),
			"si salva coi checkpoint")

	print("Smarrimento")
	var gradi := []
	Regista.aiuto_chiesto.connect(func(g, _z): gradi.append(g))
	Regista.progresso(&"qui")
	await _passi(12)
	Regista.smarrimento = 74.5
	await _passi(60)
	check(gradi == [1], "a 75 s il primo aiuto, uno solo")
	Regista.progresso(&"fatto")
	check(Regista.smarrimento < 0.1, "un progresso lo azzera")
	Regista.attivo = false


func _scatola(nome: String, dove: Vector3, misure: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = nome
	b.collision_layer = Layers.WORLD
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = misure
	f.shape = s
	b.add_child(f)
	b.position = dove
	mondo.add_child(b)
	return b


func _mesh(dove: Vector3, misure: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = misure
	m.mesh = b
	m.position = dove
	mondo.add_child(m)
	return m


func _passi(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func check(cond: bool, what: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", what)
	else:
		_no += 1
		printerr("  FALLITO ", what)
