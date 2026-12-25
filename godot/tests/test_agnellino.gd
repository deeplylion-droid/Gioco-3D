extends Node
## L'agnellino della scala di C2 (tappa 7 B) inseguito dal giocatore che corre: compare col blackout salendo la
## rampa F2, scappa quando ti avvicini, corre piano con le zampe a tempo e si infila nella grata sfondata del
## muro di C2 prima che tu lo raggiunga; quando sparisce è tutto dentro la cavità buia. Mentre si infila non
## passa mai attraverso il muro, il pavimento o la roba accatastata, e il giocatore nel buco non ci entra, neanche accucciato.
## Prova della v0.3.5: "sgambetta come una pazza, facciamo che invece corre piano ed entra in un buco nel muro
## invece che sparire".
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_agnellino.gd

const LEVEL := "res://scenes/sala_principale.tscn"
## Da dove si parte (la rampa F2) e la strada di corsa fino al buco, nelle coordinate della scena dei tecnici.
const PARTENZA := Vector3(49.5, 3.625, -7.8)
const CORSA := [Vector3(44.55, 7.25, -7.8), Vector3(44.55, 7.25, -4.0), Vector3(44.55, 9.05, 2.0), Vector3(44.55, 9.05, 4.3)]
## Il buco (come tools/blender/ambienti2_raccordo.py): largo 0,85, alto 0,9, nel muro spesso 0,3.
const BUCO_MEZZA_LARGHEZZA := 0.425
const BUCO_ALTO := 0.9
const MURO := 0.3
const SCIVOLA_CORSA := 0.3

var p: Player
var tec: Node3D
var ag: AgnellinoScala
var _giu_prima := Vector3(0, INF, 0)
var _comparso := false
var _sparito_a := -1
var _fuori_dalla_cavita := false
var _corso := 0
var _passed := 0
var _failed := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().change_scene_to_file(LEVEL)
	for i in 300:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	p = GameState.player
	for i in 400:
		if p.input_enabled:
			break
		await get_tree().process_frame
	tec = get_tree().current_scene.get_node("Tecnici")
	ag = tec.get_node_or_null("AgnellinoScala") as AgnellinoScala
	check(ag != null, "c'è l'agnellino della scala")
	if ag == null:
		_fine()
		return
	await _frames(30)
	check(ag.bambino == null, "prima del blackout non compare")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	p.teleport(tec.to_global(PARTENZA) + Vector3(0, 0.05, 0), PI * 0.5, 0.0)
	await _frames(10)
	var b: Bambino = null
	var minima := INF
	var tempo_anim := 0.0
	var tempo_atteso := 0.0
	var compenetra := ""
	var piedi_sotto := INF
	var piega_scorre := 0.0
	var scappa_da := -1
	var girato_a := -1
	var rot_prima := NAN
	var girata := 0.0
	var piega_n := 0
	# correndo dritto (non piegato per il buco): il punto più basso, quando è a terra, non scivola (animato come il
	# bambino col cubo, 0.3.21: al più SCIVOLA_CORSA m/s in media)
	var corsa_scorre := 0.0
	var corsa_n := 0
	var continua := false
	var corsa_max := 0.0
	var piedi_prima := {}
	# (SEME, per le 10 prove: quando compare il giocatore si ferma un momento a caso, fino a 3 s, così l'agnellino scappa
	# da un punto diverso del suo fermo vivo e da un po' più lontano o più vicino)
	var pausa := 0
	if OS.has_environment("SEME"):
		var rng := RandomNumberGenerator.new()
		rng.seed = int(OS.get_environment("SEME"))
		pausa = rng.randi_range(0, 180)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var tappa := 0
	for i in 1500:
		if b == null and ag.bambino and is_instance_valid(ag.bambino):
			b = ag.bambino
			_comparso = true
			continua = b.partenza_continua
			if pausa > 0:
				Input.action_release(&"move_forward")
				for k in pausa:
					await get_tree().physics_frame
				Input.action_press(&"move_forward")
			b.sparito.connect(_su_sparito.bind(b))
		if tappa < CORSA.size():
			var t: Vector3 = tec.to_global(CORSA[tappa])
			var d := t - p.global_position
			if Vector2(d.x, d.z).length() < 0.35:
				tappa += 1
				continue
			p.set_look(atan2(-d.x, -d.z), 0.0)
		elif _sparito_a >= 0:
			break
		if b and is_instance_valid(b) and b.visible:
			minima = minf(minima, b.global_position.distance_to(p.global_position))
			if b.modalita == Bambino.Modalita.SCAPPA:
				# la girata per scappare: veloce, correndo (com'era nella 0.3.15; riscontro dell'utente sulla 0.3.16)
				if scappa_da < 0:
					scappa_da = i
				# (girato: dopo più di 90 gradi, quando smette di girare)
				if girato_a < 0:
					if not is_nan(rot_prima):
						var dr := absf(angle_difference(rot_prima, b.rotation.y))
						girata += dr
						if girata > deg_to_rad(90.0) and dr < deg_to_rad(0.5):
							girato_a = i
					rot_prima = b.rotation.y
				for ap in b.find_children("*", "AnimationPlayer", true, false):
					tempo_anim = (ap as AnimationPlayer).speed_scale
				# (l'animazione va alla velocità del corpo, misurata sui piedi: Bambino._passo_animazione)
				tempo_atteso = clampf(b._vel / b.vel_corsa_anim, 0.25, 1.6)
				if compenetra == "":
					compenetra = _compenetra(b)
				# i piedi a terra, anche piegandosi per il buco (collaudo del 29 ottobre: entravano nel pavimento)
				var pav := tec.to_global(Vector3(0, ag.posizione.y, 0)).y
				piedi_sotto = minf(piedi_sotto, b.piedi_piu_in_basso() - pav)
				# piegato per il buco fa i passi: il punto più basso, quando è a terra, non scorre col corpo
				var giu := b.punto_piu_in_basso()
				if b.rotation.x > 0.3 and giu.y - pav < 0.015 and _giu_prima.y < INF and _giu_prima.y - pav < 0.015:
					piega_scorre += Vector2(giu.x - _giu_prima.x, giu.z - _giu_prima.z).length() * 60.0
					piega_n += 1
				_giu_prima = giu
				# (piede per piede: il punto più basso passa da un piede all'altro e farebbe un salto)
				var ora := _ossa_piedi(b)
				for k in ora:
					var w: Vector3 = ora[k]
					if absf(b.rotation.x) < 0.01 and w.y - pav < 0.015 and piedi_prima.has(k) and (piedi_prima[k] as Vector3).y - pav < 0.015:
						var v := Vector2(w.x - piedi_prima[k].x, w.z - piedi_prima[k].z).length() * 60.0
						corsa_scorre += v
						corsa_n += 1
						corsa_max = maxf(corsa_max, v)
						if OS.has_environment("RIGHE") and v > 0.3:
							var ap0 := b.find_child("AnimationPlayer", true, false) as AnimationPlayer
							print("  scivola %s %.2f m/s a %d (%s %.2f, giro %.0f, vel %.2f, perno %d)" % [k, v, i, ap0.current_animation, ap0.current_animation_position, rad_to_deg(b.rotation.y), b._vel, b._perno_osso])
				piedi_prima = ora
		await get_tree().physics_frame
		_corso += 1
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	check(_comparso, "salendo la rampa F2 l'agnellino compare in cima alla scala di C2")
	if continua:
		check(corsa_n > 10 and corsa_scorre / corsa_n < SCIVOLA_CORSA, "correndo i piedi a terra non scivolano (in media %.2f m/s, al più %.2f; %d fotogrammi a terra)" % [corsa_scorre / maxf(corsa_n, 1), corsa_max, corsa_n])
	check(is_equal_approx(ag.velocita_corsa, 3.0) and (continua or tempo_anim > 0.0 and absf(tempo_anim - tempo_atteso) < 0.01),
			"corre piano (%.1f m/s), con l'animazione a tempo (velocità %.2f)" % [ag.velocita_corsa, tempo_anim])
	check(scappa_da >= 0 and girato_a >= 0 and girato_a - scappa_da <= 24, "si volta per scappare in fretta, correndo (di %.0f gradi in %d fotogrammi; al più 24, 0,4 s)" % [rad_to_deg(girata), girato_a - scappa_da])
	check(_sparito_a >= 0, "si infila nel buco e sparisce (dopo %d frame di corsa)" % _sparito_a)
	check(_sparito_a >= 0 and not _fuori_dalla_cavita, "quando sparisce è tutto dentro la cavità, al buio")
	# (con un fotogramma o due non è un piede che striscia: è il punto più basso che passa da un piede all'altro)
	check(piega_n < 3 or piega_scorre / maxf(piega_n, 1) < 0.5, "piegato per il buco nessun piede striscia a terra (in media %.2f m/s, %d fotogrammi a terra)" % [piega_scorre / maxf(piega_n, 1), piega_n])
	check(piedi_sotto > -0.01, "correndo e piegandosi i piedi non entrano nel pavimento (il punto più basso a %+.3f m)" % piedi_sotto)
	check(compenetra == "", "correndo e infilandosi non passa attraverso muri, pavimento e roba accatastata %s" % compenetra)
	check(minima > 1.0, "correndo non lo si raggiunge (il più vicino: %.1f m)" % minima)
	await _frames(10)
	check(ag.bambino == null or not is_instance_valid(ag.bambino), "non c'è più")
	# il giocatore nel buco non ci entra, neanche accucciato
	var dir := tec.global_basis * Vector3(1, 0, 0)
	p.teleport(tec.to_global(Vector3(44.2, 9.1, ag.buco_z)), atan2(-dir.x, -dir.z), 0.0)
	Input.action_press(&"crouch")
	await _frames(30)
	Input.action_press(&"move_forward")
	var massima := -INF
	for i in 150:
		p.set_look(atan2(-dir.x, -dir.z), 0.0)
		massima = maxf(massima, tec.to_local(p.global_position).x)
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	Input.action_release(&"crouch")
	check(massima > 44.7 and massima < ag.muro_x, "nel buco il giocatore non entra, neanche accucciato (arriva a x %.2f, il muro è a %.2f)" % [massima, ag.muro_x])
	# (0.5.0, «La storia»: è lui che chiude la grata verde di C2) dopo le zampette, dalla grata la catena tirata e il
	# lucchetto che scatta; solo suono, una volta sola
	var t0 := Time.get_ticks_msec()
	var catena_a := -1.0
	while ag.grata_chiusa < 2 and Time.get_ticks_msec() - t0 < 12000:
		if ag.grata_chiusa == 1 and catena_a < 0.0:
			catena_a = (Time.get_ticks_msec() - t0) / 1000.0
		await get_tree().physics_frame
	var dove := ag.lucchetto_grata()
	var buco := tec.to_global(Vector3(ag.muro_x, ag.posizione.y, ag.buco_z))
	check(ag.grata_chiusa == 2 and catena_a >= 0.0, "dopo le zampette dalla grata di C2 la catena tirata e il lucchetto che scatta")
	var q := PhysicsShapeQueryParameters3D.new()
	var sfera := SphereShape3D.new()
	sfera.radius = 0.15
	q.shape = sfera
	q.transform = Transform3D(Basis(), dove)
	var tocchi := p.get_world_3d().direct_space_state.intersect_shape(q, 8)
	var sulla_grata := tocchi.any(func(t): return "grata" in String((t.collider as Node).name).to_lower())
	check(sulla_grata and dove.distance_to(buco) < 8.0,
			"il suono viene dal lucchetto della grata verde (a %.1f m dal buco, tocca %s)" % [dove.distance_to(buco),
			tocchi.map(func(t): return (t.collider as Node).name)])
	_fine()


## Punti del corpo (lungo il suo asse alto, piegato quando si infila): dentro lo spessore del muro solo dentro
## il buco, mai sotto il pavimento.
func _compenetra(b: Bambino) -> String:
	for h in range(0, 14):
		for l in range(-2, 3):
			var w: Vector3 = _piedi(b) + b.global_basis.y * (h * 0.1) + b.global_basis.x * (l * 0.1)
			var q := tec.to_local(w)
			var alto := q.y - ag.posizione.y
			if alto < -0.03:
				return "(sotto il pavimento: %s)" % q
			if q.x > ag.muro_x and q.x < ag.muro_x + MURO:
				if alto > BUCO_ALTO or absf(q.z - ag.buco_z) > BUCO_MEZZA_LARGHEZZA:
					return "(nel muro: %s)" % q
			# e dentro niente di solido (la roba accatastata ai muri, gli spigoli del buco)
			if h > 0:
				var pq := PhysicsPointQueryParameters3D.new()
				pq.position = w
				pq.exclude = [p.get_rid()]
				var dentro := p.get_world_3d().direct_space_state.intersect_point(pq, 1)
				if not dentro.is_empty():
					return "(dentro %s: %s)" % [dentro[0].collider.name, q]
	return ""


## Le punte e i talloni del modello che si vede (nome dell'osso -> punto nel mondo).
func _ossa_piedi(b: Bambino) -> Dictionary:
	var out := {}
	for nome in [^"Calmo", ^"Rivelato"]:
		var m := b.get_node_or_null(nome) as Node3D
		if m == null or not m.visible:
			continue
		var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		for o in ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]:
			var i := sk.find_bone(o)
			if i >= 0:
				out[o] = sk.global_transform * sk.get_bone_global_pose(i).origin
	return out


## I piedi del modello (quando si piega i modelli si alzano un po' sopra il nodo).
func _piedi(b: Bambino) -> Vector3:
	var m := b.get_node_or_null(^"Calmo") as Node3D
	return m.global_position if m else b.global_position


## Quando sparisce: tutti i punti del corpo oltre il muro, dentro la cavità.
func _su_sparito(b: Bambino) -> void:
	_sparito_a = _corso
	for h in range(0, 14):
		for l in range(-2, 3):
			var w: Vector3 = _piedi(b) + b.global_basis.y * (h * 0.1) + b.global_basis.x * (l * 0.1)
			if tec.to_local(w).x < ag.muro_x + MURO:
				_fuori_dalla_cavita = true
				print("  fuori dalla cavità quando sparisce: ", tec.to_local(w))
				return


func _fine() -> void:
	print("risultato: %d ok, %d falliti" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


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
