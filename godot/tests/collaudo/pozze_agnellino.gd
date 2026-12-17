extends Node
## Collaudo 0.5.0 (unione d7bad508): la stanza delle pozze con l'agnellino, col gioco vero senza schermo (F9 «Stanza
## delle pozze»). PA:. Scenari (argomento):
##   agnellino: lei non letale; tolto il primo colore giusto, poi il secondo: l'agnellino (le zampette, il volantino) fa
##     riempire di nuovo il PRIMO, una volta; lo si toglie di nuovo e si toglie il terzo: risolto. Poi una morte e la
##     ripartenza dall'ingresso: tolti due colori, l'agnellino non torna (una volta per partita). Niente di nuovo che si
##     veda (l'agnellino non si vede): i nodi visibili nuovi nella stanza durante il suo passaggio;
##   luce: tolto il primo colore (lei si sveglia e la luce gira di pozza in pozza); il giocatore davanti a una pozza
##     del secondo colore; quando la luce passa sotto una pozza di quel colore si comincia a svuotarlo. Ogni fotogramma:
##     dove sta la luce, quanto è accesa, sotto quale pozza (colore, piena, si svuota, vuota). DIFETTO se resta accesa
##     sotto una pozza vuota o che si svuota oltre il tempo per andarsene, o se riparte da una pozza non piena.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/pozze_agnellino.gd <scenario>

var e: EnigmaPozze
var p: Player
var t0 := 0
var difetti: Array[String] = []
var _comincia := 0
var _riempito: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


## Il tempo del gioco (fotogrammi di fisica / 60) da quando si è arrivati.
var _f0 := 0


func _t() -> float:
	return (Engine.get_physics_frames() - _f0) / 60.0


func _difetto(s: String) -> void:
	difetti.append(s)
	print("PA: DIFETTO " + s)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _secondi(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await get_tree().physics_frame


func _arriva(vecchio: int) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 600000:
		await get_tree().process_frame
		var s := get_tree().current_scene
		var g := GameState.player
		if s and String(s.name) != "Caricamento" and g and is_instance_valid(g) and g.get_instance_id() != vecchio \
				and g.is_inside_tree() and not GameState.is_dying and not GameState.is_restoring() and g.input_enabled:
			return true
	return false


func _prendi() -> void:
	var level := get_tree().current_scene
	p = GameState.player as Player
	e = level.find_child("EnigmaPozze", true, false) as EnigmaPozze
	if e and e.agnellino:
		e.agnellino.comincia.connect(func():
			_comincia += 1
			print("PA: %.2f s AGNELLINO comincia (volta %d), lei %s" % [_t(), _comincia, AcquaDiLei.Fase.keys()[e.lei.acqua.fase]]))
		e.agnellino.riempito.connect(func(c):
			_riempito.append(c)
			print("PA: %.2f s AGNELLINO riempito %s: tolti %s, riempiendo %s, fill %s" % [_t(), c, e.tolti, e.riempiendo,
					e.pozze_del_colore(c).map(func(t): return snappedf((t as WaterTank).fill, 0.01))]))
	if e:
		e.colore_tolto.connect(func(c): print("PA: %.2f s colore tolto %s (tolti %s)" % [_t(), c, e.tolti]))
		e.colore_cominciato.connect(func(c): print("PA: %.2f s comincia a svuotarsi %s" % [_t(), c]))
		e.risolto.connect(func(): print("PA: %.2f s RISOLTO" % _t()))
	if p and not p.has_item(&"zaino_pompa"):
		p.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	if p:
		p.water_pack.set_equipped(true, false)


func _davanti(x: float) -> Vector3:
	return e.to_global(Vector3(x, 0.0, e.passo * 2.5 + 0.6))


func _vai(t: Vector3, max_f := 900) -> void:
	for i in max_f:
		var d := Vector2(t.x - p.global_position.x, t.z - p.global_position.z)
		if d.length() < 0.35:
			break
		p.yaw = atan2(-d.x, -d.y)
		Input.action_press(&"move_forward")
		await get_tree().physics_frame
	Input.action_release(&"move_forward")


func _pozza_sul_bordo(c: String) -> WaterTank:
	var m: WaterTank = null
	for t: WaterTank in e.pozze_del_colore(c):
		if m == null or t.position.z > m.position.z:
			m = t
	return m


func _aspira(c: String, aspetta := true) -> void:
	var t := _pozza_sul_bordo(c)
	await _vai(_davanti(t.position.x))
	p.look_at_point(Vector3(t.global_position.x, t.get_surface_global_y(), t.global_position.z))
	Input.action_press(&"suck")
	await _fisica(30)
	Input.action_release(&"suck")
	if aspetta:
		for i in 60 * 10:
			await get_tree().physics_frame
			if c in e.tolti or e.stato != EnigmaPozze.Stato.APERTO:
				break
		print("PA: %.2f s tolto %s: %s" % [_t(), c, c in e.tolti])


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var scenario := a[1] if a.size() > 1 else "agnellino"
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	print("PA: F9 pozze: %s" % MenuProva.parti(get_tree(), "pozze"))
	await _arriva(0)
	t0 = Time.get_ticks_msec()
	_f0 = Engine.get_physics_frames()
	_prendi()
	await _secondi(2.0)
	print("PA: arrivato, checkpoint %s, giocatore %s, colori giusti %s, agnellino %s (fatto %s)" % [GameState.snapshot.get("checkpoint", ""),
			p.global_position.snappedf(0.01), EnigmaPozze.GIUSTI, e.agnellino != null, e.agnellino.fatto() if e.agnellino else "-"])
	match scenario:
		"agnellino":
			await _agnellino()
		"luce":
			await _luce()
	print("PA: difetti %d" % difetti.size())
	for d in difetti:
		print("PA:   " + d)
	print("PA: finito")
	Game.esci(0)


func _visibili(radice: Node) -> Dictionary:
	var out := {}
	for n in radice.find_children("*", "GeometryInstance3D", true, false):
		if (n as GeometryInstance3D).is_visible_in_tree():
			out[n.get_instance_id()] = String(radice.get_path_to(n))
	return out


func _agnellino() -> void:
	e.lei.letale = false
	e.lei.acqua.letale = false
	var g: Array = EnigmaPozze.GIUSTI
	await _aspira(g[0])
	var prima := _visibili(e.get_parent())
	await _aspira(g[1])
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 40000 and _riempito.is_empty():
		await get_tree().physics_frame
	var dopo := _visibili(e.get_parent())
	var nuovi := []
	for k in dopo:
		if not prima.has(k):
			nuovi.append(dopo[k])
	print("PA: dopo l'agnellino: comincia %d, riempiti %s, tolti %s; nodi visibili nuovi nella stanza %d %s" % [_comincia, _riempito, e.tolti, nuovi.size(), nuovi.slice(0, 10)])
	if _riempito != [g[0]]:
		_difetto("il primo colore (%s) non si riempie di nuovo (riempiti %s)" % [g[0], _riempito])
	# una morte prima di risolvere: si riparte dall'ingresso con le pozze piene; l'agnellino non torna
	var v := p.get_instance_id()
	GameState.kill_player(&"prova")
	Input.action_press(&"skip")
	await _arriva(v)
	Input.action_release(&"skip")
	_prendi()
	await _secondi(2.0)
	print("PA: ripartito: checkpoint %s, giocatore %s, stato %s, tolti %s, agnellino fatto %s" % [GameState.snapshot.get("checkpoint", ""),
			p.global_position.snappedf(0.01), EnigmaPozze.Stato.keys()[e.stato], e.tolti, e.agnellino.fatto()])
	if e.stato == EnigmaPozze.Stato.APERTO:
		e.lei.letale = false
		e.lei.acqua.letale = false
		var c0 := _comincia
		await _aspira(g[0])
		await _aspira(g[1])
		await _secondi(15.0)
		print("PA: dopo la ripartenza, tolti due colori: l'agnellino è venuto %d volte in più, tolti %s" % [_comincia - c0, e.tolti])
		if _comincia != c0:
			_difetto("l'agnellino torna dopo la ripartenza")
		await _aspira(g[2])
		await _secondi(3.0)
		print("PA: stato %s, l'agnellino in tutto %d volte" % [EnigmaPozze.Stato.keys()[e.stato], _comincia])


## La pozza sotto [param q] e il suo stato.
func _pozza(q: Vector3) -> Array:
	for t: WaterTank in e.pozze():
		var l := t.to_local(q)
		if absf(l.x) <= t.inner_size.x * 0.5 and absf(l.z) <= t.inner_size.z * 0.5:
			var c := String(t.get_meta(&"colore_pozza", ""))
			var st := "piena"
			if c in e.svuotando:
				st = "si svuota"
			elif c in e.tolti or t.fill < e.pieno - 0.05:
				st = "vuota" if t.fill < 0.05 else "non piena (%.2f)" % t.fill
			return [t, c, st]
	return [null, "", "sotto il grigliato"]


func _luce() -> void:
	e.lei.letale = false
	e.lei.acqua.letale = false
	var g: Array = EnigmaPozze.GIUSTI
	await _aspira(g[0])
	var c: String = g[1]
	var bersaglio := _pozza_sul_bordo(c)
	await _vai(_davanti(bersaglio.position.x))
	p.look_at_point(Vector3(bersaglio.global_position.x, bersaglio.get_surface_global_y(), bersaglio.global_position.z))
	print("PA: luce: aspetto la luce sotto una pozza %s (pozze %s)" % [c, e.pozze_del_colore(c).map(func(t): return t.name)])
	var l: OmniLight3D = null
	var t := Time.get_ticks_msec()
	var partito := false
	while Time.get_ticks_msec() - t < 120000:
		await get_tree().physics_frame
		l = AcquaDiLei._luce
		if l == null or not l.is_visible_in_tree() or l.light_energy < 0.3:
			continue
		var pz := _pozza(l.global_position)
		if pz[1] == c and e.lei.acqua.fase == AcquaDiLei.Fase.LONTANA:
			print("PA: %.2f s la luce è sotto %s (%s), energia %.2f, fase %s: comincio a svuotare %s" % [_t(), pz[0].name, c, l.light_energy,
					AcquaDiLei.Fase.keys()[e.lei.acqua.fase], c])
			partito = true
			break
	if not partito:
		_difetto("in 120 s la luce non è passata sotto una pozza %s" % c)
		return
	p.look_at_point(Vector3(bersaglio.global_position.x, bersaglio.get_surface_global_y(), bersaglio.global_position.z))
	Input.action_press(&"suck")
	var t_via := _t()
	var ult := ""
	var sotto_male := 0.0
	var sotto_male_max := 0.0
	var spenta_a := -1.0
	var ripartita := ""
	var n := 0
	t = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 25000:
		await get_tree().physics_frame
		n += 1
		if n == 30:
			Input.action_release(&"suck")
		l = AcquaDiLei._luce
		var acc := l != null and l.is_visible_in_tree() and l.light_energy > 0.01
		var pz := _pozza(l.global_position) if l else [null, "", "-"]
		var r := "%s %s %s %s" % ["accesa" if acc else "spenta", pz[0].name if pz[0] else "-", pz[1], pz[2]]
		if r != ult:
			ult = r
			print("PA: %.2f s (+%.2f) luce %s, energia %.2f, in %s, fase %s, LeiPozze %s" % [_t(), _t() - t_via, r, l.light_energy if l else 0.0,
					l.global_position.snappedf(0.01) if l else "-", AcquaDiLei.Fase.keys()[e.lei.acqua.fase], e.lei.nome_fase()])
		if acc and (pz[2] == "si svuota" or pz[2].begins_with("vuota") or pz[2].begins_with("non piena")):
			sotto_male += 1.0 / 60.0
			sotto_male_max = maxf(sotto_male_max, sotto_male)
		else:
			sotto_male = 0.0
		if not acc and spenta_a < 0 and _t() - t_via > 0.1:
			spenta_a = _t() - t_via
		if acc and spenta_a > 0 and ripartita == "":
			ripartita = "%s (%s, %s) a +%.2f s" % [pz[0].name if pz[0] else "sotto il grigliato", pz[1], pz[2], _t() - t_via]
			if pz[2] != "piena" and pz[2] != "sotto il grigliato":
				_difetto("la luce riparte da una pozza non piena: %s" % ripartita)
	print("PA: luce: accesa sotto pozze vuote o che si svuotano al più %.2f s di fila; spenta a +%.2f s; ripartita da %s" % [sotto_male_max, spenta_a, ripartita if ripartita != "" else "-"])
	if sotto_male_max > 1.5:
		_difetto("la luce resta accesa sotto una pozza che si svuota o vuota per %.2f s" % sotto_male_max)
