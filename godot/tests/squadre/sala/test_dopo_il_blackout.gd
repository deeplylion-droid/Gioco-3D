extends Node
## CI: {"nome": "La sala dopo il blackout: ha la sua aria e nessun'altra, e dalla catasta di sdraio si esce sempre", "limite_minuti": 12}
## - L'aria: in sala la camera vede sempre l'ambiente della sala, prima e dopo il blackout, giocando di fila e ripartendo da un checkpoint; nel
##   raccordo quello dei tecnici, col suo rimbalzo cotto attorno. Passando da uno all'altro non cambia mai di colpo, e nella scena dello
##   squalo non cambia affatto.
## - La catasta contro la porta (OrdineSala): da ogni posto dove si arriva, anche saltandoci sopra, si torna in sala; chi stesse lì mentre
##   arriva si ritrova davanti. Nessun checkpoint fa rinascere contro qualcosa.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/sala/test_dopo_il_blackout.gd [aria,catasta,squalo]

const LEVEL := "res://scenes/sala_principale.tscn"
const CP := ^"Tecnici/Logica/Checkpoint"
## Dove si guarda l'aria in sala: davanti alla serranda e all'ingresso, sulla strada, oltre la linea dove cambiava (z -1,44).
const IN_SALA := [Vector3(-15.0, 0, 19.0), Vector3(0.0, 0, 17.0), Vector3(8.0, 0, 4.4), Vector3(8.2, 0, -3.0), Vector3(0.0, 0, -12.6), Vector3(-12.5, 0, -4.5)]
## Attorno alla catasta (x, z), fin dentro la porta; e quanto è fitta la rete.
const ZONA := Rect2(-2.7, 16.6, 5.0, 3.9)
const PASSO := 0.07
const PIANO := 0.17
const PIANI := 16
## Quanti piani sale un salto (di un metro): larghi per arrivare, stretti per uscire.
const SALTO_LARGO := 7
const SALTO_STRETTO := 5

var livello: Node3D
var p: Player
var _pacco: PackedScene
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	_ok += 1 if c else 0
	_ko += 0 if c else 1
	print("  ok  " if c else "  FALLITO  ", msg)


func _passano(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _apri(salvataggio := {}) -> void:
	if livello:
		livello.queue_free()
		await _passano(4)
	if salvataggio.is_empty():
		GameState.reset_progress()
	else:
		GameState.prepara_ripresa(salvataggio)
	livello = _pacco.instantiate()
	var r := livello.get_node_or_null(^"Risalita")
	if r:
		livello.remove_child(r)
		r.free()
	get_tree().root.add_child(livello)
	get_tree().current_scene = livello
	await _passano(40)
	p = GameState.player
	p.set_physics_process(false)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"precarica_torre_spento", true)
	var args := OS.get_cmdline_user_args().slice(1)
	var quali := args[0].split(",") if not args.is_empty() else PackedStringArray(["squalo", "aria", "catasta"])
	if "squalo" in quali:
		await _lo_squalo()
	_pacco = load(LEVEL)
	if "aria" in quali or "catasta" in quali:
		await _apri()
	if "aria" in quali:
		await _giocando_di_fila()
	elif "catasta" in quali:
		await _al_buio()
	if "catasta" in quali:
		await _la_catasta()
	if "aria" in quali:
		await _ripartendo()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)


func _al_buio() -> void:
	p.teleport(_ripartenza("CheckpointSalaPompe"), 0.0, 0.0)
	await _passano(5)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _passano(60)


func _ripartenza(nome: String) -> Vector3:
	return (livello.get_node(String(CP) + "/" + nome) as Checkpoint).get_spawn_transform().origin


# --- L'aria --------------------------------------------------------------------------------------

func _camera() -> Camera3D:
	return get_viewport().get_camera_3d()


## Quello che si vede dell'aria: [esposizione, cielo, luce ambiente, nebbia per dieci].
func _valori() -> PackedFloat32Array:
	var e := _camera().environment if _camera().environment else p.get_world_3d().environment
	return PackedFloat32Array([e.tonemap_exposure, e.background_energy_multiplier if e.background_mode == Environment.BG_SKY else 0.0,
			e.ambient_light_color.get_luminance() * e.ambient_light_energy, e.volumetric_fog_density * 10.0])


func _look() -> LookTecnici:
	return livello.get_node(^"Tecnici/LuciTecnici") as LookTecnici


## Nei posti di [param dove] la camera ha l'aria [param attesa] (nulla: quella della sala).
func _aria_in(dove: Array, attesa: Environment, che: String) -> void:
	var male: Array[String] = []
	for q: Vector3 in dove:
		p.teleport(q, 0.0, 0.0)
		await _passano(3)
		if PassaggioAria.vera(_camera()) != attesa:
			male.append(str(q))
	check(male.is_empty(), "%s%s" % [che, "" if male.is_empty() else ": no a " + ", ".join(male)])


## Cammina da [param da] a [param a]: l'aria cambia, ma mai di colpo.
func _attraversa(da: Vector3, a: Vector3, attesa: Environment, che: String) -> void:
	p.teleport(da, 0.0, 0.0)
	await _passano(80)
	var prima := _valori()
	var inizio := prima
	var peggio := 0.0
	var n := int(da.distance_to(a) / 2.2 * 60.0)
	for i in n + 80:
		p.teleport(da.lerp(a, minf(float(i) / n, 1.0)), 0.0, 0.0)
		await get_tree().process_frame
		var ora := _valori()
		for k in ora.size():
			peggio = maxf(peggio, absf(ora[k] - prima[k]))
		prima = ora
	check(PassaggioAria.vera(_camera()) == attesa and _camera().environment == attesa, "%s: in fondo c'è l'aria giusta" % che)
	check(peggio < 0.04 and absf(prima[0] - inizio[0]) > 0.2, "%s: e ci arriva piano (esposizione da %.2f a %.2f, il salto più grande in un fotogramma è %.3f)" % [che, inizio[0], prima[0], peggio])


func _raccordo_a_posto() -> void:
	var gi := _look().get_node_or_null(^"GI_Raccordo") as VoxelGI
	var scatola := AABB(gi.global_position - gi.size * 0.5, gi.size) if gi else AABB()
	var posti := [_ripartenza("CheckpointT7Inizio"), _ripartenza("CheckpointRaccordo"), _ripartenza("CheckpointMagazzino")]
	check(posti.all(func(q: Vector3) -> bool: return scatola.has_point(q + Vector3.UP)), "il rimbalzo del raccordo sta attorno al raccordo (%s)" % scatola)
	check(not scatola.has_point(Vector3(0.0, 1.0, 0.0)), "e non in mezzo alla sala")
	await _aria_in(posti, _look().ambiente, "nel raccordo l'aria è quella dei tecnici")


func _giocando_di_fila() -> void:
	print("Giocando di fila")
	await _aria_in(IN_SALA, null, "prima del blackout in sala c'è l'aria della sala")
	await _attraversa(Vector3(0.0, -1.0, 2.4), Vector3(0.0, -6.0, 2.4), _look().ambiente, "giù per il pozzo")
	p.teleport(_ripartenza("CheckpointSalaPompe"), 0.0, 0.0)
	await _passano(5)
	var ra := livello.get_node(^"Tecnici/RaccordoARichiesta") as RaccordoARichiesta
	GameState.capture_snapshot("prova_pozzo", (livello.get_node(String(CP) + "/CheckpointPozzo") as Checkpoint).order, p.global_transform)
	var t0 := Time.get_ticks_msec()
	while (ra.raccordo == null or ra.lavori_in_corso()) and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	check(ra.raccordo != null and not ra.lavori_in_corso(), "il raccordo arriva da solo, nascosto (%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await _raccordo_a_posto()
	await _al_buio()
	await _attraversa(Vector3(-15.0, 0, 23.5), Vector3(-15.0, 0, 16.0), null, "dalla serranda alla sala")
	await _aria_in(IN_SALA, null, "dopo il blackout in sala c'è l'aria della sala")


func _ripartendo() -> void:
	print("Ripartendo dalla serranda")
	var q := _ripartenza("CheckpointSerranda")
	await _apri({"version": GameState.SAVE_VERSION, "scene": LEVEL, "checkpoint": String(CP) + "/CheckpointSerranda", "order": 169,
			"player": {"position": [q.x, q.y, q.z], "yaw": 0.0, "inventory": {"zaino_pompa": 1}, "water": 12.0, "water_mix": {}},
			"objects": {}, "removed": [], "collectibles": {}, "luci": GameState.Luci.BLACKOUT, "time": Time.get_unix_time_from_system()})
	check(GameState.luci == GameState.Luci.BLACKOUT and p.global_position.distance_to(q) < 0.6, "si riparte lì, al buio (a %.2f m)" % p.global_position.distance_to(q))
	await _aria_in(IN_SALA, null, "in sala c'è l'aria della sala")
	await _raccordo_a_posto()


## La scena dello squalo, dal primo fotogramma alla fine (gli interni da soli): l'aria è una e non si muove.
func _lo_squalo() -> void:
	print("La scena dello squalo")
	var interni := (load("res://scenes/interni/interni.tscn") as PackedScene).instantiate() as Node3D
	get_tree().root.add_child(interni)
	get_tree().current_scene = interni
	await _passano(20)
	var look := interni.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is LookInterni)[0] as LookInterni
	interni.call(&"fai_risveglio", GameState.player, true)
	var scena := interni.get_node(^"Gioco/RisveglioSqualo") as RisveglioSqualo
	var quanti := 0
	var altri := 0
	while scena.in_corso() and quanti < 3600:
		await get_tree().process_frame
		quanti += 1
		altri += int(_camera().environment != look.ambiente)
	check(quanti > 600 and altri == 0, "dal primo fotogramma alla fine la camera ha sempre l'aria del corridoio (%d fotogrammi, %d con un'altra)" % [quanti, altri])
	interni.queue_free()
	await _passano(4)


# --- La catasta ------------------------------------------------------------------------------------

func _la_catasta() -> void:
	print("La catasta")
	# (lei no: qui si guarda solo se ci si resta presi)
	for n in livello.get_node(^"Gioco").get_children():
		if String(n.name).begins_with("Lei") or String(n.name).begins_with("TiCerca"):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	check((livello.get_node(^"Gioco/Ordine") as OrdineSala).fatto, "gli sdraio sono contro la porta")
	p.teleport(Vector3(0.0, 0, 15.0), 0.0, 0.0)
	p.input_enabled = true
	await _fisica(4)
	_giro_largo()
	await _camminando()
	_ripartenze()


## Il corpo di chi gioca, coi piedi in [param piedi], ci sta?
func _ci_sta(piedi: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = p.collision_shape.shape
	q.collision_mask = p.collision_mask
	q.exclude = [p.get_rid()]
	q.transform = Transform3D(Basis.IDENTITY, piedi + p.collision_shape.position)
	return p.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Tutti i posti attorno e sopra la catasta: quelli dove si arriva dalla sala (camminando, cadendo, saltando) e quelli da cui si torna.
func _giro_largo() -> void:
	var t0 := Time.get_ticks_msec()
	var nx := int(ZONA.size.x / PASSO) + 1
	var nz := int(ZONA.size.y / PASSO) + 1
	var piano := nx * nz
	var libera := PackedByteArray()
	libera.resize(piano * PIANI)
	for c in libera.size():
		libera[c] = int(_ci_sta(_posto(c, nx, nz)))
	var poggia := func(c: int) -> bool: return c < piano or libera[c - piano] == 0
	var lati := func(c: int) -> PackedInt32Array:
		var x := c % nx
		var z := (c / nx) % nz
		var r := PackedInt32Array()
		if x > 0: r.append(c - 1)
		if x < nx - 1: r.append(c + 1)
		if z > 0: r.append(c - nx)
		if z < nz - 1: r.append(c + nx)
		return r
	var porta := PackedInt32Array()     # la sala aperta, davanti
	for x in nx:
		if libera[x]:
			porta.append(x)
	check(porta.size() > nx * 0.9, "davanti alla catasta si passa (%d su %d)" % [porta.size(), nx])
	# dove si arriva
	var arriva := PackedByteArray()
	arriva.resize(libera.size())
	var coda := porta.duplicate()
	for c in coda:
		arriva[c] = 1
	var i := 0
	while i < coda.size():
		var c := coda[i]
		i += 1
		var poi: PackedInt32Array = lati.call(c)
		if c >= piano:
			poi.append(c - piano)
		if poggia.call(c):
			for s in range(1, SALTO_LARGO + 1):
				if c + piano * s >= libera.size() or not libera[c + piano * s]:
					break
				poi.append(c + piano * s)
		for n in poi:
			if libera[n] and not arriva[n]:
				arriva[n] = 1
				coda.append(n)
	# da dove si torna (al contrario)
	var esce := PackedByteArray()
	esce.resize(libera.size())
	coda = porta.duplicate()
	for c in coda:
		esce[c] = 1
	i = 0
	while i < coda.size():
		var c := coda[i]
		i += 1
		var poi: PackedInt32Array = lati.call(c)
		if c + piano < libera.size():
			poi.append(c + piano)
		for s in range(1, SALTO_STRETTO + 1):
			if c - piano * s < 0 or not libera[c - piano * s]:
				break
			if poggia.call(c - piano * s):
				poi.append(c - piano * s)
		for n in poi:
			if libera[n] and not esce[n]:
				esce[n] = 1
				coda.append(n)
	var presi: Array[String] = []
	var sopra := 0
	var oltre := 0
	for c in libera.size():
		if arriva[c] and poggia.call(c):
			var q := _posto(c, nx, nz)
			sopra += int(q.y > 0.3)
			oltre += int(q.z > 20.0)
			if not esce[c]:
				presi.append(str(q.snapped(Vector3.ONE * 0.01)))
	check(presi.is_empty(), "da ogni posto dove si arriva si torna in sala (%d posti guardati in %.1f s, %d in cima a qualcosa)%s" % [libera.size(), (Time.get_ticks_msec() - t0) / 1000.0, sopra,
			"" if presi.is_empty() else ": %d no, per esempio %s" % [presi.size(), ", ".join(presi.slice(0, 8))]])
	check(oltre == 0, "e la porta resta chiusa: di là non si torna (%d posti)" % oltre)


func _posto(c: int, nx: int, nz: int) -> Vector3:
	return Vector3(ZONA.position.x + (c % nx) * PASSO, 0.03 + (c / (nx * nz)) * PIANO, ZONA.position.y + ((c / nx) % nz) * PASSO)


## Coi piedi veri: chi era lì mentre arrivava, e chi ci sta sopra o nei cantucci. Un secondo fermi, poi avanti verso la sala.
func _camminando() -> void:
	var ordine := livello.get_node(^"Gioco/Ordine") as OrdineSala
	var male: Array[String] = []
	for c: Array in [[Vector3(-0.9, 0.02, 18.4), true], [Vector3(0.17, 0.02, 19.2), true], [Vector3(-0.36, 0.02, 18.85), true], [Vector3(0.0, 0.02, 19.2), true],
			[Vector3(-0.36, 1.5, 18.6), false], [Vector3(0.2, 1.6, 19.3), false], [Vector3(0.75, 0.02, 19.3), false], [Vector3(-1.7, 0.02, 19.3), false]]:
		if c[1]:
			ordine.disfa()
		p.teleport(c[0], 0.0, 0.0)
		if c[1]:
			ordine.riordina()
		p.set_physics_process(true)
		await _fisica(60)
		var fermo := p.global_position
		Input.action_press(&"move_forward")
		await _fisica(150)
		Input.action_release(&"move_forward")
		var fine := p.global_position
		print("    da %s%s: fermo a %s, poi a %s" % [c[0], " mentre arriva" if c[1] else "", fermo.snapped(Vector3.ONE * 0.01), fine.snapped(Vector3.ONE * 0.01)])
		if fine.z > 17.4 or fine.y < -0.1:
			male.append(str(c[0]))
	p.set_physics_process(false)
	check(male.is_empty(), "chi era lì mentre arrivava, e chi ci sta sopra o accanto, se ne va camminando%s" % ("" if male.is_empty() else ": no da " + ", ".join(male)))


## Ogni checkpoint che si può avere dopo il blackout: chi ci rinasce non tocca niente, e sta lontano dalla catasta.
func _ripartenze() -> void:
	var male: Array[String] = []
	var quanti := 0
	for n in get_tree().get_nodes_in_group(Checkpoint.GRUPPO):
		var c := n as Checkpoint
		if not livello.is_ancestor_of(c) or c.order < 60:
			continue
		quanti += 1
		var q := c.get_spawn_transform().origin
		if not _ci_sta(q + Vector3.UP * 0.06) or Vector2(q.x - OrdineSala.CATASTA.x, q.z - OrdineSala.CATASTA.z).length() < 2.0:
			male.append("%s %s" % [c.name, q.snapped(Vector3.ONE * 0.01)])
	check(quanti >= 6 and male.is_empty(), "chi riparte da un checkpoint dopo il blackout non nasce dentro niente (%d)%s" % [quanti, "" if male.is_empty() else ": " + ", ".join(male)])
