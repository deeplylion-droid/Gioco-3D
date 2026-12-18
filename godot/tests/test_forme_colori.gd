extends Node
## Le forme sui colori (build 0.6.0, «Le finiture»; FormeColori, opzione «Forme sui colori» della scheda Immagine).
## Nella sala vera, con le stanze della Risalita caricate subito (la stanza delle pozze e il cartello):
## 1. l'opzione è spenta all'inizio e nessuna forma si vede;
## 2. accesa, ogni elemento colorato dell'elenco approvato dal coordinatore il 17 dicembre ha la sua forma, del colore
##    giusto: le pozze di fuori (20), il cartello (3), la base dei due acquari alti (2) e il foglio dei bambini (4), i
##    cerchi dei giocattoli (3) e il disegno guida (3), le turbine (3) e lo schema delle pompe (3), il miscuglio e la
##    spia della piscina (2 e 2, secondo l'enigma). Lo stesso colore ha la stessa forma dappertutto (FormeColori.FORME,
##    la texture del suo colore);
## 3. ogni forma poggia su una superficie vera: lungo il suo asse, al centro e verso i quattro lati, c'è una mesh che lei
##    prende (niente di sospeso);
## 4. quelle che dipendono dall'enigma: il miscuglio non ha forma finché non è deciso, la foglia se è verde, il
##    triangolo se è torbido, di nuovo niente nel gorgo; la spia niente da spenta, il sole gialla, la foglia verde;
## 5. spenta e riaccesa a partita in corso: spariscono tutte, e tornano solo quelle che il gioco tiene accese.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_forme_colori.gd

const SCENA := "res://scenes/sala_principale.tscn"

var level: Node
var _passed := 0
var _failed := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	Engine.set_meta(&"precarica_torre_spento", true)
	Engine.set_meta(&"risalita_subito", true)
	Grafica.salva_su_disco = false
	check(Grafica.PREDEFINITI.get(FormeColori.OPZIONE) == false, "l'opzione «Forme sui colori» è spenta all'inizio")
	Grafica.imposta(FormeColori.OPZIONE, false)
	get_tree().change_scene_to_file(SCENA)
	await _aspetta_livello()
	await _secondi(1.0)

	print("1. Spenta: nessuna forma")
	var forme := _forme()
	check(forme.size() > 0, "le forme ci sono nella scena (%d)" % forme.size())
	check(forme.all(func(d: Decal) -> bool: return not d.visible), "con l'opzione spenta nessuna forma si vede")

	print("2. Accesa: ogni elemento colorato ha la sua forma")
	Grafica.imposta(FormeColori.OPZIONE, true)
	forme = _forme()
	_coerenza(forme)
	var ris := level.get_node(^"Risalita")
	var stanza := ris.get(&"pozze") as Node3D
	var cartello := ris.find_child("CartelloPozzeColorate", true, false) as Node3D
	var ea := level.find_child("EnigmaAcquari", true, false) as EnigmaAcquari
	var eg := level.find_child("EnigmaGiocattoli", true, false) as EnigmaGiocattoli
	var sp := level.find_child("SvuotaPiscina", true, false) as PiscinaOnde
	var sala_pompe := level.get_node(^"Tecnici/Ambienti/SalaPompe") as Node3D
	# le pozze di fuori: 20 forme sulla passerella, ognuna del colore della pozza davanti a cui sta
	var pz := _sotto(forme, stanza)
	var giuste := 0
	var cs: Dictionary = stanza.get_script().get_script_constant_map() if stanza else {"N": 5, "PASSO": 1.1}
	var n_p: int = cs.N
	var passo: float = cs.PASSO
	for d in pz:
		var p := stanza.to_local(d.global_position)
		var meglio := ""
		var dist := INF
		for col in n_p:
			for riga in n_p:
				var c := Vector3((col - (n_p - 1) * 0.5) * passo, 0.0, (riga - (n_p - 1) * 0.5) * passo)
				if c.distance_to(Vector3(p.x, 0.0, p.z)) < dist:
					dist = c.distance_to(Vector3(p.x, 0.0, p.z))
					meglio = EnigmaPozze.colore_di(col, riga)
		if meglio == _colore(d):
			giuste += 1
	check(pz.size() == 20 and giuste == 20, "pozze: 20 forme sulla passerella, ognuna del colore della pozza davanti (%d, giuste %d)" % [pz.size(), giuste])
	# il cartello: luna, stella e pesce nei quadratini, da sinistra
	var ca := _sotto(forme, cartello)
	ca.sort_custom(func(a: Decal, b: Decal) -> bool: return cartello.to_local(a.global_position).x < cartello.to_local(b.global_position).x)
	check(ca.map(_colore) == Array(CartelloPozze.QUADRATINI), "cartello: le forme dei quadratini da sinistra %s" % [ca.map(_colore)])
	# gli acquari: la base dei due alti e il foglio dei bambini
	var bg := _figlie(forme, ea.get_node(^"AcquarioGiallo"))
	var bb := _figlie(forme, ea.get_node(^"AcquarioBlu"))
	check(bg.map(_colore) == ["giallo"] and bb.map(_colore) == ["blu"], "acquari: il sole sulla base del giallo, la goccia su quella del blu")
	var fo := _sotto(forme, ea.get_node(^"Disegno/Modello")).map(_colore)
	fo.sort()
	check(fo == ["blu", "giallo", "giallo", "verde"], "acquari: nel foglio i due secchielli gialli, il blu e la vasca verde %s" % [fo])
	check(_sotto(forme, ea.get_node(^"Disegno/Modello")).all(func(d: Decal) -> bool: return d.texture_albedo.resource_path.ends_with("_netta.png")),
		"acquari: nel foglio tutte col bordo bianco pieno (la versione netta)")
	# i giocattoli: al centro di ogni cerchio, del suo colore; e nel disegno guida
	var ok_cerchi := true
	for i in 3:
		var c := eg.cerchio(i)
		var fc := _sotto(forme, c)
		var centro := c.global_position
		ok_cerchi = ok_cerchi and fc.size() == 1 and _colore(fc[0]) == EnigmaGiocattoli.COLORI_NOMI[i] \
			and Vector2(fc[0].global_position.x - centro.x, fc[0].global_position.z - centro.z).length() < 0.02
	check(ok_cerchi, "giocattoli: una forma al centro di ogni cerchio, del suo colore (sole, cuore, goccia)")
	var di := _sotto(forme, eg.disegno()).map(_colore)
	di.sort()
	check(di == ["blu", "giallo", "rosso"], "giocattoli: nel disegno guida una forma per cerchio %s" % [di])
	# le turbine: sul basamento sotto ognuna, del colore della sua tinta
	var ok_turbine := 0
	for k in [1, 2, 3]:
		var tb := sala_pompe.find_child("TURBINA_%d" % k, true, false) as Node3D
		var colore: String = ["giallo", "rosso", "blu"][k - 1]
		for d in _figlie(forme, sala_pompe):
			# (sotto la turbina, larga 1,5 m: tutta la forma, 28 cm, dentro la sua larghezza)
			var dx := absf(sala_pompe.to_local(d.global_position).x - sala_pompe.to_local(tb.global_position).x)
			var sotto := d.global_position.y < tb.global_position.y
			if dx < 0.75 - d.size.x * 0.5 and sotto and _colore(d) == colore:
				ok_turbine += 1
	check(ok_turbine == 3 and _figlie(forme, sala_pompe).size() == 3, "turbine: sotto ogni turbina la forma del suo colore (gialla sole, rossa cuore, blu goccia)")
	# lo schema: da sinistra blu, giallo, rosso, come le pompe disegnate
	var sc := _sotto(forme, sala_pompe.find_child("SCHEMA_pompe", true, false))
	if sc.size() == 3:
		var destra := sc[0].global_basis.x
		sc.sort_custom(func(a: Decal, b: Decal) -> bool: return a.global_position.dot(destra) < b.global_position.dot(destra))
	check(sc.map(_colore) == ["blu", "giallo", "rosso"], "schema delle pompe: da sinistra goccia, sole e cuore %s" % [sc.map(_colore)])
	# il miscuglio e la spia: le due forme di ognuno ci sono
	var mi := _figlie(forme, ea.get_node(^"AcquarioMisto")).map(_colore)
	mi.sort()
	check(mi == ["torbida", "verde"], "miscuglio: la foglia e il triangolo sulla base bassa %s" % [mi])
	var sp_f := _figlie(forme, sp).map(_colore)
	sp_f.sort()
	check(sp_f == ["giallo", "verde"], "spia della piscina: il sole e la foglia accanto al lampeggiante %s" % [sp_f])
	check(forme.size() == 45, "in tutto 45 forme (%d)" % forme.size())
	# tutte quelle sempre accese si vedono
	var fisse := forme.filter(func(d: Decal) -> bool: return FormeColori.in_gioco(d))
	check(fisse.size() == 41 and fisse.all(func(d: Decal) -> bool: return d.visible),
		"accesa, si vedono tutte quelle che non dipendono dall'enigma (%d)" % fisse.size())

	print("3. Ogni forma poggia su una superficie vera")
	var mesh := get_tree().root.find_children("*", "MeshInstance3D", true, false)
	var staccate: Array[String] = []
	for d in forme:
		if not _poggia(d, mesh):
			staccate.append(String(d.get_path()).trim_prefix(String(level.get_path())))
	check(staccate.is_empty(), "ogni forma ha sotto, al centro e verso i lati, una mesh che prende (staccate: %s)" % [staccate])

	print("4. Le forme che dipendono dall'enigma")
	var verde := _figlie(forme, ea.get_node(^"AcquarioMisto")).filter(func(d: Decal) -> bool: return _colore(d) == "verde")[0] as Decal
	var torbida := _figlie(forme, ea.get_node(^"AcquarioMisto")).filter(func(d: Decal) -> bool: return _colore(d) == "torbida")[0] as Decal
	check(not verde.visible and not torbida.visible, "miscuglio non deciso: nessuna forma")
	# (gli acquari che funzionano senza la serranda e la tappa 8, come nelle scene di prova)
	ea.serranda = null
	ea.tappa8 = null
	ea.stato = EnigmaAcquari.Stato.TORBIDO
	await _secondi(0.1)
	check(torbida.visible and not verde.visible, "miscuglio torbido: il triangolo")
	ea.stato = EnigmaAcquari.Stato.GORGO
	await _secondi(0.1)
	check(not torbida.visible and not verde.visible, "nel gorgo: di nuovo niente")
	ea.stato = EnigmaAcquari.Stato.RISOLTO
	await _secondi(0.1)
	check(verde.visible and not torbida.visible, "miscuglio verde: la foglia")
	var sole := _figlie(forme, sp).filter(func(d: Decal) -> bool: return _colore(d) == "giallo")[0] as Decal
	var foglia := _figlie(forme, sp).filter(func(d: Decal) -> bool: return _colore(d) == "verde")[0] as Decal
	check(not sole.visible and not foglia.visible, "spia spenta (piscina piena): nessuna forma")
	sp.attivo = true
	await _secondi(0.1)
	check(sole.visible and not foglia.visible, "spia gialla (piscina vuota, serratura chiusa): il sole")
	eg.risolto_ok = true
	await _secondi(0.1)
	check(foglia.visible and not sole.visible, "spia verde (serratura aperta): la foglia")

	print("5. Spenta e riaccesa a partita in corso")
	Grafica.imposta(FormeColori.OPZIONE, false)
	check(forme.all(func(d: Decal) -> bool: return not d.visible), "spenta: spariscono tutte, anche quelle dell'enigma")
	Grafica.imposta(FormeColori.OPZIONE, true)
	check(forme.all(func(d: Decal) -> bool: return d.visible == FormeColori.in_gioco(d)) and verde.visible and foglia.visible
			and not torbida.visible and not sole.visible,
		"riaccesa: tornano quelle che il gioco tiene accese, e solo quelle")
	Engine.remove_meta(&"risalita_subito")
	_fine()


func _forme() -> Array[Decal]:
	var out: Array[Decal] = []
	for n in get_tree().get_nodes_in_group(FormeColori.GRUPPO):
		if n is Decal and level.is_ancestor_of(n):
			out.append(n)
	return out


## Stesso colore, stessa forma dappertutto: la forma è quella di FormeColori.FORME e la texture è del suo colore.
func _coerenza(forme: Array[Decal]) -> void:
	var sbagliate: Array[String] = []
	for d in forme:
		var c := _colore(d)
		var t := d.texture_albedo.resource_path if d.texture_albedo else ""
		var giusta: bool = FormeColori.FORME.has(c) and String(d.get_meta(&"forma", "")) == FormeColori.FORME[c] \
			and (t.ends_with("/forma_%s.png" % c) or t.ends_with("/forma_%s_netta.png" % c)) and d.texture_emission == d.texture_albedo
		if not giusta:
			sbagliate.append("%s (%s %s)" % [d.name, c, t])
	check(sbagliate.is_empty(), "stesso colore, stessa forma dappertutto (sbagliate: %s)" % [sbagliate])


func _colore(d: Decal) -> String:
	return String(d.get_meta(&"colore", ""))


func _sotto(forme: Array[Decal], n: Node) -> Array[Decal]:
	var out: Array[Decal] = []
	if n:
		for d in forme:
			if n.is_ancestor_of(d):
				out.append(d)
	return out


func _figlie(forme: Array[Decal], n: Node) -> Array[Decal]:
	var out: Array[Decal] = []
	if n:
		for d in forme:
			if d.get_parent() == n:
				out.append(d)
	return out


## Vero se lungo l'asse della forma (dentro il suo spessore), al centro e a 0,35 della misura verso i quattro lati, c'è
## una faccia di una mesh che la forma prende (strati e cull_mask).
func _poggia(d: Decal, mesh: Array) -> bool:
	var g := d.global_transform
	var y := g.basis.y.normalized()
	var h := d.size.y * 0.5
	for o in [Vector2.ZERO, Vector2(0.35, 0), Vector2(-0.35, 0), Vector2(0, 0.35), Vector2(0, -0.35)]:
		var c: Vector3 = g.origin + g.basis.x.normalized() * o.x * d.size.x + g.basis.z.normalized() * o.y * d.size.z
		var a: Vector3 = c + y * h
		var b: Vector3 = c - y * h
		var trovata := false
		for n in mesh:
			var mi := n as MeshInstance3D
			if mi.mesh == null or (mi.layers & d.cull_mask) == 0:
				continue
			if not (mi.global_transform * mi.get_aabb()).grow(0.01).intersects_segment(a, b):
				continue
			var inv := mi.global_transform.affine_inverse()
			var tm := Posa._triangoli_di(mi.mesh)
			if tm and not tm.intersect_segment(inv * a, inv * b).is_empty():
				trovata = true
				break
		if not trovata:
			return false
	return true


func _aspetta_livello() -> void:
	var t_attesa := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_attesa < 90000:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player) and not GameState.is_dying and get_tree().current_scene:
			break
	await _secondi(0.2)
	level = get_tree().current_scene


func _secondi(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


func check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
		print("  ok   ", what)
	else:
		_failed += 1
		printerr("  FAIL ", what)


func _fine() -> void:
	print("")
	print("RISULTATO: %d controlli ok, %d falliti" % [_passed, _failed])
	Game.esci(1 if _failed > 0 else 0)
