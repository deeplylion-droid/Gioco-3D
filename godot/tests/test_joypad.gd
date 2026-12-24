extends Node
## Test del joypad in tutto il gioco (build 0.6.0 «Le finiture»), con eventi finti (Input.parse_input_event): qui un
## joypad vero non c'è. Controlla:
## - la InputMap: ogni azione di gioco ha il suo tasto del joypad (levetta sinistra, A, B, X, RT, LT, Start, L3,
##   A per saltare la scena di morte, la levetta destra per guardare), e la tastiera e il mouse restano;
## - ogni azione col joypad finto: premuta, la InputMap la vede, e col giocatore vero fa quello che deve (cammina, salta,
##   si abbassa, spruzza, aspira);
## - la corsa: premuta la levetta si corre finché la levetta non torna al centro, senza tenerla premuta; con la
##   tastiera si corre solo tenendo il tasto;
## - lo sguardo con la levetta destra: zona morta, curva non lineare, gradi al secondo, asse Y invertito;
## - lo scambio di dispositivo (Tasti): il primo ingresso dell'altro dispositivo cambia i tasti a schermo;
## - la scena di morte si salta tenendo A, e l'invito dice il tasto giusto.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_joypad.gd

var _ok := 0
var _ko := 0
var p: Player
var prima_sala: SalaSottomarino


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, cosa: String) -> void:
	if cond:
		_ok += 1
		print("  ok    ", cosa)
	else:
		_ko += 1
		print("  KO    ", cosa)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _secondi(s: float) -> void:
	await _fisica(int(s * 60.0))


func _bottone(b: JoyButton, premuto: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = b
	e.pressed = premuto
	e.pressure = 1.0 if premuto else 0.0
	Input.parse_input_event(e)


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _premi_bottone(b: JoyButton) -> void:
	_bottone(b, true)
	for i in 2:
		await get_tree().process_frame
	_bottone(b, false)
	for i in 2:
		await get_tree().process_frame


func _asse(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)


func _tasto(k: Key, premuto: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = premuto
	Input.parse_input_event(e)


## Lascia tutto: levette al centro, grilletti e tasti su.
func _lascia_tutto() -> void:
	for a in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		_asse(a, 0.0)
	for b in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_START, JOY_BUTTON_LEFT_STICK]:
		_bottone(b, false)
	await _fisica(3)


func _run() -> void:
	print("1. La InputMap: il joypad per ogni azione di gioco, e la tastiera e il mouse restano")
	var attesi := {
		&"move_forward": "Levetta sinistra", &"move_back": "Levetta sinistra", &"move_left": "Levetta sinistra",
		&"move_right": "Levetta sinistra", &"sprint": "L3", &"crouch": "B", &"jump": "A", &"interact": "X",
		&"spray": "RT", &"suck": "LT", &"pause": "Start", &"skip": "A",
		&"guarda_sinistra": "Levetta destra", &"guarda_destra": "Levetta destra", &"guarda_su": "Levetta destra",
		&"guarda_giu": "Levetta destra",
	}
	var sbagliate: Array = []
	for a: StringName in attesi:
		var joy := Tasti.etichetta_per(a, true)
		if joy != Lingua.t(String(attesi[a])):
			sbagliate.append("%s: %s" % [a, joy])
	check(sbagliate.is_empty(), "ogni azione ha il suo tasto del joypad %s" % [sbagliate])
	var tastiera := {&"interact": "E", &"jump": "Spazio", &"spray": "Tasto sinistro", &"suck": "Tasto destro",
		&"pause": "Esc", &"sprint": "Maiusc", &"crouch": "Ctrl"}
	sbagliate.clear()
	for a: StringName in tastiera:
		if Tasti.etichetta_per(a, false) != Lingua.t(String(tastiera[a])):
			sbagliate.append("%s: %s" % [a, Tasti.etichetta_per(a, false)])
	check(sbagliate.is_empty(), "e la tastiera e il mouse restano quelli di prima %s" % [sbagliate])

	print("2. Lo scambio di dispositivo (Tasti)")
	Tasti.usa_joypad()
	await get_tree().process_frame
	_tasto(KEY_W, true)
	_tasto(KEY_W, false)
	await get_tree().process_frame
	check(not Tasti.usa_joypad() and Tasti.etichetta(&"interact") == "E", "dopo un tasto della tastiera: tastiera («%s»)" % Tasti.etichetta(&"interact"))
	var cambi := [0]
	Tasti.ascoltatore().connect(&"dispositivo_cambiato", func(): cambi[0] += 1)
	_asse(JOY_AXIS_LEFT_X, 0.3)
	await get_tree().process_frame
	check(not Tasti.usa_joypad(), "una levetta appena toccata (0,3) non cambia")
	_bottone(JOY_BUTTON_X, true)
	_bottone(JOY_BUTTON_X, false)
	await get_tree().process_frame
	check(Tasti.usa_joypad() and Tasti.etichetta(&"interact") == "X" and Tasti.etichetta(&"spray") == "RT" and cambi[0] == 1,
			"al primo tasto del joypad: joypad («%s», «%s», un segnale)" % [Tasti.etichetta(&"interact"), Tasti.etichetta(&"spray")])
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(1, 1)
	mm.screen_relative = Vector2(1, 1)
	Input.parse_input_event(mm)
	await get_tree().process_frame
	check(Tasti.usa_joypad(), "il mouse mosso di un pixel (una vibrazione del tavolo) non cambia")
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = true
	Input.parse_input_event(mb)
	mb = mb.duplicate()
	mb.pressed = false
	Input.parse_input_event(mb)
	await get_tree().process_frame
	check(not Tasti.usa_joypad() and Tasti.in_frase(&"suck") == Lingua.t("Tasto destro").to_lower(),
			"un clic torna a tastiera e mouse («aspira con il %s»)" % Tasti.in_frase(&"suck"))

	print("3. Il giocatore vero col joypad finto")
	var stanza := Node3D.new()
	add_child(stanza)
	var pav := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(200, 0.2, 200)
	cs.shape = bx
	pav.add_child(cs)
	stanza.add_child(pav)
	pav.position = Vector3(0, -0.1, 0)
	# (una sala del tunnel che c'è già prima del giocatore: la vibrazione si aggancia anche a quella)
	prima_sala = SalaSottomarino.new()
	stanza.add_child(prima_sala)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	stanza.add_child(p)
	GameState.player = p
	await _secondi(0.3)
	# camminare
	var da := p.global_position
	_asse(JOY_AXIS_LEFT_Y, -1.0)
	await _secondi(1.0)
	var v_cammina := Vector2(p.velocity.x, p.velocity.z).length()
	check((p.global_position - da).dot(-p.global_basis.z) > 1.0 and absf(v_cammina - p.walk_speed) < 0.3,
			"levetta sinistra avanti: cammina (%.2f m/s, al passo %.2f)" % [v_cammina, p.walk_speed])
	_asse(JOY_AXIS_LEFT_Y, -0.5)
	await _secondi(0.6)
	var v_mezza := Vector2(p.velocity.x, p.velocity.z).length()
	check(v_mezza < v_cammina * 0.85 and v_mezza > 0.5, "a metà levetta più piano (%.2f m/s)" % v_mezza)
	# la corsa: premuta la levetta si corre senza tenerla, finché non torna al centro
	_asse(JOY_AXIS_LEFT_Y, -1.0)
	_bottone(JOY_BUTTON_LEFT_STICK, true)
	await _fisica(3)
	_bottone(JOY_BUTTON_LEFT_STICK, false)
	await _secondi(1.0)
	var v_corsa := Vector2(p.velocity.x, p.velocity.z).length()
	check(absf(v_corsa - p.run_speed) < 0.3 and p.sta_correndo(),
			"premuta la levetta e lasciata: corre (%.2f m/s, di corsa %.2f)" % [v_corsa, p.run_speed])
	_asse(JOY_AXIS_LEFT_Y, -0.6)
	await _secondi(0.5)
	check(p.sta_correndo(), "con la levetta spinta a metà continua a correre")
	_asse(JOY_AXIS_LEFT_Y, 0.0)
	await _secondi(0.3)
	_asse(JOY_AXIS_LEFT_Y, -1.0)
	await _secondi(1.0)
	var v_dopo := Vector2(p.velocity.x, p.velocity.z).length()
	check(not p.sta_correndo() and absf(v_dopo - p.walk_speed) < 0.3,
			"tornata la levetta al centro la corsa finisce: poi cammina (%.2f m/s)" % v_dopo)
	_tasto(KEY_SHIFT, true)
	await _secondi(0.8)
	var v_shift := Vector2(p.velocity.x, p.velocity.z).length()
	_tasto(KEY_SHIFT, false)
	await _secondi(0.8)
	var v_lasciato := Vector2(p.velocity.x, p.velocity.z).length()
	check(absf(v_shift - p.run_speed) < 0.3 and absf(v_lasciato - p.walk_speed) < 0.3,
			"con la tastiera si corre solo tenendo Maiusc (%.2f, poi %.2f m/s)" % [v_shift, v_lasciato])
	await _lascia_tutto()
	await _secondi(0.5)
	# saltare (A)
	var y0 := p.global_position.y
	_bottone(JOY_BUTTON_A, true)
	var su := 0.0
	for i in 40:
		await get_tree().physics_frame
		su = maxf(su, p.global_position.y - y0)
	_bottone(JOY_BUTTON_A, false)
	check(su > 0.5, "A: salta (%.2f m)" % su)
	await _secondi(1.0)
	# abbassarsi (B)
	_bottone(JOY_BUTTON_B, true)
	await _secondi(0.6)
	var giu := p.is_crouching
	_bottone(JOY_BUTTON_B, false)
	await _secondi(0.6)
	check(giu, "B: si abbassa")
	# spruzzare (RT) e aspirare (LT): le azioni dello zaino
	_asse(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _fisica(2)
	var spruzza := Input.is_action_pressed(&"spray")
	_asse(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_asse(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _fisica(2)
	var aspira := Input.is_action_pressed(&"suck")
	_asse(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_asse(JOY_AXIS_TRIGGER_RIGHT, 0.1)
	await _fisica(2)
	var sfiorato := Input.is_action_pressed(&"spray")
	_asse(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	check(spruzza and aspira and not sfiorato, "RT spruzza, LT aspira, un grilletto appena sfiorato (0,1) no")
	# usare (X) e pausa (Start): le azioni
	_bottone(JOY_BUTTON_X, true)
	await _fisica(1)
	var usa := Input.is_action_pressed(&"interact")
	_bottone(JOY_BUTTON_X, false)
	_bottone(JOY_BUTTON_START, true)
	await _fisica(1)
	var pausa := Input.is_action_pressed(&"pause")
	_bottone(JOY_BUTTON_START, false)
	await _fisica(2)
	if get_tree().paused:
		Game.set_paused(false)
	await _fisica(2)
	check(usa and pausa, "X usa e raccoglie, Start mette in pausa")

	print("4. Lo sguardo con la levetta destra")
	check(Player.levetta_curva(Vector2(0.15, 0.1), 0.2, 2.0) == Vector2.ZERO, "dentro la zona morta (0,18) fermo")
	var piano := Player.levetta_curva(Vector2(0.5, 0.0), 0.2, 2.0).x
	var tutto := Player.levetta_curva(Vector2(1.0, 0.0), 0.2, 2.0).x
	check(piano > 0.0 and piano < 0.5 * tutto * 0.5 and is_equal_approx(tutto, 1.0),
			"a metà levetta molto più piano che in fondo (%.3f contro %.3f: risposta non lineare)" % [piano, tutto])
	p.set_look(0.0, 0.0)
	_asse(JOY_AXIS_RIGHT_X, 1.0)
	# (prima della spinta: tenuta in fondo per levetta_spinta_dopo, la levetta poi accelera)
	var tenuta := p.levetta_spinta_dopo * 0.9
	await _secondi(tenuta)
	_asse(JOY_AXIS_RIGHT_X, 0.0)
	await _fisica(2)
	var gradi := rad_to_deg(-p.yaw)
	var circa := p.velocita_levetta * p._sensibilita_levetta * tenuta
	check(absf(gradi - circa) < 15.0,
			"tutta a destra per %.2f s: si gira a destra di circa %.0f gradi (%.0f)" % [tenuta, circa, gradi])
	p.set_look(0.0, 0.0)
	_asse(JOY_AXIS_RIGHT_X, 1.0)
	await _secondi(1.0)
	_asse(JOY_AXIS_RIGHT_X, 0.0)
	await _fisica(2)
	var in_un_secondo := fposmod(rad_to_deg(-p.yaw), 360.0)
	check(in_un_secondo > p.velocita_levetta * p._sensibilita_levetta + 15.0, "tenuta in fondo accelera (%.0f gradi in un secondo)" % in_un_secondo)
	p.set_look(0.0, 0.0)
	_asse(JOY_AXIS_RIGHT_Y, -1.0)
	await _secondi(0.3)
	_asse(JOY_AXIS_RIGHT_Y, 0.0)
	await _fisica(2)
	var su_dritto := p.pitch
	p.invert_y = true
	p.set_look(0.0, 0.0)
	_asse(JOY_AXIS_RIGHT_Y, -1.0)
	await _secondi(0.3)
	_asse(JOY_AXIS_RIGHT_Y, 0.0)
	await _fisica(2)
	var su_invertito := p.pitch
	p.invert_y = false
	check(su_dritto > 0.1 and su_invertito < -0.1, "levetta in su: guarda in su (%.2f rad); con l'asse Y invertito in giù (%.2f)" % [su_dritto, su_invertito])
	p.set_look(0.0, 0.0)
	_asse(JOY_AXIS_RIGHT_X, 0.15)
	await _secondi(0.5)
	_asse(JOY_AXIS_RIGHT_X, 0.0)
	check(is_zero_approx(p.yaw), "una levetta che non torna proprio al centro (0,15) non fa girare")

	print("5. La scena di morte si salta tenendo A")
	await _lascia_tutto()
	_bottone(JOY_BUTTON_A, true)
	_bottone(JOY_BUTTON_A, false)
	await get_tree().process_frame
	var ds := (load("res://scripts/ui/death_sequence.gd") as GDScript).new() as CanvasLayer
	var saltata := [false]
	ds.connect(&"finished", func(s: bool): saltata[0] = s)
	add_child(ds)
	await get_tree().process_frame
	_bottone(JOY_BUTTON_A, true)
	for i in 60 * 3:
		await get_tree().process_frame
		if saltata[0]:
			break
	_bottone(JOY_BUTTON_A, false)
	check(saltata[0], "tenendo A la scena di morte si salta")
	check(ds.find_children("*", "Label", true, false).is_empty(), "e senza nessuna scritta: solo l'anello mentre si tiene")
	if is_instance_valid(ds):
		ds.queue_free()

	print("6. La vibrazione")
	Vibrazione.registro = []
	GameState.player_died.emit(&"medusa")
	var r: Array = Vibrazione.registro
	check(r.size() == 1 and r[0][3] == "presa" and r[0][1] >= 0.9 and r[0][2] <= 0.8,
			"al morso e alla presa un colpo forte e breve %s" % [r])
	# gli istanti delle creature (da mascotte): una creatura che c'era già e una che arriva dopo; la presa e la morte
	# insieme fanno un colpo solo
	var dopo := SalaSottomarino.new()
	stanza.add_child(dopo)
	await _fisica(2)
	for sala_x: SalaSottomarino in [prima_sala, dopo]:
		Vibrazione.registro = []
		await _secondi(1.0)
		sala_x.giocatore_preso.emit()
		var rr: Array = (Vibrazione.registro as Array).duplicate()
		GameState.player_died.emit(&"medusa")
		var rr2: Array = Vibrazione.registro
		check(rr.size() == 1 and rr[0][3] == "presa" and rr2.size() == 1,
				"%s: lei del tunnel prende, un colpo; la morte subito dopo non ne aggiunge un altro %s" % ["la sala che c'era già" if sala_x == prima_sala else "la sala arrivata dopo", rr2])
	dopo.queue_free()
	var acqua := AcquaDiLei.new()
	(p.find_child("Vibrazione", false, false) as Vibrazione)._aggancia(acqua)
	Vibrazione.registro = []
	await _secondi(1.0)
	acqua.presa.emit()
	check((Vibrazione.registro as Array).size() == 1, "la mano nelle pozze e lei dall'acqua (AcquaDiLei.presa): un colpo")
	acqua.free()
	var lei := Node3D.new()
	lei.add_to_group(&"lei_in_scena")
	stanza.add_child(lei)
	var impulsi := func(dist: float, sec: float) -> Array:
		lei.global_position = p.global_position + Vector3(dist, 0.0, 0.0)
		Vibrazione.registro = []
		await _secondi(sec)
		return (Vibrazione.registro as Array).filter(func(x): return x[3] == "vicina")
	var lontana: Array = await impulsi.call(20.0, 3.0)
	var bordo: Array = await impulsi.call(11.0, 6.0)
	var vicina: Array = await impulsi.call(2.0, 6.0)
	check(lontana.is_empty(), "lei a 20 m: niente")
	check(bordo.size() >= 2 and vicina.size() > bordo.size() * 2,
			"più vicina più impulsi: a 11 m %d in 6 s, a 2 m %d" % [bordo.size(), vicina.size()])
	var forza_bordo: float = bordo[0][0] if not bordo.is_empty() else 0.0
	var forza_vicina: float = vicina[0][0] if not vicina.is_empty() else 0.0
	check(forza_vicina > forza_bordo * 2.0, "e più forti (%.2f contro %.2f)" % [forza_vicina, forza_bordo])
	var acceso := 0.0
	for x in vicina:
		acceso += float(x[2])
	check(not vicina.is_empty() and acceso / 6.0 < 0.35 and vicina.all(func(x): return float(x[2]) <= 0.1),
			"a impulsi, mai continua: anche a 2 m vibra il %.0f%% del tempo, impulsi di %.2f s" % [acceso / 6.0 * 100.0, float(vicina[0][2]) if not vicina.is_empty() else 0.0])
	# lei che esce dall'acqua (specchi, pozze, sala al buio) non è nel gruppo lei_in_scena: la conta
	# AcquaDiLei.distanza_lei (di mascotte)
	lei.remove_from_group(&"lei_in_scena")
	lei.add_to_group(MedusaAffacciata.GRUPPO_LEI)
	var dall_acqua: Array = await impulsi.call(2.0, 3.0)
	lei.remove_from_group(MedusaAffacciata.GRUPPO_LEI)
	lei.add_to_group(&"lei_in_scena")
	check(dall_acqua.size() >= 4, "anche lei che esce dall'acqua a 2 m fa vibrare (%d impulsi in 3 s)" % dall_acqua.size())
	var g := get_node_or_null(^"/root/Grafica")
	var spenta: Array = []
	if g and g.has_method(&"imposta"):
		g.call(&"imposta", "vibrazione", false)
		spenta = await impulsi.call(2.0, 2.0)
		g.call(&"imposta", "vibrazione", true)
		check(spenta.is_empty() and Vibrazione.accesa(), "con l'opzione spenta niente (%d)" % spenta.size())
	else:
		check(false, "l'opzione vibrazione si cambia (Grafica.imposta)")
	Game.set_paused(true)
	Vibrazione.registro = []
	for i in 120:
		await get_tree().process_frame
	var in_pausa := (Vibrazione.registro as Array).size()
	Game.set_paused(false)
	check(in_pausa == 0, "in pausa niente (%d)" % in_pausa)
	lei.queue_free()
	Vibrazione.registro = null

	print("7. Il titolo col solo joypad: Comandi e Opzioni (scheda Controlli)")
	await _lascia_tutto()
	stanza.queue_free()
	GameState.player = null
	Grafica.salva_su_disco = false
	get_tree().change_scene_to_file("res://scenes/ui/menu_principale.tscn")
	for i in 10:
		await get_tree().process_frame
	var menu := get_tree().current_scene
	var voci: Array = menu.call(&"voci") if menu and menu.has_method(&"voci") else []
	var comandi_v: Button = null
	var opzioni_v: Button = null
	for v: Button in voci:
		if v.name == "Comandi":
			comandi_v = v
		elif v.name == "Opzioni":
			opzioni_v = v
	var passi := 0
	while _focus() != comandi_v and passi < 8:
		await _premi_bottone(JOY_BUTTON_DPAD_DOWN)
		passi += 1
	check(comandi_v != null and _focus() == comandi_v, "croce in giù fino a Comandi (%d passi)" % passi)
	await _premi_bottone(JOY_BUTTON_A)
	for i in 5:
		await get_tree().process_frame
	var sotto: CanvasLayer = menu.call(&"sottomenu")
	var sc := sotto.get_node_or_null("Comandi") if sotto else null
	var testi: Array = []
	if sc:
		for l in sc.find_children("*", "Label", true, false):
			testi.append((l as Label).text)
	check(sc != null and testi.has("Joypad") and testi.has("Levetta sinistra") and testi.has("RT") and testi.has("W"),
			"A apre i comandi, con la colonna del joypad accanto a quella della tastiera")
	await _premi_bottone(JOY_BUTTON_B)
	for i in 5:
		await get_tree().process_frame
	check(menu.call(&"sottomenu") == null and _focus() == comandi_v, "B li chiude e il focus torna su Comandi")
	while _focus() != opzioni_v and passi < 16:
		await _premi_bottone(JOY_BUTTON_DPAD_UP)
		passi += 1
	await _premi_bottone(JOY_BUTTON_A)
	for i in 5:
		await get_tree().process_frame
	var opz := get_tree().root.find_children("*", "MenuOpzioni", true, false)
	var mo: MenuOpzioni = opz[0] if not opz.is_empty() else null
	check(mo != null, "A su Opzioni apre le opzioni")
	if mo:
		var tabs := mo.get(&"_tabs") as TabContainer
		var barra := tabs.get_tab_bar()
		var giri := 0
		while _focus() != barra and giri < 6:
			await _premi_bottone(JOY_BUTTON_DPAD_UP)
			giri += 1
		giri = 0
		while tabs.get_current_tab_control().name != "Controlli" and giri < 8:
			await _premi_bottone(JOY_BUTTON_DPAD_RIGHT)
			giri += 1
		check(tabs.get_current_tab_control().name == "Controlli", "croce in su fino alle schede e a destra fino a Controlli")
		var ctrl: Dictionary = mo.get(&"_controlli")
		var sl := ctrl.get("sensibilita_levetta") as HSlider
		var vib := ctrl.get("vibrazione") as Control
		check(sl != null and vib != null and vib is BaseButton and (vib as BaseButton).button_pressed,
				"ci sono la sensibilità della levetta e la vibrazione (accesa)")
		giri = 0
		while _focus() != sl and giri < 6:
			await _premi_bottone(JOY_BUTTON_DPAD_DOWN)
			giri += 1
		var s0 := sl.value if sl else 0.0
		await _premi_bottone(JOY_BUTTON_DPAD_RIGHT)
		check(sl != null and _focus() == sl and sl.value > s0 and is_equal_approx(float(Grafica.valore("sensibilita_levetta")), sl.value),
				"croce in giù fino alla sensibilità della levetta, a destra la alza (%.2f -> %.2f)" % [s0, sl.value if sl else 0.0])
		if sl:
			sl.value = s0
		await _premi_bottone(JOY_BUTTON_B)
		for i in 5:
			await get_tree().process_frame
		check(not is_instance_valid(mo) or not mo.is_inside_tree(), "B chiude le opzioni")

	await _lascia_tutto()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko > 0 else 0)
