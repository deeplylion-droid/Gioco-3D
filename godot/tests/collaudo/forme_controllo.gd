extends Node
## Collaudo 0.6.0 (9682c6c7), punto 3: le forme sui colori (FormeColori, Decal), misurate col renderer vero (senza schermo
## le mesh non hanno facce: le forme messe sulle mesh con metti_su_uv non nascono e il controllo di posizionamento non
## le vede). FC:. Modi come scatti_forme.gd: risalita (pozze e cartello), sala (acquari, giocattoli, spia), tecnici
## (sala pompe, scena tecnici.tscn).
## Per ogni forma: dove sta, la misura, gli strati su cui proietta, se si vede con l'opzione accesa;
## - APPOGGIO: un raggio della fisica lungo l'asse di proiezione dentro lo spessore trova una superficie (per quelle
##   sulle mesh, metti_su_uv, la mesh è il genitore e la forma deve stare sulla sua superficie: si guarda che il centro
##   sia dentro la scatola della mesh, a meno di 1 cm);
## - COSA DIPINGE: le mesh visibili degli strati della forma la cui scatola tocca la scatola della forma (oltre al
##   sostegno): giocattoli, acqua, vetro, pulsanti, Polaroid ci finirebbero sopra;
## - COSA COPRE: gli interattivi (Interactable, Polaroid, pulsanti) entro la scatola della forma.
## Poi l'opzione spenta e riaccesa a partita in corso: quante forme visibili ogni volta.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --script res://tests/run.gd --
##   res://tests/collaudo/forme_controllo.gd <risalita|sala|tecnici>

const SALA := "res://scenes/sala_principale.tscn"
const PARTI := ["Sala", "LuciSala", "Gioco/EnigmaAcquari", "Piscina", "Polaroid", "Vasche"]
var radice: Node


func _ready() -> void:
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


static func _globale(n: Node3D, tutta: Node) -> Transform3D:
	var tr := n.transform
	var q := n.get_parent()
	while q and q != tutta:
		if q is Node3D:
			tr = (q as Node3D).transform * tr
		q = q.get_parent()
	if tutta is Node3D:
		tr = (tutta as Node3D).transform * tr
	return tr


func _giocatore(padre: Node) -> Player:
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	padre.add_child(p)
	GameState.player = p
	p.process_mode = Node.PROCESS_MODE_DISABLED
	return p


func _visibili() -> int:
	var n := 0
	for d in get_tree().get_nodes_in_group(FormeColori.GRUPPO):
		if (d as Node3D).is_visible_in_tree():
			n += 1
	return n


func _run() -> void:
	var modo := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "risalita"
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	Grafica.imposta(FormeColori.OPZIONE, true)
	match modo:
		"risalita":
			radice = Node3D.new()
			add_child(radice)
			var ris := (load("res://scenes/risalita/risalita.tscn") as PackedScene).instantiate() as Node3D
			radice.add_child(ris)
			_giocatore(radice)
			ris.set(&"a_richiesta", false)
			await _fisica(10)
			ris.call(&"carica_subito")
			var t0 := Time.get_ticks_msec()
			while not AttesaZone.e_pronta(&"risalita") and Time.get_ticks_msec() - t0 < 900000:
				await get_tree().physics_frame
			await _fisica(60)
		"sala":
			radice = Node3D.new()
			radice.name = "SalaPerForme"
			var tutta := (load(SALA) as PackedScene).instantiate()
			for percorso in PARTI:
				var n := tutta.get_node_or_null(NodePath(percorso)) as Node3D
				if n == null:
					continue
				var tr := _globale(n, tutta)
				var padre: Node3D = radice
				var pezzi: PackedStringArray = String(percorso).split("/")
				for i in pezzi.size() - 1:
					var c := padre.get_node_or_null(NodePath(pezzi[i])) as Node3D
					if c == null:
						c = Node3D.new()
						c.name = pezzi[i]
						padre.add_child(c)
					padre = c
				n.get_parent().remove_child(n)
				n.transform = tr
				padre.add_child(n)
			tutta.free()
			_giocatore(radice)
			get_tree().root.add_child(radice)
			get_tree().current_scene = radice
			await _fisica(60)
			# gli stati con le forme che dipendono dall'enigma: la spia (piscina vuota), il miscuglio deciso
			var sp := radice.get_node_or_null(^"Piscina/SvuotaPiscina") as PiscinaOnde
			if sp and sp.vasca:
				(sp.vasca as WaterTank).fill = 0.0
			var ea := radice.get_node_or_null(^"Gioco/EnigmaAcquari") as EnigmaAcquari
			await _fisica(60 * 4)
			if ea:
				var misto := ea.get_node(^"AcquarioMisto") as WaterTank
				ea.stato = EnigmaAcquari.Stato.TORBIDO
				misto.fill = misto.max_fill
				misto.set_mix(WaterMix.pura(WaterMix.TORBIDA))
				await _fisica(20)
		"tecnici":
			get_tree().change_scene_to_file("res://scenes/tecnici/tecnici.tscn")
			for i in 10:
				await get_tree().process_frame
			get_tree().paused = false
			radice = get_tree().current_scene
			await _fisica(60)
	var forme := get_tree().get_nodes_in_group(FormeColori.GRUPPO)
	print("FC: %s: forme %d, visibili con l'opzione accesa %d" % [modo, forme.size(), _visibili()])
	var sospese := 0
	var dipinte := 0
	var coperte := 0
	var sp3 := (radice as Node).get_viewport().world_3d.direct_space_state if radice is Node3D else get_viewport().world_3d.direct_space_state
	for d0 in forme:
		var d := d0 as Decal
		if d == null:
			continue
		var tr := d.global_transform
		var asse := tr.basis.y.normalized()
		var sc := tr.basis.get_scale()
		var mezzo := d.size.y * 0.5 * sc.y
		var c := tr.origin
		var box := AABB(-d.size * 0.5, d.size)
		var wbox := tr * box
		var appoggio := ""
		var genitore := d.get_parent()
		if (d.cull_mask & FormeColori.STRATO) != 0 and genitore is MeshInstance3D:
			var mb := (genitore as MeshInstance3D).global_transform * (genitore as MeshInstance3D).get_aabb()
			appoggio = "sulla mesh %s (centro %s la sua scatola)" % [genitore.name, "dentro" if mb.grow(0.01).has_point(c) else "FUORI DA"]
			if not mb.grow(0.01).has_point(c):
				sospese += 1
		else:
			var h := sp3.intersect_ray(PhysicsRayQueryParameters3D.create(c + asse * mezzo, c - asse * mezzo, Layers.WORLD))
			if h.is_empty():
				# anche verso i lati: una forma su un bordo stretto
				appoggio = "NIENTE nello spessore (%.0f mm)" % (mezzo * 2000.0)
				sospese += 1
			else:
				appoggio = "%s a %.0f mm dal centro" % [(h.collider as Node).name, c.distance_to(h.position) * 1000.0]
		# mesh visibili negli strati della forma che toccano la sua scatola
		var tocca: Array[String] = []
		for g in radice.find_children("*", "GeometryInstance3D", true, false):
			var gi := g as GeometryInstance3D
			if gi == genitore or not gi.is_visible_in_tree() or (gi.layers & d.cull_mask) == 0:
				continue
			var gb := gi.global_transform * gi.get_aabb()
			if gb.size.length() > 6.0:
				continue  # (muri, pavimenti, la stanza: il sostegno)
			if gb.intersects(wbox):
				tocca.append(String(gi.name))
		var interattivi: Array[String] = []
		for a in radice.find_children("*", "CollisionObject3D", true, false):
			if not (a is Interactable or String(a.name).to_lower().contains("polaroid") or String(a.name).to_lower().contains("pulsante")):
				continue
			for cs in (a as Node).find_children("*", "CollisionShape3D", true, false):
				var csh := cs as CollisionShape3D
				if csh.shape and wbox.intersects((csh.global_transform * csh.shape.get_debug_mesh().get_aabb())):
					interattivi.append(String((a as Node).name))
					break
		if not tocca.is_empty():
			dipinte += 1
		if not interattivi.is_empty():
			coperte += 1
		print("FC: forma %s (%s) in %s, misura %.2f m, spessore %.0f mm, strati %d, visibile %s, in gioco %s; appoggio: %s; dipinge anche: %s; copre: %s" % [
				d.get_meta(&"colore", "?"), (radice as Node).get_path_to(d) if radice.is_ancestor_of(d) else d.get_path(), c.snappedf(0.01), d.size.x, mezzo * 2000.0,
				d.cull_mask, d.is_visible_in_tree(), FormeColori.in_gioco(d), appoggio, tocca if not tocca.is_empty() else "niente",
				interattivi if not interattivi.is_empty() else "niente"])
	print("FC: %s: sospese %d, che dipingono anche altro %d, che coprono interattivi %d" % [modo, sospese, dipinte, coperte])
	# accesa e spenta a partita in corso
	var giri: Array[String] = []
	for v in [false, true, false, true]:
		Grafica.imposta(FormeColori.OPZIONE, v)
		await _fisica(2)
		giri.append("%s: %d visibili" % ["accesa" if v else "spenta", _visibili()])
	print("FC: %s: opzione cambiata a partita in corso: %s" % [modo, giri])
	print("FC: finito")
	get_tree().quit()
