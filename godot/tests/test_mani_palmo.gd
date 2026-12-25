extends Node
## Palmo contro palmo, senza schermo: se non premi lei se ne va da sola; se premi, il suo palmo arriva sul tuo senza mai
## passare il vetro, le mani restano lì finché vuoi, e quando vai via l'oblò resta vuoto e tutto torna com'era.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_mani_palmo.gd

var _ko := 0
var _ok := 0


func _ready() -> void:
	_run.call_deferred()


func _check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
	else:
		_ko += 1
		printerr("KO  ", cosa)


func _passi(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _oblo(r: Node3D, x: float) -> Array:
	var o := ObloLei.new()
	o.posa = "sbircia"
	o.zona = AABB(Vector3(x - 3.0, -1.0, -0.5), Vector3(6.0, 4.0, 6.0))
	o.vicino = 0.9
	o.position = Vector3(x, 1.5, 0)
	r.add_child(o)
	o.prepara_lei()
	return [o, PalmoOblo.metti(o)]


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var r := Node3D.new()
	get_tree().root.add_child(r)
	var b := StaticBody3D.new()
	b.collision_layer = Layers.WORLD
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(80, 1, 40)
	b.add_child(cs)
	b.position = Vector3(0, -0.5, 10)
	r.add_child(b)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	await _passi(4)
	GameState.luci = GameState.Luci.BLACKOUT
	p.water_pack.set_equipped(true, false)
	var c := Corpo.di(p)

	# senza premere: ti aspetta, poi se ne va
	var q := _oblo(r, 0.0)
	var o: ObloLei = q[0]
	var palmo: PalmoOblo = q[1]
	p.teleport(Vector3(0, 0, 1.4), PI, 0.0)
	await _passi(15)
	_check(o.stato == ObloLei.Stato.PRONTA, "lei è dietro il vetro (%d)" % o.stato)
	p.set_look(0.0, 0.0)
	await _passi(180)
	_check(o.stato in [ObloLei.Stato.PRONTA, ObloLei.Stato.VISTA], "da vicino non si stacca subito: aspetta")
	_check(palmo._usa.enabled, "e la mano si può posare")
	await _passi(320)
	_check(o.stato in [ObloLei.Stato.VIA, ObloLei.Stato.FINITA], "se non vuoi se ne va")
	_check(not palmo._usa.enabled, "e non si può più")

	# premendo
	q = _oblo(r, 20.0)
	o = q[0]
	palmo = q[1]
	p.teleport(Vector3(20, 0, 1.4), PI, 0.0)
	await _passi(15)
	p.set_look(0.0, 0.0)
	await _passi(10)
	palmo.comincia()
	_check(palmo.in_scena, "comincia")
	var sk := palmo._scheletro_lei()
	_check(sk.get_node_or_null(^"GuantoLei") != null, "lei ha addosso il guanto")
	var oltre := -INF
	var letti := [INF]
	var chi := {}
	var leggi := func() -> void:
		var inv := palmo.global_transform.affine_inverse()
		for n in ["mano.R", "indice_3.R", "medio_3.R", "anulare_3.R", "mignolo_3.R", "medio_1.R"]:
			var z := (inv * PalmoOblo._osso(sk, n)).z
			var m := palmo._z_vetro() - z
			if m < float((chi.get(n, [INF, 0.0]) as Array)[0]):
				chi[n] = [snappedf(m, 0.001), snappedf(palmo.t, 0.01)]
			letti[0] = minf(letti[0], m)
	sk.skeleton_updated.connect(leggi)
	await _passi(330)
	sk.skeleton_updated.disconnect(leggi)
	oltre = letti[0]
	print("  distanza minima dal vetro (m, a che secondo): ", chi)
	# (la polpa delle sue dita è di circa 2 cm: l'osso sta dietro il vetro di tanto, e non di più)
	_check(oltre > 0.017 and oltre < 0.030, "i suoi polpastrelli toccano il vetro senza passarlo (l'osso più vicino a %.1f mm)" % (oltre * 1000.0))
	var mio: Vector3 = palmo.global_transform.affine_inverse() * (c.global_transform * c.braccia[Corpo.SINISTRA].polso * Vector3(0, -0.0235, -0.072))
	_check(absf(mio.z - palmo._z_vetro()) < 0.004, "il tuo palmo è sul vetro (%.1f mm)" % ((mio.z - palmo._z_vetro()) * 1000.0))
	_check(palmo._dita.centro.distance_to(palmo.global_transform * palmo._punto) < 0.09, "il suo sul tuo")
	_check(c.segno_forza() > 0.8, "il segno è acceso (%.2f)" % c.segno_forza())
	_check(palmo.in_scena, "resta lì finché vuoi")
	p.teleport(Vector3(20, 0, 3.0), PI, 0.0)
	await _passi(400)
	_check(not palmo.in_scena, "vai via e finisce")
	_check(c.mano(Corpo.SINISTRA).libera() and c.stato_lancia != Corpo.Lancia.UNA_MANO, "la mano e la lancia sono tue")
	_check(o.stato in [ObloLei.Stato.VIA, ObloLei.Stato.FINITA], "l'oblò resta vuoto")
	print("test_mani_palmo: ", _ok, " ok, ", _ko, " ko")
	get_tree().quit(1 if _ko else 0)
