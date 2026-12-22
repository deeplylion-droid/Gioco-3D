extends Node
## Revisione dei difetti (18 dicembre): gli scatti PRIMA (e poi DOPO, dalle stesse camere) dei pezzi staccati più in
## vista trovati da ambienti-2 (docs/tecnico/isole/elenco_2071c189.txt su lavoro/controllo-isole). Col renderer vero, la
## sala a pezzi (parti_sala.gd), non schiariti. IS:.
## Gruppi: a travi del soffitto, b nicchie della camera delle onde, c sedia dello stanzino, d insegne (neon, pesce) e
## altoparlante, e scheggia della cupola, f sportelli del quadro elettrico, g pezzi di RACCORDO_dettagli, h barre degli
## spogliatoi. Il punto dell'elenco è nelle coordinate del modello (per i tecnici in quelle di tecnici.tscn): si porta
## nel mondo con il nodo radice del modello trovato nella zona.
## Per ogni punto: «occhi» (in piedi, 1,6 m sul pavimento, dal lato più libero) e «vicino» (0,5 m), in due luci: prima
## del risveglio (accese) e al buio (BLACKOUT); al buio lo scatto da vicino ha una lampadina di collaudo sulla camera.
## Le camere si salvano in <cartella>/camere_<gruppo>.json; con «dopo» si rileggono e si rifanno uguali.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 960x540 --fixed-fps 60 --script res://tests/run.gd --
##   res://tests/collaudo/isole_scatti.gd <cartella> <gruppo> [prima|dopo]

const PARTI_SALA := preload("res://tests/collaudo/parti_sala.gd")
var cart := ""
var ps
var radice: Node3D
var cam: Camera3D
var lamp: OmniLight3D
var camere: Array = []


func _ready() -> void:
	_run.call_deferred()


## Il nodo radice del modello [param file] (scene_file_path che finisce così), o null.
func _modello(file: String) -> Node3D:
	for n in radice.find_children("*", "Node3D", true, false):
		if String((n as Node).scene_file_path).ends_with(file):
			return n
	return null


func _pav(xz: Vector3, da_y: float) -> float:
	var sp := radice.get_world_3d().direct_space_state
	var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(xz.x, da_y, xz.z), Vector3(xz.x, da_y - 30.0, xz.z), Layers.WORLD))
	return (h.position as Vector3).y if not h.is_empty() else NAN


## Le due camere per il punto [param t]: occhi e vicino, dal lato orizzontale più libero (16 direzioni).
func _camere_auto(nome: String, t: Vector3, vicino_d := 0.5, eye_max := 3.5) -> void:
	var sp := radice.get_world_3d().direct_space_state
	var migliori := []
	for k in 16:
		var d := Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0))
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(t + d * 0.05, t + d * 8.0, Layers.WORLD))
		var libero := 8.0 if h.is_empty() else t.distance_to(h.position)
		migliori.append([libero, d])
	migliori.sort_custom(func(x, y): return x[0] > y[0])
	var fatto := false
	var scelta: Array = migliori[0]
	for m in migliori:
		var d: Vector3 = m[1]
		var dist := minf(eye_max, float(m[0]) - 0.4)
		if dist < 0.8:
			continue
		var base := t + d * dist
		var y := _pav(base, t.y + 1.0)
		if is_nan(y):
			continue
		var occhio := Vector3(base.x, y + 1.6, base.z)
		# (dentro: un soffitto sopra entro 15 m; se no la camera è fuori dall'edificio e guarda il cielo)
		var hs := sp.intersect_ray(PhysicsRayQueryParameters3D.create(occhio, occhio + Vector3.UP * 15.0, Layers.WORLD))
		if hs.is_empty():
			continue
		# (si vede il punto da lì?)
		var h2 := sp.intersect_ray(PhysicsRayQueryParameters3D.create(occhio, t, Layers.WORLD))
		if not h2.is_empty() and (h2.position as Vector3).distance_to(t) > 0.15:
			continue
		camere.append({"nome": nome + "_occhi", "da": occhio, "a": t, "lampada": false})
		fatto = true
		scelta = m
		break
	if not fatto:
		var d0: Vector3 = migliori[0][1]
		camere.append({"nome": nome + "_occhi_da_vicino", "da": t + d0 * minf(1.5, float(migliori[0][0]) * 0.8) + Vector3.UP * 0.3, "a": t, "lampada": false})
	var dv: Vector3 = scelta[1]
	camere.append({"nome": nome + "_vicino", "da": t + dv * minf(vicino_d, float(scelta[0]) * 0.8) + Vector3.UP * 0.12, "a": t, "lampada": true})


func _scatta(c: Dictionary, luce: String) -> void:
	var da: Vector3 = c["da"]
	var a: Vector3 = c["a"]
	cam.global_position = da
	var su := Vector3.UP if absf((a - da).normalized().y) < 0.97 else Vector3.FORWARD
	cam.look_at(a, su)
	cam.make_current()
	lamp.visible = bool(c["lampada"]) and luce == "buio"
	if ps:
		ps.accendi(da, a)
	# (l'esposizione automatica si assesta sulla vista nuova: qualche fotogramma in più)
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cart.path_join("%s_%s.jpg" % [c["nome"], luce]), 0.9)
	print("IS: scatto %s_%s da %s verso %s (%.2f m)" % [c["nome"], luce, da.snappedf(0.01), a.snappedf(0.01), da.distance_to(a)])


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	var gruppo := a[2] if a.size() > 2 else "a"
	var modo := a[3] if a.size() > 3 else "prima"
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	var parti := {"a": ["Sala", "LuciSala"], "d": ["Sala", "LuciSala"], "e": ["Sala", "LuciSala", "Vasche"], "f": ["Sala", "LuciSala", "Tecnici", "Interni"],
			"b": ["Tecnici"], "g": ["Tecnici"], "c": ["Interni"], "h": ["Interni"],
			"xi": ["Interni"], "xe": ["Sala", "LuciSala", "Vasche"], "xd": ["Sala", "LuciSala"], "xs": ["Sala", "LuciSala"], "xb": ["Tecnici"], "xz": ["Interni"], "xa": ["Sala", "LuciSala", "Gioco/EnigmaAcquari"], "xv": ["Sala", "LuciSala", "Gioco/EnigmaAcquari"]}
	var pl: Player = null
	if gruppo == "xt" or gruppo == "xr" or gruppo == "xo" or gruppo == "xp":
		# (la torre e la Risalita da sole, nelle coordinate del mondo: nel gioco stanno sotto la radice della sala senza
		# spostamento)
		ps = null
		radice = Node3D.new()
		radice.name = "SoloTorre" if gruppo == "xt" else "SoloRisalita"
		get_tree().root.add_child(radice)
		var we := WorldEnvironment.new()
		we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
		we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
		radice.add_child(we)
		pl = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
		# (fermo da subito: nella torre da sola cadeva nel vuoto e partiva la scena di morte sopra tutti gli scatti)
		pl.process_mode = Node.PROCESS_MODE_DISABLED
		if gruppo == "xt":
			radice.add_child((load("res://scenes/sala/torre/sala_torre.tscn") as PackedScene).instantiate())
			radice.add_child(pl)
			GameState.player = pl
			for i in 240:
				await get_tree().process_frame
		else:
			var z := (load("res://scenes/risalita/risalita.tscn") as PackedScene).instantiate() as Node3D
			z.set(&"a_richiesta", false)
			radice.add_child(z)
			radice.add_child(pl)
			GameState.player = pl
			for i in 10:
				await get_tree().physics_frame
			z.call(&"carica_subito")
			for i in 6000:
				await get_tree().physics_frame
				if z.get(&"fiume") != null and AttesaZone.e_pronta(&"risalita"):
					break
			# (il corridoio del fiume si finisce col giocatore vicino; per l'oblò del personale, vicino a lui)
			if gruppo == "xp":
				# (l'infermeria si finisce col giocatore dentro)
				var inf := z.get(&"infermeria") as Node3D
				pl.teleport(inf.global_position + Vector3.UP * 0.05)
			else:
				pl.teleport(Vector3(-5.89, -5.4, 60.0) if gruppo == "xr" else Vector3(-34.5, -5.4, 49.5))
			for i in 60 * 8:
				await get_tree().physics_frame
	elif gruppo == "f":
		# (il quadro elettrico del kit sta nella sala dell'inseguimento, messo da SalaInseguimento: la sala da sola)
		ps = null
		radice = Node3D.new()
		radice.name = "SoloInseguimento"
		get_tree().root.add_child(radice)
		var we := WorldEnvironment.new()
		we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
		we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
		radice.add_child(we)
		radice.add_child((load("res://scenes/sala/inseguimento/sala_inseguimento.tscn") as PackedScene).instantiate())
		pl = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
		radice.add_child(pl)
		GameState.player = pl
		for i in 120:
			await get_tree().process_frame
	else:
		ps = PARTI_SALA.new()
		radice = await ps.carica(get_tree(), parti.get(gruppo, ["Sala"]))
		pl = ps.giocatore
		if gruppo == "xa" or gruppo == "xv":
			# (gli acquari compaiono senza la serranda e la tappa 8 della sala intera)
			var ea := radice.get_node_or_null(^"Gioco/EnigmaAcquari")
			if ea:
				ea.set(&"tappa8", null)
				ea.set(&"serranda", null)
				ea.set(&"portone", null)
				for i in 30:
					await get_tree().physics_frame
				print("IS: acquari comparsi %s" % ea.get(&"comparsi"))
				if gruppo == "xv":
					# il miscuglio pieno e verde (risolto), così tutti e tre i vetri hanno l'acqua dietro
					var misto := ea.get_node(^"AcquarioMisto") as WaterTank
					misto.fill = misto.max_fill
					misto.set_mix(WaterMix.pura(WaterMix.VERDE))
					for i in 20:
						await get_tree().physics_frame
					for nn in ["AcquarioGiallo", "AcquarioBlu", "AcquarioMisto"]:
						var wt := ea.get_node(NodePath(nn)) as WaterTank
						print("IS: %s livello %.2f inner %s" % [nn, wt.get_level(), wt.inner_size])
	pl.process_mode = Node.PROCESS_MODE_DISABLED
	pl.visible = false
	var hud := pl.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.02
	radice.add_child(cam)
	lamp = OmniLight3D.new()
	lamp.omni_range = 2.0
	lamp.light_energy = 0.6
	cam.add_child(lamp)
	lamp.position = Vector3(0.1, 0.1, 0)
	for i in 30:
		await get_tree().physics_frame
	var file := cart.path_join("camere_%s.json" % gruppo)
	if modo == "dopo":
		var dati = JSON.parse_string(FileAccess.get_file_as_string(file))
		for c in dati:
			camere.append({"nome": c["nome"], "da": str_to_var(c["da"]), "a": str_to_var(c["a"]), "lampada": c["lampada"]})
	else:
		_prepara(gruppo)
		var out := []
		for c in camere:
			out.append({"nome": c["nome"], "da": var_to_str(c["da"]), "a": var_to_str(c["a"]), "lampada": c["lampada"]})
		var f := FileAccess.open(file, FileAccess.WRITE)
		f.store_string(JSON.stringify(out, " "))
		f.close()
		print("IS: camere salvate in %s (%d)" % [file, camere.size()])
	# (i neon che sfarfallano, come quello dello stanzino, fermi accesi: prima e dopo si confrontano con la stessa luce)
	var fermati := 0
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n is Neon and (n as Neon).modalita == Neon.Modalita.SFARFALLA:
			(n as Neon).modalita = Neon.Modalita.STABILE
			(n as Neon).livello = 1.0
			fermati += 1
	print("IS: neon che sfarfallano fermati accesi: %d" % fermati)
	# (e il fulmine del cielo in tempesta: niente lampi durante gli scatti)
	for n in get_tree().root.find_children("*", "Node", true, false):
		if n is Tempesta:
			(n as Tempesta).automatica = false
			(n as Tempesta).set(&"_impulsi", [])
			print("IS: tempesta %s ferma" % n.name)
	for luce in ["accese", "buio"]:
		GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO if luce == "accese" else GameState.Luci.BLACKOUT)
		for i in 60:
			await get_tree().physics_frame
		for c in camere:
			await _scatta(c, luce)
	print("IS: finito")
	get_tree().quit()


## La superficie dell'acqua sotto [param p] (la vasca che lo contiene), o NAN.
func _acqua_sotto(p: Vector3) -> float:
	for n in radice.find_children("*", "Node3D", true, false):
		if n.has_method(&"get_surface_global_y") and n.has_method(&"catches_point"):
			var y: float = n.call(&"get_surface_global_y")
			if bool(n.call(&"catches_point", Vector3(p.x, y - 0.1, p.z))):
				return y
	return NAN


func _prepara(g: String) -> void:
	match g:
		"xt":
			# torre: gli anelli dei tiranti a 16 lati, il manicotto, i due punti dell'intaglio (camere date, e da 1 m)
			_camere_auto("xt_anelli_tiranti", Vector3(24.24, -1.27, -19.56), 0.5, 3.5)
			_camere_auto("xt_manicotto", Vector3(38.06, 5.10, -15.00), 0.5, 3.5)
			for v in [["intaglio_1", Vector3(26.73, 1.6, -21.42), Vector3(28.17, 0.0, -21.83)], ["intaglio_2", Vector3(37.0, -4.4, -12.3), Vector3(38.07, -6.4, -11.96)]]:
				var da: Vector3 = v[1]
				var a: Vector3 = v[2]
				camere.append({"nome": "xt_%s_occhi" % v[0], "da": da, "a": a, "lampada": false})
				camere.append({"nome": "xt_%s_1m" % v[0], "da": a + (da - a).normalized() * 1.0, "a": a, "lampada": true})
		"xr":
			var t := Vector3(-5.89, -3.9, 62.3)
			_camere_auto("xr_cartello_corridoio_fiume", t, 0.5, 3.0)
			# (dai lati: dal corridoio libero il cartello si vede di taglio) da 1 m in 8 direzioni dove c'è spazio
			var sp := radice.get_world_3d().direct_space_state
			for k in 8:
				var d := Vector3(sin(TAU * k / 8.0), 0.0, cos(TAU * k / 8.0))
				var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(t + d * 0.05, t + d * 1.3, Layers.WORLD))
				if h.is_empty():
					camere.append({"nome": "xr_cartello_1m_dir%d" % k, "da": t + d * 1.0 + Vector3.UP * 0.1, "a": t, "lampada": true})
		"xi":
			# la lampada dei tornelli (interni.gd LAMPADA_TORNELLI, nel nodo Interni) e la sua luce sulla vasca e sui tornelli
			var inn := radice.get_node_or_null(^"Interni") as Node3D
			var tr := inn.global_transform if inn else Transform3D.IDENTITY
			var t := tr * Vector3(9.7, 2.54, -13.4)
			var giu := tr * Vector3(9.7, 0.0, -13.4)
			_camere_auto("xi_lampada_tornelli", t, 0.7, 3.5)
			var sp := radice.get_world_3d().direct_space_state
			for k in 8:
				var d := Vector3(sin(TAU * k / 8.0), 0.0, cos(TAU * k / 8.0))
				var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(giu + Vector3.UP * 1.6, giu + Vector3.UP * 1.6 + d * 6.0, Layers.WORLD))
				var l := 6.0 if h.is_empty() else giu.distance_to(Vector3(h.position.x, giu.y, h.position.z))
				if l > 3.0:
					var da := giu + d * minf(4.0, l - 0.4) + Vector3.UP * 1.6
					camere.append({"nome": "xi_luce_vasca_tornelli_%d" % k, "da": da, "a": giu + Vector3.UP * 0.4, "lampada": false})
			# di fianco alla cima, sotto il soffitto: la cassa attaccata all'ordinata
			for sgn in [1.0, -1.0]:
				camere.append({"nome": "xi_lampada_attacco_%s" % ("a" if sgn > 0 else "b"), "da": t + tr.basis.x.normalized() * 0.8 * sgn + Vector3.DOWN * 0.15, "a": t, "lampada": true})
		"xe":
			# i cocci della cupola dall'acqua della vasca d'arrivo (gli occhi a 25 cm sull'acqua, verso la vasca)
			var m := _modello("sala_architettura.glb")
			var tr := m.global_transform if m else Transform3D.IDENTITY
			var t := tr * Vector3(-12.463, 0.003, -2.797)
			var n := 0
			for k in 16:
				var d := Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0))
				for dist in [1.5, 2.5, 3.5]:
					var p: Vector3 = t + d * float(dist)
					var y := _acqua_sotto(p)
					if is_nan(y):
						continue
					camere.append({"nome": "xe_cocci_dall_acqua_%d" % n, "da": Vector3(p.x, y + 0.25, p.z), "a": t, "lampada": false})
					# (in piedi nell'acqua bassa: la testa fuori)
					camere.append({"nome": "xe_cocci_dall_acqua_alto_%d" % n, "da": Vector3(p.x, y + 0.8, p.z), "a": t, "lampada": false})
					n += 1
					break
				if n >= 4:
					break
			print("IS: cocci dall'acqua: %d camere" % n)
		"xb":
			# il condotto delle nicchie della camera delle onde dalla stanza, attraverso la grata (le sbarre a z -5,1 nel
			# modello, il pannello «oltre» a -6,3, la bocca della nicchia a -2,35): gli occhi a 1,6 m sopra quello che
			# c'è sotto (pavimento o fondo), davanti alla bocca, dritti e di lato
			var m := radice.get_node_or_null(^"Tecnici") as Node3D
			var tr := m.global_transform if m else Transform3D.IDENTITY
			for k in 3:
				var x0 := 6.0 + 4.0 * k
				var pan: Vector3 = tr * Vector3(x0, -0.15, -6.3)
				var grata: Vector3 = tr * Vector3(x0, -0.15, -5.1)
				for v in [["dritta_1m", 0.0, -1.3], ["dritta_3m", 0.0, 0.7], ["lato_a", 1.3, -0.8], ["lato_b", -1.3, -0.8]]:
					var b: Vector3 = tr * Vector3(x0 + float(v[1]), 3.0, float(v[2]))
					var y := _pav(b, b.y)
					var occhio := Vector3(b.x, (b.y - 3.0 if is_nan(y) else y) + 1.6, b.z)
					print("IS: nicchia %d %s: sotto %s, occhi %s" % [k + 1, v[0], y, occhio.snappedf(0.01)])
					camere.append({"nome": "xb_nicchia_%d_%s_pannello" % [k + 1, v[0]], "da": occhio, "a": pan, "lampada": false})
					camere.append({"nome": "xb_nicchia_%d_%s_grata" % [k + 1, v[0]], "da": occhio, "a": grata, "lampada": false})
		"xo":
			# l'oblò del personale della Risalita (vetro a x -36,19, flangia a -35,99, guarda verso +x): di sbieco da vicino
			# e dagli occhi, per vedere se passa luce dalla fessura fra la piastra e il muro (luci vere)
			var t := Vector3(-36.0, -3.9, 49.6)
			for v in [["sbieco_a_1m", Vector3(0.75, 0.0, 0.65)], ["sbieco_b_1m", Vector3(0.75, 0.0, -0.65)], ["radente_a", Vector3(0.25, 0.1, 1.1)],
					["radente_b", Vector3(0.25, 0.1, -1.1)], ["occhi_2m", Vector3(1.9, 0.3, 0.6)]]:
				camere.append({"nome": "xo_oblo_personale_%s" % v[0], "da": t + (v[1] as Vector3), "a": t, "lampada": false})
		"xz":
			# la rastrelliera dello stanzino (interni.gd, _rastrelliera): il manico dello zaino sul gancio, i due cordini sui
			# ganci e sugli anelli dei salvagenti, da vicino; lo zaino e i salvagenti dagli occhi (nello spazio degli interni)
			var inn := radice.get_node_or_null(^"Interni") as Node3D
			var tr := inn.global_transform if inn else Transform3D.IDENTITY
			for v in [["gancio_zaino", Vector3(14.728, 1.333, -8.157)], ["gancio_salvagente_1", Vector3(14.723, 1.333, -7.750)],
					["gancio_salvagente_2", Vector3(14.723, 1.333, -9.082)]]:
				var t: Vector3 = tr * (v[1] as Vector3)
				var fuori: Vector3 = tr.basis * Vector3(-1, 0, 0)
				var lato: Vector3 = tr.basis * Vector3(0, 0, 1)
				camere.append({"nome": "xz_%s_davanti" % v[0], "da": t + fuori * 0.4 + Vector3.UP * 0.05, "a": t, "lampada": true})
				camere.append({"nome": "xz_%s_sbieco_a" % v[0], "da": t + fuori * 0.3 + lato * 0.3 + Vector3.UP * 0.08, "a": t, "lampada": true})
				camere.append({"nome": "xz_%s_sbieco_b" % v[0], "da": t + fuori * 0.3 - lato * 0.3 + Vector3.UP * 0.08, "a": t, "lampada": true})
				if String(v[0]).begins_with("gancio_salvagente"):
					# il cordino intorno al tubo, in cima all'anello (15 cm sotto il gancio, più il filo)
					var c: Vector3 = t + Vector3.DOWN * 0.19
					camere.append({"nome": "xz_%s_cordino_anello" % v[0], "da": c + fuori * 0.35 + Vector3.DOWN * 0.05, "a": c, "lampada": true})
					camere.append({"nome": "xz_%s_anello_intero" % v[0], "da": c + Vector3.DOWN * 0.3 + fuori * 0.9, "a": c + Vector3.DOWN * 0.3, "lampada": true})
			var zt: Vector3 = tr * Vector3(14.728, 1.0, -8.157)
			_camere_auto("xz_zaino_e_rastrelliera", zt, 0.8, 3.0)
			var fuori2: Vector3 = tr.basis * Vector3(-1, 0, 0)
			var hz := radice.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(zt + fuori2 * 2.2 + Vector3.UP, zt + fuori2 * 2.2 + Vector3.DOWN * 3.0, Layers.WORLD))
			var yz: float = (hz.position as Vector3).y if not hz.is_empty() else zt.y - 1.0
			camere.append({"nome": "xz_rastrelliera_occhi_davanti", "da": Vector3((zt + fuori2 * 2.2).x, yz + 1.6, (zt + fuori2 * 2.2).z), "a": zt, "lampada": false})
		"xa":
			# i tre vetri degli acquari: da vicino e dagli occhi (il blu deve avere calcare e riflessi come il giallo)
			var ea := radice.get_node_or_null(^"Gioco/EnigmaAcquari") as Node3D
			if ea:
				for nome in ["AcquarioGiallo", "AcquarioBlu", "AcquarioMisto"]:
					var t := ea.get_node(NodePath(nome)) as Node3D
					var b := AABB()
					var primo := true
					for mi in t.find_children("*", "MeshInstance3D", true, false):
						var bb := (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
						b = bb if primo else b.merge(bb)
						primo = false
					var c := b.get_center()
					print("IS: %s: box %s %s" % [nome, b.position.snappedf(0.01), b.size.snappedf(0.01)])
					_camere_auto("xa_" + nome, c, 0.9, 3.5)
		"xv":
			# i tre vetri con l'acqua dietro, dagli occhi del giocatore: a 0,6, 2,4 e 6,5 m dal vetro, di sbieco
			var ea := radice.get_node_or_null(^"Gioco/EnigmaAcquari") as Node3D
			if ea:
				for nome in ["AcquarioGiallo", "AcquarioBlu", "AcquarioMisto"]:
					var t := ea.get_node(NodePath(nome)) as WaterTank
					var c: Vector3 = t.global_position + Vector3.UP * minf(t.inner_size.y * 0.45, t.get_level() * 0.6)
					var r: float = t.inner_size.x * 0.5
					for dd in [["vicino", 0.6, 0.15], ["occhi", 2.4, 0.25], ["lontano", 6.5, 0.45]]:
						var dir := Vector3(float(dd[2]), 0.0, 1.0)
						if dd[0] == "lontano" and nome == "AcquarioGiallo":
							dir.x = -dir.x
						dir = dir.normalized()
						var piedi: Vector3 = Vector3(c.x, 0.0, c.z) + dir * (r + float(dd[1]))
						var y := _pav(piedi, 1.0)
						if is_nan(y):
							y = 0.0
						camere.append({"nome": "xv_%s_%s" % [nome, dd[0]], "da": Vector3(piedi.x, y + 1.6, piedi.z), "a": c, "lampada": false})
		"xp":
			# il pulsante del parco nell'infermeria
			var pp := radice.find_child("PulsanteParco", true, false) as Node3D
			if pp:
				print("IS: PulsanteParco %s" % pp.global_position.snappedf(0.01))
				_camere_auto("xp_pulsante_parco", pp.global_position, 0.5, 2.5)
			else:
				print("IS: PulsanteParco non trovato")
		"xs":
			# la stella intera dagli occhi, in piedi sul pavimento dell'area bimbi: dritta e di sbieco
			var m := _modello("sala_architettura.glb")
			var tr := m.global_transform if m else Transform3D.IDENTITY
			var t: Vector3 = tr * Vector3(-12.5, 7.0, -23.88)
			var nrm: Vector3 = tr.basis * Vector3(0, 0, 1)
			var lato := nrm.cross(Vector3.UP).normalized()
			for v in [["dritta", nrm * 9.0], ["sbieco_a", nrm * 7.0 + lato * 6.0], ["sbieco_b", nrm * 7.0 - lato * 6.0]]:
				var b: Vector3 = t + (v[1] as Vector3)
				var y := _pav(b, 3.0)
				camere.append({"nome": "xs_stella_occhi_%s" % v[0], "da": Vector3(b.x, (0.0 if is_nan(y) else y) + 1.6, b.z), "a": t, "lampada": false})
				print("IS: stella dagli occhi %s: pavimento %s" % [v[0], y])
		"xd":
			# la stella al neon sopra l'area bimbi (centro e raggi sui distanziali), di sbieco da vicino dai due lati
			var m := _modello("sala_architettura.glb")
			var tr := m.global_transform if m else Transform3D.IDENTITY
			for v in [["stella_centro", Vector3(-12.5, 7.0, -23.88)], ["stella_raggio_est", Vector3(-11.425, 7.0, -23.88)], ["stella_raggio_su", Vector3(-12.5, 8.075, -23.88)]]:
				var t: Vector3 = tr * (v[1] as Vector3)
				var nrm: Vector3 = tr.basis * Vector3(0, 0, 1)
				var lato := nrm.cross(Vector3.UP).normalized()
				camere.append({"nome": "xd_%s_vicino" % v[0], "da": t + nrm * 0.6, "a": t, "lampada": true})
				for sgn in [1.0, -1.0]:
					camere.append({"nome": "xd_%s_sbieco_%s" % [v[0], "a" if sgn > 0 else "b"], "da": t + nrm * 0.25 + lato * sgn * 0.7, "a": t, "lampada": true})
		"a":
			var m := _modello("sala_architettura.glb")
			var tr := m.global_transform if m else Transform3D.IDENTITY
			# le due travi lunghe 43,4 m a x ±18,8, quota 10,5, da z -23,7 a 19,7: dal pavimento della sala guardando su
			for v in [["trave_ovest_da_centro", Vector3(-10.0, 0.0, -2.0), Vector3(-18.8, 10.512, -2.0)],
					["trave_est_da_centro", Vector3(10.0, 0.0, 8.0), Vector3(18.8, 10.512, 8.0)],
					["trave_ovest_da_sud", Vector3(-4.0, 0.0, -18.0), Vector3(-18.8, 10.512, -14.0)]]:
				var t: Vector3 = tr * (v[2] as Vector3)
				var b: Vector3 = tr * (v[1] as Vector3)
				var y := _pav(b, 6.0)
				camere.append({"nome": "a_%s_occhi" % v[0], "da": Vector3(b.x, (0.0 if is_nan(y) else y) + 1.6, b.z), "a": t, "lampada": false})
			# lo zoom dove finiscono (contro i muri nord e sud)
			for v in [["trave_ovest_capo_nord", Vector3(-18.8, 10.512, -23.7), Vector3(1.4, -0.7, 1.4)],
					["trave_ovest_capo_sud", Vector3(-18.8, 10.512, 19.7), Vector3(1.4, -0.7, -1.4)],
					["trave_est_capo_nord", Vector3(18.8, 10.512, -23.7), Vector3(-1.4, -0.7, 1.4)],
					["trave_est_capo_sud", Vector3(18.8, 10.512, 19.7), Vector3(-1.4, -0.7, -1.4)]]:
				var t: Vector3 = tr * (v[1] as Vector3)
				camere.append({"nome": "a_%s_zoom" % v[0], "da": t + tr.basis * (v[2] as Vector3), "a": t, "lampada": true})
		"d":
			var m := _modello("sala_architettura.glb")
			var tr := m.global_transform if m else Transform3D.IDENTITY
			# (sul muro: dagli occhi da 11 m nella sala, e da vicino di sbieco dai due lati, a 25 cm dal muro, per vedere
			# il distacco; il muro nord è a z -23,95, normale +z; l'altoparlante sul muro sud, normale -z)
			for v in [["neon_1", Vector3(-13.154, 7.853, -23.93), Vector3(0, 0, 1)], ["neon_2", Vector3(-13.353, 6.346, -23.93), Vector3(0, 0, 1)],
					["pesce_insegna", Vector3(-3.396, 7.4, -23.95), Vector3(0, 0, 1)], ["pesce_pezzo", Vector3(-0.04, 9.32, -23.95), Vector3(0, 0, 1)],
					["altoparlante", Vector3(-9.0, 3.191, 19.656), Vector3(0, 0, -1)]]:
				var t: Vector3 = tr * (v[1] as Vector3)
				var nrm: Vector3 = tr.basis * (v[2] as Vector3)
				var lato := nrm.cross(Vector3.UP).normalized()
				var b := t + nrm * 11.0
				var y := _pav(b, t.y)
				camere.append({"nome": "d_%s_occhi" % v[0], "da": Vector3(b.x, (0.0 if is_nan(y) else y) + 1.6, b.z), "a": t, "lampada": false})
				camere.append({"nome": "d_%s_vicino" % v[0], "da": t + nrm * 0.6 + Vector3.UP * 0.1, "a": t, "lampada": true})
				for sgn in [1.0, -1.0]:
					camere.append({"nome": "d_%s_sbieco_%s" % [v[0], "a" if sgn > 0 else "b"], "da": t + nrm * 0.25 + lato * sgn * 0.7, "a": t, "lampada": true})
		"e":
			var m := _modello("sala_architettura.glb")
			var tr := m.global_transform if m else Transform3D.IDENTITY
			var t := tr * Vector3(-12.463, 0.003, -2.797)
			_camere_auto("e_scheggia_cupola", t, 0.4, 2.5)
			# (dal bordo, dove sta il giocatore: la vasca è dalla parte di +z, il bordo verso -z)
			for v in [["bordo_davanti", Vector3(0.0, 0.0, -2.2)], ["bordo_lato", Vector3(1.8, 0.0, -1.6)]]:
				var b: Vector3 = t + tr.basis * (v[1] as Vector3)
				var y := _pav(b, t.y + 1.0)
				camere.append({"nome": "e_scheggia_cupola_occhi_%s" % v[0], "da": Vector3(b.x, (t.y if is_nan(y) else y) + 1.6, b.z), "a": t, "lampada": false})
		"b", "g":
			var m := _modello("tecnici.tscn")
			if m == null:
				m = radice.get_node_or_null(^"Tecnici") as Node3D
			var tr := m.global_transform if m else Transform3D.IDENTITY
			var punti: Array = [["nicchia_1_pannello", Vector3(6.0, -0.15, -6.3)], ["nicchia_2_pannello", Vector3(10.0, -0.15, -6.3)],
					["nicchia_3_pannello", Vector3(14.0, -0.15, -6.3)], ["nicchia_1_cubetto", Vector3(7.0, 3.6, -4.95)],
					["nicchia_2_cubetto", Vector3(11.0, 3.6, -4.95)], ["nicchia_3_cubetto", Vector3(15.0, 3.6, -4.95)]] if g == "b" else \
					[["raccordo_8m", Vector3(47.377, 6.39, -8.98)], ["raccordo_0_8m", Vector3(45.45, 9.96, 4.84)]]
			print("IS: tecnici %s, trasformazione %s" % [m.name if m else "-", tr])
			for v in punti:
				_camere_auto(g + "_" + String(v[0]), tr * (v[1] as Vector3), 0.6, 3.5)
		"c":
			var m := _modello("stanzino.gltf")
			var tr := m.global_transform if m else Transform3D.IDENTITY
			for v in [["sedia_pezzo_1", Vector3(12.4, 0.35, -7.05)], ["sedia_pezzo_2", Vector3(12.4, 0.093, -7.408)]]:
				_camere_auto("c_" + String(v[0]), tr * (v[1] as Vector3), 0.45, 2.5)
		"h":
			var m := _modello("spogliatoi.gltf")
			var tr := m.global_transform if m else Transform3D.IDENTITY
			_camere_auto("h_barra", tr * Vector3(8.66, 0.95, -13.4), 0.45, 2.5)
		"f":
			# il quadro elettrico del kit (det_quadro_elettrico) messo nella sala dell'inseguimento: il centro della sua mesh
			var k := 0
			for n in radice.find_children("*", "GeometryInstance3D", true, false):
				if not String(n.name).to_lower().contains("quadro"):
					continue
				var b := (n as GeometryInstance3D).global_transform * (n as GeometryInstance3D).get_aabb()
				print("IS: quadro elettrico %d: %s, aabb %s %s" % [k, (n as Node).get_path(), b.position.snappedf(0.01), b.size.snappedf(0.01)])
				_camere_auto("f_quadro_%d" % k, b.get_center(), 0.6, 3.0)
				var t := b.get_center()
				# di sbieco ai due lati, per gli sportelli staccati di 3-4 cm: la normale è l'asse sottile della scatola, dal
				# lato libero (raggio dal centro), e di fianco lungo il muro
				var sp := radice.get_world_3d().direct_space_state
				var nrm := Vector3(1, 0, 0) if b.size.x < b.size.z else Vector3(0, 0, 1)
				var h1 := sp.intersect_ray(PhysicsRayQueryParameters3D.create(t, t + nrm * 1.5, Layers.WORLD))
				var h2 := sp.intersect_ray(PhysicsRayQueryParameters3D.create(t, t - nrm * 1.5, Layers.WORLD))
				var l1 := 1.5 if h1.is_empty() else t.distance_to(h1.position)
				var l2 := 1.5 if h2.is_empty() else t.distance_to(h2.position)
				if l2 > l1:
					nrm = -nrm
				var lato := nrm.cross(Vector3.UP).normalized()
				for sgn in [1.0, -1.0]:
					camere.append({"nome": "f_quadro_%d_sbieco_%s" % [k, "a" if sgn > 0 else "b"], "da": t + nrm * 0.3 + lato * sgn * 0.7 + Vector3.UP * 0.1, "a": t, "lampada": true})
				k += 1
