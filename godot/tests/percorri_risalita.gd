extends Node
## Controlla che la strada di risalita di oggi si percorra tutta senza incastrarsi, a piedi: dalla porta col maniglione
## della sala pompe, su per il raccordo, giù per il tratto basso del corridoio C2 fino alla porta di servizio (C2 è
## chiusa più avanti dalla grata verde dell'agnellino, scelta β dell'utente del 21 ottobre), poi la scala che scende
## verso il fiume e il corridoio fino alla porta del capannone dell'imbarco. Il fiume si fa sulla ciambella e il resto
## (approdo, infermeria, pozze, scala di servizio, C3) lo percorre test_risalita. Camminando e correndo, al centro e
## spostati di lato (col giocatore vero e le collisioni dell'arredo). Se spostato di lato urta qualcosa, sterza verso il
## centro come farebbe chi gioca; fallisce solo se si incastra anche così. Stampa dove si blocca e cosa lo ferma.
## (Prima andava verso il magazzino dei gonfiabili per C2 e C3, la strada della tappa 7 B del 16 ottobre: la grata
## l'ha chiusa, e il test si fermava contro di lei. Giro del collaudo della 0.6.0, 21 dicembre.)
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/percorri_risalita.gd

const LEVEL := "res://scenes/sala_principale.tscn"
## Le tappe nei tecnici, nelle coordinate della loro scena (come test_tappa7.gd): dalla porta col maniglione su per il
## raccordo fino al tratto basso di C2, davanti alla porta di servizio (nel muro est, z -5,1 della scena).
const TAPPE_TECNICI := [Vector3(51.6, 0, 1.4), Vector3(51.6, 0, 0.6), Vector3(51.6, 3.625, -6.2), Vector3(50.0, 3.625, -7.8),
		Vector3(44.55, 7.25, -7.8), Vector3(44.55, 7.25, -5.1)]
## Poi i segnaposto della Risalita (risalita_gioco.gd, _scala_fiume): la porta di servizio, la cima e il fondo della
## scala, la porta del capannone.
const TAPPE_RISALITA := ["PortaC2", "CimaScalaFiume", "FondoScalaFiume", "PortaFiume"]
## Spostamento di lato rispetto al centro della strada (m).
const LATI := [0.0, -0.2, 0.2]

var p: Player
var _passed := 0
var _failed := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# (con le rapide la rampa F2 è murata e si passa da lì: questa è la strada di riserva, che deve restare percorribile)
	Innesti.accendi("60_rapide_innesto", false)
	get_tree().change_scene_to_file(LEVEL)
	for i in 300:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	var level := get_tree().current_scene
	p = GameState.player
	for i in 400:
		if p.input_enabled:
			break
		await get_tree().process_frame
	var tec: Node3D = level.get_node("Tecnici")
	# (il raccordo si carica a richiesta, dal pozzo in poi: qui si parte dalla sala, si mette subito)
	(tec.get_node(^"RaccordoARichiesta") as RaccordoARichiesta).call(&"_metti")
	await _frames(5)
	var arredo := tec.get_node_or_null("Ambienti/Raccordo/ArredoRisalita")
	check(arredo != null, "c'è l'arredo della strada di risalita")
	var corpi := arredo.find_children("*", "StaticBody3D", true, false).size() if arredo else 0
	check(corpi > 100, "l'arredo ha le collisioni (%d corpi)" % corpi)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var ris: Node3D = level.get_node_or_null("Risalita")
	check(ris != null and ris.get_node_or_null("Marker/PortaFiume") != null, "c'è la strada verso il fiume (segnaposto della Risalita)")
	if ris == null:
		get_tree().quit(1)
		return
	var tappe: Array[Vector3] = []
	for t in TAPPE_TECNICI:
		tappe.append(tec.to_global(t))
	for n in TAPPE_RISALITA:
		tappe.append((ris.get_node("Marker/" + n) as Node3D).global_position)
	for corsa in [false, true]:
		for lato in LATI:
			p.teleport(tec.to_global(_m(tec, "marker_t7_inizio")) + Vector3(0, 0.05, 0), 0.0, 0.0)
			await _frames(10)
			var ok := true
			var prima: Vector3 = tec.to_global(_m(tec, "marker_t7_inizio"))
			for g in tappe:
				var d := Vector3(g.x - prima.x, 0, g.z - prima.z).normalized()
				var lat: Vector3 = Vector3(-d.z, 0, d.x) * float(lato)
				var arrivato := await _vai(g + lat, corsa, 1500)
				if not arrivato and lato != 0.0:
					# come farebbe chi gioca: sterza verso il centro della strada; incastrato è solo chi non riparte
					print("  aggiro verso il centro")
					var pos := p.global_position
					var centro: Vector3 = prima + d * d.dot(pos - prima)
					# un passo di lato oltre il centro, dalla parte opposta a dove si è urtato
					await _vai(Vector3(centro.x, pos.y, centro.z) - lat.normalized() * 0.3, corsa, 300, 0.08)
					arrivato = await _vai(g, corsa, 1500)
				ok = ok and arrivato
				prima = g
				if not ok:
					break
			check(ok, "%s, %s: tutta la strada senza incastrarsi" % ["correndo" if corsa else "camminando",
					"al centro" if lato == 0.0 else "spostato di %.2f m" % lato])
	print("risultato: %d ok, %d falliti" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _m(tec: Node3D, nome: String) -> Vector3:
	return (tec.get_node("Marker/" + nome) as Node3D).position


func _vai(t: Vector3, corsa: bool, max_frames: int, soglia := 0.3) -> bool:
	Input.action_press(&"move_forward")
	if corsa:
		Input.action_press(&"sprint")
	var arrivato := false
	var fermo := 0
	var ultimo := p.global_position
	for i in max_frames:
		var d := t - p.global_position
		if Vector2(d.x, d.z).length() < soglia:
			arrivato = true
			break
		p.set_look(atan2(-d.x, -d.z), 0.0)
		await get_tree().physics_frame
		fermo = fermo + 1 if p.global_position.distance_to(ultimo) < 0.002 else 0
		ultimo = p.global_position
		if fermo > 90:
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	if not arrivato:
		printerr("  bloccato in ", p.global_position, " andando verso ", t)
		# cosa lo ferma: un raggio a mezza altezza verso la tappa
		var o := p.global_position + Vector3(0, 0.9, 0)
		var q := PhysicsRayQueryParameters3D.create(o, o + Vector3(t.x - o.x, 0, t.z - o.z).normalized() * 1.0)
		q.exclude = [p.get_rid()]
		var r := p.get_world_3d().direct_space_state.intersect_ray(q)
		if not r.is_empty() and r.collider is Node:
			printerr("  davanti: ", (r.collider as Node).get_path(), " a %.2f m" % o.distance_to(r.position))
	return arrivato


func check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
		print("  ok    ", what)
	else:
		_failed += 1
		print("  FALLITO ", what)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
