extends Node
## «Non muori, ti ricovera» (RicoveroInfermeria) e «Il fonendoscopio» (OrecchioInfermeria), nell'infermeria con le pozze
## accanto come nella Risalita, dalla scena di morte vera (DeathSequence).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/infermeria/test_ricovero.gd

const Lei := preload("res://scripts/game/stato_lei.gd")
const I := preload("res://scripts/risalita/infermeria_gioco.gd")
const P := preload("res://scripts/risalita/stanza_pozze.gd")
var _ok := 0
var _no := 0
var g: Player
var inf: Node3D
var poz: Node3D


func _ready() -> void:
	_run.call_deferred()


func check(vero: bool, cosa: String) -> void:
	print(("  ok  " if vero else "  NO  ") + cosa)
	if vero:
		_ok += 1
	else:
		_no += 1


func _secondi(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


## L'infermeria appena caricata (come a ogni ripartenza) e il giocatore all'ingresso delle pozze.
func _livello() -> void:
	if inf:
		inf.free()
	if g:
		g.free()
	await get_tree().process_frame
	inf = (load("res://scenes/risalita/infermeria.tscn") as PackedScene).instantiate() as Node3D
	add_child(inf)
	g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(g)
	await get_tree().process_frame
	GameState.player = g
	g.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	g.water_pack.set_equipped(true, false)
	g.camera.make_current()
	g.teleport(Vector3(I.PORTA_NORD, 0.05, -I.L - 1.0), 0.0, 0.0)
	(inf.get(&"interruttore") as WaterButton).powered = true
	await _secondi(0.2)


func _sveglia(causa := &"medusa_sotto") -> RicoveroInfermeria:
	var seq: Node = load("res://scenes/ui/death_sequence.tscn").instantiate()
	seq.set(&"cause", causa)
	add_child(seq)
	await get_tree().process_frame
	seq.call(&"_svegliati")
	await _secondi(0.4)
	return inf.get(&"ricovero") as RicoveroInfermeria


func _aspetta_comandi(secondi: float) -> float:
	var t := 0.0
	while not g.input_enabled and t < secondi:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return t


## Cammina verso [param q] (stanza) coi tasti; ritorna quanto manca.
func _cammina(q: Vector3, secondi: float) -> float:
	for i in int(secondi * 60.0):
		var d := inf.to_global(q) - g.global_position
		d.y = 0.0
		if d.length() < 0.3:
			break
		g.set_look(atan2(-d.x, -d.z), 0.0)
		Input.action_press(&"move_forward")
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	var r := inf.to_global(q) - g.global_position
	r.y = 0.0
	return r.length()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	(load("res://scenes/ui/death_sequence.tscn").instantiate() as Node).free()
	(load("res://scripts/ui/death_sequence.gd") as GDScript).set(&"risveglio_nei_test", true)
	poz = (load("res://scenes/risalita/stanza_pozze.tscn") as PackedScene).instantiate() as Node3D
	poz.position = Vector3(I.PORTA_NORD, 0, -I.L - 0.1 - P.MEZZA)
	add_child(poz)
	Lei.azzera()
	await _livello()

	print("1. Quando")
	check(RicoveroInfermeria.pronto(&"medusa") == null and RicoveroInfermeria.pronto(&"caduta") == null, "solo per la presa delle pozze")
	check(RicoveroInfermeria.pronto(&"medusa_sotto") != null, "la prima presa: il letto ti aspetta")

	print("2. La prima volta")
	var r := await _sveglia()
	check(r.in_corso and not g.input_enabled and Lei.ricoveri == 1, "ti svegli sul letto, coi comandi fermi")
	check(g.camera.global_position.distance_to(inf.to_global(RicoveroInfermeria.OCCHI)) < 0.15, "gli occhi sono sul cuscino")
	check(r._acqua != null and r._acqua.fill > 0.8, "la stanza è allagata")
	check(int(Audio.conteggio.get(&"stanza_si_svuota", 0)) == 1, "e si sente che si svuota")
	check((inf.get(&"_anta_nord") as Node3D).rotation_degrees.y < 1.0, "la porta delle pozze è chiusa")
	var largo := 0.0
	for q in r._teli:
		largo += absf(float(q["dentro"]) - float(q["fuori"]))
	check(r.varco_tenda() > 0.03 and largo < 1.85, "la tenda, che di solito ha un varco di %.0f cm, è chiusa" % ((2.0 - largo) * 100.0))
	await _secondi(1.6)
	check(r._ap and r._ap.assigned_animation == "inclina_testa", "l'ombra piega la testa")
	await _secondi(1.4)
	check(r._ap.assigned_animation == "corsa", "e trotta via")
	var t := await _aspetta_comandi(6.0)
	check(g.input_enabled and t < 4.0, "in tutto sei secondi")
	var orso := inf.get(&"orsetto") as Node3D
	check(orso.global_position.distance_to(inf.to_global(Vector3(-1.04, 0.33, 0.9))) < 0.1, "sulla sedia dell'agnello c'è l'orsetto")
	await _secondi(0.1)
	check(g.camera.global_position.distance_to(g.get_eye_position()) < 0.12, "sei in piedi, la camera è tua (%s, occhi %s)" % [g.camera.global_position, g.get_eye_position()])
	await _secondi(3.2)
	check(r._acqua == null and r._luce == null, "l'acqua se n'è andata con la sua luce")
	check(bool(inf.get(&"porta_nord_aperta")) or float(inf.get(&"_arrivo_nord")) > 0.0, "la porta si riapre")
	inf.call(&"_su_keycard", null)
	await _secondi(0.2)
	await _cammina(Vector3(0.0, 0, -0.9), 4.0)
	await _cammina(Vector3(I.PORTA_NORD, 0, -1.9), 4.0)
	var manca := await _cammina(Vector3(I.PORTA_NORD, 0, -I.L - 0.8), 4.0)
	check(manca < 0.4, "e torni alle pozze (%.1f m)" % manca)

	print("3. La seconda: le seggioline intorno al letto")
	await _livello()
	r = await _sveglia()
	check(r.volta == 2 and r.garza == null, "seconda volta")
	t = await _aspetta_comandi(6.0)
	check(t < 2.6, "corta (%.1f s)" % (t + 0.4))
	var vicine := 0
	for p: Node3D in (inf.get(&"sala_attesa") as SalaAttesa)._perni:
		if p.position.distance_to(Vector3(2.75, 0, 1.8)) < 1.7:
			vicine += 1
	check(vicine == 6, "sei seggioline intorno (%d)" % vicine)
	inf.call(&"_su_keycard", null)
	await _secondi(0.6)
	await _cammina(Vector3(0.0, 0, -0.9), 4.0)
	await _cammina(Vector3(I.PORTA_NORD, 0, -1.9), 4.0)
	manca = await _cammina(Vector3(I.PORTA_NORD, 0, -I.L - 0.8), 4.0)
	check(manca < 0.4, "si passa ancora verso le pozze (%.1f m)" % manca)
	g.teleport(inf.to_global(Vector3(0.62, 0.05, 0.95)), 0.0, 0.0)
	await _secondi(0.2)
	await _cammina(Vector3(1.05, 0, 1.75), 3.0)
	await _cammina(Vector3(1.45, 0, 2.7), 3.0)
	manca = await _cammina(Vector3(I.PORTA_SUD, 0, I.L + 0.6), 3.0)
	check(manca < 0.4, "e verso la porta sud, per rivedere il cartello (%.1f m)" % manca)

	print("4. La terza: la garza")
	await _livello()
	r = await _sveglia()
	check(r.volta == 3 and r.garza != null, "mezzo schermo di garza")
	await _aspetta_comandi(6.0)
	check(r.garza != null and r.garza.is_inside_tree(), "resta anche in piedi")
	await _secondi(0.5)
	Input.action_press(&"interact")
	await _secondi(0.1)
	Input.action_release(&"interact")
	await _secondi(0.6)
	check(r.garza == null, "la strappi")

	print("5. Dalla quarta basta")
	await _livello()
	check(RicoveroInfermeria.pronto(&"medusa_sotto") == null, "si riparte dalle pozze")

	print("6. Il fonendoscopio")
	var o := inf.get(&"orecchio") as OrecchioInfermeria
	var agn := o.punti[&"agnello"] as Interactable
	check(not agn.can_interact(g), "senza, non si ascolta")
	o._raccogli.interact(g)
	check(o.preso and agn.can_interact(g) and not (inf.get(&"fonendoscopio") as Node3D).visible, "preso dal collo della bambola")
	check(o.punti.size() == 9, "nove posti (%d)" % o.punti.size())
	Input.action_press(&"interact")
	var attesi := {&"agnello": &"orecchio_cuore_loop", &"coniglio": &"", &"orsetto": &"orecchio_stoffa_loop", &"muro": &"orecchio_nenia"}
	for chi: StringName in attesi:
		var p := o.punti[chi] as Node3D
		g.teleport(p.global_position + Vector3(0.0, -p.global_position.y + 0.05, -0.75 if chi == &"coniglio" else 0.9), 0.0, 0.0)   # (il coniglio ha il cavallo a dondolo dietro)
		await get_tree().physics_frame
		(p as Interactable).interact(g)
		await _secondi(0.3)
		check(o.su == chi and o._voce.get_meta(&"nome") == attesi[chi], "%s: «%s»" % [chi, attesi[chi]])
		check(Audio.missaggio == null or Audio.missaggio.ha_quadro(&"fonendoscopio"), "il mondo si allontana")
		if chi == &"agnello":
			await _secondi(2.0)
			check(is_equal_approx(o._voce.pitch_scale, 1.0), "il cuore è lento")
			while o.su == chi and o._t < 4.7:
				await get_tree().process_frame
			check(o._voce.pitch_scale > 1.6, "dopo tre secondi accelera: ha capito che lo sai (%.2f)" % o._voce.pitch_scale)
			var sala := inf.get(&"sala_attesa") as SalaAttesa
			check(not sala.partito and not sala._in_corso, "e resta lì")
			while o.su == chi and o._t < 8.5:
				await get_tree().process_frame
			check(sala.partito, "se insisti, scappa")
		o.smetti()
		check(o.su == &"" and (Audio.missaggio == null or not Audio.missaggio.ha_quadro(&"fonendoscopio")), "e torna")
	Input.action_release(&"interact")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)
