extends Node
## L'acqua viva (24 dicembre): la tanica fa luce, batte, si spegne 1,5 s prima che lei esca, si copre, muore, si beve
## dove è passata lei e dalla bava, resta sulle cose colpite e non sporca gli enigmi di colore.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_lanterna.gd

var _ok := 0
var _ko := 0
var p: Player
var z: WaterPack
var l: LanternaViva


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


func _viva(litri: float, totale := 20.0) -> void:
	z.set_tank_amount(0.0)
	z.set_tank_amount(totale)
	z.set_water_mix({WaterMix.VIVA: litri / totale})
	await _fisica(2)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var suolo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(60, 1, 60)
	suolo.add_child(cs)
	add_child(suolo)
	suolo.position.y = -0.5
	p = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	z = p.water_pack
	await _fisica(30)
	l = LanternaViva.attuale
	check(l != null, "la lanterna sta sul serbatoio")

	print("— luce, battito e vita")
	z.set_tank_amount(20.0)
	await _fisica(3)
	check(l.litri == 0.0 and not l._omni.visible and SensoDiLei.richiamo() == 0.0, "acqua chiara: buio, e nessuno ti sente")
	await _viva(10.0)
	await _fisica(3)
	check(l._omni.visible and absf(l._omni.omni_range - 5.03) < 0.05, "dieci litri: accesa, portata %.2f m" % l._omni.omni_range)
	check(absf(SensoDiLei.segno(&"luce") - 0.55) < 0.01, "e lei la vede (%.2f)" % SensoDiLei.segno(&"luce"))
	var colpi := [0]
	l.battito.connect(func() -> void: colpi[0] += 1)
	var prima := l.litri
	await _fisica(600)
	check(colpi[0] >= 8 and colpi[0] <= 10, "da lontana 55 battiti al minuto (%d in 10 s)" % colpi[0])
	check(absf(prima - l.litri - 1.0) < 0.05 and is_equal_approx(z.tank_amount, 20.0), "in 10 s ne muore un litro (%.2f), che torna acqua chiara" % (prima - l.litri))

	print("— la mano")
	Input.action_press(&"copri")
	await _fisica(16)
	check(l.coperta == 1.0 and l.luce < 0.11, "coperta in 0,22 s: resta il 10%%")
	check(SensoDiLei.segno(&"luce") < 0.07, "e il richiamo è un decimo (%.3f)" % SensoDiLei.segno(&"luce"))
	l.scopri_per(0.6)
	await _fisica(16)
	check(l.coperta == 0.0, "usando un oggetto la mano si toglie")
	await _fisica(45)
	check(l.coperta == 1.0, "e dopo 0,6 s torna da sola")
	Input.action_release(&"copri")
	await _fisica(20)

	print("— si spegne prima che esca")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var a := AcquaDiLei.new()
	a.pelo = 0.0
	a.letale = false
	var m := Marker3D.new()
	a.add_child(m)
	m.position = Vector3(0, 0, -6)
	a.punti_uscita = [m] as Array[Node3D]
	add_child(a)
	await _fisica(5)
	await _viva(10.0)
	var t := {"spenta": -1, "esce": -1, "riaccesa": -1}
	l.spenta_da_lei.connect(func() -> void: t.spenta = Engine.get_physics_frames())
	l.riaccesa.connect(func() -> void: t.riaccesa = Engine.get_physics_frames())
	a.uscita.connect(func() -> void: t.esce = Engine.get_physics_frames())
	SciaViva.svuota()
	check(a.chiama(), "lei arriva")
	colpi[0] = 0
	await _fisica(200)
	check(l.luce < 0.02, "nel silenzio è spenta (%.2f)" % l.luce)
	await _fisica(30)
	check(absi(t.esce - t.spenta - 90) <= 3, "spenta %.2f s prima dell'uscita" % ((t.esce - t.spenta) / 60.0))
	check(absi(t.riaccesa - t.esce) <= 2 and l.luce > 0.4, "e il lampo quando esce")
	check(SciaViva.litri_vicino(Vector3(0, 0, -7), 9.0) > 4.0, "dove è passata resta la sua acqua (%.1f l)" % SciaViva.litri_vicino(Vector3(0, 0, -7), 9.0))

	print("— bere")
	a.queue_free()
	await _fisica(3)
	SciaViva.svuota()
	var vasca := WaterTank.new()
	vasca.inner_size = Vector3(1.2, 0.5, 1.2)
	vasca.capacity_liters = 200.0
	vasca.fill = 0.8
	add_child(vasca)
	vasca.global_position = Vector3(0, 0, -2.3)
	p.teleport(Vector3.ZERO, 0.0)
	p.look_at_point(Vector3(0, 0.4, -2.3))
	z.set_tank_amount(0.0)
	SciaViva.lascia(Vector3(0, 0.4, -2.3), 3.0)
	await _fisica(3)
	Input.action_press(&"suck")
	await _fisica(60)
	Input.action_release(&"suck")
	await _fisica(2)
	check(z.tank_amount > 8.0 and absf(l.litri - 3.0) < 0.2, "aspirando dove è passata: %.1f l, di cui suoi %.1f (tutti quelli che c'erano)" % [z.tank_amount, l.litri])
	vasca.global_position = Vector3(0, 0, -30)
	var bava := BavaRosa.new()
	bava.punti = PackedVector3Array([Vector3(0, 0, -2), Vector3(0, 0, -5)])
	add_child(bava)
	await _fisica(4)
	z.set_tank_amount(0.0)
	p.look_at_point(Vector3(0, 0, -2.0))
	await _fisica(3)
	Input.action_press(&"suck")
	# (si ritira: chi la beve la segue con lo sguardo)
	for i in 14:
		p.look_at_point(bava.punti[0])
		await get_tree().physics_frame
	Input.action_release(&"suck")
	await _fisica(2)
	check(l.litri > 0.8 and bava.punti[0].z < -2.8, "la bava si beve e si ritira (%.1f l, comincia a z %.1f)" % [l.litri, bava.punti[0].z])
	z.set_tank_amount(20.0)
	z.set_water_mix({})
	z.prendi_viva(0.8)
	check(is_equal_approx(z.tank_amount, 20.0) and absf(WaterMix.litri(z.water_mix, 20.0, WaterMix.VIVA) - 0.8) < 0.01, "una medusina accende anche una tanica piena")

	z.set_tank_amount(0.0)
	z.set_tank_amount(5.0)
	for i in 10:
		z.accendi_acqua(0.8)
	check(is_equal_approx(z.tank_amount, 5.0) and absf(WaterMix.litri(z.water_mix, 5.0, WaterMix.VIVA) - 5.0) < 0.01, "le medusine colorano l'acqua che c'è, non ne aggiungono")

	print("— restituirla al mondo")
	await _viva(20.0)
	p.look_at_point(Vector3(0, 0, -6))
	await _fisica(3)
	Input.action_press(&"spray")
	await _fisica(30)
	Input.action_release(&"spray")
	await _fisica(20)
	check(z.macchie._macchie.size() >= 1 and SensoDiLei.segno(&"macchia") > 0.4, "resta una macchia di luce, e chiama (%.2f)" % SensoDiLei.segno(&"macchia"))
	await _fisica(16 * 60)
	check(z.macchie._macchie.is_empty() and SensoDiLei.segno(&"macchia") == 0.0, "dopo 15 s si spegne")
	vasca.fill = 0.5
	vasca.set_mix(WaterMix.pura(WaterMix.GIALLO))
	vasca.global_position = Vector3(0, 0, -2.3)
	await _viva(10.0)
	p.look_at_point(Vector3(0, 0.25, -2.4))
	await _fisica(20)
	Input.action_press(&"spray")
	await _fisica(20)
	Input.action_release(&"spray")
	await _fisica(20)
	check(not vasca.mix.has(WaterMix.VIVA), "nelle vasche dei colori la sua acqua muore: niente torbido")
	await _viva(10.0)
	z.scarta_acqua_chiara()
	check(z.tank_amount < 0.01, "aspirando un colore si butta via anche lei")

	print("— bussare")
	z.set_tank_amount(20.0)
	z.set_water_mix({})
	LanternaViva.almeno(3.0)
	await _fisica(3)
	check(l.litri >= 2.95, "nel finale ce n'è sempre almeno tre litri (%.1f)" % l.litri)
	var toc := [0]
	l.bussato.connect(func() -> void: toc[0] += 1)
	l.comanda(0.1)
	l.bussa(3, 0.8)
	await _fisica(3)
	check(l.luce > 0.85, "un colpo da dentro la accende (%.2f)" % l.luce)
	await _fisica(120)
	check(toc[0] == 3, "tre colpi")
	await _fisica(50)
	l.comanda(0.0)
	await _fisica(2)
	check(l.luce == 0.0 and not l._omni.visible, "e muore di colpo")
	l.lascia()
	LanternaViva.almeno(0.0)
	var ap := z.copia_appesa() as TanicaAppesa
	add_child(ap)
	await _fisica(3)
	check(LanternaViva.attuale == l and ap._acqua != null, "la copia appesa non ruba la lanterna")
	ap.batti(1.0)
	await _fisica(2)
	check(ap._luce.light_energy > 2.5, "batte e si accende")
	await _fisica(40)
	check(ap._luce.light_energy < 0.2, "e in 0,6 s cala")
	ap.muori()
	check(ap._luce.light_energy == 0.0, "poi più niente")
	ap.queue_free()

	print("— spegnerla del tutto")
	LanternaViva.acqua_viva = false
	await _viva(10.0)
	check(not l._omni.visible and SciaViva.bevi(Vector3.ZERO, 1.0) == 0.0, "con acqua_viva = false è la 0.6.1")
	LanternaViva.acqua_viva = true
	print("%d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
