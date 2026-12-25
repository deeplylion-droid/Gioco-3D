extends Node
## CI: {"nome": "Il titolo si ricorda di te: ritorno, alba, notte"}
## Le visite del titolo (MenuVisite): di spalle dopo una partita a metà, il cubo a capitolo finito, le lampadine rosse che
## si spengono di notte. In ognuna le voci sono al loro posto e rispondono.

const TITOLO := "res://scenes/ui/menu_principale.tscn"
var _ok := 0
var _no := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	var posti := []
	for v: StringName in [&"normale", &"ritorno", &"alba"]:
		var m := await _titolo(v)
		var s: MenuScena = m.call(&"scena")
		await _frames(260)
		var qui: Array = (m.call(&"voci") as Array).map(func(b): return [b.name, b.get_global_rect(), b.visible, b.disabled])
		if posti.is_empty():
			posti = qui
		check(qui == posti, "%s: le voci sono dov'erano" % v)
		var voce: Button = m.call(&"voci")[1]
		voce.pressed.emit()
		check(m.call(&"sottomenu") != null, "%s: Opzioni si apre subito" % v)
		if v == &"ritorno":
			await _ritorno(s)
		elif v == &"alba":
			_alba(s)
		m.queue_free()
		await _frames(3)
	await _notte()
	print("RISULTATO: %d ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no else 0)


func _ritorno(s: MenuScena) -> void:
	var sk: Skeleton3D = s.tentacoli.get_skeleton()
	var testa := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("testa")).origin
	var visto := s.camera.global_transform.affine_inverse() * testa
	check(s.di_spalle and visto.z > -2.0 and visto.z < -1.0 and visto.x > 0.3, "lei è qui davanti, a destra (%s)" % visto.snappedf(0.01))
	check(sk.global_basis.z.dot(-s.camera.global_basis.z) > 0.8, "di spalle")
	# ferma, ogni tanto le pare di sentire qualcosa
	var massimo := 0.0
	var quando := [s.visite.ascolta_a]
	for i in 60 * 125:
		await get_tree().process_frame
		massimo = maxf(massimo, absf(rad_to_deg(s.tentacoli.testa.x)))
		if s.visite.ascolta_a != quando[-1]:
			quando.append(s.visite.ascolta_a)
	var gi := s.visite.girate
	var diverse := true
	for i in range(1, gi.size()):
		diverse = diverse and absf(gi[i] - gi[i - 1]) >= 3.0
	var passi := []
	for i in range(1, quando.size()):
		passi.append(quando[i] - quando[i - 1])
	check(gi.size() >= 3 and gi.size() <= 6 and passi.all(func(x): return x >= 19.9 and x <= 40.1), "gira appena la testa ogni 20-40 s (%d volte)" % gi.size())
	check(diverse and massimo > 4.0 and massimo <= 13.1, "pochi gradi (%.1f), mai due volte uguale" % massimo)
	s.visite.abbassa()
	await _frames(70)
	check(s.tentacoli.testa.y > 0.3 and s.visite.spalle == 1.0, "con Nuova partita abbassa la testa e non si gira")
	var t := s.visite.girati()
	check(t > 0.0 and t <= 1.0, "si gira in %.1f s" % t)
	await _frames(int(t * 60.0) + 12)
	check(sk.global_basis.z.dot(s.camera.global_basis.z) > 0.8, "adesso ti guarda")
	check(s.regia.fermo == 0.0 or not s.regia.marea, "la marea non sale")


func _alba(s: MenuScena) -> void:
	check(not s.statua.visible, "lei non c'è")
	check(s.visite.cubo != null and absf(s.visite.cubo.global_position.y - 1.15) < 0.01, "sul piedistallo c'è il cubo")
	check(s.luce_a.z < -4.0 and s.luce_a.y < s.livello, "la luce rosa è lontana, sotto (%s)" % s.luce_a)
	check(not s.tempesta.automatica, "niente lampi")


func _notte() -> void:
	var m := await _titolo(&"notte")
	var s: MenuScena = m.call(&"scena")
	var n := s.visite.rosse.size()
	check(n >= 6, "di notte le lampadine rosse sono %d" % n)
	var tempi := []
	var prima := 0
	for i in 60 * 70:
		await get_tree().process_frame
		if s.visite.spente > prima:
			check(s.visite.spente == prima + 1, "si spegne la %d" % s.visite.spente)
			prima = s.visite.spente
			tempi.append(i / 60.0)
		if prima == n:
			break
	check(prima == n and s.visite.rosse.all(func(l): return l.modalita == LuceEmergenza.Modalita.SPENTA), "le spegne tutte, a %s s" % [tempi.map(func(x): return snappedf(x, 0.1))])
	m.queue_free()
	await _frames(3)


func _titolo(quale: StringName) -> Node:
	(load("res://scripts/ui/menu/menu_principale.gd") as GDScript).set(&"visita_forzata", quale)
	get_tree().change_scene_to_file(TITOLO)
	await _frames(4)
	return get_tree().current_scene


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func check(ok: bool, cosa: String) -> void:
	_ok += int(ok)
	_no += int(not ok)
	print("  ok  " if ok else "  FALLITO  ", cosa)
