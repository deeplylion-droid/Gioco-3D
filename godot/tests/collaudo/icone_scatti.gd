extends Node
## Collaudo 0.6.0 (9682c6c7), punto 1: il mirino e le otto icone d'azione col tasto, ognuna sul suo oggetto vero, dagli
## occhi del giocatore, non schiarite, con la tastiera e col joypad (Tasti.nota con un evento finto). IC:.
## Zone (una per processo, la sala intera su llvmpipe non ci sta):
##   interni: lo zaino-pompa (prendere) e le cose da raccogliere (prendere); il mirino a puntino su una parete;
##   tecnici: la porta col maniglione (aprire), il lettore della tessera con la keycard (tessera) e senza (manca_tessera);
##   risalita: la ciambella del fiume (salire), il cassetto dello schedario (aprire), le tre rotelle della cassaforte,
##             il negatoscopio con la radiografia (appoggiare);
##   tunnel: il portello del sottomarino (chiudere).
## Per ogni oggetto: il giocatore a 1,1-1,6 m dal lato libero, guarda l'oggetto; si aspetta il disegno nell'HUD e si
## scatta (intero, e un ritaglio 2x intorno al mirino e al disegno). Stampa il disegno e la lettera del tasto.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 1280x720 (o 1920x1080) --fixed-fps 60 --script res://tests/run.gd --
##   res://tests/collaudo/icone_scatti.gd <cartella> <interni|tecnici|risalita|tunnel>

const PARTI_SALA := preload("res://tests/collaudo/parti_sala.gd")
var cart := ""
var ps
var radice: Node3D
var pl: Player
var hud: Node
var esiti: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _joy(si: bool) -> void:
	var e: InputEvent
	if si:
		e = InputEventJoypadButton.new()
		(e as InputEventJoypadButton).button_index = JOY_BUTTON_X
	else:
		e = InputEventKey.new()
		(e as InputEventKey).keycode = KEY_E
	Tasti.nota(e)


func _centro(n: Node3D) -> Vector3:
	for c in n.find_children("*", "CollisionShape3D", true, false):
		return (c as Node3D).global_position
	return n.global_position


## Mette il giocatore davanti a [param bersaglio] e aspetta che l'HUD mostri un disegno; vero se c'è.
func _davanti(bersaglio: Node3D, quota_occhi := 1.6, fronte := Vector3.ZERO) -> bool:
	var t := _centro(bersaglio)
	_guardato = t
	if ps:
		ps.accendi(t + Vector3.UP, t)
	var sp := pl.get_world_3d().direct_space_state
	var dirs := []
	for k in 16:
		var d := Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0))
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(t + d * 0.1, t + d * 3.0, Layers.WORLD))
		dirs.append([3.0 if h.is_empty() else t.distance_to(h.position), d])
	dirs.sort_custom(func(x, y): return x[0] > y[0])
	if fronte != Vector3.ZERO:
		# (davanti all'oggetto, come ci sta il giocatore: la direzione in cui guarda la sua faccia)
		dirs.push_front([3.0, Vector3(fronte.x, 0.0, fronte.z).normalized()])
	for dd in dirs.slice(0, 6):
		for dist in [1.2, 0.9, 1.6]:
			if float(dd[0]) < dist + 0.3:
				continue
			var base: Vector3 = t + (dd[1] as Vector3) * dist
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(base + Vector3.UP * 1.0, base + Vector3.DOWN * 3.0, Layers.WORLD))
			if h.is_empty():
				continue
			pl.teleport((h.position as Vector3) + Vector3.UP * 0.05)
			await _fisica(3)
			for i in 20:
				pl.look_at_point(t)
				await get_tree().physics_frame
				if String(hud.get(&"disegno_mostrato")) != "":
					return true
	return false


var _guardato := Vector3.ZERO


func _scatta(nome: String) -> void:
	if ps:
		ps.accendi(pl.camera.global_position, _guardato)
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(cart.path_join(nome + ".jpg"), 0.92)
	# il ritaglio intorno al mirino e al disegno (centro in orizzontale, dal 40% al 80% in altezza), 2x
	var w := img.get_width()
	var h := img.get_height()
	var r := img.get_region(Rect2i(int(w * 0.35), int(h * 0.38), int(w * 0.3), int(h * 0.42)))
	r.resize(r.get_width() * 2, r.get_height() * 2, Image.INTERPOLATE_NEAREST)
	r.save_jpg(cart.path_join(nome + "_ritaglio.jpg"), 0.92)
	var riga := "%s: disegno %s, tasto «%s», joypad %s, %dx%d" % [nome, hud.get(&"disegno_mostrato"), hud.call(&"tasto_mostrato"), Tasti.usa_joypad(), w, h]
	esiti.append(riga)
	print("IC: scatto " + riga)


func _oggetto(nome: String, bersaglio: Node3D, atteso: String, fronte := Vector3.ZERO) -> void:
	if bersaglio == null:
		print("IC: DIFETTO? %s: oggetto non trovato" % nome)
		return
	var ok := await _davanti(bersaglio, 1.6, fronte)
	var visto := String(hud.get(&"disegno_mostrato"))
	print("IC: %s (%s): disegno %s (atteso %s)%s" % [nome, bersaglio.get_path(), visto, atteso, "" if ok and visto == atteso else "  <-- DIVERSO"])
	for joy in [false, true]:
		_joy(joy)
		await _fisica(2)
		await _scatta("%s_%s" % [nome, "joypad" if joy else "tastiera"])


func _primo(classe: String, filtro := Callable()) -> Node3D:
	for n in radice.find_children("*", classe, true, false):
		if not filtro.is_valid() or filtro.call(n):
			return n
	return null


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	var zona := a[2] if a.size() > 2 else "interni"
	var parco := zona == "parco"
	if parco:
		zona = "risalita"
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	match zona:
		"interni", "tecnici":
			ps = PARTI_SALA.new()
			ps.raggio = 30.0
			radice = await ps.carica(get_tree(), ["Interni"] if zona == "interni" else ["Tecnici"])
			pl = ps.giocatore
		"risalita", "tunnel":
			radice = Node3D.new()
			radice.name = "SoloRisalita" if zona == "risalita" else "SoloTunnel"
			get_tree().root.add_child(radice)
			var we := WorldEnvironment.new()
			we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
			we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
			radice.add_child(we)
			var z: Node3D
			if zona == "risalita":
				z = (load("res://scenes/risalita/risalita.tscn") as PackedScene).instantiate() as Node3D
				z.set(&"a_richiesta", false)
				radice.add_child(z)
			else:
				var s := SalaSottomarino.new()
				s.name = "SalaSottomarino"
				radice.add_child(s)
				z = s
			pl = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
			radice.add_child(pl)
			GameState.player = pl
			await _fisica(10)
			if zona == "risalita":
				z.call(&"carica_subito")
				for i in 3000:
					await get_tree().process_frame
					if z.get(&"infermeria") != null and z.get(&"fiume") != null and AttesaZone.e_pronta(&"risalita"):
						break
			else:
				await (z as SalaSottomarino).costruisci_a_pezzi()
	GameState.imposta_luci(GameState.Luci.BLACKOUT if zona != "interni" else GameState.Luci.PRIMA_DEL_RISVEGLIO)
	pl.camera.make_current()
	hud = pl.find_child("HUD", true, false)
	if hud == null:
		for n in pl.find_children("*", "", true, false):
			if n.has_method(&"tasto_mostrato"):
				hud = n
	await _fisica(60)
	match zona:
		"interni":
			await _oggetto("prendere_zaino", _primo("Area3D", func(n): return n is PackPickup), "prendere")
			await _oggetto("prendere_oggetto", _primo("Area3D", func(n): return n is Interactable and String(n.get(&"prompt")) == "Raccogli"), "prendere")
			# il mirino a puntino: niente davanti
			pl.teleport(pl.global_position)
			_guardato = pl.global_position + Vector3(0, 1.6, 0) + pl.global_basis.z * -3.0
			pl.look_at_point(_guardato)
			await _fisica(10)
			for joy in [false, true]:
				_joy(joy)
				await _scatta("mirino_puntino_%s" % ("joypad" if joy else "tastiera"))
		"tecnici":
			await _oggetto("aprire_porta", _primo("Area3D", func(n): return n is PortaManiglione), "aprire")
			var lt := _primo("Area3D", func(n): return n is LettoreTessera) as LettoreTessera
			await _oggetto("manca_tessera", lt, "manca_tessera")
			pl.add_item(&"keycard", 1, "Keycard")
			await _oggetto("tessera", lt, "tessera")
		"risalita":
			# (le stanze si finiscono di costruire a pezzi col giocatore vicino: prima all'imbarco del fiume, poi
			# nell'infermeria, qualche secondo)
			var ris := radice.get_child(1) as Node3D
			for n in ris.find_children("Imbarco", "Marker3D", true, false):
				pl.teleport((n as Node3D).global_position + Vector3.UP * 0.05)
			await _fisica(60 * 8)
			print("IC: imbarco: Sali %d" % radice.find_children("Sali", "", true, false).size())
			if not parco:
				await _oggetto("salire_ciambella", _primo("Area3D", func(n): return n is Interactable and String(n.get(&"prompt")) == "Sali"), "salire")
			var inf := ris.get(&"infermeria") as Node3D
			if inf:
				pl.teleport(inf.global_position + Vector3.UP * 0.05)
				await _fisica(60 * 12)
			if parco:
				var pp := radice.find_child("PulsanteParco", true, false) as Node3D
				if pp == null:
					print("IC: DIFETTO? PulsanteParco non trovato")
				else:
					print("IC: PulsanteParco %s base %s" % [pp.global_position.snappedf(0.001), pp.global_basis.z.snappedf(0.001)])
					for mi in pp.find_children("*", "MeshInstance3D", true, false):
						var g := (mi as MeshInstance3D).global_transform
						print("IC:   %s %s aabb %s" % [mi.name, g.origin.snappedf(0.001), (g * (mi as MeshInstance3D).get_aabb()).size.snappedf(0.001)])
					var sp := pl.get_world_3d().direct_space_state
					# (verso il centro dell'infermeria: il pulsante è sul muro, si guarda da dentro la stanza)
					var tgt := pp.global_position
					for mi in pp.find_children("*", "MeshInstance3D", true, false):
						if String(mi.name).begins_with("sala_pulsante_portello_cassetta") or tgt == pp.global_position:
							tgt = ((mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()).get_center()
					var best := Vector3.ZERO
					for cand in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
						var bb: Vector3 = tgt + (cand as Vector3) * 1.2
						var hf := sp.intersect_ray(PhysicsRayQueryParameters3D.create(bb + Vector3.UP * 0.5, bb + Vector3.DOWN * 3.0, Layers.WORLD))
						if hf.is_empty() or (hf.position as Vector3).y > tgt.y or (hf.position as Vector3).y < tgt.y - 2.5:
							continue
						var occ: Vector3 = (hf.position as Vector3) + Vector3.UP * 1.6
						var hc := sp.intersect_ray(PhysicsRayQueryParameters3D.create(occ, occ + Vector3.UP * 4.0, Layers.WORLD))
						if hc.is_empty():
							continue
						var hv := sp.intersect_ray(PhysicsRayQueryParameters3D.create(occ, tgt, Layers.WORLD))
						print("IC: pulsante: verso %s pavimento %.2f soffitto si, vista %s" % [cand, (hf.position as Vector3).y, "libera" if hv.is_empty() else str((hv.position as Vector3).distance_to(tgt)).left(5)])
						if hv.is_empty() or (hv.position as Vector3).distance_to(tgt) < 0.4:
							best = cand
							break
					if best == Vector3.ZERO:
						print("IC: DIFETTO? pulsante: nessun lato libero")
						best = Vector3(0, 0, 1)
					print("IC: pulsante: centro %s, verso la stanza %s" % [tgt.snappedf(0.01), best.snappedf(0.01)])
					for lu in ["accese", "buio"]:
						GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO if lu == "accese" else GameState.Luci.BLACKOUT)
						await _fisica(30)
						for dist in [1.4, 0.7]:
							var base: Vector3 = tgt + best * dist
							var hh := sp.intersect_ray(PhysicsRayQueryParameters3D.create(base + Vector3.UP, base + Vector3.DOWN * 3.0, Layers.WORLD))
							if not hh.is_empty():
								pl.teleport((hh.position as Vector3) + Vector3.UP * 0.05)
							await _fisica(5)
							_guardato = tgt
							for i in 10:
								pl.look_at_point(_guardato)
								await get_tree().physics_frame
							await _scatta("pulsante_parco_%s_%s" % [("occhi" if dist > 1.0 else "vicino"), lu])
				print("IC: finito")
				get_tree().quit()
				return
			print("IC: infermeria: cassetti %d, cassaforte %d, negatoscopio %d" % [radice.find_children("*", "CassettoSchedario", true, false).size(),
					radice.find_children("*", "CassaforteRotelle", true, false).size(), radice.find_children("*", "Negatoscopio", true, false).size()])
			await _oggetto("aprire_cassetto", _primo("Area3D", func(n): return n is CassettoSchedario), "aprire")
			var cas := _primo("Node3D", func(n): return n is CassaforteRotelle)
			if cas:
				for k in 3:
					var r := cas.find_child("Rotella%d" % (k + 1), true, false) as Node3D
					await _oggetto("rotella_%d" % (k + 1), r, ["girare_testa", "girare_corpo", "girare_coda"][k], r.get_parent_node_3d().global_basis.z)
			else:
				print("IC: DIFETTO? cassaforte non trovata")
			pl.add_item(&"radiografia", 1, "Radiografia")
			await _oggetto("appoggiare_radiografia", _primo("Area3D", func(n): return n is Negatoscopio), "appoggiare")
		"tunnel":
			await _oggetto("chiudere_portello", _primo("Area3D", func(n): return n is Interactable and String(n.get(&"prompt")) == "Chiudi"), "chiudere")
	print("IC: riassunto")
	for r in esiti:
		print("IC:   " + r)
	print("IC: finito")
	get_tree().quit()
