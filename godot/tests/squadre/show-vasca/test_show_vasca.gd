extends Node
## La vasca dello show col giocatore vero (in fretta, senza schermo): la soluzione intera, i salti, il getto, la caduta.
##   run.gd -- res://tests/squadre/show-vasca/test_show_vasca.gd [soluzione|acqua|salti|acrobata|note|spettacolo|argano|attacco|tappe|pubblico|banchina]

const PROVA := preload("res://tests/show/prova_show.gd")
var ok := 0
var no := 0
var v: VascaShow
var p: Player


func _ready() -> void:
	_run.call_deferred()


func prova(nome: String, vero: bool) -> void:
	if vero:
		ok += 1
	else:
		no += 1
	print(("  ok   " if vero else "  NO   ") + nome)


func attendi(s: float) -> void:
	for i in int(s * 60):
		await get_tree().physics_frame


func finche(f: Callable, max_s: float) -> bool:
	for i in int(max_s * 60):
		if f.call():
			return true
		await get_tree().physics_frame
	return false


func qui() -> Vector3:
	return v.to_local(p.global_position)


## Cammina dritto a un punto (locale, in pianta).
func cammina(w: Vector3, toll := 0.25, corri := false, max_s := 12.0) -> bool:
	if corri:
		Input.action_press(&"sprint")
	Input.action_press(&"move_forward")
	var r := false
	for i in int(max_s * 60):
		var d := w - qui()
		d.y = 0
		if d.length() < toll:
			r = true
			break
		p.set_look(atan2(-d.x, -d.z), 0.0)
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	return r


## Prende la rincorsa e salta su [param w] dal bordo dell'appoggio (a [param stacco] m dal centro o dal bordo z).
func salta(w: Vector3, stacca: Callable) -> bool:
	Input.action_press(&"move_forward")
	var saltato := false
	var r := false
	for i in 60 * 4:
		var d := w - qui()
		d.y = 0
		p.set_look(atan2(-d.x, -d.z), 0.0)
		if not saltato and stacca.call(qui()):
			Input.action_press(&"jump")
			saltato = true
		await get_tree().physics_frame
		if saltato:
			Input.action_release(&"jump")
		if saltato and d.length() < 0.9 and p.is_on_floor():
			r = true
			break
		if p.is_in_water(0.9):
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"jump")
	return r


## Tiene il getto sul punto [param q] (locale) finché [param f] è vero. Alza la mira a tentativi, come chi gioca.
func spara(q: Vector3, f: Callable, max_s := 6.0) -> bool:
	var fatto := false
	var su := 0.0
	Input.action_press(&"spray")
	for i in int(max_s * 60):
		var d := q - (qui() + Vector3.UP * p.stand_eye_height)
		var piano := Vector2(d.x, d.z).length()
		su = lerpf(0.0, 0.42, fmod(i / 90.0, 1.0))
		p.set_look(atan2(-d.x, -d.z), atan2(d.y, piano) + su * piano / 14.0)
		await get_tree().physics_frame
		if f.call():
			fatto = true
			break
	Input.action_release(&"spray")
	if p.water_pack:
		p.water_pack.set_tank_amount(1000.0)
	await attendi(0.3)
	return fatto


func _nuova(t: StringName) -> void:
	if v:
		v.get_parent().free()
	v = PROVA.crea(self, true, t)
	p = GameState.player
	await attendi(0.6)


var _vista := 0.0


func _somma(d: Dictionary) -> float:
	var t := 0.0
	for k in d:
		t += float(d[k])
	return t


func _run() -> void:
	Engine.time_scale = 1.0
	var solo := OS.get_cmdline_user_args().slice(1)
	for t in ["salti", "acqua", "acrobata", "soluzione", "note", "spettacolo", "argano", "attacco", "tappe", "pubblico", "banchina"]:
		if solo.is_empty() or t in solo:
			print("== ", t)
			await call("_" + t)
	if solo.is_empty():
		prova("lei in vista %.0f s fra spettacolo, argano, attraversata e ultima nota (al massimo 100)" % _vista, _vista < 100.0)
	print("RISULTATO: %d ok, %d falliti" % [ok, no])
	get_tree().quit(1 if no else 0)


## Vero se sta dietro la barriera della banchina destra (dove ci sono le quinte accatastate).
func _dietro() -> bool:
	return qui().x > 9.25 and qui().z < 13.05 and qui().z > -13.0


## Spinge verso [param w] (locale) per [param s] secondi, saltando ogni tanto; vero se non è mai finito dietro.
func _spinge(w: Vector3, s: float, corri := false) -> bool:
	var fuori := true
	if corri:
		Input.action_press(&"sprint")
	Input.action_press(&"move_forward")
	for i in int(s * 60):
		var d := w - qui()
		p.set_look(atan2(-d.x, -d.z), 0.0)
		if i % 40 == 20:
			Input.action_press(&"jump")
		elif i % 40 == 30:
			Input.action_release(&"jump")
		await get_tree().physics_frame
		fuori = fuori and not _dietro()
	for a: StringName in [&"move_forward", &"sprint", &"jump"]:
		Input.action_release(a)
	return fuori


## La banchina delle quinte: non ci si entra a piedi, di corsa, saltando o dal fondo della vasca, e non ci si incastra provandoci.
func _banchina() -> void:
	for q: Array in [["dritto", Vector3(9.9, 0.05, 15.8), Vector3(9.95, 0, 6.0)], ["contro il muro", Vector3(10.1, 0.05, 14.6), Vector3(10.4, 0, 6.0)],
			["dallo spigolo", Vector3(8.4, 0.05, 14.8), Vector3(9.6, 0, 11.8)], ["rasente al bordo", Vector3(9.35, 0.05, 15.0), Vector3(9.3, 0, 8.0)]]:
		for corri: bool in [false, true]:
			await _nuova(&"bordo")
			v.rete.pos = ReteShow.NODI["B"]
			v.rete._cambia(ReteShow.Fase.CHIUSA)
			p.teleport(v.to_global(q[1]), 0.0)
			await attendi(0.4)
			var fuori := await _spinge(q[2], 4.0, corri)
			var fin := qui()
			prova("%s, %s: resta fuori (%s)" % [q[0], "di corsa saltando" if corri else "a piedi saltando", fin.snappedf(0.01)], fuori)
			if q[0] == "dallo spigolo":
				await finche(func(): return p.is_in_water(0.9), 1.0)
			if p.is_in_water(0.9):
				# (dallo spigolo si finisce in vasca: ci si deve staccare)
				await _spinge(Vector3(4.0, 0, 9.0), 4.0)
				prova("%s: caduto in acqua, cammina via (%s)" % [q[0], qui().snappedf(0.01)], qui().distance_to(fin) > 1.5)
			else:
				prova("%s: torna indietro, non è incastrato" % q[0], await cammina(Vector3(6.0, 0, 15.6), 0.5, false, 5.0))
	# sul filo del muretto non si cammina: sarebbe una strada che salta la vasca
	for q: Array in [["est", Vector3(8.88, 0.05, 14.6), 8.88], ["ovest", Vector3(-8.88, 0.05, 6.0), -8.88]]:
		await _nuova(&"bordo")
		v.rete.pos = ReteShow.NODI["B"]
		v.rete._cambia(ReteShow.Fase.CHIUSA)
		p.teleport(v.to_global(q[1]), 0.0)
		var lontano := INF
		Input.action_press(&"move_forward")
		for i in 60 * 8:
			var d := Vector3(q[2], 0, -12.0) - qui()
			p.set_look(atan2(-d.x, -d.z), 0.0)
			await get_tree().physics_frame
			if p.is_on_floor() and not p.is_in_water(0.9):
				lontano = minf(lontano, qui().z)
		Input.action_release(&"move_forward")
		prova("sul filo del muretto %s non si cammina (in piedi fino a z %.1f)" % [q[0], lontano], lontano > (12.4 if q[2] > 0 else 5.0))
	# dal fondo, sotto il muretto: al centro della parete, nell'angolo col bordo, vicino al palco
	for q: Array in [["dal fondo sotto le quinte", Vector3(7.8, -0.5, 10.5), Vector3(10.0, 0, 10.5)], ["dal fondo nell'angolo", Vector3(8.0, -0.5, 12.0), Vector3(9.9, 0, 13.6)],
			["dal fondo sotto le corde", Vector3(7.8, -0.5, 1.2), Vector3(10.0, 0, 1.2)], ["dal fondo verso il palco", Vector3(7.8, -0.5, -11.5), Vector3(10.0, 0, -12.6)]]:
		await _nuova(&"bordo")
		v.rete.pos = ReteShow.NODI["B"]
		v.rete._cambia(ReteShow.Fase.CHIUSA)
		p.teleport(v.to_global(q[1]), 0.0)
		await finche(func(): return p.is_in_water(0.9), 2.0)
		await attendi(1.0)
		var fuori := await _spinge(q[2], 6.0)
		var fin := qui()
		prova("%s: non sale dietro (%s)" % [q[0], fin.snappedf(0.01)], fuori and p.is_in_water(0.9))
		await _spinge(Vector3(3.5, 0, fin.z * 0.7), 4.0)
		prova("%s: si stacca (%s)" % [q[0], qui().snappedf(0.01)], Vector2(qui().x - fin.x, qui().z - fin.z).length() > 1.5)
	# dal palco, lungo il labbro davanti al boccascena
	await _nuova(&"palco")
	p.teleport(v.to_global(Vector3(8.4, 0.5, -13.15)), 0.0)
	await attendi(0.4)
	prova("dal palco, lungo il labbro: resta fuori", await _spinge(Vector3(10.0, 0, -12.9), 4.0))
	prova("dal palco: non è incastrato (%s)" % qui().snappedf(0.01), await cammina(Vector3(6.0, 0, -14.5), 0.6, false, 5.0) or p.is_in_water(0.9))
	if GameState.is_dying:
		_basta_morte()


## I cartoni si muovono solo quando non li guardi: si voltano, e la volta dopo la prima fila è sul bordo.
func _pubblico() -> void:
	await _nuova(&"isola")
	var c: PubblicoCartone = v.pubblico
	p.teleport(v.to_global(Vector3(0, 0.4, 0)), 0.0)
	p.set_look(0.0, 0.0)
	await attendi(1.2)
	prova("voltati verso l'isola", c._verso.z > -1.0)
	prova("ancora seduti", not c.in_piedi)
	p.set_look(PI, 0.05)
	await attendi(0.2)
	var prima: Transform3D = c._mm[c.posti[0]["tipo"]].get_instance_transform(c.posti[0]["i"])
	await attendi(1.5)
	prova("guardati, stanno fermi", c.in_vista() and not c.in_piedi and prima == c._mm[c.posti[0]["tipo"]].get_instance_transform(c.posti[0]["i"]))
	p.set_look(0.0, 0.0)
	await attendi(0.8)
	prova("la prima fila è sul bordo", c.in_piedi)
	var su := c.posti.filter(func(s): return s["fila"] == 0 and c.si_alza(s))
	prova("quanti in piedi: %d, nessuno davanti alla scaletta" % su.size(), su.size() >= 6 and su.all(func(s): return absf(s["pos"].x + 3.6) > 0.7))


func _salti() -> void:
	await _nuova(&"bordo")
	prova("il giocatore sta sul bordo (%s)" % qui(), p.is_on_floor() and absf(qui().y) < 0.1)
	prova("i due gommoni sono in culla (%s, %s)" % [v.gommoni[1].posizione(), v.gommoni[2].posizione()], v.gommoni[1].posizione().distance_to(ReteShow.CULLE[1]) < 0.2)
	var morti := [0]
	GameState.player_died.connect(func(_c): morti[0] += 1)
	prova("dal grigliato il getto suona A", await cammina(Vector3(-5.4, 0, 14.6)) and await spara(Vector3(-13.0, 1.73, 8.35), func(): return v.rete.cassa == "A"))
	prova("li posa ai loro anelli", await finche(func(): return v.rete.pronto(1) and v.rete.pronto(2), 6.0) and v.gommoni[1].posizione().distance_to(ReteShow.ORMEGGI[1]) < 0.6)
	await cammina(Vector3(-1.0, 0, 15.0))
	await attendi(1.5)
	prova("salto 1: bordo, gommone 1", await salta(ReteShow.ORMEGGI[1], func(q): return q.z < 13.35))
	prova("salto 2: gommone 1, gommone 2", await salta(ReteShow.ORMEGGI[2], func(q): return ReteShow._pianta(q, ReteShow.ORMEGGI[1]) > 0.85 and q.z < 9.3))
	prova("salto 3: gommone 2, isola", await salta(Vector3.ZERO, func(q): return ReteShow._pianta(q, ReteShow.ORMEGGI[2]) > 0.85 and q.z < 4.6))
	prova("sull'isola è salvo", v.rete.posto == ReteShow.Posto.SALVO and qui().y > 0.0)
	await attendi(12.0)
	prova("la musica è finita e lei si riprende i gommoni", v.rete.canotti[1] == ReteShow.Canotto.CULLA and morti[0] == 0)


func _acqua() -> void:
	# lei è chiusa nel bacino: c'è tempo, si risale dalla scaletta sul fianco dell'isola
	await _nuova(&"isola")
	v.rete.pos = ReteShow.NODI["B"]
	v.rete._cambia(ReteShow.Fase.CHIUSA)
	# (un passo più in là della scala: cadendoci sopra ci si aggrappa subito, e in acqua non si va)
	p.teleport(v.to_global(Vector3(3.7, 0.4, 0.0)), PI * 0.5)
	prova("cade in acqua", await finche(func(): return p.is_in_water(0.9), 2.0))
	# (non si nuota: si va a fondo, e dal fondo si risale con la scala a pioli, come nelle piscine della 0.6.1)
	p.set_look(PI * 0.5, 0.0)
	Input.action_press(&"move_forward")
	var su := await finche(func(): return not p.is_in_water(0.2) and p.is_on_floor(), 9.0)
	Input.action_release(&"move_forward")
	prova("risale dalla scaletta sul fianco dell'isola (%s)" % qui(), su and Vector2(qui().x, qui().z).length() < 2.1)
	# con lei in vasca: tre secondi
	await _nuova(&"isola")
	p.teleport(v.to_global(Vector3(-2.9, 0.4, 0.0)), PI)
	await finche(func(): return p.is_in_water(0.9), 2.0)
	var t := 0.0
	while t < 6.0 and not GameState.is_dying:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	prova("in acqua con lei in vasca: preso in %.1f s" % t, GameState.is_dying and t > 2.4 and t < 3.4)
	_basta_morte()


func _basta_morte() -> void:
	if is_instance_valid(GameState._death_sequence):
		GameState._death_sequence.free()
	GameState._death_sequence = null
	GameState.is_dying = false
	RegiaCamera.azzera()


## Il salto più lungo che si riesce a fare: di corsa, con la spinta del getto verso il basso, e poi sul fondo. Dal bordo
## all'isola con lei in vasca deve fallire sempre.
func _acrobata() -> void:
	for prova_n in 3:
		await _nuova(&"bordo")
		var x: float = [0.0, -1.0, 1.2][prova_n]
		p.teleport(v.to_global(Vector3(x, 0.05, 17.0)), 0.0)
		await attendi(0.3)
		Input.action_press(&"sprint")
		Input.action_press(&"move_forward")
		var lungo := 0.0
		var stacco := 0.0
		var in_aria := false
		var t := 0.0
		while t < 9.0 and not GameState.is_dying:
			var l := qui()
			if not in_aria and l.z < 13.3:
				Input.action_press(&"jump")
				in_aria = true
				stacco = l.z
			elif in_aria and not p.is_in_water(0.9) and not p.is_on_floor():
				Input.action_release(&"jump")
				lungo = stacco - l.z
				# la spinta, appena comincia a scendere
				if p.velocity.y < [0.5, -1.0, -2.5][prova_n]:
					p.set_look(0.0, deg_to_rad(-80.0))
					Input.action_press(&"spray")
			elif p.is_in_water(0.9):
				Input.action_release(&"spray")
				p.set_look(0.0, 0.0)
			if p.water_pack:
				p.water_pack.set_tank_amount(1000.0)
			# (sull'isola; sul fondo ci si cammina, e lì lei arriva)
			if p.is_on_floor() and in_aria and l.z < 4.0 and l.y > -1.0:
				break
			await get_tree().physics_frame
			t += 1.0 / 60.0
		for k in [&"sprint", &"move_forward", &"jump", &"spray"]:
			Input.action_release(k)
		prova("acrobata %d: vola %.1f m, poi va a fondo, e non arriva sull'isola (%s)" % [prova_n + 1, lungo, qui()], GameState.is_dying)
		_basta_morte()


func _soluzione() -> void:
	await _nuova(&"isola")
	var via := [0]
	GameState.player_died.connect(func(_c): via[0] += 1)
	await cammina(Vector3(-0.5, 0, 0.75), 0.15)
	prova("il disco dall'isola alza la grata", await spara(ReteShow.DISCO, func(): return v.rete.grata_aperta))
	prova("B dall'isola", await spara(Vector3(-12.2, 1.88, -6.0), func(): return v.rete.cassa == "B"))
	prova("lei entra nel bacino", await finche(func(): return v.rete.fase == ReteShow.Fase.ASCOLTA and v.rete.pos.x < -11.0, 14.0))
	prova("il disco la chiude dentro", await spara(ReteShow.DISCO, func(): return not v.rete.grata_aperta))
	await cammina(Vector3(-0.2, 0, 0.9), 0.2)
	prova("salto 4: isola, gommone 3", await salta(ReteShow.ORMEGGI[3], func(q): return q.z < -1.0))
	prova("salto 5: gommone 3, gommone 4", await salta(ReteShow.ORMEGGI[4], func(q): return ReteShow._pianta(q, ReteShow.ORMEGGI[3]) > 0.85 and q.z < -5.5))
	prova("la spina si stacca", v.rete.spina and v.rete.cassa == "")
	prova("salto 6: gommone 4, palco", await salta(Vector3(3.2, 0, -14.0), func(q): return q.z < -10.6))
	await attendi(0.3)
	prova("è sul palco, checkpoint", v.tappa == &"palco" and via[0] == 0)
	print("       lei in vista: %s" % v.in_vista)
	_vista += _somma(v.in_vista)


func _note() -> void:
	await _nuova(&"palco")
	await cammina(Vector3(3.9, 0, -15.5), 0.3)
	await cammina(Vector3(3.9, 0, -18.4), 0.3)
	await cammina(VascaShow.POSTO_NOTE, 0.3)
	prova("lei affiora dal pozzo", await finche(func(): return v.regia.altezza_note == 1, 8.0))
	for c in 3:
		for i: int in CampaneShow.COPPIE[c]:
			var n := [false]
			var f := func(k: int):
				if k == i:
					n[0] = true
			v.campane.suonata.connect(f)
			await spara(Vector3(CampaneShow.X[i], CampaneShow.CIMA - 0.6, CampaneShow.Z), func(): return n[0], 5.0)
			v.campane.suonata.disconnect(f)
			await attendi(0.8)
		prova("coppia %d: lei sale (%d)" % [c + 1, v.regia.altezza_note], v.campane.coppia == c + 1 and v.regia.altezza_note == c + 2)
	await attendi(2.0)
	await spara(Vector3(0, CampaneShow.CIMA - 0.7, CampaneShow.Z), func(): return v.campane.finita, 5.0)
	prova("da qui lei la canta giusta", Regista.visto(&"ultima_nota"))
	prova("il do: la botola si apre", await finche(func(): return v.botola_aperta, 10.0))
	await cammina(Vector3(2.8, 0, -19.4), 0.3)
	await cammina(Vector3(9.9, 0, -19.4), 0.3)
	await cammina(Vector3(10.9, 0, -18.4), 0.3)
	prova("la scala porta in galleria (%s)" % qui(), qui().y < -3.0)
	prova("si percorre la galleria", await cammina(Vector3(10.8, 0, 8.0), 0.4, true, 20.0))
	prova("la foto dal palco si scatta una volta (%d)" % v.regia.foto_fatte, v.regia.foto_fatte == 1)
	await v.esci()
	prova("e all'uscita non si ripete", v.regia.foto_fatte == 1)
	print("       lei in vista: %s" % v.in_vista)
	_vista += _somma(v.in_vista)
	# il numero saltato: dritti al do
	await _nuova(&"palco")
	p.teleport(v.to_global(VascaShow.POSTO_NOTE), 0.0)
	await finche(func(): return v.regia.altezza_note == 1, 10.0)
	v.campane.suona(CampaneShow.DO)
	await finche(func(): return v.botola_aperta, 3.0)
	await attendi(0.2)
	await v.esci()
	prova("chi salta il numero ha la foto lo stesso, una volta", v.regia.foto_fatte == 1)


## Segue una scena: la luce di lei non salta mai e sta sempre in acqua. Ritorna i secondi che dura (o max_s).
func _segui(max_s: float, finita: Callable) -> float:
	var prima := v.to_local(v.luce_di_lei())
	var salti := 0
	var fuori := 0
	var t := 0.0
	while t < max_s and not finita.call():
		await get_tree().physics_frame
		t += 1.0 / 60.0
		var q := v.to_local(v.luce_di_lei())
		# (il giocatore la segue con gli occhi: il conto di quanto la si vede è quello peggiore)
		var o := v.lei._pos + Vector3.UP * 1.5 - (qui() + Vector3.UP * 1.6)
		p.set_look(atan2(-o.x, -o.z), atan2(o.y, Vector2(o.x, o.z).length()))
		if q.distance_to(prima) > 0.35:
			salti += 1
			if salti < 4:
				print("       salto a %.1f s: %s -> %s (%s)" % [t, prima, q, v.regia.scena])
		if not ReteShow.in_acqua(q):
			fuori += 1
		prima = q
	prova("la luce non salta mai (%d) e resta in acqua (%d fuori)" % [salti, fuori], salti == 0 and fuori == 0)
	return t


func _spettacolo() -> void:
	if v:
		v.get_parent().free()
	v = PROVA.crea(self, true, &"tribuna", true)
	p = GameState.player
	await attendi(0.4)
	prova("prima c'è il buio, e il posto è libero", v.regia.scena == "attesa" and v._siediti.enabled)
	await attendi(4.0)
	prova("finché non ti siedi non comincia niente", v.regia.scena == "attesa")
	v._siediti.interacted.emit(p)
	await attendi(0.3)
	prova("ti siedi e lo spettacolo comincia", v.regia.scena == "spettacolo" and v.regia.seduto)
	prova("seduto al posto vuoto (%s)" % qui(), Vector2(p.global_position.x - v.to_global(v.pubblico.vuoto).x, p.global_position.z - v.to_global(v.pubblico.vuoto).z).length() < 0.8)
	prova("il giocatore ha i comandi", p.input_enabled)
	await attendi(0.6)
	prova("la lancia sta giù mentre guarda", LanciaRiposta.via(p) and not p.water_pack.view_model.visible)
	var t := await _segui(100.0, func(): return v.regia.scena == "")
	print("       lei in vista: %s" % v.in_vista)
	_vista += _somma(v.in_vista)
	prova("dura fra 45 e 80 s (%.0f)" % t, t > 45.0 and t < 80.0)
	await attendi(4.0)
	prova("poi lei torna a cullare", v.rete.fase in [ReteShow.Fase.CULLA, ReteShow.Fase.TORNA])
	prova("si scende al bordo dal corridoio", await cammina(Vector3(0.0, 0, 15.0), 0.4, false, 12.0) and absf(qui().y) < 0.1)
	prova("checkpoint del bordo", v.tappa == &"bordo")
	var q := PhysicsShapeQueryParameters3D.new()
	var palla := SphereShape3D.new()
	palla.radius = 0.2
	q.shape = palla
	q.collision_mask = Layers.BARRIERS
	q.transform = Transform3D(Basis(), v.to_global(Vector3(9.95, 1.0, 13.2)))
	prova("sulla banchina delle quinte non si entra dal bordo", not v.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty())
	prova("la porta alle spalle si è chiusa: di là non c'è più niente", v._sipario_porta.visible and v._sipario_porta.collision_layer != 0)


func _argano() -> void:
	await _nuova(&"isola")
	v.tappa = &"bordo"
	v.rete.riparti(&"bordo")
	v.argano.imposta(false)
	v.casse["A"].visible = true
	v._apri_sipario(false)
	for i in range(1, 5):
		v.gommoni[i].intero()
	await cammina(Vector3(0.1, 0, 0.1), 0.15)
	v.argano._uso.interact(p)
	prova("tre secondi e l'argano ha girato", await finche(func(): return v.argano.fatto, 3.6) and v.regia.scena == "argano")
	prova("checkpoint dell'isola", v.tappa == &"isola")
	var t := await _segui(60.0, func(): return v.regia.scena == "")
	prova("la scena dura fra 20 e 45 s (%.0f)" % t, t > 20.0 and t < 45.0)
	await _segui(6.0, func(): return v.rete.fase == ReteShow.Fase.CULLA)
	prova("i gommoni 1 e 2 non ci sono più, il 3 e il 4 sono in culla", v.gommoni[1].scoppiato and v.gommoni[2].scoppiato and v.rete.canotti[3] == ReteShow.Canotto.CULLA and v.rete.canotti[4] == ReteShow.Canotto.CULLA)
	prova("il sipario è aperto", v._barriera_sipario.disabled)
	await attendi(8.0)
	prova("sull'isola non ti tocca", not GameState.is_dying)
	print("       lei in vista: %s" % v.in_vista)
	_vista += _somma(v.in_vista)


func _attacco() -> void:
	await _nuova(&"isola")
	# da solo sul gommone 4 senza musica (posato a mano)
	v.con_spina = false
	v.rete.canotti[4] = ReteShow.Canotto.ORMEGGIO
	v.gommoni[4].metti_subito(ReteShow.ORMEGGI[4])
	await attendi(0.1)
	p.teleport(v.to_global(ReteShow.ORMEGGI[4] + Vector3(0, 0.6, 0)), 0.0)
	prova("lei lo punta", await finche(func(): return v.rete.fase == ReteShow.Fase.ATTACCO, 3.0))
	var t := 0.0
	while t < 12.0 and not GameState.is_dying:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	prova("lo prende dopo l'avviso intero (%.1f s)" % t, GameState.is_dying and t > 5.5 and t < 8.5)
	var chi := get_tree().get_first_node_in_group(&"medusa_che_prende") as Node3D
	prova("la presa è quella di sempre", GameState.last_death_cause == &"medusa" and chi != null and chi.has_method(&"get_eye_position"))
	await attendi(0.8)
	var dir := -p.camera.global_basis.z
	var verso: Vector3 = (Vector3(chi.call(&"get_eye_position")) - p.camera.global_position).normalized() if chi else -dir
	prova("la camera va davanti al suo viso (%.2f)" % dir.dot(verso), dir.dot(verso) > 0.8)
	_basta_morte()


func _tappe() -> void:
	for t in [&"tribuna", &"bordo", &"isola", &"palco"]:
		await _nuova(t)
		var d := v.save_state()
		v.load_state(d)
		await attendi(0.5)
		prova("ripartenza da %s: in piedi (%s), nessun attacco" % [t, qui()], p.is_on_floor() and v.tappa == t and not GameState.is_dying \
				and v.rete.sipario_aperto == (t in [&"isola", &"palco"]))
