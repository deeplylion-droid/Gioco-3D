extends Node
## Il regalo alla fossa (jilly-mente): non ti ha trovato, e non prende. Canta cucù, porta su la Polaroid, la posa, la spinge con
## un dito e guarda altrove. Il polpastrello tocca la foto entro 1 cm per tutta la spinta; la foto si prende; lei se ne va.
## Chi le spara: la mano molla, la foto resta sul bordo, lei se ne va offesa e non prende. La fossa è quella della sala vera.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_regalo.gd

const PARTI := ["Sala/AreaBimbi", "Vasche/VascaBimbi1", "Vasche/VascaBimbi2", "Vasche/AcquaVascaBimbi1", "Vasche/AcquaVascaBimbi2",
	"Vasche/AcquaFossaBimbi", "Polaroid", "Gioco/LeiSbuca"]
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
	else:
		_ko += 1
	print("  ok  " if c else "  KO  ", msg)


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## La fossa con lei affacciata e il regalo da fare; torna [strumento, LeiSbuca].
func _fossa() -> Array:
	var s := preload("res://tests/collaudo/parti_sala.gd").new()
	await s.carica(get_tree(), PARTI, s.SALA, false)
	var suolo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(60, 0.2, 60)
	suolo.add_child(cs)
	suolo.position = Vector3(0, -0.12, 0)
	s.radice.add_child(suolo)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var l := s.radice.get_node(^"Gioco/LeiSbuca") as LeiSbuca
	l.esito = &"non_trovato"
	var p: Player = s.giocatore
	p.teleport(l.punto_sbuca.global_transform * Vector3(0.0, 0.6, 9.0))
	p.look_at_point(l.punto_sbuca.global_position + Vector3.UP * 1.9)
	for i in 60 * 14:
		await get_tree().physics_frame
		if l.fase == LeiSbuca.Fase.GUARDA:
			break
	return [s, l]


## Tutti e quattro gli angoli hanno il bordo sotto.
func _tutta_sul_bordo(l: LeiSbuca) -> bool:
	for a in [Vector3(0.04, 0, 0.05), Vector3(-0.04, 0, 0.05), Vector3(0.04, 0, -0.05), Vector3(-0.04, 0, -0.05)]:
		var q: Vector3 = l._foto.global_transform * a
		var u := l.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.1, q + Vector3.DOWN * 0.03, Layers.WORLD))
		if u.is_empty():
			return false
	return true


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	print("Il regalo")
	var q := await _fossa()
	var s = q[0]
	var l: LeiSbuca = q[1]
	var p: Player = s.giocatore
	check(LeiSbuca.fa_regali and l.fase == LeiSbuca.Fase.GUARDA, "è affacciata, e il regalo è acceso")
	await _passi(60 * 3)
	check(l._foto_mia and not l._foto.visible and l._cucu >= 1, "canta cucù, e la foto da terra l'ha già presa lei")
	p.teleport(l.punto_sbuca.global_transform * Vector3(0.3, 0.6, 4.6))
	p.look_at_point(l._sul_bordo_della_fossa(2.1))
	await _passi(3)
	var g := l._dono
	check(g != null, "ti avvicini: la porta su")
	var peggio := 0.0
	var sotto := INF
	var salto := 0.0
	var prima := Vector3.INF
	var alla_foto := 0.0
	var m := l.medusa as MedusaAffacciata
	for i in 60 * 5:
		await get_tree().physics_frame
		if not is_instance_valid(g):
			break
		if g.t > 2.0 and g.t < 2.8:
			alla_foto = maxf(alla_foto, rad_to_deg(m._dir_occhio.angle_to(g.foto.global_position - m._pos_occhio)))
		if g.foto.visible:
			if prima != Vector3.INF:
				salto = maxf(salto, g.foto.global_position.distance_to(prima))
			prima = g.foto.global_position
			sotto = minf(sotto, g.foto.global_position.y - l._foto_da.y if g.t > 1.3 else INF)
		if g.t > RegaloFossa.SPINGE + 0.05 and g.t < RegaloFossa.SPINTO:
			peggio = maxf(peggio, absf(g.distacco))
			if i % 6 == 0:
				print("    %.2f s: distacco %.1f mm, foto avanti %.0f mm, dito a %.0f mm dal centro" % [g.t, g.distacco * 1000.0, l._foto_da.distance_to(g.foto.global_position) * 1000.0,
						(g._punta - g.foto.global_position).dot((l._foto_a - l._foto_da).normalized()) * 1000.0])
	check(alla_foto < 42.0, "la spinge guardandola (%.0f gradi)" % alla_foto)
	var via := rad_to_deg(m._dir_occhio.angle_to(p.camera.global_position - m._pos_occhio))
	check(via > 35.0, "poi guarda altrove, non te (%.0f gradi)" % via)
	check(peggio < 0.01, "mentre spinge il dito tocca la foto (al peggio %.1f mm)" % (peggio * 1000.0))
	check(salto < 0.08, "la foto non salta (%.0f mm a fotogramma)" % (salto * 1000.0))
	check(sotto > -0.004, "non passa dentro il bordo (%.0f mm)" % (sotto * 1000.0))
	check(l._foto.global_position.distance_to(l._foto_a) < 0.015 and absf(l._foto.global_position.y - l._foto_a.y) < 0.002, "arriva dalla tua parte, piatta sul bordo (%.0f mm)" % (l._foto.global_position.distance_to(l._foto_a) * 1000.0))
	check(_tutta_sul_bordo(l), "e nessun angolo sporge nel vuoto")
	p.teleport(l.punto_sbuca.global_transform * Vector3(0.0, 0.6, 3.1))
	await _passi(60 * 3)
	check(not GameState.is_dying and l.fase == LeiSbuca.Fase.GUARDA, "le stai a un metro: non ti prende")
	var foto := l._foto as Interactable
	check(foto.can_interact(p), "la foto si può prendere")
	foto.interact(p)
	# (la foto si apre grande e ferma il gioco: la si guarda e si chiude)
	for i in 240:
		await get_tree().process_frame
		if i > 90 and get_tree().paused and i % 20 == 0:
			var e := InputEventAction.new()
			e.action = &"ui_accept"
			e.pressed = i % 40 == 0
			Input.parse_input_event(e)
		elif i > 90 and not get_tree().paused:
			break
	await _passi(60 * 6)
	check(GameState.has_collectible(&"polaroid", &"p09"), "presa: è nell'album")
	check(l.fase in [LeiSbuca.Fase.SCIVOLA, LeiSbuca.Fase.FUGA, LeiSbuca.Fase.FINITA] and not GameState.is_dying, "e lei se ne va da sola")
	s.radice.free()

	print("Chi le spara lo stesso")
	for quando: float in [1.2, 2.5, 4.5]:
		GameState.reset_progress()
		q = await _fossa()
		s = q[0]
		l = q[1]
		p = s.giocatore
		await _passi(60 * 2)
		p.teleport(l.punto_sbuca.global_transform * Vector3(0.3, 0.6, 4.6))
		await _passi(int(quando * 60.0))
		l._on_spruzzata(1.0, Vector3.ZERO, Vector3.FORWARD)
		p.teleport(l.punto_sbuca.global_transform * Vector3(0.0, 0.6, 3.1))
		await _passi(60)
		if l._foto == null:
			check(false, "la foto non c'è")
			continue
		var a := l._foto as Interactable
		var bordo := l._foto_da.y
		check(l.fase != LeiSbuca.Fase.GUARDA and not GameState.is_dying, "a %.1f s: se ne va offesa, e non prende" % quando)
		check(a.visible and a.enabled and absf(a.global_position.y - bordo) < 0.006 and _tutta_sul_bordo(l), "       la foto resta sul bordo, e si può prendere")
		await _passi(60 * 3)
		s.radice.free()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
