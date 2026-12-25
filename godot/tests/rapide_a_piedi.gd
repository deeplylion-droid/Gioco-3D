class_name RapideAPiedi
extends RefCounted
## Tutta la zona delle rapide come chi gioca, senza un teletrasporto: dalla porta di L1 al pianerottolo T. Cammina, salta gli scogli,
## aspetta il traghetto e ci sale, prende la cengia, scende la gola fino al gommone, fa il giro, slaccia la cintura, apre la porta.
## Lo usano test_rapide_innesto.gd (tutta) e test_strada.gd. [method vai] ritorna "" o dove si è fermato.

var z: RapideGioco
var inn: InnestoRapide
var p: Player
var tempi := {}


func _init(innesto: InnestoRapide, giocatore: Player) -> void:
	inn = innesto
	z = innesto.rapide
	p = giocatore


func _passo() -> void:
	await z.get_tree().physics_frame


func _premi(a: StringName, si: bool) -> void:
	if si:
		Input.action_press(a)
	else:
		Input.action_release(a)


func _ferma() -> void:
	_premi(&"move_forward", false)
	_premi(&"jump", false)


## A piedi per i punti (R), saltando dove manca il terreno.
func _cammina(s: PackedVector3Array, quanto := 0.45) -> String:
	for i in s.size():
		var t := 0.0
		while true:
			var q := z.piedi()
			var d := Vector3(s[i].x - q.x, 0, s[i].z - q.z)
			if d.length() < quanto and absf(q.y - s[i].y) < 0.7:
				break
			d = d.normalized()
			p.look_at_point(p.get_eye_position() + d * 5.0)
			_premi(&"move_forward", true)
			var avanti := z.guscio.a_terra(q.x + d.x * 0.55, q.z + d.z * 0.55, q.y + 1.3)
			_premi(&"jump", p.is_on_floor() and (avanti < q.y - 0.45 or avanti > q.y + 0.25))
			await _passo()
			t += 1.0 / 60.0
			if t > 12.0 or GameState.is_dying:
				_ferma()
				return "%s a %s verso %s" % ["preso" if GameState.is_dying else "fermo", q.snapped(Vector3.ONE * 0.1), s[i].snapped(Vector3.ONE * 0.1)]
	_ferma()
	return ""


func _aspetta(cosa: Callable, entro: float) -> bool:
	var t := 0.0
	while not cosa.call():
		await _passo()
		t += 1.0 / 60.0
		if t > entro:
			return false
	return true


func vai() -> String:
	var inizio := Engine.get_physics_frames()
	var segna := func(k: String) -> void: tempi[k] = (Engine.get_physics_frames() - inizio) / 60.0
	var e := await _cammina(PackedVector3Array([Vector3(0.6, 0, 0), Vector3(2.6, 0, 0.2), Vector3(2.6, 0, 3.0), Vector3(7.4, 0.6, 3.2), Vector3(10.8, 0.6, 0.6)]))
	if e != "":
		return "ingresso: " + e
	segna.call("pedana")
	e = await _cammina(PiantaRapide.strada("CUBO"))
	if e != "":
		return "scogli: " + e
	segna.call("scogli")
	if not await _aspetta(func() -> bool: return z.traghetto.fase == TraghettoRapide.Fase.OFFRE, 40.0):
		return "il traghetto non arriva (fase %d)" % z.traghetto.fase
	var g := z.to_local(z.traghetto.gommone.global_position)
	e = await _cammina(PackedVector3Array([Vector3(g.x, z.piedi().y, g.z)]), 0.7)
	if e != "":
		return "salendo sul gommone: " + e
	if not await _aspetta(func() -> bool: return z.traghetto.fase == TraghettoRapide.Fase.FINITO, 20.0):
		return "il traghetto non parte (fase %d)" % z.traghetto.fase
	segna.call("traghetto")
	e = await _cammina(PiantaRapide.strada("ALTA"))
	if e != "":
		return "cengia: " + e
	segna.call("cengia")
	e = await _cammina(PackedVector3Array([Vector3(33.9, -1.35, 19.6), Vector3(31.9, -1.6, 22.4), Vector3(31.0, -1.8, 24.2), Vector3(28.2, -2.1, 24.3), Vector3(25.0, -2.4, 25.4), Vector3(21.6, -2.7, 27.0), Vector3(19.6, -2.8, 26.2)]))
	if e != "" and z.giro.fase == GiroRapide.Fase.NIENTE:
		return "gola: " + e
	segna.call("gola")
	if not await _aspetta(func() -> bool: return z.giro.fase == GiroRapide.Fase.NASTRO and z.giro.t > GiroRapide.SU + 0.3, 90.0):
		return "il giro non finisce (fase %d, t %.1f)" % [z.giro.fase, z.giro.t]
	for i in 2:
		z.giro._slacci.interact(p)
		for k in 30:
			await _passo()
	if z.giro.fase != GiroRapide.Fase.FATTO:
		return "la cintura non si slaccia"
	segna.call("giro")
	for k in 40:
		await _passo()
	e = await _cammina(PackedVector3Array([Vector3(3.6, 3.62, -8.6), Vector3(1.1, 3.62, -7.08)]))
	if e != "":
		return "terrazza: " + e
	inn.porta_t.interact(p)
	if not await _aspetta(func() -> bool: return inn.porta_t.is_open, 60.0):
		return "la porta di T non si apre"
	for k in 80:
		await _passo()
	segna.call("porta T")
	return ""
