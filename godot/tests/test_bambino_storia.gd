extends Node
## Test dei movimenti del bambino col cubo della build 0.5.0 «la storia» (Bambino, modalità DISEGNA e PORGE), nella scena
## di prova:
## 1. i due modelli hanno le animazioni nuove, la matita (nascosta) e il punto del foglio;
## 2. disegna: in ginocchio con la matita in mano; se non lo guardi continua a disegnare; quando lo guardi alza la testa
##    verso di te per 1 s (segnale alza_la_testa, lo sguardo ti segue), si tira su (si_alza, 0,6 s) e scappa (parte e corsa);
## 3. porge: due passi (cammina) e porge il foglio con le due mani (segnale porge_il_foglio, porge e poi porge_tiene); il
##    punto del foglio sta fra le mani, davanti al petto, dritto verso dove guarda il bambino; non scappa anche se gli sei
##    vicino;
## 4. il finale senza passi (scelta R): tiene il foglio basso con due mani da subito (segnale tiene_il_foglio, tiene_foglio),
##    non lo porge finché la scena non chiama porgi(); poi porge e porge_tiene, il foglio sempre fra le mani (nessun salto,
##    sfumatura compresa) e alla fine davanti al petto; poi guarda_il_foglio() riabbassa la testa sul disegno
##    (porge_guarda_giu, porge_tiene_giu) col foglio fermo fra le mani; fuori posto non fa niente;
## 5. il giocatore liberato con i bambini accesi (in ogni modalità, e uno visto di sfuggita): nessun errore di script
##    (CI di lavoro/storia-finale, 17 dicembre: Bambino._process passava un giocatore liberato a _aggiorna_sguardo).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_bambino_storia.gd

const LEVEL := "res://scenes/test/test_level.tscn"
const CUBO := "res://scenes/creature/bambino_cubo.tscn"

## Raccoglie gli errori (anche quelli di script) mentre il test gira.
class Errori extends Logger:
	var righe: PackedStringArray = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		righe.append("%s:%d %s %s %s" % [file, line, function, code, rationale])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var level: Node
var p: Player
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	_modelli()
	get_tree().change_scene_to_file(LEVEL)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 90000:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and not GameState.is_dying:
			break
	await _frames(3)
	level = get_tree().current_scene
	p = GameState.player
	var manichino := level.get_node_or_null("SalaVasche/Manichino")
	if manichino:
		manichino.process_mode = Node.PROCESS_MODE_DISABLED
	await _disegna()
	await _guarda_su()
	await _porge()
	await _tiene_e_porge()
	await _giocatore_liberato()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	Game.esci(1 if _ko > 0 else 0)


func _modelli() -> void:
	print("1. Le animazioni, la matita, il foglio")
	var b := (load(CUBO) as PackedScene).instantiate() as Bambino
	for nome in ["Calmo", "Rivelato"]:
		var m := b.get_node(nome)
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var mancano: Array[String] = []
		for a in Bambino.STORIA:
			if ap == null or not ap.has_animation(a):
				mancano.append(a)
		check(mancano.is_empty(), "%s ha disegna, alza_testa, si_alza, porge e porge_tiene %s" % [nome, mancano])
		check(not m.find_children("pastello*", "", true, false).is_empty(), "%s ha il pastello nella mano destra" % nome)
		var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		check(sk.find_bone("foglio") >= 0, "%s ha l'osso del foglio" % nome)
	b.free()


func _bambino(dove: Vector3, verso_y: float) -> Bambino:
	var b := (load(CUBO) as PackedScene).instantiate() as Bambino
	b.modalita = Bambino.Modalita.SPARITO
	b.libera_quando_sparisce = false
	b.partenza_continua = true
	b.fermo_vivo = true
	level.add_child(b)
	b.global_position = dove
	b.rotation.y = verso_y
	b.visible = true
	await _frames(2)
	return b


func _disegna() -> void:
	print("2. Disegna, alza la testa, scappa")
	var b := await _bambino(Vector3(0.5, 0.0, 1.0), 0.0)
	var ev := {}
	for s in [&"alza_la_testa", &"scappa", &"sparito"]:
		b.connect(s, func() -> void: ev[s] = ev.get(s, 0) + 1)
	b.distanza_alza_testa = 3.0
	b.punti_fuga = []
	b.distanza_fuga_libera = 6.0
	b.disegna()
	# il giocatore a 4,2 m, girato dall'altra parte
	p.teleport(Vector3(0.5, 0.0, 5.2), 0.0, 0.0)
	p.look_at_point(Vector3(6.0, 1.4, 5.2))
	await _frames(int(60 * 3.0))
	var ap := b.get_node("Calmo").find_child("AnimationPlayer", true, false) as AnimationPlayer
	var matite := b.get_node("Calmo").find_children("pastello*", "", true, false)
	check(b.modalita == Bambino.Modalita.DISEGNA and ap.current_animation == &"disegna" and not ev.has(&"alza_la_testa"),
			"se non lo guardi resta in ginocchio a disegnare (%s)" % ap.current_animation)
	check(not matite.is_empty() and (matite[0] as Node3D).is_visible_in_tree(), "col pastello in mano")
	# lo guardi
	var t := 0.0
	var t_alza := -1.0
	var t_scappa := -1.0
	var sguardo_max := -1.0
	var sk := b.get_node("Calmo").find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var testa := sk.find_bone("Head")
	for i in 60 * 5:
		p.look_at_point(b.punto_testa() + Vector3.DOWN * 0.5)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if ev.has(&"alza_la_testa") and t_alza < 0.0:
			t_alza = t
		if t_alza >= 0.0 and t_scappa < 0.0 and t - t_alza > 0.7 and t - t_alza < 1.0:
			# la faccia del cubo (avanti a riposo, +Z del modello) verso il giocatore
			var dev := sk.get_bone_global_pose(testa).basis.orthonormalized() * sk.get_bone_global_rest(testa).basis.orthonormalized().inverse()
			var avanti := (sk.global_basis * dev * (sk.global_basis.inverse() * b.global_basis.z)).normalized()
			var c := sk.global_transform * sk.get_bone_global_pose(testa).origin
			sguardo_max = maxf(sguardo_max, avanti.dot((p.get_eye_position() - c).normalized()))
		if ev.has(&"scappa") and t_scappa < 0.0:
			t_scappa = t
			break
	check(t_alza >= 0.0 and t_alza < 1.0, "quando lo guardi alza la testa (dopo %.2f s)" % t_alza)
	check(sguardo_max > 0.85, "e ti guarda (faccia verso di te: %.2f)" % sguardo_max)
	var dopo := t_scappa - t_alza
	check(t_scappa >= 0.0 and absf(dopo - 1.6) < 0.2, "1 s con la testa alzata, si tira su in 0,6 s e scappa (%.2f s)" % dopo)
	# (il giocatore è davanti: prima si volta sul posto coi passi della camminata, poi corre)
	var corre := false
	for i in 60 * 3:
		await get_tree().physics_frame
		if ap.current_animation == &"corsa":
			corre = true
			break
	check(corre, "si volta e scappa di corsa")
	b.queue_free()
	await _frames(2)


func _guarda_su() -> void:
	print("2b. Agli acquari: in piedi guarda in su il disegno, si gira verso di te e scappa lasciando il pastello")
	var b := await _bambino(Vector3(0.5, 0.0, 1.0), PI)    # (di spalle al giocatore: guarda il vetro)
	b.guarda_il_disegno = true
	b.distanza_alza_testa = 6.0
	b.distanza_fuga_libera = 6.0
	var ev := {}
	var lasciato := [Vector3.INF]
	for s in [&"alza_la_testa", &"scappa"]:
		b.connect(s, func() -> void: ev[s] = ev.get(s, 0) + 1)
	b.lascia_il_pastello.connect(func(dove: Vector3) -> void: lasciato[0] = dove)
	p.teleport(Vector3(0.5, 0.0, 9.0), 0.0, 0.0)
	p.look_at_point(Vector3(6.0, 1.4, 9.0))
	b.disegna()
	await _frames(60 * 2)
	var ap := b.get_node("Calmo").find_child("AnimationPlayer", true, false) as AnimationPlayer
	var sk := b.get_node("Calmo").find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var testa := sk.find_bone("Head")
	var dev := sk.get_bone_global_pose(testa).basis.orthonormalized() * sk.get_bone_global_rest(testa).basis.orthonormalized().inverse()
	var avanti := (sk.global_basis * dev * (sk.global_basis.inverse() * b.global_basis.z)).normalized()
	check(ap.current_animation == &"guarda_su" and avanti.y > 0.35, "in piedi, la testa in su verso il disegno (%s, in su %.2f)" % [ap.current_animation, avanti.y])
	var pastelli := b.get_node("Calmo").find_children("pastello*", "", true, false)
	check(not pastelli.is_empty() and (pastelli[0] as Node3D).is_visible_in_tree(), "col pastello in mano")
	# il giocatore arriva a 5 m
	p.teleport(Vector3(0.5, 0.0, 5.5), 0.0, 0.0)
	var t := 0.0
	var t_alza := -1.0
	var t_scappa := -1.0
	for i in 60 * 4:
		p.look_at_point(b.punto_testa())
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if ev.has(&"alza_la_testa") and t_alza < 0.0:
			t_alza = t
		if ev.has(&"scappa") and t_scappa < 0.0:
			t_scappa = t
			break
	check(t_alza >= 0.0 and t_alza < 0.2, "a meno di 6 m gira la testa verso di te")
	check(t_scappa >= 0.0 and absf(t_scappa - t_alza - 1.0) < 0.1, "dopo un secondo scappa (%.2f s)" % (t_scappa - t_alza))
	await _frames(2)
	check(lasciato[0] != Vector3.INF and absf(lasciato[0].y - b.global_position.y) < 0.01 \
			and Vector2(lasciato[0].x - 0.5, lasciato[0].z - 1.0).length() < 0.6 and not (pastelli[0] as Node3D).is_visible_in_tree(),
			"e lascia il pastello per terra dove stava (%s)" % lasciato[0])
	b.queue_free()
	await _frames(2)


func _porge() -> void:
	print("3. Porge il foglio")
	var b := await _bambino(Vector3(0.5, 0.0, 1.0), 0.0)
	var ev := {}
	for s in [&"porge_il_foglio", &"scappa"]:
		b.connect(s, func() -> void: ev[s] = ev.get(s, 0) + 1)
	var meta := Marker3D.new()
	level.add_child(meta)
	meta.global_position = Vector3(0.5, 0.0, 1.8)
	p.teleport(Vector3(0.5, 0.0, 3.5), 0.0, 0.0)
	p.look_at_point(Vector3(0.5, 0.8, 1.0))
	b.porge([meta] as Array[Node3D])
	var ap := b.get_node("Calmo").find_child("AnimationPlayer", true, false) as AnimationPlayer
	var cammina := false
	var t := 0.0
	var t_porge := -1.0
	for i in 60 * 8:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if ap.current_animation == &"cammina":
			cammina = true
		if ev.has(&"porge_il_foglio") and t_porge < 0.0:
			t_porge = t
	check(cammina and t_porge > 0.5, "fa i passi e porge il foglio (dopo %.1f s)" % t_porge)
	check(b.global_position.distance_to(meta.global_position) < 0.15, "fermo dove doveva arrivare (%.2f m)" % b.global_position.distance_to(meta.global_position))
	check(ap.current_animation == &"porge_tiene", "poi lo tiene (%s)" % ap.current_animation)
	check(not ev.has(&"scappa") and b.modalita == Bambino.Modalita.PORGE, "non scappa anche col giocatore a meno di 2 m")
	var f := b.punto_foglio()
	check(f != null, "c'è il punto del foglio")
	if f == null:
		return
	var sk := b.get_node("Calmo").find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ml := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LeftHand")).origin
	var mr := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("RightHand")).origin
	var c := f.global_position
	var loc := b.to_local(c)
	check(c.distance_to(ml) < 0.2 and c.distance_to(mr) < 0.2 and absf(b.to_local((ml + mr) / 2).x - loc.x) < 0.03,
			"il foglio fra le mani (%.2f e %.2f m dai polsi)" % [c.distance_to(ml), c.distance_to(mr)])
	check(loc.z > 0.15 and loc.y > 0.45 and loc.y < 0.75, "davanti al petto (%s)" % loc)
	var bs := f.global_basis
	check(bs.z.normalized().dot(b.global_basis.z) > 0.98 and bs.y.normalized().dot(Vector3.UP) > 0.98 \
			and absf(bs.get_scale().x - 1.0) < 0.02, "dritto, la faccia verso dove guarda il bambino, scala 1 (%s)" % bs.get_scale())
	b.queue_free()


func _mani(b: Bambino) -> Array:
	var sk := b.get_node("Calmo").find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ml := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LeftHand")).origin
	var mr := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("RightHand")).origin
	return [ml, mr]


func _tiene_e_porge() -> void:
	print("4. Il finale: tiene il foglio basso, lo porge quando glielo dice la scena")
	var b := await _bambino(Vector3(0.5, 0.0, 0.0), 0.0)
	var ev := {}
	for s in [&"tiene_il_foglio", &"porge_il_foglio", &"scappa"]:
		b.connect(s, func() -> void: ev[s] = ev.get(s, 0) + 1)
	p.teleport(Vector3(0.5, 0.0, 2.34), 0.0, 0.0)
	p.look_at_point(Vector3(0.5, 0.8, 0.0))
	b.porge([] as Array[Node3D])
	check(ev.get(&"tiene_il_foglio", 0) == 1, "all'inizio della modalità dice che ha il foglio (tiene_il_foglio)")
	var ap := b.get_node("Calmo").find_child("AnimationPlayer", true, false) as AnimationPlayer
	await _frames(3)
	var f := b.punto_foglio()
	var m := _mani(b)
	var loc := b.to_local(f.global_position)
	check(ap.current_animation == &"tiene_foglio", "tiene il foglio da fermo (%s)" % ap.current_animation)
	check(f.global_position.distance_to(m[0]) < 0.2 and f.global_position.distance_to(m[1]) < 0.2,
			"il foglio fra le mani dal primo fotogramma (%.2f e %.2f m dai polsi)" % [f.global_position.distance_to(m[0]), f.global_position.distance_to(m[1])])
	check(loc.y < 0.58 and loc.z > 0.1, "basso, davanti alle cosce (%s)" % loc)
	check(f.global_basis.z.normalized().dot(b.global_basis.z) > 0.98, "la faccia del disegno verso il giocatore")
	# aspetta: non lo porge da solo
	var rel_prima: Vector3 = f.global_position - (m[0] + m[1]) / 2
	var salto := 0.0
	for i in 60 * 3:
		await get_tree().physics_frame
		m = _mani(b)
		var rel: Vector3 = f.global_position - (m[0] + m[1]) / 2
		salto = maxf(salto, rel.distance_to(rel_prima))
		rel_prima = rel
	check(not ev.has(&"porge_il_foglio") and ap.current_animation == &"tiene_foglio", "da solo non lo porge (3 s)")
	# la scena dice di porgerlo
	b.porgi()
	check(ev.get(&"porge_il_foglio", 0) == 1, "porgi(): comincia a porgerlo (porge_il_foglio)")
	for i in 60 * 3:
		await get_tree().physics_frame
		m = _mani(b)
		var rel: Vector3 = f.global_position - (m[0] + m[1]) / 2
		salto = maxf(salto, rel.distance_to(rel_prima))
		rel_prima = rel
	check(salto < 0.004, "il foglio segue le mani, senza salti, anche nella sfumatura (al più %.1f mm per fotogramma)" % (salto * 1000.0))
	check(ap.current_animation == &"porge_tiene", "poi lo tiene davanti al petto (%s)" % ap.current_animation)
	loc = b.to_local(f.global_position)
	check(loc.z > 0.15 and loc.y > 0.45 and loc.y < 0.75, "davanti al petto (%s)" % loc)
	b.porgi()
	check(ev.get(&"porge_il_foglio", 0) == 1 and not ev.has(&"scappa"), "una volta sola; non scappa")
	# la camera scende sul disegno: lui riabbassa la testa a guardarlo, il foglio fermo fra le mani
	var sk := b.get_node("Calmo").find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var testa := sk.find_bone("Head")
	var pend := func() -> float:
		var dev := sk.get_bone_global_pose(testa).basis.orthonormalized() * sk.get_bone_global_rest(testa).basis.orthonormalized().inverse()
		var av := (sk.global_basis * dev * (sk.global_basis.inverse() * b.global_basis.z)).normalized()
		return rad_to_deg(asin(av.y))
	var su: float = pend.call()
	b.guarda_il_foglio()
	await _frames(5)
	check(ap.current_animation == &"porge_guarda_giu", "guarda_il_foglio(): riabbassa la testa (%s)" % ap.current_animation)
	m = _mani(b)
	rel_prima = f.global_position - (m[0] + m[1]) / 2
	salto = 0.0
	for i in 60 * 2:
		await get_tree().physics_frame
		m = _mani(b)
		var rel: Vector3 = f.global_position - (m[0] + m[1]) / 2
		salto = maxf(salto, rel.distance_to(rel_prima))
		rel_prima = rel
	var giu: float = pend.call()
	check(ap.current_animation == &"porge_tiene_giu", "poi resta a guardarlo (%s)" % ap.current_animation)
	check(su > -6.0 and giu < -25.0, "la testa da %.0f a %.0f gradi sull'orizzonte" % [su, giu])
	check(salto < 0.004, "il foglio resta fra le mani (al più %.1f mm per fotogramma)" % (salto * 1000.0))
	b.guarda_il_foglio()
	await _frames(3)
	check(ap.current_animation == &"porge_tiene_giu", "una volta sola")
	b.queue_free()
	await _frames(2)
	# fuori posto non fa niente
	var b2 := await _bambino(Vector3(0.5, 0.0, 0.0), 0.0)
	b2.porge([] as Array[Node3D])
	b2.guarda_il_foglio()
	await _frames(3)
	var ap2 := b2.get_node("Calmo").find_child("AnimationPlayer", true, false) as AnimationPlayer
	check(ap2.current_animation == &"tiene_foglio", "guarda_il_foglio() prima di porgi(): niente (%s)" % ap2.current_animation)
	b2.queue_free()


func _giocatore_liberato() -> void:
	print("5. Il giocatore liberato con i bambini accesi")
	var bambini: Array[Bambino] = []
	for i in 5:
		bambini.append(await _bambino(Vector3(-3.0 + 1.5 * i, 0.0, -2.0), 0.0))
	p.teleport(Vector3(0.5, 0.0, 3.0), 0.0, 0.0)
	p.look_at_point(Vector3(0.5, 0.8, -2.0))
	bambini[0].statua()
	bambini[0].visible = true
	bambini[1].osserva()
	bambini[2].disegna()
	bambini[3].porge([] as Array[Node3D])
	bambini[4].punti_fuga = []
	bambini[4].distanza_fuga_libera = 6.0
	bambini[4].scappa_ora()
	var sf := BambinoSfuggita.new()
	sf.scena = load(CUBO) as PackedScene
	level.add_child(sf)
	sf.global_position = Vector3(2.0, 0.0, -1.0)
	await _frames(20)
	var errori := Errori.new()
	OS.add_logger(errori)
	# (come quando il giocatore viene sostituito: GameState lo tiene ancora, ma è liberato)
	var vecchio := p
	vecchio.free()
	await _frames(60)
	OS.remove_logger(errori)
	var nostri := Array(errori.righe).filter(func(r: String) -> bool: return "bambino" in r)
	check(nostri.is_empty(), "nessun errore dei bambini in 60 fotogrammi (%d: %s)" % [nostri.size(), nostri.slice(0, 2)])
