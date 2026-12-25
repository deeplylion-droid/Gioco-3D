extends Node
## La vasca 3 delle condotte nella partita vera (Continua dall'inseguimento, Game.come_nel_gioco): dal tubo di spalle si cade nella vasca
## e lei scende con l'ombrello. Casi: fermo (deve prendere, e si riparte coi comandi), col getto (deve ricacciarla), via dalla vasca e
## ritorno (la presa non deve essere già carica).
## Uso: XDG_DATA_HOME=<vuota> godot --headless ... -- res://tests/griglia/prova_ombrello.gd

var _ko := 0
var sala: Node
var p: Player


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func ok(c: bool, cosa: String) -> void:
	print("  ok      " if c else "  FALLITO ", cosa)
	_ko += 0 if c else 1


func _run() -> void:
	Game.come_nel_gioco = true
	Regista.attivo = true
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	for caso in ["getto", "via", "fermo"]:
		print("\n== ", caso)
		if not await _apri():
			ok(false, "la partita si apre")
			break
		await _cadi()
		var o: OmbrelloLei = sala.serp.ombrello
		ok(o.attivo, "caduto nella vasca 3 in %s, lei scende (attivo %s)" % [p.global_position, o.attivo])
		if not o.attivo:
			continue
		match caso:
			"getto":
				await _getto(o)
			"via":
				await _via(o)
			"fermo":
				await _fermo(o)
	print("RISULTATO: %d falliti" % _ko)
	Game.come_nel_gioco = false
	Game.esci(1 if _ko > 0 else 0)


func _apri() -> bool:
	GameState.reset_progress()
	GameState.prepara_ripresa(MenuProva.istantanea("inseguimento"))
	get_tree().change_scene_to_file(GameState.SCENA_CARICAMENTO)
	for i in 60 * 400:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == GameState.SCENA_SALA and is_instance_valid(GameState.player) and GameState.player.is_inside_tree() \
				and GameState.player.input_enabled:
			var q := get_tree().root.find_children("*", "SalaInseguimento", true, false)
			if not q.is_empty() and q[0].get("serp") != null and q[0].serp.tubi.size() == 4:
				sala = q[0]
				p = GameState.player
				await _f(60)
				return true
	return false


## Il terzo tubo, di spalle, sparandole agli affondi come una persona (da test_serpentone_gioco).
func _cadi() -> void:
	var d: Dictionary = sala.serp.tubi["ins_A_tubo_2"]
	p.teleport(d["prima"][3])
	sala.serp.entra(p, "ins_A_tubo_2", float(d["inizio"]) + 36.0, 13.0)
	p.water_pack.set_equipped(true, false)
	p.water_pack.set_tank_amount(20.0)
	for i in 60 * 25:
		if p.binario == null:
			break
		if sala.serp.affondo_t > Serpentone.AVVISO + 0.35:
			p.look_at_point(sala.serp.hitbox.global_position + Vector3.UP * 0.12)
			Input.action_press(&"spray")
		else:
			Input.action_release(&"spray")
		await get_tree().physics_frame
	Input.action_release(&"spray")
	await _f(3)
	print("  fuori dal tubo, %.1f litri" % p.water_pack.tank_amount)


func _fermo(o: OmbrelloLei) -> void:
	var t := 0.0
	var giu := -1.0
	while t < 20.0 and not GameState.is_dying:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if giu < 0.0 and o.quota <= 0.01:
			giu = t
	ok(GameState.is_dying, "fermo: lei arriva giù dopo %.1f s e ti prende dopo %.1f s" % [giu, t])
	var prima := get_tree().current_scene
	for i in 60 * 60:
		await get_tree().process_frame
		if not GameState.is_dying and is_instance_valid(GameState.player) and GameState.player.is_inside_tree() \
				and GameState.player.input_enabled and Dissolvenza.schermo_libero(get_tree()) \
				and get_tree().root.find_children("*", "Palpebre", true, false).all(func(c): return not c.is_visible_in_tree()):
			ok(true, "si riparte: comandi e schermo libero dopo %.1f s, da %s, in %s (scena nuova: %s)" % [i / 60.0,
					GameState.snapshot.get("checkpoint", "-"), GameState.player.global_position, get_tree().current_scene != prima])
			return
	ok(false, "dopo la presa non si riparte")


func _getto(o: OmbrelloLei) -> void:
	var t := 0.0
	var spruzzi := 0
	var minima := 99.0
	var massima := 0.0
	var spara := 0.0
	var tot := 0.0
	var pieno: float = p.water_pack.tank_amount
	while t < 15.0 and not GameState.is_dying and o.attivo:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		minima = minf(minima, o.quota)
		massima = maxf(massima, o.quota)
		if spara <= 0.0 and o.t > 1.0 and o.quota < 2.5 and p.water_pack.tank_amount > 0.5:
			spara = 0.7
			spruzzi += 1
		if spara > 0.0:
			spara -= 1.0 / 60.0
			p.look_at_point(sala.serp.hitbox.global_position + Vector3.UP * 0.12)
			Input.action_press(&"spray")
		else:
			Input.action_release(&"spray")
		if int(t * 60.0) % 300 == 0:
			print("  %4.0f s: lei a %.1f m, %.1f litri, presa %.2f" % [t, o.quota, p.water_pack.tank_amount, o._presa])
	Input.action_release(&"spray")
	ok(not GameState.is_dying, "col getto, una tanica senza riempire: vivo dopo %.0f s, %d spruzzi, lei fra %.1f e %.1f m, litri da %.1f a %.1f" % [t, spruzzi, minima, massima,
			pieno, p.water_pack.tank_amount])


## Fuori dalla sua pianta per 12 secondi, poi di nuovo dentro: quanto tempo ti dà.
func _via(o: OmbrelloLei) -> void:
	await _f(60)
	var dentro := p.global_position
	var r: Rect2 = o._pianta
	print("  la sua pianta: x %.1f-%.1f, z %.1f-%.1f" % [r.position.x, r.end.x, r.position.y, r.end.y])
	var fuori := Vector3(r.end.x + 6.0, dentro.y + 8.0, r.get_center().y)
	for i in 60 * 12:
		p.global_position = fuori      # (tenuto su: si misura solo lei)
		p.velocity = Vector3.ZERO
		await get_tree().physics_frame
	print("  dopo 12 s fuori: lei a %.1f m, presa già carica %.2f s (prende a %.1f)" % [o.quota, o._presa, OmbrelloLei.PRENDE])
	if GameState.is_dying:
		ok(false, "ti prende anche fuori dalla vasca")
		return
	p.teleport(dentro, 0.0, 0.0)
	var t := 0.0
	while t < 5.0 and not GameState.is_dying:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	ok(t > 1.0, "tornando nella vasca hai %.1f s prima della presa" % t)


func _f(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
