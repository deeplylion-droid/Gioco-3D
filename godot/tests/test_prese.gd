extends Node
## La presa dice l'errore (jilly-mente, 5):
## 1. la prima presa che uccide è la fauce intera; poi le spalle voltate danno l'abbraccio, la luce la pupilla; spente,
##    sempre la fauce; le pozze (camera_morte) restano com'erano;
## 2. dal primo all'ultimo fotogramma la camera sta ad almeno 35 cm dal suo occhio, non rolla e non fa scatti;
## 3. i tempi: la prima volta intere, dalla seconda allo stesso punto poco più di un secondo; niente glitch né invito.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_prese.gd

const R := preload("res://scripts/game/stato_lei.gd")
const SCENA := "res://scenes/ui/death_sequence.tscn"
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


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var pav := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(80, 0.2, 80)
	cs.shape = f
	pav.add_child(cs)
	pav.position.y = -0.1
	r.add_child(pav)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	r.add_child(p)
	await _fisica(5)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	p.teleport(Vector3(0, 0.05, 2.5))
	var m := MedusaAffacciata.new()
	m.model = LeiOblo.MODELLO
	m.animazioni_inseguimento = true
	m.animazione = &"inseguimento/incombe"
	r.add_child(m)
	m.global_position = Vector3(0, -1.5, 0)
	m.add_to_group(&"medusa_che_prende")
	m.add_to_group(AcquaDiLei.LEI_IN_SCENA)
	await _fisica(5)

	print("1. Quale")
	MorteLei.prese_nuove = true
	p.look_at_point(Vector3(0, 1.6, 0))
	await _fisica(3)
	check(MorteLei.scegli(m) == &"fauce", "la prima che uccide: la fauce")
	R.preso_in(Vector3.ZERO)
	check(MorteLei.scegli(m) == &"pupilla", "la guardi: la pupilla")
	p.look_at_point(Vector3(0, 1.6, 10))
	await _fisica(3)
	check(MorteLei.scegli(m) == &"abbraccio", "le dai le spalle: l'abbraccio")
	m.set_meta(&"camera_morte", [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	check(MorteLei.scegli(m) == &"fauce", "nelle pozze la scena di prima")
	m.remove_meta(&"camera_morte")
	MorteLei.prese_nuove = false
	check(MorteLei.scegli(m) == &"fauce", "spente: sempre la fauce")
	MorteLei.prese_nuove = true

	print("2-3. Come")
	for giro in [["pupilla", false], ["abbraccio", false], ["polso", false], ["pupilla", true], ["abbraccio", true], ["polso", true]]:
		m.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, -1.5, 0))
		# (di nuovo dritta, com'è quando ti prende: se no comincia dalla posa della presa di prima)
		(m.find_child("AnimationPlayer", true, false) as AnimationPlayer).play(&"inseguimento/incombe", 0.0)
		SensoDiLei.azzera()
		if giro[0] == "polso":
			SensoDiLei.rumore(Vector3(0, 0, 2.5), 0.9, &"passo", 30.0)
		p.set_physics_process(true)
		p.input_enabled = true
		p.teleport(Vector3(0, 0.05, 2.5))
		p.look_at_point(Vector3(0, 1.6, 0) if giro[0] != "abbraccio" else Vector3(0, 1.6, 10))
		await _fisica(5)
		p.input_enabled = false
		var s := (load(SCENA) as PackedScene).instantiate()
		s.set(&"cause", &"medusa")
		s.set(&"breve", giro[1])
		var finita := [false]
		s.connect(&"finished", func(_x: bool) -> void: finita[0] = true)
		add_child(s)
		check((s.get(&"_presa") as MorteLei).quale == StringName(giro[0]), "la presa è quella: %s" % giro[0])
		var vicino := INF
		var quando := 0.0
		var rollio := 0.0
		var scatto := 0.0
		var prima := p.camera.global_position
		var n := 0
		while not finita[0] and n < 600:
			await get_tree().process_frame
			n += 1
			# (conta quando è davanti: nell'abbraccio ti arriva da dietro, fuori vista)
			if p.camera.is_position_in_frustum(m.get_eye_position()):
				var dd := p.camera.global_position.distance_to(m.get_eye_position())
				if dd < vicino:
					vicino = dd
					quando = s.get(&"elapsed")
			rollio = maxf(rollio, absf(rad_to_deg(asin(clampf(p.camera.global_basis.x.y, -1, 1)))))
			# (la breve comincia con uno stacco sull'ultima immagine: si misura da lì)
			if n > (3 if giro[1] else 1):
				scatto = maxf(scatto, p.camera.global_position.distance_to(prima))
			prima = p.camera.global_position
		var secondi := n / 60.0
		var tempi := [0.9, 1.6] if giro[1] else [2.7, 3.6]
		check(finita[0] and secondi > tempi[0] and secondi < tempi[1], "%s%s: dura %.1f s" % [giro[0], " breve" if giro[1] else "", secondi])
		check(vicino >= 0.35, "       la camera resta a %.2f m dal suo occhio (a %.2f s)" % [vicino, quando])
		check(rollio < 1.0 and scatto < 0.35, "       non rolla (%.1f gradi) e non salta (%.2f m a fotogramma)" % [rollio, scatto])
		check(s.find_children("*", "JumpscareGlitch", true, false).is_empty(), "       niente glitch")
		s.queue_free()
		await _fisica(3)
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
