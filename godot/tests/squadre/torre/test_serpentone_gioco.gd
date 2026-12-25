extends Node
## Il Serpentone col giocatore vero nella sala delle condotte: si imbocca il primo tubo camminando, il binario lo prende,
## passa i due sipari, esce nella vasca 1 (checkpoint, in piedi, coi comandi); poi gli altri tubi, messo alla bocca; e lei
## che ti raggiunge quando la corda si accorcia.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/torre/test_serpentone_gioco.gd

var _ko := 0
var sala: SalaInseguimento
var p: Player


func ok(c: bool, cosa: String) -> void:
	print("  ok    " if c else "  FALLITO ", cosa)
	if not c:
		_ko += 1


func _ready() -> void:
	get_tree().change_scene_to_file.call_deferred("res://scenes/test/inseguimento_prova.tscn")
	_vai()


func _vai() -> void:
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	for i in 10:
		await get_tree().physics_frame
	p = GameState.player
	sala = get_tree().current_scene.get_node("SalaInseguimento")
	sala.comparsa = PackedFloat32Array([999.0, 999.0, 999.0])
	ok(sala.serp != null and sala.serp.tubi.size() == 4, "il Serpentone c'è, coi suoi quattro tubi")
	var eventi: Array = []
	sala.serp.evento.connect(func(n: String, _t: Dictionary): eventi.append(n))
	var i := 0
	for tubo in ["ins_A_tubo_0", "ins_A_tubo_1", "ins_A_tubo_2", "ins_A_tubo_3"]:
		if i > 0:
			var l: PackedVector3Array = sala.serp.tubi[tubo]["prima"]
			p.teleport(l[2] + Vector3.DOWN * 0.7, Player._heading(l[2] - l[0]))
			p.accovacciato_forzato = true
			p.velocity = (l[2] - l[0]).normalized() * 3.0
		await _tubo(tubo, i)
		i += 1
	print("eventi: ", eventi)
	var nastri := sala.serp.lei.find_child("Medusa_Corpetto", true, false) as MeshInstance3D if sala.serp.lei else null
	ok(nastri != null and nastri.skin != null and nastri.visible and nastri.get_node_or_null(nastri.skeleton) is Skeleton3D, "il petto di lei è sempre coperto dal corpetto")
	await _spalle()
	if Serpentone.BRACCIA:
		await _fondo()
	# la presa: si riparte da soli, senza ricaricare la sala
	p.teleport(sala.serp.tubi["ins_A_tubo_0"]["prima"][3])
	sala.serp.entra(p, "ins_A_tubo_0", 60.0, 12.0)
	for k in 240:
		await get_tree().physics_frame
	var scena := get_tree().current_scene
	var conta := [0, 0.0]
	sala.serp.ripartito.connect(func(s: float):
		conta[0] += 1
		conta[1] = s)
	for giro in 5:
		sala.serp.corda.distanza = 0.5
		for k in 100:
			await get_tree().physics_frame
	ok(conta[0] == 5 and get_tree().current_scene == scena and not GameState.is_dying, "presa cinque volte: si riparte in corsa ogni volta (da %.0f m), senza ricaricare" % conta[1])
	ok(p.binario != null and p.input_enabled and sala.serp.presa_t < 0.0, "e si sta già scivolando")
	print("RISULTATO: ", "tutto a posto" if _ko == 0 else "%d falliti" % _ko)
	get_tree().quit(1 if _ko > 0 else 0)


## Di spalle: chi non spara mai viene preso al terzo affondo; chi la colpisce passa, cade nella vasca 3 ed è vivo.
func _spalle() -> void:
	var tubo := "ins_A_tubo_2"
	var d: Dictionary = sala.serp.tubi[tubo]
	for spara in [false, true]:
		sala.serp.ombrello.ferma()
		p.teleport(d["prima"][3])
		sala.serp.entra(p, tubo, float(d["inizio"]) + 36.0, 13.0)
		p.water_pack.set_equipped(true, false)
		p.water_pack.set_tank_amount(20.0)
		var preso := [0]
		var su_preso := func(_a: bool): preso[0] += 1
		sala.serp.preso.connect(su_preso)
		var t := 0.0
		var girato := false
		var minimo := 99.0
		while p.binario and preso[0] == 0 and t < 20.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if p.binario == null:
				break
			var b := p.binario
			girato = girato or absf(wrapf(p.yaw - Player._heading(b.tangente(b.s)), -PI, PI)) > 2.6
			minimo = minf(minimo, sala.serp.corda.distanza)
			# (reazione da persona: mezzo secondo dopo lo scatto)
			if spara and sala.serp.affondo_t > Serpentone.AVVISO + 0.35:
				p.look_at_point(sala.serp.hitbox.global_position + Vector3.UP * 0.12)
				Input.action_press(&"spray")
			else:
				Input.action_release(&"spray")
		Input.action_release(&"spray")
		sala.serp.preso.disconnect(su_preso)
		ok(girato, "di spalle: il cuscino ti gira")
		if not spara:
			ok(preso[0] == 1, "chi non spara mai viene preso (dopo %.1f s)" % t)
			continue
		var y := p.global_position.y
		for k in 170:
			await get_tree().physics_frame
		ok(preso[0] == 0 and not GameState.is_dying, "chi la colpisce passa (mai sotto %.1f m)" % minimo)
		ok(y - p.global_position.y > 7.0 and sala._vasca_di(p.global_position) == 2, "e cade %.1f m nella vasca 3 (%s)" % [y - p.global_position.y, p.global_position])
		ok(sala.serp.ombrello.attivo and sala.serp.lei.visible, "lei scende con l'ombrello (%.1f m)" % sala.serp.ombrello.quota)
		sala.serp.ombrello.ferma()


## In fondo allo scivolo: chi non spara finisce in braccio e riparte dal buio; chi spara al sole passa.
func _fondo() -> void:
	var tubo := "ins_A_tubo_3"
	var d: Dictionary = sala.serp.tubi[tubo]
	var buio := float(d["inizio"]) + sala.serp.fondo.s_botola - 20.0
	p.teleport(d["prima"][3])
	sala.serp.entra(p, tubo, buio, 4.0)
	var abbracci := [0]
	sala.serp.preso.connect(func(a: bool): abbracci[0] += 1 if a else 0)
	for k in 60 * 9:
		await get_tree().physics_frame
	ok(abbracci[0] == 1 and p.binario != null, "chi non spara al sole finisce fra le sue braccia, e riparte")
	p.teleport(d["prima"][3])
	sala.serp.entra(p, tubo, buio, 4.0)
	p.water_pack.set_equipped(true, false)
	p.water_pack.set_tank_amount(20.0)
	var t := 0.0
	var colpi := INF
	while p.binario and t < 14.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		var manca: float = float(d["inizio"]) + sala.serp.fondo.s_botola - (p.binario.s if p.binario else 0.0)
		if p.binario and sala.serp.fondo and not sala.serp.fondo.aperta:
			# (mira un poco sopra: l'acqua cade)
			var m := sala.serp.fondo.bersaglio.global_position
			p.look_at_point(m + Vector3.UP * 0.018 * pow(m.distance_to(p.get_eye_position()), 1.6))
			if manca < 13.0:
				Input.action_press(&"spray")
		else:
			if colpi == INF:
				colpi = manca
			Input.action_release(&"spray")
	Input.action_release(&"spray")
	for k in 60:
		await get_tree().physics_frame
	ok(sala.serp.binario == null and abbracci[0] == 1 and p.global_position.distance_to(d["dopo"][-1]) < 7.0, "chi lo colpisce passa dalla botola (aperta a %.1f m)" % colpi)


func _tubo(nome: String, i: int) -> void:
	if i == 0:
		# (nella scena di prova il giocatore parte girato al contrario)
		var l0: PackedVector3Array = sala.serp.tubi[nome]["prima"]
		p.set_look(Player._heading(l0[2] - l0[0]), 0.0)
		Input.action_press(&"move_forward")
	var t := 0.0
	var preso := false
	var sguardo := 0.0
	var prima := 0.0
	while t < 45.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if nome == "ins_A_tubo_2" and p.binario:
			sala.serp.corda.distanza = maxf(sala.serp.corda.distanza, 9.0)
		if p.binario:
			preso = true
			Input.action_release(&"move_forward")
			# (di spalle, nel terzo tubo, si guarda indietro apposta)
			if nome == "ins_A_tubo_2" and p.binario.s > 40.0:
				continue
			# guardare avanti resta guardare avanti
			var b := p.binario
			# (due letture di fila: al sipario, al nero, lo sguardo gira nel fotogramma dopo la fisica)
			var ora := absf(wrapf(p.yaw - Player._heading(b.tangente(b.s)), -PI, PI))
			if b.tempo > 1.5:
				sguardo = maxf(sguardo, minf(ora, prima))
			if minf(ora, prima) > 0.6 and OS.has_environment("DOVE"):
				print("   storto s=%.1f th=%.0f yaw=%.0f tubo=%.0f" % [b.s, rad_to_deg(b.th), rad_to_deg(p.yaw), rad_to_deg(Player._heading(b.tangente(b.s)))])
			prima = ora
		elif preso:
			break
		if GameState.is_dying:
			break
		# (il giro dei tubi non prova il fondo: la botola si apre da sola)
		if nome == "ins_A_tubo_3" and p.binario and sala.serp.fondo and not sala.serp.fondo.aperta and p.binario.s > 150.0:
			sala.serp.fondo.apri()
	Input.action_release(&"move_forward")
	ok(preso, "%s: il binario prende il giocatore" % nome)
	for k in 90:
		await get_tree().physics_frame
	var arrivo: Vector3 = sala.serp.tubi[nome]["dopo"][-1]
	print("   %.1f s, sguardo storto al più %.0f gradi, arrivo %s (fine del tubo %s)" % [t, rad_to_deg(sguardo), p.global_position, arrivo])
	ok(not GameState.is_dying and p.binario == null and Vector2(p.global_position.x - arrivo.x, p.global_position.z - arrivo.z).length() < 7.0 and p.global_position.y < arrivo.y + 1.0, "%s: si esce in fondo, vivi" % nome)
	ok(not p.is_sliding and p.input_enabled and p.is_on_floor(), "%s: in piedi, coi comandi" % nome)
	ok(sguardo < deg_to_rad(40.0), "%s: lo sguardo segue il tubo" % nome)
	ok(not (sala.serp.tubi[nome]["radice"] as Node3D).visible, "%s: il tubo lontano si spegne" % nome)
