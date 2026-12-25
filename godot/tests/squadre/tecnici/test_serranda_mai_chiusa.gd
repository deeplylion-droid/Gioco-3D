extends Node
## Nessuno resta mai chiuso davanti alla serranda del magazzino: con ogni salvataggio che può portare lì (della 0.6.1, della
## 0.7.0, le partenze di prova, un checkpoint insolito, il deposito che non arriva) il lettore si apre, o la tessera viene
## rubata e si può riprendere. E la presa vera nel deposito: si muore, si riparte dal covo con la tessera in tasca.
## CI: {"nome": "Nessuno resta chiuso alla serranda: salvataggi di prima, partenze di prova, deposito che non arriva; la presa nel deposito"}

const LEVEL := "res://scenes/sala_principale.tscn"
const LETTORE := "Tecnici/Logica/LettoreTessera"
var _ok := 0
var _ko := 0
var p: Player
var d: DepositoARichiesta
var let: LettoreTessera


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		_ok += 1
	else:
		_ko += 1
	print("  %s  %s" % ["ok  " if cond else "FALLITO", msg])


func _passi(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _sala() -> void:
	for i in 1500:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == LEVEL and GameState.player and is_instance_valid(GameState.player) \
				and GameState.player.is_inside_tree() and not GameState.is_restoring():
			break
	await _passi(10)
	p = GameState.player
	d = get_tree().current_scene.get_node(^"Risalita/Deposito") as DepositoARichiesta
	let = get_tree().current_scene.get_node_or_null(NodePath(LETTORE)) as LettoreTessera


func _riparti(dati: Dictionary) -> void:
	GameState.prepara_ripresa(dati)
	get_tree().change_scene_to_file(LEVEL)
	await _passi(3)
	await _sala()


func _prova(nome: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/prova/%s.json" % nome))


## Un salvataggio della partenza «pozze», spostato nel magazzino, senza niente del deposito dentro.
func _nel_magazzino(versione: int, ordine: int, con_tessera := true) -> Dictionary:
	var s := _prova("pozze").duplicate(true)
	s["version"] = versione
	s["order"] = ordine
	s["checkpoint"] = "Tecnici/Logica/Checkpoint/CheckpointMagazzino"
	s["player"]["position"] = [-15.0, 0.02, 29.0]
	s["player"]["inventory"] = {"zaino_pompa": 1}
	if con_tessera:
		s["player"]["inventory"]["keycard"] = 1
	for k in s["objects"].keys():
		if "Deposito" in k:
			s["objects"].erase(k)
	return s


func _al_lettore() -> void:
	p.teleport(Vector3(-15.8, 0.02, 21.6), 0.0, 0.0)


## Si arriva al lettore: o è già libero e apre, o la tessera viene rubata e la bocca dello scivolo è aperta.
func _si_passa(secondi: float) -> String:
	_al_lettore()
	for i in int(secondi * 60.0):
		await get_tree().physics_frame
		if d.tessera.stato == TesseraRubata.Stato.RUBATA:
			await _passi(5)
			var c := d.stanza.covo.cassetta.get_node_or_null(^"TesseraRitrovata") as Pickup if d.stanza else null
			return "rubata" if d.scivolo and d.scivolo.aperto and c and c.visible and not p.has_item(&"keycard") else "rubata e persa"
		if let.can_interact(p) and p.has_item(&"keycard"):
			let.interact(p)
			return "aperto" if let.aperto else "chiuso"
	return "chiuso"


func _run() -> void:
	Engine.set_meta(&"precarica_torre_spento", true)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false

	print("Salvataggi di prima della serranda")
	await _riparti(_nel_magazzino(1, 15))
	check(await _si_passa(40.0) == "rubata", "0.6.1, nel magazzino con la tessera: il furto, e si può riprendere")
	await _riparti(_nel_magazzino(2, 150))
	check(await _si_passa(40.0) == "rubata", "0.7.0, nel magazzino con la tessera: lo stesso")
	await _riparti(_nel_magazzino(2, 100))
	check(await _si_passa(40.0) == "rubata", "un checkpoint più indietro: il deposito arriva lo stesso")
	await _riparti(_prova("pozze"))
	await _passi(30)
	check(int(p.inventory.get(&"keycard", 0)) == 1, "la partenza «Pozze», che non aveva la tessera: ora ce l'ha, una")
	check(await _si_passa(40.0) == "rubata", "e al lettore va come per tutti")

	print("Il deposito che non arriva")
	await _riparti(_nel_magazzino(2, 150))
	# (la costruzione si interrompe a metà e non riparte)
	d.set_process(false)
	d.tessera.esce()
	d.tessera.scivolo = null
	if d._radice:
		d._radice.free()
		d._radice = null
		d.stanza = null
	check(await _si_passa(40.0) == "aperto", "dopo %d secondi il lettore la prende e apre" % int(TesseraRubata.PAZIENZA))
	await _passi(200)
	check(d.tessera.stato == TesseraRubata.Stato.RIPRESA and bool(get_tree().current_scene.get_node(^"Tecnici/Logica/SerrandaMagazzino").get(&"aperta")), "la serranda si alza, e niente furto dopo")

	print("Salvataggi di dopo la serranda")
	for nome in ["sala_buio", "torre"]:
		await _riparti(_prova(nome))
		await _passi(60)
		# (dalla torre in poi gli ambienti tecnici non ci sono più: né lettore né serranda)
		check((let == null or let.aperto) and d.stanza == null and not p.has_item(&"keycard"), "«%s»: la serranda resta aperta, niente deposito e niente tessera in più" % nome)

	print("La presa vera")
	await _riparti(_nel_magazzino(2, 150))
	await _si_passa(40.0)
	d.stanza.premi.load_state({"risolta": true})
	d.stanza.covo.load_state({"aperta": true})
	p.teleport(Vector3(-39.0, DepositoPremi.PIANO + 0.02, 23.9), 0.0, 0.0)
	await _passi(20)
	(d.stanza.covo.cassetta.get_node(^"TesseraRitrovata") as Pickup).interact(p)
	await _passi(5)
	check(int(GameState.snapshot.get("order", 0)) == 167, "ripresa la tessera: checkpoint")
	var c := (d.stanza.get_node(^"ContaDeposito") as ContaDeposito).conta
	var morto := [0]
	var conta_morti := func(_causa: StringName) -> void: morto[0] += 1
	GameState.player_died.connect(conta_morti)
	p.teleport(Vector3(-33.3, DepositoPremi.PIANO + 0.02, 21.5), 0.0, 0.0)
	var fase := -1
	for i in 60 * 120:
		await get_tree().physics_frame
		if morto[0] > 0:
			break
		# (fermi al buio non ci trova: quando viene addosso si va avanti e indietro sulla passerella, come chi si spaventa)
		if c.fase == ContaLei.Fase.ADDOSSO:
			var meta := Vector3(-31.3 if i / 70 % 2 else -34.9, 0, 21.4)
			var v := meta - p.global_position
			p.set_look(atan2(-v.x, -v.z), 0.0)
			Input.action_press(&"move_forward")
		else:
			Input.action_release(&"move_forward")
		if c.fase != fase:
			fase = c.fase
			print("    %.1f s: %s, volte %d, lei %s" % [i / 60.0, ContaLei.Fase.keys()[fase], c.volte, AcquaDiLei.Fase.keys()[c.acqua.fase]])
	Input.action_release(&"move_forward")
	check(morto[0] == 1, "allo scoperto: la prima volta lascia correre, poi viene e ti prende")
	for i in 60 * 30:
		await get_tree().process_frame
		if not GameState.is_dying and GameState.player and is_instance_valid(GameState.player) and not GameState.is_restoring() and GameState.player.is_inside_tree() and GameState.player.input_enabled:
			break
	await _sala()
	await _passi(60)
	GameState.player_died.disconnect(conta_morti)
	check(p.global_position.distance_to(Vector3(-38.4, DepositoPremi.PIANO, 22.4)) < 0.6, "si riparte dal covo, in piedi (%s)" % p.global_position.snapped(Vector3.ONE * 0.1))
	check(int(p.inventory.get(&"keycard", 0)) == 1 and d.tessera.stato == TesseraRubata.Stato.RIPRESA, "con la tessera in tasca, una")
	check(d.stanza.premi.risolta and d.montacarichi.chiamabile(), "la parete è aperta, il montacarichi si può chiamare di nuovo")
	for i in 60 * 12:
		await get_tree().physics_frame
		if (d.stanza.get_node(^"ContaDeposito") as ContaDeposito).conta.fase == ContaLei.Fase.CONTA:
			break
	check((d.stanza.get_node(^"ContaDeposito") as ContaDeposito).conta.fase == ContaLei.Fase.CONTA and p.input_enabled, "e lei ricomincia a contare")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)
