extends Node
## Le tre risposte, il fiato, il registro dei gesti e lei che li rifà.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_sensi.gd

var _ok := 0
var _ko := 0
var p: Player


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


static func _correla(a: Array, b: Array) -> float:
	var ma := 0.0
	var mb := 0.0
	for i in a.size():
		ma += a[i] / a.size()
		mb += b[i] / b.size()
	var s := 0.0
	var sa := 0.0
	var sb := 0.0
	for i in a.size():
		s += (a[i] - ma) * (b[i] - mb)
		sa += pow(a[i] - ma, 2.0)
		sb += pow(b[i] - mb, 2.0)
	return s / sqrt(maxf(sa * sb, 1e-12))


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	print("— le tre risposte")
	var r := TreRisposte.new()
	check(r.colpita(2.7, {}) == &"" and r.colpita(0.3, {}) == &"respinta", "tre litri di acqua chiara: respinta")
	r.azzera()
	check(r.colpita(3.0, WaterMix.pura(WaterMix.VIVA)) == &"restituita", "tre litri dei suoi: restituita")
	r.azzera()
	var e: StringName = &""
	var litri := 0.0
	while e == &"" and litri < 20.0:
		e = r.colpita(0.1, {WaterMix.VIVA: 0.6})
		litri += 0.1
	check(e == &"restituita" and absf(litri - 5.0) < 0.15, "mescolata al 60%%: vince la sua, dopo %.1f litri" % litri)
	r.azzera()
	r.colpita(2.0, {})
	for i in 60:
		r.passo(1.0 / 60.0)
	check(r.chiara == 0.0, "se smetti si perde tutto in un secondo")

	print("— il fiato")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var suolo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(80, 1, 80)
	suolo.add_child(cs)
	add_child(suolo)
	suolo.position.y = -0.5
	p = load("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	await _fisica(20)
	var f := Respiro.di(p)
	Input.action_press(&"crouch")
	await _fisica(60)
	check(not f.trattiene_ora and f.fiato == 1.0, "senza di lei si respira")
	var finta := Node3D.new()
	add_child(finta)
	finta.add_to_group(AcquaDiLei.LEI_IN_SCENA)
	finta.position = Vector3(0, 0, -4)
	var eventi := {"scappa": 0, "lascia": 0}
	f.scappa.connect(func() -> void: eventi.scappa += 1)
	f.lascia.connect(func() -> void: eventi.lascia += 1)
	await _fisica(40)
	check(f.trattiene_ora and f.trattenuto == 1.0 and absf(f._filtro.cutoff_hz - 900.0) < 1.0, "lei a 4 m, fermo e giù: il fiato si trattiene e il mondo si chiude")
	check(SensoDiLei.richiamo() == 0.0, "e non ti sente")
	await _fisica(330)
	check(eventi.scappa == 0, "dopo sei secondi tieni ancora (1,5 di uscita e 4 di ricerca ci stanno)")
	await _fisica(70)
	check(eventi.scappa == 1 and absf(SensoDiLei.richiamo() - 0.6) < 0.01, "al settimo secondo ti scappa: 0,6 di richiamo")
	await _fisica(40)
	check(f._filtro.cutoff_hz > 19000.0, "e il mondo si riapre")
	await _fisica(260)
	Input.action_release(&"crouch")
	await _fisica(30)
	check(eventi.lascia >= 1, "alzandosi si respira")
	finta.remove_from_group(AcquaDiLei.LEI_IN_SCENA)
	await _fisica(200)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await _fisica(60)
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	finta.position = p.global_position + Vector3(0, 0, -4)
	finta.add_to_group(AcquaDiLei.LEI_IN_SCENA)
	Input.action_press(&"crouch")
	eventi.scappa = 0
	var t := 0
	while eventi.scappa == 0 and t < 600:
		await get_tree().physics_frame
		t += 1
	check(t > 220 and t < 300, "dopo una corsa dura quattro secondi (%.1f)" % (t / 60.0))
	Input.action_release(&"crouch")
	finta.queue_free()

	print("— i tuoi gesti")
	RegistroGesti.azzera()
	RegistroGesti.tieni_adesso(&"fermo", 2.0)
	check(RegistroGesti.la_piu_mossa().is_empty(), "se sei stato fermo non c'è niente da rifare")
	p.water_pack.set_tank_amount(20.0)
	RegistroGesti.tieni(&"primo_zaino", 6.0)
	for i in 380:
		p.set_look(0.7 * sin(i * 0.045) + 0.2 * sin(i * 0.13), 0.35 * sin(i * 0.06 + 1.0))
		if i in [120, 150]:
			Input.action_press(&"spray")
		if i in [130, 158]:
			Input.action_release(&"spray")
		await get_tree().physics_frame
	var c := RegistroGesti.la_piu_mossa(&"primo_zaino")
	check(not c.is_empty() and absi(int(c.n) - 180) <= 2, "sei secondi, 30 campioni al secondo (%d)" % int(c.get("n", 0)))
	var reg := p.get_node(^"RegistroGesti") as RegistroGesti
	var salvato := JSON.stringify(reg.save_state())
	reg.load_state(JSON.parse_string(salvato))
	c = RegistroGesti.la_piu_mossa(&"primo_zaino")
	check(not c.is_empty() and salvato.length() < 16000, "si salva e torna uguale (%d KB)" % (salvato.length() / 1024))
	var lei := MedusaAffacciata.new()
	lei.model = LeiOblo.MODELLO
	lei.animazioni_inseguimento = true
	lei.animazione = &"inseguimento/oblo_sbircia"
	add_child(lei)
	await _fisica(5)
	var sk := lei.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var im := ImitaGesti.new()
	sk.add_child(im)
	var colpi := [0]
	im.spruzzo.connect(func(si: bool) -> void: colpi[0] += 1 if si else 0)
	var finita := [false]
	im.finita.connect(func() -> void: finita[0] = true)
	check(im.rifai(c), "lei comincia")
	var mia := []
	var sua := []
	for i in 340:
		await get_tree().process_frame
		if im.t > 1.0 and im.t < 5.8:
			var h := im.braccio_teso
			sua.append(atan2(h.x, h.z))
			mia.append(im._v("yaw", im.t - im.ritardo))
	check(sua.size() > 200 and _correla(mia, sua) > 0.95, "la sua mano segue il tuo sguardo (correlazione %.3f)" % _correla(mia, sua))
	check(colpi[0] == 2, "e rifà il tuo doppio colpo (%d)" % colpi[0])
	await _fisica(200)
	check(finita[0] and im.peso == 0.0, "poi finisce e aspetta")
	print("%d ok, %d KO" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
