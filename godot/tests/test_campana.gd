extends Node
## La campana e la soglia della sala (docs/visione/reparti/sala.md, interventi 1, 3 e 4), con lei finta e la cupola vera:
## - la luna accende il pavimento davanti alla porta (il conto dei raggi per il foro della cupola);
## - prima del blackout niente rosa; dopo respira, mai più di un respiro ogni 2,4 s;
## - spenta mezzo secondo prima di ogni uscita (la fase SILENZIO di AcquaDiLei comincia al buio);
## - a metà e ferma mentre lei è alla fossa, l'ultima espirazione, poi morta;
## - l'occhio una volta sola, e si salva; la soglia: i tempi, il terzo neon guasto, saltata nelle ripartenze.

class LeiFinta extends Node3D:
	var acqua: AcquaDiLei

class SbucaFinta extends Node3D:
	signal andata_via

class PortoneFinto extends Node3D:
	signal apertura_iniziata

var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func check(cosa: String, vero: bool) -> void:
	if vero:
		_ok += 1
	else:
		_no += 1
	print(("  ok    " if vero else "  FALLITO  ") + cosa)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.reset_progress()
	var r := Node3D.new()
	r.name = "Prova"
	var sala := Node3D.new()
	sala.name = "Sala"
	r.add_child(sala)
	for f in ["sala_cupola", "sala_luci"]:
		sala.add_child((load("res://assets/ambiente/sala/%s.glb" % f) as PackedScene).instantiate())
	var gioco := Node3D.new()
	gioco.name = "Gioco"
	r.add_child(gioco)
	var lei := LeiFinta.new()
	lei.name = "LeiSalaAlBuio"
	lei.acqua = AcquaDiLei.new()
	lei.acqua.process_mode = Node.PROCESS_MODE_DISABLED
	lei.add_child(lei.acqua)
	gioco.add_child(lei)
	var sbuca := SbucaFinta.new()
	sbuca.name = "LeiSbuca"
	gioco.add_child(sbuca)
	var portone := PortoneFinto.new()
	portone.name = "PortoneTorre"
	gioco.add_child(portone)
	var c := Campana.new()
	c.name = "Campana"
	gioco.add_child(c)
	var s := SogliaSala.new()
	s.name = "SogliaSala"
	gioco.add_child(s)
	var cam := Camera3D.new()
	r.add_child(cam)
	get_tree().root.add_child(r)
	cam.make_current()
	cam.look_at_from_position(Vector3(17, 1.6, -14.5), Vector3(20, 1.6, -15))
	await _passa(3)

	print("--- la luna")
	var accesi := 0
	var punti := 0
	for i in 21:
		for j in 31:
			var p := Vector3(-3.0 + 0.3 * i, 0.0, 8.0 + 0.3 * j)
			punti += 1
			accesi += 1 if _per_il_foro(p, c.direzione) else 0
	check("la luna accende il pavimento davanti alla porta (%d%%, serve l'85)" % (100 * accesi / punti), accesi > punti * 0.85)
	check("con la direzione della 0.6.1 no", not _per_il_foro(Vector3(0, 0, 15), Vector3(0.25, -1, 0.18)))
	var luna := sala.find_child("luce_luna", true, false) as DirectionalLight3D
	var ferro := sala.find_child("sala_cupola_ferro", true, false) as MeshInstance3D
	var di_sempre := ferro.get_surface_override_material(0)     # (null, o quello delle Superfici)
	check("finché la soglia non parte la nuvola è chiusa", c.tenuta and is_equal_approx(luna.light_energy, c.luna_bassa))

	print("--- la soglia")
	var visti := []
	s.tempo.connect(func(n: StringName) -> void: visti.append([n, s._t]))
	s.comincia()
	await _passa(60 * 13 + 10)
	check("sette tempi, in ordine: %s" % str(visti.map(func(v): return v[0])), visti.size() == 7 and visti[2][0] == &"lampo")
	check("il lampo a 2 s, il lampione a 7", absf(visti[2][1] - 2.0) < 0.05 and absf(visti[4][1] - 7.0) < 0.05)
	check("il terzo neon non ce la fa, gli altri sì", (s._neon[2][0] as Light3D).light_energy == 0.0 and (s._neon[0][0] as Light3D).light_energy > 0.0)
	check("poi la luna respira", not c.tenuta)
	s.comincia()
	check("una volta sola", not s.in_corso)
	var alta := 0.0
	for i in 420:
		await get_tree().process_frame
		alta = maxf(alta, luna.light_energy)
	check("e arriva alla sua luce piena (%.2f)" % alta, alta > c.luna_alta * 0.95)
	check("prima del blackout la cupola è quella di sempre", ferro.get_surface_override_material(0) == di_sempre and c.accesa == 0.0)

	print("--- respira")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _passa(30)
	check("al blackout, senza lei nella sala, è spenta", c.accesa == 0.0 and ferro.get_surface_override_material(0) in c._m_ferro)
	var inizi := []
	c.respiro.connect(func(_s: float) -> void: inizi.append(Engine.get_process_frames()))
	c.comanda(&"sotto")
	for q in [0.0, 1.0]:
		lei.acqua.vicinanza = q
		await _passa(60 * 14)
	var minimo := INF
	for i in range(1, inizi.size()):
		minimo = minf(minimo, (inizi[i] - inizi[i - 1]) / 60.0)
	check("respira (%d volte), mai più di uno ogni 2,4 s (%.2f)" % [inizi.size(), minimo], inizi.size() >= 6 and minimo >= 2.4)
	c.comanda(&"")
	var a := lei.acqua
	a.fase = AcquaDiLei.Fase.ARRIVA
	await _passa(150)
	check("l'avviso: accesa, e dalla sua parte", c._attenta > 0.95 and c._tappo == 1.0)
	a.fase = AcquaDiLei.Fase.SPEGNE
	await _passa(int(a.spegnimento * 60.0))
	check("quando comincia il silenzio è già spenta (%.3f)" % c.accesa, c.accesa == 0.0)
	a.fase = AcquaDiLei.Fase.SU
	await _passa(60)
	check("e resta spenta finché è fuori", c.accesa == 0.0)
	a.fase = AcquaDiLei.Fase.CALMA
	await _passa(120)
	check("tornata sotto, respira ancora", c.accesa > 0.0)

	print("--- la fossa")
	c.comanda(&"trattiene")
	await _passa(90)
	var prima := c.accesa
	await _passa(120)
	check("col fiato trattenuto resta a metà, ferma (%.2f)" % c.accesa, c.accesa > 0.3 and c.accesa < 0.6 and absf(c.accesa - prima) < 0.01)
	c.comanda(&"")
	sbuca.andata_via.emit()
	await _passa(60 * 9)
	check("dopo l'ultima espirazione è morta", c._morta and c.accesa == 0.0)
	c.comanda(&"sotto")
	await _passa(120)
	check("e non si riaccende", c.accesa == 0.0)

	print("--- l'occhio")
	var fatti := []
	c.occhio_si_apre.connect(func() -> void: fatti.append("apre"))
	c.occhio_ti_trova.connect(func() -> void: fatti.append("trova"))
	c.occhio_chiuso.connect(func() -> void: fatti.append("chiuso"))
	portone.apertura_iniziata.emit()
	await _passa(180)
	check("si apre e aspetta che ti volti (%s)" % str(fatti), fatti == ["apre"] and c.fase_occhio == Campana.Occhio.ASPETTA)
	cam.look_at(Campana.CENTRO)
	await _passa(60 * 6)
	check("ti trova e si chiude (%s)" % str(fatti), fatti == ["apre", "trova", "chiuso"])
	portone.apertura_iniziata.emit()
	await _passa(120)
	check("una volta sola", fatti.size() == 3)
	var salvato := c.save_state()
	c.load_state({})
	c.load_state(salvato)
	portone.apertura_iniziata.emit()
	await _passa(30)
	check("e si salva", c.visto and c.fase_occhio == Campana.Occhio.FATTO)
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	c.attiva = false
	await _passa(3)
	check("spenta (attiva = false) tutto torna com'era", ferro.get_surface_override_material(0) == di_sempre and is_equal_approx(luna.light_angular_distance, c_prima(sala)))
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no else 0)


func c_prima(_s: Node) -> float:
	var g := (load("res://assets/ambiente/sala/sala_luci.glb") as PackedScene).instantiate()
	var v := (g.find_child("luce_luna", true, false) as DirectionalLight3D).light_angular_distance
	g.free()
	return v


## Vero se il raggio della luna che arriva in [param p] passa dal foro del soffitto (raggio 13 a y 11,5).
func _per_il_foro(p: Vector3, d: Vector3) -> bool:
	var q := p - d.normalized() * (11.5 / absf(d.normalized().y))
	return Vector2(q.x, q.z + 5.0).length() < 12.9


func _passa(n: int) -> void:
	for i in n:
		await get_tree().process_frame
