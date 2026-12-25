extends Node
## Lei sente: respingere con l'acqua chiara, restituire la sua, sparire. E le promesse: l'avviso di 3,5 s mai accorciato,
## la portata, mai due prese in 45 s, sempre il tempo di difendersi.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_lei_sente.gd

var _ok := 0
var _ko := 0
var p: Player
var z: WaterPack
var a: AcquaDiLei
var prese := 0
var _t := {}


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _f(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _specchio() -> void:
	if a:
		a.queue_free()
		await _f(3)
	a = AcquaDiLei.new()
	a.pelo = 0.0
	a.pausa_dopo = 0.5
	var m := Marker3D.new()
	a.add_child(m)
	a.punti_uscita = [m] as Array[Node3D]
	add_child(a)
	a.presa.connect(func() -> void:
		prese += 1
		_t.presa = Engine.get_physics_frames())
	a.uscita.connect(func() -> void: _t.uscita = Engine.get_physics_frames())
	a.arriva.connect(func(_q: Vector3) -> void: _t.arriva = Engine.get_physics_frames())
	a.respinta.connect(func() -> void: _t.respinta = Engine.get_physics_frames())
	a.restituita.connect(func() -> void: _t.restituita = Engine.get_physics_frames())


## Chiama lei e aspetta la fase [param f]; ogni prova parte da ferma, fuori dalla tregua, a [param d] m.
func _esce(d: float, f: AcquaDiLei.Fase) -> void:
	await _specchio()
	_t = {}
	prese = 0
	GameState.is_dying = false
	AcquaDiLei._ultima_presa = -1000.0
	p.teleport(Vector3(0, 0, d), 0.0)
	await _f(60)
	SensoDiLei.azzera()
	a.chiama()
	await _fase(f)
	# (così la presa non fa partire la scena di morte vera: qui basta sapere che è scattata)
	GameState.is_dying = true


func _fase(f: AcquaDiLei.Fase, massimo := 900) -> int:
	var n := 0
	while a.fase != f and n < massimo:
		await get_tree().physics_frame
		n += 1
	return n


func _spruzza(tick: int) -> void:
	Input.action_press(&"spray")
	for i in tick:
		if a._viso and is_instance_valid(a._viso):
			p.look_at_point(a._viso.global_position)
		await get_tree().physics_frame
	Input.action_release(&"spray")


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var suolo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(80, 0.2, 80)
	suolo.add_child(cs)
	add_child(suolo)
	suolo.position.y = -0.1
	p = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	z = p.water_pack
	await _f(20)

	print("— si capisce dai gesti")
	for sua: bool in [false, true]:
		await _esce(2.5, AcquaDiLei.Fase.SU)
		z.set_tank_amount(0.0)
		z.set_tank_amount(3.0)
		z.set_water_mix(WaterMix.pura(WaterMix.VIVA) if sua else {})
		a.risposte.colpita(1.2, WaterMix.pura(WaterMix.VIVA) if sua else {})
		await _f(8)
		var via: float = (a._lei.global_basis.y).dot(Vector3(0, 0, 1))   # (il giocatore sta a +Z)
		check(via > 0.02 if sua else via < -0.1, "%s: %.1f gradi verso di te dopo 0,13 s" % ["la sua, si sporge" if sua else "la chiara, si ritrae", rad_to_deg(asin(via))])
		if sua:
			a._bevi()
			await _f(60)
			check((a._lei.global_basis.y).dot(Vector3(0, 0, 1)) > 0.15, "e mentre beve resta china su di te")
			p.teleport(Vector3(0, 0, 9))
			await _f(330)
			check(absf((a._lei.global_basis.y).dot(Vector3(0, 0, 1))) < 0.02, "poi torna dritta")

	print("— respingere")
	await _esce(2.5, AcquaDiLei.Fase.SU)
	z.set_tank_amount(20.0)
	z.pressione = 1.0
	var da := Engine.get_physics_frames()
	await _spruzza(40)
	check(_t.has("respinta") and _t.respinta - da <= 24, "tre litri di acqua chiara da 2,5 m: giù in %.2f s dal tasto" % ((_t.get("respinta", 9999) - da) / 60.0))
	check(_t.uscita - _t.arriva >= 209, "l'avviso è intero: %.2f s" % ((_t.uscita - _t.arriva) / 60.0))
	await _fase(AcquaDiLei.Fase.CALMA)
	check(await _fase(AcquaDiLei.Fase.LONTANA, 1300) > 1150, "l'acqua resta calma venti secondi")

	print("— restituire")
	await _esce(2.5, AcquaDiLei.Fase.SU)
	z.set_tank_amount(0.0)
	z.set_tank_amount(20.0)
	z.set_water_mix(WaterMix.pura(WaterMix.VIVA))
	z.pressione = 1.0
	await _spruzza(24)
	check(a.fase == AcquaDiLei.Fase.BEVE and not _t.has("respinta"), "tre litri dei suoi: si ferma e beve")
	p.teleport(Vector3(0, 0, 9))
	await _f(200)
	check(prese == 0 and a.fase in [AcquaDiLei.Fase.SCENDE, AcquaDiLei.Fase.CALMA], "te ne vai: torna sotto da sola")
	check(a._calma == TreRisposte.CALMA_SUA, "e l'acqua resta calma il doppio")
	await _esce(2.5, AcquaDiLei.Fase.SU)
	z.set_tank_amount(20.0)
	z.set_water_mix(WaterMix.pura(WaterMix.VIVA))
	z.pressione = 1.0
	await _spruzza(24)
	await _f(200)
	check(prese == 1, "resti lì: adesso ti vuole bene, e ti prende")

	print("— sparire")
	await _esce(2.0, AcquaDiLei.Fase.SU)
	await _fase(AcquaDiLei.Fase.PRESA, 400)
	check(prese == 1 and SensoDiLei.causa() == &"luce", "fermo ma con la tanica accesa: è la luce che ti tradisce")
	await _esce(2.0, AcquaDiLei.Fase.SU)
	Input.action_press(&"copri")
	await _fase(AcquaDiLei.Fase.SCENDE, 400)
	Input.action_release(&"copri")
	check(prese == 0, "la stessa tanica, coperta con la mano: ti salvi")
	z.set_tank_amount(0.0)
	var salvi := 0
	for i in 6:
		await _esce(1.0 + i * 0.35, AcquaDiLei.Fase.SU)
		var n := await _fase(AcquaDiLei.Fase.SCENDE, 400)
		if prese == 0 and n < 300:
			salvi += 1
	check(salvi == 6, "fermo al buio a portata: ti cerca, non ti trova (%d volte su 6)" % salvi)
	await _esce(2.5, AcquaDiLei.Fase.SU)
	SensoDiLei.rumore(p.global_position, 0.6, &"fiato", 6.0)
	da = Engine.get_physics_frames()
	await _fase(AcquaDiLei.Fase.PRESA, 400)
	check(prese == 1 and _t.presa - da >= 54, "ti scappa il fiato: ti prende, ma dopo %.2f s" % ((_t.get("presa", 0) - da) / 60.0))
	await _esce(2.5, AcquaDiLei.Fase.SU)
	SensoDiLei.rumore(p.global_position, 0.6, &"fiato", 6.0)
	await _f(25)
	z.set_tank_amount(20.0)
	z.set_water_mix({})
	z.pressione = 1.0
	await _spruzza(40)
	await _f(30)
	check(prese == 0 and _t.has("respinta"), "chi spruzza mezzo secondo dopo si salva ancora")
	await _esce(4.5, AcquaDiLei.Fase.SU)
	SensoDiLei.rumore(p.global_position, 1.0, &"campana", 6.0)
	await _fase(AcquaDiLei.Fase.SCENDE, 400)
	check(prese == 0, "fuori portata non prende nemmeno chi fa baccano")

	print("— mai due prese in 45 secondi")
	await _esce(2.0, AcquaDiLei.Fase.SU)
	AcquaDiLei._ultima_presa = SensoDiLei.adesso() - 20.0
	SensoDiLei.rumore(p.global_position, 1.0, &"campana", 8.0)
	await _fase(AcquaDiLei.Fase.SCENDE, 500)
	check(prese == 0, "venti secondi dopo una presa non ti prende")
	print("%d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
