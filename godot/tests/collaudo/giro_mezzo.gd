extends "res://tests/test_strada_080.gd"
## Collaudo delle zone di mezzo: la partita vera (gli stessi passi di test_strada_080, col giocatore, i tasti, lo stato, le scene) vista
## dai suoi occhi col renderer vero. Uno scatto ogni tot metri camminati o tot secondi da fermi, ogni tanto anche voltandosi indietro, e uno
## ogni volta che succede qualcosa. Fra uno scatto e l'altro non si disegna; durante lo scatto il gioco e' in pausa.
## La sala grande e gli interni restano in memoria ma non si disegnano (sul renderer software non ci stanno): sono di un'altra squadra.
## Uso: giro_mezzo.gd <cartella> da=<partenza> fa=<pezzi> [passo=2.5] [ogni=4] [dietro=2] [disegni=8] [dal=0] [al=9999] [minuti=48]
##      [preset=alto] [largo=960] [hud=1] [lingua=en] [in=x,y,z] [sala=1]
##   da: un file di tests/strada_080 (dopo_1, dopo_2) o una partenza di F9 (rapide, fiume, pozze, camerini, passerella, vasca_show, deposito)
##   fa: alle_rapide rapide al_fiume corridoio fiume labirinto infermeria pozze artisti camerini teatro vasca ritorno magazzino serranda
##   dal, al: si disegnano solo gli scatti con questi numeri (per dividere un giro in piu' lavori); a «al» si chiude
##      e in piu': approdo sbagliate turno terrazza spiaggia muori (causa=medusa) vicini
##   vicini: alla fine, le cose piccole da vicino, dai punti dove si e' passati (radici=nodi della sala, separati da virgole; largo2=640)
##   mire: le viste scritte in mire_mezzo.txt, dei gruppi mire=<gruppo,gruppo> (con ordine=155 si aspettano tutte le zone)
##   solo=<pezzi>: si disegnano solo gli scatti di quei pezzi (gli altri si giocano e basta)
##   checkpoint: che cosa si vede ripartendo da ogni checkpoint delle zone di mezzo (ordini=70,165)
##   joypad=1: gli inviti si scrivono coi tasti del joypad
##   in: dopo il caricamento il giocatore si mette li'

const PEZZI := {
	"alle_rapide": &"_alle_rapide", "rapide": &"_rapide", "terrazza": &"_terrazza", "spiaggia": &"_spiaggia", "al_fiume": &"_al_fiume", "corridoio": &"_corridoio",
	"fiume": &"_fiume", "approdo": &"_sull_approdo", "labirinto": &"_labirinto", "sbagliate": &"_sbagliate", "infermeria": &"_infermeria", "turno": &"_turno",
	"pozze": &"_pozze", "artisti": &"_alla_porta_degli_artisti", "camerini": &"_camerini", "teatro": &"_teatro_ombre", "vasca": &"_vasca_show",
	"ritorno": &"_ritorno_in_c3", "magazzino": &"_magazzino", "serranda": &"_deposito_e_serranda", "muori": &"_muori", "vicini": &"_vicini", "geometria": &"_geometria", "mire": &"_mire", "checkpoint": &"_checkpoint_guardati",
}
## I rami della sala che non si disegnano.
const NON_DISEGNA := ["Sala", "LuciSala", "Vasca", "Interni", "Piscina", "Vasche", "Polaroid", "Atmosfera", "Mascotte", "Gioco", "CieloSala", "BambiniBalconata", "Scarabocchi"]

var o := {}
var cartella := ""
var acceso := false
var _k := 0
var _fatti := 0
var _occupato := false
var _ultimo := Vector3.INF
var _t := 0.0
var _orologio := 0.0
var _tappa := "inizio"
var _evento := ""
var _camminati := 0
var _righe := PackedStringArray()
var _tolti := {}
var _inizio := 0
var _finito := false
var _passati: Array[Vector3] = []
var _strada := PackedStringArray()
var _piede := Vector3.INF
var _pezzo := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000000
	_inizio = Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0) if "=" in a else "cartella"] = a.substr(a.find("=") + 1)
	cartella = o.get("cartella", "user://giro_mezzo")
	DirAccess.make_dir_recursive_absolute(cartella)
	if DisplayServer.get_name() != "headless":
		RenderingServer.render_loop_enabled = false
	_giro.call_deferred()


func _giro() -> void:
	seed(int(o.get("seme", "5")))
	Game.pause_on_focus_loss = false
	Game.come_nel_gioco = true
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"precarica_torre_spento", &"prepara_effetti_spento"]:
		Engine.set_meta(m, true)
	if o.get("rapide", "0") == "1":
		Engine.set_meta(&"rapide_subito", true)
	Regista.attivo = true
	Grafica.ripristina_predefiniti()
	Grafica.applica_preset(o.get("preset", "alto"))
	if o.has("largo"):
		get_window().size = Vector2i(int(o["largo"]), int(o["largo"]) * 9 / 16)
	if Grafica.risoluzione_dinamica:
		Grafica.risoluzione_dinamica.process_mode = Node.PROCESS_MODE_DISABLED
	if o.get("lingua", "") != "":
		TranslationServer.set_locale(o["lingua"])
	s = PASSI.new(self, check)
	GameState.checkpoint_reached.connect(func(id: Variant) -> void:
		_nota("checkpoint %s" % String(id).get_file()))
	GameState.player_died.connect(func(causa: Variant) -> void:
		_morti += 1
		_nota("MORTO (%s) in %s" % [causa, p.global_position.snapped(Vector3.ONE * 0.1) if p else "?"]))
	var da: String = o.get("da", "dopo_1")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/strada_080/%s.json" % da)) if da.begins_with("dopo_") else MenuProva.istantanea(da)
	GameState.prepara_ripresa(d)
	get_tree().change_scene_to_file(LEVEL)
	if not await _aspetta_sala():
		_chiudi()
		return
	_pota()
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is VisualInstance3D and level and not _finito:
			_forse_pota.call_deferred(n))
	if o.has("in"):
		var c := String(o["in"]).split_floats(",")
		p.teleport(Vector3(c[0], c[1], c[2]), deg_to_rad(c[3]) if c.size() > 3 else 0.0, 0.0)
		await s.passi(30)
	acceso = true
	for q in String(o.get("fa", "")).split(",", false):
		_nota("== %s" % q)
		_pezzo = q
		_fermo = false
		if not PEZZI.has(q):
			_nota("pezzo sconosciuto: %s" % q)
			break
		var r: Variant = await call(PEZZI[q])
		if p == null or GameState.is_dying or (r is bool and not r) or _finito:
			_nota("il giro si ferma in %s" % q)
			break
	await s.passi(60)
	_chiudi()


## Come nella strada, ma col tempo che ci vuole al renderer software per caricare la sala.
func _aspetta_sala() -> bool:
	var t0 := Time.get_ticks_msec()
	await get_tree().process_frame
	while Time.get_ticks_msec() - t0 < 1200000:
		await get_tree().process_frame
		var c := get_tree().current_scene
		if c and c.scene_file_path == LEVEL and p and p.is_inside_tree() and not GameState.is_restoring() and p.input_enabled:
			break
	level = get_tree().current_scene
	tec = level.get_node_or_null(^"Tecnici") as Node3D if level else null
	ris = level.get_node_or_null(^"Risalita") as Node3D if level else null
	check(p != null and p.input_enabled, "si gioca, in %s (%.0f s di attesa)" % [p.global_position.snapped(Vector3.ONE * 0.01) if p else "?", (Time.get_ticks_msec() - t0) / 1000.0])
	check(await s.finche(func() -> bool: return Dissolvenza.schermo_libero(get_tree()), 20.0), "e si vede: il velo nero si è tolto")
	return not _fermo


## Dalla porta di servizio di C2 giu' per la scala e lungo il corridoio, fino al capannone (partendo dal fiume di F9).
func _corridoio() -> bool:
	p.teleport(_mr("PortaC2") + Vector3(0, 0.05, 0.3), PI, 0.0)
	await s.passi(40)
	return await s.vai("giù per la scala e il corridoio, fino al capannone", [_mr("CimaScalaFiume"), _mr("FondoScalaFiume"), _mr("PortaFiume")])


## In piedi all'approdo del fiume, dove si scende dalla ciambella: da qui si va nel labirinto.
func _sull_approdo() -> bool:
	var casa := ris.get_node(^"Fiume") as Node3D
	p.teleport(casa.to_global(LabirintoCieli.a_piedi()[0] + Vector3(0.6, 0.05, 1.6)), 0.0, 0.0)
	await s.passi(60)
	return true


## In C3, oltre la grata, davanti al magazzino (il ritorno dalla vasca arriva qui).
func _magazzino() -> bool:
	p.add_item(&"keycard", 1, "Keycard")
	p.teleport(Vector3(-15.0, 0.03, 30.0), 0.0, 0.0)
	GameState.capture_snapshot("Tecnici/Logica/Checkpoint/CheckpointMagazzino", 160, Transform3D(Basis.IDENTITY, Vector3(-15.0, 0.03, 29.0)))
	await s.passi(60)
	return true


## In infermeria, presa la tessera: l'agnellino scappa, il quadretto chiama te, ci si siede e ci si rialza.
func _turno() -> bool:
	var inf := ris.get_node(^"Infermeria") as Node3D
	var sala := inf.find_children("*", "SalaAttesa", true, false)[0] as SalaAttesa
	var turno := inf.find_children("*", "TurnoInfermeria", true, false)[0] as TurnoInfermeria
	o["ogni"] = "1.0"
	if not sala.partito:
		await s.trova("davanti alle seggioline", inf.to_global(Vector3(-0.2, 0, -0.9)))
		s.guarda(inf.to_global(Vector3(-1.04, 0.75, 0.9)))
		await s.finche(func() -> bool: return sala.partito and not sala._in_corso, 12.0)
	_nota("l'agnellino e' partito: %s" % sala.partito)
	await s.finche(func() -> bool: return turno.tocca_a_te() and turno.quale == TurnoInfermeria.TU, 15.0)
	s.guarda(inf.to_global(TurnoInfermeria.QUADRETTO))
	await s.passi(90)
	await s.trova("davanti alla sedia vuota", inf.to_global(Vector3(-1.04, 0, 0.35)))
	s.guarda(turno._sedia.global_position)
	await s.passi(60)
	await s.usa(turno._sedia, func() -> bool: return turno.seduto, 4)
	check(turno.seduto, "ci si siede sulla sedia dell'agnellino")
	await s.passi(60 * 12)
	Input.action_press(&"move_forward")
	await s.passi(60)
	Input.action_release(&"move_forward")
	await s.passi(60)
	check(not turno.seduto, "e ci si rialza")
	o["ogni"] = "4"
	return true


## Le quattro strade sbagliate del labirinto, ognuna fino a tornare al suo incrocio.
func _sbagliate() -> bool:
	var casa := ris.get_node(^"Fiume") as Node3D
	for n: String in ["C1", "C2", "D2", "D1", "C1", "C2", "C3", "C4", "B4", "B3", "C3", "C4", "D4", "D5", "D6", "C6", "C5", "D5", "D6", "D7", "D8", "C8", "C7", "D7", "D8", "C8", "C9"]:
		_fermo = false
		if not await s.trova("labirinto, alla cella %s" % n, casa.to_global(LabirintoCieli.centro(n)), 8.0):
			_nota("non si arriva a %s: %s%s" % [n, p.global_position.snapped(Vector3.ONE * 0.1) if p else "morto", s.contro_chi()])
		if p == null:
			return false
	return true


## Si muore qui (causa=medusa...), si guarda la scena e la ripartenza.
func _muori() -> bool:
	o["ogni"] = "0.6"
	GameState.kill_player(StringName(o.get("causa", "medusa")))
	await s.finche(func() -> bool: return p == null, 30.0)
	acceso = false
	while _occupato:
		await get_tree().process_frame
	if not await _aspetta_sala():
		return false
	_pota()
	_ultimo = Vector3.INF
	acceso = true
	o["ogni"] = "2"
	_nota("ripartito in %s, checkpoint %s" % [p.global_position.snapped(Vector3.ONE * 0.1), String(GameState.snapshot.get("checkpoint", ""))])
	await s.passi(60 * 6)
	o["ogni"] = "4"
	return true


## Sulla terrazza delle rapide, a guardare giu' finche' il sole prova a ripartire (circa ogni mezzo minuto).
func _terrazza() -> bool:
	var z := (level.get_node(^"60_rapide_innesto") as InnestoRapide).rapide
	await s.vai("di nuovo sulla terrazza", [z.to_global(Vector3(4.2, 3.6, -5.0))])
	o["ogni"] = "1.2"
	for i in 60 * 42:
		p.look_at_point(z.to_global(Vector3(22.0, 0.0, 6.0)))
		await s.passi(1)
	o["ogni"] = "4"
	return true


## Al bivio delle rapide, la strada sbagliata: la spiaggia.
func _spiaggia() -> bool:
	var z := (level.get_node(^"60_rapide_innesto") as InnestoRapide).rapide
	await s.salta("sulla spiaggia", z, [Vector3(36.5, 0.0, 8.5), Vector3(36.4, -0.6, 12.5), Vector3(35.6, -0.9, 16.0)], 12.0)
	return p != null


## Tutti i triangoli delle zone di mezzo nel mondo, com'e' montato il gioco (con quello che gli script costruiscono): <file>.bin (float32 x 9)
## e <file>.json (nodo, da, quanti, visibile). da=passerella, con rapide=1 anche le rapide. Per isole_zone.py.
func _geometria() -> bool:
	acceso = false
	GameState.snapshot["order"] = int(o.get("ordine", "155"))
	var inn := level.get_node_or_null(^"60_rapide_innesto") as InnestoRapide
	for i in int(o.get("attesa", "6000")):
		await get_tree().process_frame
		var r := ris as RisalitaGioco
		if i > 300 and r.fiume and r.quinte.quinte and r.vasca_show.vasca and r.deposito.stanza and not r.lavori_in_corso() and not r.deposito.lavori_in_corso() \
				and (o.get("rapide", "0") != "1" or (inn and inn.rapide)):
			break
	await s.passi(240)
	var file: String = o.get("file", cartella.path_join("zone"))
	var bin := FileAccess.open(file + ".bin", FileAccess.WRITE)
	var voci := []
	var da := 0
	for radice: String in ["Risalita", "Tecnici/Ambienti", "60_rapide_innesto"]:
		var n := level.get_node_or_null(NodePath(radice))
		if n == null:
			continue
		for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			var mesh: Mesh = null
			var posti: Array = []
			if g is MeshInstance3D:
				mesh = (g as MeshInstance3D).mesh
				posti = [g.global_transform]
			elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
				var mm := (g as MultiMeshInstance3D).multimesh
				mesh = mm.mesh
				var locali: Array = g.get_meta(&"trasformazioni", mm.get_meta(&"trasformazioni", []))
				if locali.size() != mm.instance_count and DisplayServer.get_name() != "headless":
					locali = range(mm.instance_count).map(func(k: int) -> Transform3D: return mm.get_instance_transform(k))
				for q: Transform3D in locali:
					posti.append(g.global_transform * q)
				if posti.is_empty():
					print("GEOMETRIA: MultiMesh saltato ", level.get_path_to(g), " (", mm.instance_count, ")")
			if mesh == null or posti.is_empty():
				continue
			var facce := mesh.get_faces()
			if facce.is_empty():
				continue
			for k in posti.size():
				var w: PackedVector3Array = (posti[k] as Transform3D) * facce
				bin.store_buffer(w.to_byte_array())
				voci.append({"nodo": String(level.get_path_to(g)), "k": k if g is MultiMeshInstance3D else -1, "da": da, "n": w.size() / 3, "vis": g.is_visible_in_tree(),
						"mesh": mesh.resource_path, "ombra": g.cast_shadow, "scheletro": g is MeshInstance3D and (g as MeshInstance3D).skin != null})
				da += w.size() / 3
	bin.close()
	var f := FileAccess.open(file + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(voci))
	f.close()
	print("GEOMETRIA: %d mesh, %d triangoli in %s" % [voci.size(), da, file])
	return true


# --- da vicino ---------------------------------------------------------------------------------------------------------

## Le cose piccole appese o appoggiate sotto le [param radici], dai punti della strada da cui si vedono: la camera sta dove stavano gli
## occhi e stringe il campo sull'oggetto, con una luce in mano. Di quelle tutte uguali se ne guardano tre.
func _vicini() -> bool:
	acceso = false
	while _occupato:
		await get_tree().process_frame
	var cose := []
	var quante := {}
	for r in String(o.get("radici", "Risalita")).split(",", false):
		var radice := level.get_node_or_null(NodePath(r)) as Node3D
		if radice == null:
			_nota("radice che non c'e': %s" % r)
			continue
		var scatole := {}
		var gia := {}
		for m: GeometryInstance3D in radice.find_children("*", "GeometryInstance3D", true, false):
			if not (m is MeshInstance3D or m is MultiMeshInstance3D) or not m.is_visible_in_tree() or _tolti.has(m.get_instance_id()):
				continue
			var b := m.global_transform * m.get_aabb()
			if b.size.length() > 1.9 or b.size.length() < 0.06:
				continue
			var n: Node3D = m
			while n.get_parent() is Node3D and n.get_parent() != radice:
				var su := n.get_parent() as Node3D
				if not scatole.has(su):
					scatole[su] = _scatola(su)
				if (scatole[su] as AABB).size.length() > 1.9:
					break
				n = su
				b = scatole[su]
			if gia.has(n):
				continue
			gia[n] = true
			var chiave := "%s %s" % [(m as MeshInstance3D).mesh.get_rid() if m is MeshInstance3D and (m as MeshInstance3D).mesh else m.name, b.size.snapped(Vector3.ONE * 0.1)]
			quante[chiave] = int(quante.get(chiave, 0)) + 1
			if int(quante[chiave]) > int(o.get("uguali", "3")):
				continue
			cose.append([n, b])
	print("VICINI: %d cose, %d punti della strada" % [cose.size(), _passati.size()])
	var cam := Camera3D.new()
	cam.near = 0.03
	cam.far = 60.0
	add_child(cam)
	var mano := OmniLight3D.new()
	mano.light_color = Color(0.92, 0.96, 1.0)
	mano.light_energy = 1.6
	mano.omni_range = 9.0
	mano.omni_attenuation = 0.9
	mano.set_meta(&"luce_piena", true)
	cam.add_child(mano)
	mano.position = Vector3(0.15, 0.25, 0.0)
	if DisplayServer.get_name() != "headless":
		get_window().size = Vector2i(int(o.get("largo2", "640")), int(o.get("largo2", "640")) * 9 / 16)
	get_tree().paused = true
	var spazio: PhysicsDirectSpaceState3D = (level as Node3D).get_world_3d().direct_space_state
	var k := 0
	var visti := 0
	for c: Array in cose:
		k += 1
		if k < int(o.get("dal2", "0")) or k >= int(o.get("al2", "99999")) or Time.get_ticks_msec() - _inizio > float(o.get("minuti", "48")) * 60000.0:
			continue
		var b: AABB = c[1]
		var centro := b.get_center()
		var meglio := Vector3.INF
		var voto := INF
		for q in _passati:
			var d := q.distance_to(centro)
			if d < 0.55 or d > 6.0 or absf(d - 1.5) >= voto:
				continue
			var verso := (centro - q).normalized()
			var fin := centro - verso * minf(b.size.length() * 0.5 + 0.02, d * 0.6)
			var h: Dictionary = spazio.intersect_ray(PhysicsRayQueryParameters3D.create(q, fin, Layers.WORLD))
			if h.is_empty():
				meglio = q
				voto = absf(d - 1.5)
		var nome := String(level.get_path_to(c[0]))
		if meglio == Vector3.INF:
			_righe.append("VICINO\tnon si vede\t%s\t%s" % [nome, centro.snapped(Vector3.ONE * 0.01)])
			continue
		visti += 1
		var d := meglio.distance_to(centro)
		_righe.append("VICINO\t%03d\t%s\t%s\tgrande %s\tda %.1f m" % [k, nome, centro.snapped(Vector3.ONE * 0.01), b.size.snapped(Vector3.ONE * 0.01), d])
		if DisplayServer.get_name() == "headless":
			continue
		cam.look_at_from_position(meglio, centro, Vector3.UP if absf((centro - meglio).normalized().y) < 0.97 else Vector3.FORWARD)
		cam.fov = clampf(rad_to_deg(2.0 * atan(maxf(b.size.length(), 0.18) * 0.85 / d)), 7.0, 70.0)
		cam.environment = p.camera.environment if p else null
		cam.make_current()
		RenderingServer.render_loop_enabled = true
		for i in int(o.get("disegni2", "4")):
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join("v%03d_%s.jpg" % [k, _pulito(nome.right(46))]), 0.9)
		RenderingServer.render_loop_enabled = false
		_fatti += 1
	get_tree().paused = false
	print("VICINI: %d viste su %d, %.0f s" % [visti, cose.size(), (Time.get_ticks_msec() - _inizio) / 1000.0])
	return true


## La prima cosa che si vede ripartendo: a ogni checkpoint con l'ordine fra i due di ordini=, in piedi dove si riparte.
func _checkpoint_guardati() -> bool:
	acceso = false
	while _occupato:
		await get_tree().process_frame
	var fra := String(o.get("ordini", "70,165")).split_floats(",")
	var tutti: Array = level.find_children("*", "Checkpoint", true, false).filter(func(c: Checkpoint) -> bool: return c.order >= fra[0] and c.order <= fra[1])
	tutti.sort_custom(func(x: Checkpoint, y: Checkpoint) -> bool: return x.order < y.order)
	var via: Array = tutti.map(func(c: Checkpoint) -> Array: return [String(level.get_path_to(c)), c.order, c.get_spawn_transform()])
	print("CHECKPOINT: ", via.map(func(v: Array) -> String: return "%s (%d) %s" % [v[0], v[1], (v[2] as Transform3D).origin.snappedf(0.01)]))
	for v: Array in via:
		var t: Transform3D = v[2]
		p.teleport(t.origin + Vector3.UP * 0.05, atan2(t.basis.z.x, t.basis.z.z), 0.0)
		await s.passi(int(o.get("fermo", "90")))
		if p == null:
			_nota("morto al checkpoint %s" % v[0])
			return false
		_tappa = "cp %d %s" % [v[1], String(v[0]).get_file()]
		_k += 1
		await _scatta(true)
	return true


## Le viste scritte a mano in mire_mezzo.txt: «gruppo ; nome ; occhio x,y,z ; dove x,y,z ; campo ; luce in mano (0-2)», nel mondo. Il giocatore va li'
## (le zone si accendono e si caricano come per lui) e la camera sta all'occhio.
func _mire() -> bool:
	acceso = false
	while _occupato:
		await get_tree().process_frame
	if o.has("ordine"):
		GameState.snapshot["order"] = int(o["ordine"])
		var r := ris as RisalitaGioco
		for i in int(o.get("attesa", "6000")):
			await get_tree().process_frame
			if i > 300 and r.fiume and r.quinte.quinte and r.vasca_show.vasca and r.deposito.stanza and not r.lavori_in_corso() and not r.deposito.lavori_in_corso():
				break
	var cam := Camera3D.new()
	cam.near = 0.03
	cam.far = 120.0
	add_child(cam)
	var mano := OmniLight3D.new()
	mano.light_color = Color(0.92, 0.96, 1.0)
	mano.omni_range = 7.0
	mano.omni_attenuation = 0.9
	mano.set_meta(&"luce_piena", true)
	cam.add_child(mano)
	mano.position = Vector3(0.12, 0.2, 0.0)
	p.get_node(^"HUD").visible = false
	var gruppi := String(o.get("mire", "")).split(",", false)
	for riga in FileAccess.get_file_as_string("res://tests/collaudo/mire_mezzo.txt").split("\n", false):
		var c := riga.split(";")
		if riga.begins_with("#") or c.size() < 4 or not c[0].strip_edges() in gruppi:
			continue
		var q := c[2].split_floats(",")
		var d := c[3].split_floats(",")
		var occhio := Vector3(q[0], q[1], q[2])
		var dove := Vector3(d[0], d[1], d[2])
		p.set_physics_process(true)
		p.teleport(occhio - Vector3(0, 1.6, 0), atan2(occhio.x - dove.x, occhio.z - dove.z), 0.0)
		await s.passi(4)
		p.set_physics_process(false)
		p.global_position = occhio - Vector3(0, 1.6, 0)
		await s.passi(int(o.get("fermo", "50")))
		cam.look_at_from_position(occhio, dove, Vector3.UP if absf((dove - occhio).normalized().y) < 0.97 else Vector3.FORWARD)
		cam.fov = float(c[4]) if c.size() > 4 and c[4].strip_edges() != "" else 60.0
		mano.light_energy = float(c[5]) if c.size() > 5 else 0.0
		mano.visible = mano.light_energy > 0.0
		cam.environment = p.camera.environment
		cam.make_current()
		get_tree().paused = true
		_righe.append("MIRA\t%s\t%s\t%s" % [c[1].strip_edges(), occhio, dove])
		if DisplayServer.get_name() != "headless":
			RenderingServer.render_loop_enabled = true
			await _disegna(_pulito(c[0] + "_" + c[1]))
			RenderingServer.render_loop_enabled = false
		get_tree().paused = false
		print("MIRA %s  %.0f s" % [c[1].strip_edges(), (Time.get_ticks_msec() - _inizio) / 1000.0])
	p.set_physics_process(true)
	return true


static func _scatola(n: Node3D) -> AABB:
	var b := AABB()
	var primo := true
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		if g.is_visible_in_tree() and not g is GPUParticles3D and not g is CPUParticles3D:
			var w := g.global_transform * g.get_aabb()
			b = w if primo else b.merge(w)
			primo = false
	if n is GeometryInstance3D:
		var w := n.global_transform * (n as GeometryInstance3D).get_aabb()
		b = w if primo else b.merge(w)
	return b


func check(c: bool, cosa: String) -> void:
	super.check(c, cosa)
	if not c and p:
		_nota("FALLITO %s" % cosa)
	_tappa = cosa.left(38)
	_evento = "e"


func _nota(cosa: String) -> void:
	print("  · %.1f s: %s" % [_orologio, cosa])
	_righe.append("%.1f\tNOTA\t%s" % [_orologio, cosa])
	_tappa = cosa.left(38)


# --- quello che si disegna ---------------------------------------------------------------------------------------------

func _pota() -> void:
	if o.get("sala", "0") == "1":
		return
	var via := 0
	for r: String in NON_DISEGNA:
		var n := level.get_node_or_null(r)
		if n:
			for v in n.find_children("*", "VisualInstance3D", true, false):
				via += _togli(v)
			if n is VisualInstance3D:
				via += _togli(n)
	for nome in String(o.get("togli", "Tecnici/Ambienti/CameraOnde,Tecnici/Ambienti/SalaPompe,Tecnici/Ambienti/Tunnel,Tecnici/Ambienti/Pozzo")).split(",", false):
		var n := level.get_node_or_null(NodePath(nome))
		if n:
			for v in n.find_children("*", "VisualInstance3D", true, false):
				via += _togli(v)
	print("GIRO: %d pezzi della sala non si disegnano, %.0f s" % [via, (Time.get_ticks_msec() - _inizio) / 1000.0])


func _togli(v: VisualInstance3D) -> int:
	if v is Light3D or _tolti.has(v.get_instance_id()):
		return 0
	_tolti[v.get_instance_id()] = true
	RenderingServer.instance_set_base(v.get_instance(), RID())
	return 1


func _forse_pota(n: Variant) -> void:
	if not is_instance_valid(n) or not (n as Node).is_inside_tree() or o.get("sala", "0") == "1":
		return
	var qui := String(level.get_path_to(n)) if is_instance_valid(level) and level.is_ancestor_of(n) else ""
	if qui.get_slice("/", 0) in NON_DISEGNA:
		_togli(n)


# --- gli scatti --------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if DisplayServer.get_name() != "headless" and not RenderingServer.render_loop_enabled:
		# (chi aspetta un fotogramma disegnato va avanti lo stesso)
		RenderingServer.frame_pre_draw.emit()
		RenderingServer.frame_post_draw.emit()
	if not _occupato:
		# (non piu' di quattro volte il tempo vero: se no chi aspetta un caricamento nei thread finisce la pazienza prima)
		OS.delay_usec(int(float(o.get("freno", "3")) * 1000.0))
	if o.get("joypad", "0") == "1":
		Tasti._joypad = true
	if not acceso or _occupato or _finito:
		return
	_orologio += delta
	_t += delta
	if p == null or not p.is_inside_tree():
		return
	var qui := p.camera.global_position
	var mosso := qui.distance_to(_ultimo) if _ultimo != Vector3.INF else INF
	if _passati.is_empty() or _passati[-1].distance_to(qui) > 0.4:
		_passati.append(qui)
	if _piede.distance_to(p.global_position) > 0.25:
		_piede = p.global_position
		_strada.append("%.1f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%s" % [_orologio, _piede.x, _piede.y, _piede.z, qui.x, qui.y, qui.z, _tappa])
	var ogni := float(o.get("ogni", "4"))
	var passo := float(o.get("passo", "2.5"))
	if (mosso >= passo and _t >= 0.7) or _t >= ogni or (_evento != "" and _t >= 0.7):
		var cammina := mosso >= passo
		_t = 0.0
		_ultimo = qui
		_evento = ""
		_k += 1
		if cammina:
			_camminati += 1
		if _k >= int(o.get("al", "99999")) or Time.get_ticks_msec() - _inizio > float(o.get("minuti", "48")) * 60000.0:
			_nota("basta: scatto %d, %.0f s" % [_k, (Time.get_ticks_msec() - _inizio) / 1000.0])
			_chiudi()
			return
		if _k >= int(o.get("dal", "0")):
			var ogni_quanti := int(o.get("dietro", "2"))
			_scatta(cammina and ogni_quanti > 0 and _camminati % ogni_quanti == 0)


func _scatta(anche_dietro: bool) -> void:
	_occupato = true
	var nome := "%03d_%s" % [_k, _pulito(_tappa)]
	var riga := "%.1f\t%s\t%s" % [_orologio, nome, _stato()]
	_righe.append(riga)
	if DisplayServer.get_name() == "headless" or (o.has("solo") and not _pezzo in String(o["solo"]).split(",")):
		print("SCATTO ", riga)
		_occupato = false
		return
	var era_in_pausa := get_tree().paused
	get_tree().paused = true
	Grafica.aggiorna_environment()
	p.get_node(^"HUD").visible = o.get("hud", "1") == "1"
	RenderingServer.render_loop_enabled = true
	await _disegna(nome + "_a")
	if anche_dietro and p and p.camera:
		var cam := p.camera
		var prima := cam.transform
		var mondo := cam.global_transform
		var y := mondo.basis.get_euler().y + PI
		cam.global_transform = Transform3D(Basis.from_euler(Vector3(-0.06, y, 0.0)), mondo.origin)
		var lancia := p.water_pack.view_model as Node3D
		var c_era := lancia != null and lancia.visible
		if c_era:
			lancia.visible = false
		await _disegna(nome + "_i")
		if is_instance_valid(cam):
			cam.transform = prima
		if c_era and is_instance_valid(lancia):
			lancia.visible = true
	RenderingServer.render_loop_enabled = false
	get_tree().paused = era_in_pausa
	print("SCATTO %s  %.0f s, memoria %.1f GB" % [riga, (Time.get_ticks_msec() - _inizio) / 1000.0, OS.get_static_memory_usage() / 1e9])
	_occupato = false


func _disegna(nome: String) -> void:
	for i in int(o.get("disegni", "8")):
		await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_jpg(cartella.path_join(nome + ".jpg"), 0.9)
	_fatti += 1


static func _pulito(t: String) -> String:
	var r := ""
	for c in t.to_lower():
		r += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else ("_" if not r.ends_with("_") else "")
	return r.trim_suffix("_").trim_prefix("_")


## Dove si e', che cosa si puo' fare, che cosa c'e' scritto sullo schermo.
func _stato() -> String:
	var z := p.water_pack
	var g := p.camera.global_basis.get_euler()
	return "\t".join([str(p.global_position.snapped(Vector3.ONE * 0.01)), "yaw %.0f pitch %.0f" % [rad_to_deg(g.y), rad_to_deg(g.x)], "comandi" if p.input_enabled else "fermo",
			"morto" if GameState.is_dying else "vivo", "lancia %s" % ("si vede" if z.view_model and (z.view_model as Node3D).is_visible_in_tree() and not LanciaRiposta.via(p) else ("via" if z.equipped else "senza")),
			"acqua %.0f" % z.tank_amount, "viola %.2f" % Grafica.nebbia_viola.quanto, " / ".join(_scritte())])


func _scritte() -> Array:
	var out := []
	for classe in ["Label", "RichTextLabel"]:
		for l: Control in get_tree().root.find_children("*", classe, true, false):
			var testo: String = (l as Label).text if l is Label else (l as RichTextLabel).get_parsed_text()
			if not l.is_visible_in_tree() or l.get_viewport() != get_tree().root or testo.strip_edges() == "":
				continue
			var a := l.self_modulate.a
			var n: Node = l
			while n is CanvasItem:
				a *= (n as CanvasItem).modulate.a
				n = n.get_parent()
			if a > 0.3:
				var r := l.get_global_rect()
				var fuori := "" if get_viewport().get_visible_rect().encloses(r) else " [FUORI %s]" % r
				out.append(testo.strip_edges().replace("\n", " · ") + fuori)
	return out


func _chiudi() -> void:
	if _finito:
		return
	_finito = true
	while _occupato:
		await get_tree().process_frame
	var f := FileAccess.open(cartella.path_join("righe.tsv"), FileAccess.WRITE)
	f.store_string("\n".join(_righe) + "\n")
	f.close()
	f = FileAccess.open(cartella.path_join("strada.tsv"), FileAccess.WRITE)
	f.store_string("\n".join(_strada) + "\n")
	f.close()
	print("GIRO: finito, %d scatti in %.0f s, %d morti" % [_fatti, (Time.get_ticks_msec() - _inizio) / 1000.0, _morti])
	OS.kill(OS.get_process_id())
