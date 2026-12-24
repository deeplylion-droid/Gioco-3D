extends Node
## Il Serpentone col giocatore vero nella sala delle condotte: si imbocca il primo tubo camminando, il binario lo prende,
## passa i due sipari, esce nella vasca 1 (checkpoint, in piedi, coi comandi); poi gli altri tubi, messo alla bocca; e lei
## che ti raggiunge quando la corda si accorcia.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/serpentone/test_serpentone_gioco.gd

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
	# la presa
	p.teleport(sala.serp.tubi["ins_A_tubo_0"]["prima"][3])
	sala.serp.entra(p, "ins_A_tubo_0", 60.0, 12.0)
	for k in 30:
		await get_tree().physics_frame
	sala.serp.corda.colpo(-90.0)
	for k in 5:
		await get_tree().physics_frame
	ok(GameState.is_dying, "se la corda finisce lei ti prende")
	print("RISULTATO: ", "tutto a posto" if _ko == 0 else "%d falliti" % _ko)
	get_tree().quit(1 if _ko > 0 else 0)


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
		if p.binario:
			preso = true
			Input.action_release(&"move_forward")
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
	Input.action_release(&"move_forward")
	ok(preso, "%s: il binario prende il giocatore" % nome)
	for k in 90:
		await get_tree().physics_frame
	var arrivo: Vector3 = sala.serp.tubi[nome]["dopo"][-1]
	print("   %.1f s, sguardo storto al più %.0f gradi, arrivo %s (fine del tubo %s)" % [t, rad_to_deg(sguardo), p.global_position, arrivo])
	ok(not GameState.is_dying and p.binario == null and p.global_position.distance_to(arrivo) < 7.0, "%s: si esce in fondo, vivi" % nome)
	ok(not p.is_sliding and p.input_enabled and p.is_on_floor(), "%s: in piedi, coi comandi" % nome)
	ok(sguardo < deg_to_rad(40.0), "%s: lo sguardo segue il tubo" % nome)
	ok(not (sala.serp.tubi[nome]["radice"] as Node3D).visible, "%s: il tubo lontano si spegne" % nome)
