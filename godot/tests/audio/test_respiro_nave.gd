extends Node
## La nave geme con un respiro solo: in venti minuti di mare (a passi di un ventesimo di secondo) nessun gemito che non finisca
## a un fine corsa, nessuno da un punto senza una superficie, mai più di dodici ossa per stanza, e quando il Regista la
## trattiene lo schiocco non arriva. E la stanza la dice il pavimento, il muro pesa, il varco fa passare il suono.
## Uso: godot --headless --path godot --fixed-fps 20 --script res://tests/run.gd -- res://tests/audio/test_respiro_nave.gd
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, m: String) -> void:
	_ok += int(c)
	_ko += int(not c)
	print("  ok  " if c else "  FALLITO ", m)


func _scatola(padre: Node, dove: Vector3, misure: Vector3) -> void:
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = misure
	c.position = dove
	padre.add_child(c)


func _run() -> void:
	Audio.salva_su_disco = false
	var mondo := Node3D.new()
	get_tree().root.add_child(mondo)
	get_tree().current_scene = mondo
	var corpo := StaticBody3D.new()
	corpo.name = "CameraOnde"
	mondo.add_child(corpo)
	_scatola(corpo, Vector3(0, -0.1, 0), Vector3(20, 0.2, 20))
	_scatola(corpo, Vector3(0, 6.1, 0), Vector3(20, 0.2, 20))
	for k in [-1, 1]:
		_scatola(corpo, Vector3(10.1 * k, 3, 0), Vector3(0.2, 6, 20))
		_scatola(corpo, Vector3(0, 3, 10.1 * k), Vector3(20, 6, 0.2))
	# un tramezzo a z = -4 con una porta larga un metro in x = 3,5
	_scatola(corpo, Vector3(-3.5, 3, -4), Vector3(13, 6, 0.2))
	_scatola(corpo, Vector3(7, 3, -4), Vector3(6, 6, 0.2))
	var g := Node3D.new()
	mondo.add_child(g)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.65, 0)
	g.add_child(cam)
	cam.make_current()
	Audio._giocatore = g
	for i in 10:
		await get_tree().physics_frame

	print("Stanze e muri")
	check(Audio.stanze.nome == &"pozzo", "la stanza la dice il pavimento (%s)" % Audio.stanze.nome)
	check(Audio.stanze.pavimento == &"metallo", "e anche come suona sotto i piedi")
	var s := [Vector3(0, 1.6, 3), Vector3(-6, 1.6, -7), Vector3(3.5, 1.6, -7), Vector3(0, 1.6, -30)]
	check(Audio.stanze._fra(cam.global_position, s[0]) == &"libero", "davanti: libero")
	check(Audio.stanze._fra(cam.global_position, s[1]) == &"muro", "dietro il tramezzo: un muro")
	check(Audio.stanze._fra(cam.global_position, s[3]) == &"muri", "dietro tutta la stanza: più muri")
	var v: Vector3 = Audio.stanze._varco(cam.global_position, s[2])
	check(v != Vector3.INF and v.x > 1.0, "dalla porta il suono gira l'angolo (%s)" % v)
	check(Audio.stanze._varco(cam.global_position, s[3]) == Vector3.INF, "da fuori no")

	print("La tempesta respira")
	Nave.attiva = true
	var minimo := 0.0
	var massimo := -99.0
	var piatta := 0.0
	var peggio := 0.0
	var da := 0.0
	for i in 2400:
		Nave.tempo = i * 0.25
		var q: float = Audio.raffica(0.0)
		minimo = minf(minimo, q)
		massimo = maxf(massimo, q)
		if absf(q - da) > 4.0:
			da = q
			piatta = 0.0
		piatta += 0.25
		peggio = maxf(peggio, piatta)
	check(minimo < -13.0 and massimo > -4.0, "raffiche e bonacce (da %.0f a %.0f dB)" % [minimo, massimo])
	check(peggio < 30.0, "mai ferma più di trenta secondi (%.0f)" % peggio)

	print("Il respiro")
	Nave.onde_grandi = false
	Nave.imposta_forza(0.6, 0.0)
	var r: Node = Audio.respiro
	r.storia.clear()
	var schiocchi := [0]
	r.schiocca.connect(func(_d): schiocchi[0] += 1)
	for i in 20 * 60 * 20:
		Nave.tempo += 0.05
		Nave.u = Nave.angolo()
		r.aggiorna(0.05)
	var lontani := 0
	var senza := 0
	for h: Array in r.storia:
		var t: float = h[0]
		var meglio := INF
		for k in 60:
			var q := t + 1.5 + k * 0.025
			var a := Nave.angolo(q - 0.03)
			var b := Nave.angolo(q)
			var c := Nave.angolo(q + 0.03)
			if (b - a) * (c - b) <= 0.0:
				meglio = minf(meglio, absf(q - t - r.ANTICIPO))
		lontani += int(meglio > 0.25)
		senza += int(PhysicsServer3D != null and _lontano_da_tutto(h[1]))
	check(r.storia.size() >= 25 and r.storia.size() <= 80, "%d gemiti in 20 minuti (erano circa 200)" % r.storia.size())
	check(lontani == 0, "tutti finiscono a un fine corsa (%d no)" % lontani)
	check(senza == 0, "nessuno dal vuoto (%d sì)" % senza)
	check(r.ossa().size() <= r.OSSA and r.ossa().size() >= 6, "%d ossa in questa stanza" % r.ossa().size())
	check(absi(schiocchi[0] - r.storia.size()) <= 1, "ogni gemito ha il suo schiocco (%d)" % schiocchi[0])
	r.trattieni(1)
	var prima: int = schiocchi[0]
	var gemiti: int = r.storia.size()
	while r.storia.size() < gemiti + 1 or r._in_corso >= 0.0:
		Nave.tempo += 0.05
		Nave.u = Nave.angolo()
		r.aggiorna(0.05)
	check(schiocchi[0] <= prima + 1 and r._trattieni == 0, "trattenuta: lo schiocco non arriva")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Audio.ferma_tutto()
	get_tree().quit(1 if _ko else 0)


func _lontano_da_tutto(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var sf := SphereShape3D.new()
	sf.radius = 0.3
	q.shape = sf
	q.transform.origin = p
	return get_viewport().world_3d.direct_space_state.intersect_shape(q, 1).is_empty()
