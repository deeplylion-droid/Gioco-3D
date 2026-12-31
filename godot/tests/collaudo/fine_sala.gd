extends "res://tests/luce/bilancio.gd"
## Collaudo dal blackout al finale: la sala vera al buio, con tutta la sua logica (scia, pioggia, ordine, acquari, portone, lei), tolte solo
## le altre zone (interni, tecnici, risalita: al renderer software manca la memoria) e disegnate solo le mesh vicine alla vista. La camera è
## quella del giocatore vero, coi suoi effetti.
## Uso: fine_sala.gd <cartella> zona=buia da_sola=1 [le opzioni di bilancio.gd] [fase=prima|lei|dopo|torbido|risolto] [raggio=26]
##   fase: prima (lei non è ancora venuta alla fossa), lei (affacciata), dopo (se n'è andata, acquari attivi), torbido, risolto (verde e
##   portone aperto, senza la torre dietro), occhio (risolto, con la cupola che ti guarda, ferma). poi=9:risolto;26:occhio dalla vista
##   numero 9 (si conta da 0), e poi dalla 26, la fase cambia.

var _raggio := 26.0
var _volte := 0


func _sala_leggera(_al_buio: bool) -> void:
	_raggio = float(o.get("raggio", "26"))
	GameState.save_to_disk = false
	GameState.luci = GameState.Luci.BLACKOUT
	livello = (load(SALA) as PackedScene).instantiate()
	var via: Array[Node] = []
	for x: NodePath in [^"Interni", ^"Risalita", ^"Tecnici"]:
		if livello.has_node(x):
			via.append(livello.get_node(x))
	_stacca(via)
	for n in via:
		n.get_parent().remove_child(n)
		n.free()
	livello.set(&"sala_torre_scena", "")
	get_tree().root.add_child(livello)
	get_tree().current_scene = livello
	await _fotogrammi(20)
	# (senza la torre dietro, arrivando al portone aperto partirebbe la fine della demo di una volta)
	if livello.has_node(^"Gioco/FineDemo"):
		livello.get_node(^"Gioco/FineDemo").free()
	get_tree().paused = false
	p = GameState.player
	for i in 400:
		if p.input_enabled:
			break
		await get_tree().process_frame
	_senza_mano()
	p.stand_eye_height = 1.7
	p.set_physics_process(false)
	p.water_pack.set_equipped(o.get("lancia", "0") == "1", false)
	for t in livello.find_children("*", "Tempesta", true, false):
		(t as Tempesta).automatica = false
	GameState.imposta_luci(GameState.Luci.FLASH)
	await _fotogrammi(10)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	_fase(o.get("fase", "prima"))
	await _fotogrammi(240)
	# (la luce che ogni acqua rimanda sui muri viene da una cattura che qui, col disegno spento, resta quella delle lampade accese: nel gioco
	# al buio è quasi niente)
	for w in livello.find_children("*", "", true, false):
		if &"luce_media" in w:
			w.set(&"luce_media", Color(0, 0, 0))


## Chi tiene un nodo delle zone tolte lo perde prima (se no resta in mano un nodo morto).
func _stacca(via: Array[Node]) -> void:
	var dentro := func(v: Variant) -> bool:
		return v is Node and is_instance_valid(v) and via.any(func(r: Node) -> bool: return r == v or r.is_ancestor_of(v))
	for n: Node in [livello] + livello.find_children("*", "", true, false):
		if n.get_script() == null or via.any(func(r: Node) -> bool: return r == n or r.is_ancestor_of(n)):
			continue
		for q in n.get_property_list():
			if not (int(q["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
				continue
			var v: Variant = n.get(q["name"])
			if dentro.call(v):
				n.set(q["name"], null)
				print("staccato ", n.name, ".", q["name"])


func _fase(f: String) -> void:
	var lei := livello.get_node_or_null(^"Gioco/LeiSbuca")
	var buio := livello.get_node_or_null(^"Gioco/LeiSalaAlBuio")
	var acq := livello.get_node_or_null(^"Gioco/EnigmaAcquari")
	var port := livello.get_node_or_null(^"Gioco/PortoneTorre")
	if buio:
		buio.set(&"abilitata", false)
	if f in ["prima", "lei"]:
		if lei:
			lei.set(&"abilitata", f == "lei")
			lei.set(&"distanza_presa", 0.0)
	else:
		lei.call(&"load_state", {"finita": true})
	match f:
		"torbido":
			var m := acq.get_node(^"AcquarioMisto") as WaterTank
			m.fill = m.max_fill
			m.set_mix(WaterMix.pura(WaterMix.TORBIDA))
			acq.call(&"load_state", {"stato": 1})
		"risolto", "occhio":
			var m := acq.get_node(^"AcquarioMisto") as WaterTank
			m.fill = m.max_fill
			m.set_mix(WaterMix.pura(WaterMix.VERDE))
			acq.call(&"load_state", {"stato": 3})
			port.call(&"load_state", {"aperto": true})
			if f == "occhio":
				var c := livello.get_node(^"Gioco/Campana") as Campana
				c.posa_occhio(Campana.Occhio.TROVA, 1.0)
				c.set_process(false)
				c.set_physics_process(false)
	print("fase ", f, ": acquari comparsi ", acq.get(&"comparsi"), " attivi ", acq.get(&"attivi"), ", lei ", lei.get(&"fase"))


func _vai(v: Array) -> void:
	# (ogni vista passa di qui due volte: prima e dopo l'attesa)
	_volte += 1
	for poi in String(o.get("poi", "")).split(";", false):
		if _volte == int(poi.get_slice(":", 0)) * 2 + 1:
			_fase(poi.get_slice(":", 1))
	super._vai(v)
	# (la testa subito dove guarda, e la camera dritta nella testa: se no la rotazione si conta due volte)
	p.call(&"_update_head", 1.0, true)
	p.camera.transform = Transform3D.IDENTITY
	if livello == null or not o.has("da_sola"):
		return
	var da: Vector3 = p.camera.global_position
	var a: Vector3 = v[1]
	var n := 0
	for g: GeometryInstance3D in livello.find_children("*", "GeometryInstance3D", true, false):
		if p.is_ancestor_of(g):
			continue
		var b := (g.global_transform * g.get_aabb()).grow(_raggio)
		var si := g.is_visible_in_tree() and (b.has_point(da) or b.has_point(a))
		RenderingServer.instance_set_visible(g.get_instance(), si)
		n += int(si)
	print("  vista da ", da.snappedf(0.1), ": ", n, " mesh")
