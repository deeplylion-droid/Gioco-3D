extends Node
## Scatti del vetro degli acquari (revisione 0.6.1, 22 dicembre: nel giro del collaudo il blu era un blu piatto e
## uniforme, senza vetro). Le parti della sala che servono, con gli stessi nomi (la sala, le sue luci, gli acquari:
## come scatti_forme), le mesh accese solo entro [member raggio] m dalla camera, gli acquari pieni (il miscuglio verde),
## dagli occhi del giocatore (modo sala). Ogni scatto in due ordini, uno accanto all'altro:
## - prima: i Vetri e il Volume alla pari, com'era prima della correzione (l'ordine lo sceglie Godot);
## - dopo: com'è nel gioco, i Vetri ordinati davanti al Volume (AcquarioVetro.VETRO_SOPRA_IL_VOLUME).
## Tutti e tre gli acquari, da vicino e da lontano, a luci accese (prima del risveglio) e al buio (blackout), con le
## forme sui colori accese e spente. Poi il difetto forzato (il Volume davanti ai Vetri) da vicino.
## Modo lei: lei (la medusa dell'inseguimento, con la campana trasparente, e la sua luce rosa) davanti al vetro del blu e
## di fianco, al buio con le forme accese, prima e dopo; con l'enigma da solo (con lei la sala in parti non sta nei 15 GB).
## Per ogni scatto stampa la media e la deviazione del colore in un riquadro al centro del vetro.
## Uso (renderer vero, sotto il render.lock, con almeno 13,5 GB liberi):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##     --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/scatti_vetro_acquari.gd <cartella> <sala|lei> \
##     [scatti]
## [scatti]: solo quelli che cominciano con uno di questi prefissi, separati da virgole (per esempio blu_vicino).

const SALA := "res://scenes/sala_principale.tscn"
const PARTI := ["Sala", "LuciSala", "Gioco/EnigmaAcquari"]
const ACQUARI := ["AcquarioGiallo", "AcquarioBlu", "AcquarioMisto"]

var cartella := ""
var raggio := 22.0
var _radice: Node3D
var _prima := {}
var _accese := {}
var _solo := PackedStringArray()
var _ea: EnigmaAcquari
var _p: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1] if a.size() > 1 else OS.get_user_data_dir()
	var modo := a[2] if a.size() > 2 else "sala"
	if a.size() > 3:
		_solo = a[3].split(",")
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Engine.set_meta(&"precarica_torre_spento", true)
	if modo == "lei":
		await _solo_enigma()
		await _lei()
	else:
		await _sala()
	print("memoria massima del processo %d MB" % (OS.get_static_memory_peak_usage() / 1048576))
	print("SCATTI FINITI")
	get_tree().quit()


func _sala() -> void:
	var radice := Node3D.new()
	radice.name = "SalaPerVetri"
	_radice = radice
	get_tree().node_added.connect(_aggiunto)
	var tutta := (load(SALA) as PackedScene).instantiate()
	var look: LookSala = null
	for percorso in PARTI:
		var n := tutta.get_node_or_null(NodePath(percorso)) as Node3D
		if n == null:
			print("manca ", percorso)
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
	for c in radice.find_children("*", "LookSala", true, false):
		look = c
	var we := WorldEnvironment.new()
	we.environment = look.ambiente if look else (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment)
	we.camera_attributes = look.attributi_camera if look else null
	radice.add_child(we)
	_p = _giocatore(radice)
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	RenderingServer.render_loop_enabled = false
	for i in 30:
		await get_tree().process_frame
	_p.camera.make_current()
	Grafica.imposta("fov", 75.0)
	_ea = radice.get_node(^"Gioco/EnigmaAcquari") as EnigmaAcquari
	if _ea.bambino_disegno:
		_ea.bambino_disegno.queue_free()
	_ea.serranda = null
	_ea.tappa8 = null
	await _fisica(10)
	# il miscuglio pieno, verde (enigma risolto): così anche il suo vetro ha l'acqua dietro
	var misto := _ea.get_node(^"AcquarioMisto") as WaterTank
	_ea.stato = EnigmaAcquari.Stato.RISOLTO
	misto.fill = misto.max_fill
	misto.set_mix(WaterMix.pura(WaterMix.VERDE))
	await _fisica(20)
	print("  (comparsi %s, forme %d)" % [_ea.comparsi, get_tree().get_nodes_in_group(FormeColori.GRUPPO).size()])
	for luci in ["accese", "buio"]:
		GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO if luci == "accese" else GameState.Luci.BLACKOUT)
		await _fisica(30)
		for forme in ["forme_accese", "forme_spente"]:
			Grafica.imposta(FormeColori.OPZIONE, forme == "forme_accese")
			await _fisica(5)
			for t in ACQUARI:
				for v in ["vicino", "lontano"]:
					for ordine in ["prima", "dopo"]:
						await _guarda_acquario(t, v, "%s_%s_%s_%s_%s" % [_breve(t), v, luci, forme, ordine], ordine)
	# il difetto forzato: il Volume davanti ai Vetri (quello che vedeva il giro del collaudo nel blu)
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	Grafica.imposta(FormeColori.OPZIONE, false)
	await _fisica(30)
	for t in ACQUARI:
		await _guarda_acquario(t, "vicino", "%s_vicino_accese_forme_spente_difetto" % _breve(t), "difetto")


static func _breve(t: String) -> String:
	return t.trim_prefix("Acquario").to_lower()


## Il punto al centro del vetro di un acquario (nel mondo) e il verso del davanti (verso il viale, +Z).
func _centro(t: WaterTank) -> Vector3:
	return t.global_position + Vector3.UP * minf(t.inner_size.y * 0.45, t.get_level() * 0.6)


func _guarda_acquario(nome: String, vista: String, scatto: String, ordine: String) -> void:
	var t := _ea.get_node(NodePath(nome)) as WaterTank
	var c := _centro(t)
	var r := t.inner_size.x * 0.5
	var dist := r + (2.4 if vista == "vicino" else 6.5)
	# di sbieco; da lontano il giallo, vicino al muro est, lo si guarda da ovest (da est la camera finisce nel muro)
	var dir := Vector3(0.25 if vista == "vicino" else 0.45, 0.0, 1.0)
	if vista == "lontano" and nome == "AcquarioGiallo":
		dir.x = -dir.x
	dir = dir.normalized()
	var piedi := Vector3(c.x, 0.0, c.z) + dir * dist
	await _guarda(piedi, c, scatto, ordine, c + dir * r)


func _guarda(piedi: Vector3, punto: Vector3, nome: String, ordine: String, vetro: Vector3) -> void:
	if not _solo.is_empty():
		var tieni := false
		for s in _solo:
			tieni = tieni or nome.begins_with(s)
		if not tieni:
			return
	_ordina(ordine)
	RenderingServer.render_loop_enabled = false
	_p.teleport(piedi, 0.0, 0.0)
	await _fisica(4)
	_p.look_at_point(punto)
	_accendi(_p.get_eye_position(), punto)
	await _fisica(2)
	await _scatta(nome, vetro)


## I Vetri e il Volume dei tre acquari nell'ordine dato.
func _ordina(ordine: String) -> void:
	for t in ACQUARI:
		for c in _ea.get_node(NodePath(t + "/Vetro")).get_children(true):
			var g := c as GeometryInstance3D
			if g == null:
				continue
			if c.name == &"Vetri":
				g.sorting_offset = AcquarioVetro.VETRO_SOPRA_IL_VOLUME if ordine == "dopo" else 0.0
			elif c.name == &"Volume":
				g.sorting_offset = 0.1 if ordine == "difetto" else 0.0


func _scatta(nome: String, vetro: Vector3) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(cartella.path_join(nome + ".jpg"), 0.9)
	RenderingServer.render_loop_enabled = false
	# riquadro di 0,5 m attorno al punto del vetro
	var cam := get_viewport().get_camera_3d()
	var a := cam.unproject_position(vetro + Vector3(-0.25, -0.25, 0.0))
	var b := cam.unproject_position(vetro + Vector3(0.25, 0.25, 0.0))
	var r := Rect2i(Vector2i(mini(int(a.x), int(b.x)), mini(int(a.y), int(b.y))), Vector2i(absi(int(b.x - a.x)), absi(int(b.y - a.y))))
	var somma := Vector3.ZERO
	var somma2 := Vector3.ZERO
	var n := 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var c := img.get_pixel(x, y)
			var v := Vector3(c.r8, c.g8, c.b8)
			somma += v
			somma2 += v * v
			n += 1
	if n == 0:
		print("SCATTO %s (riquadro fuori)" % nome)
		return
	var m := somma / n
	var d := somma2 / n - m * m
	print("SCATTO %s  media %s  deviazione (%.1f, %.1f, %.1f)  riquadro %s" % [nome, m.round(), sqrt(maxf(d.x, 0.0)),
			sqrt(maxf(d.y, 0.0)), sqrt(maxf(d.z, 0.0)), r])


# --- Lei davanti al vetro ----------------------------------------------------------------------------------------

## L'enigma degli acquari da solo (la radice nell'origine della sala, come nel gioco) su un pavimento, con l'ambiente
## della sala, una luce rossa di sala e il giocatore; gli acquari pieni.
func _solo_enigma() -> void:
	var radice := Node3D.new()
	radice.name = "EnigmaPerLei"
	_radice = radice
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	var pav := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(40.0, 0.2, 30.0)
	cs.shape = bs
	cs.position.y = -0.1
	pav.add_child(cs)
	var pm := MeshInstance3D.new()
	var piano := PlaneMesh.new()
	piano.size = Vector2(40.0, 30.0)
	pm.mesh = piano
	pav.add_child(pm)
	pav.position = Vector3(11.0, 0.0, -12.0)
	radice.add_child(pav)
	_ea = (load("res://scenes/sala/enigma_acquari.tscn") as PackedScene).instantiate() as EnigmaAcquari
	radice.add_child(_ea)
	var rossa := OmniLight3D.new()
	rossa.light_color = Color(1.0, 0.25, 0.2)
	rossa.light_energy = 1.5
	rossa.omni_range = 14.0
	rossa.position = Vector3(8.0, 4.5, -16.0)
	radice.add_child(rossa)
	_p = _giocatore(radice)
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	RenderingServer.render_loop_enabled = false
	for i in 30:
		await get_tree().process_frame
	_p.camera.make_current()
	Grafica.imposta("fov", 75.0)
	if _ea.bambino_disegno:
		_ea.bambino_disegno.queue_free()
	_ea.serranda = null
	_ea.tappa8 = null
	await _fisica(10)
	print("  (comparsi %s)" % _ea.comparsi)

## Lei dell'inseguimento (la campana è trasparente) con la sua luce rosa, al buio con le forme accese: davanti al vetro
## del blu (a 0,6 m) e di fianco, alla pari col centro dell'acquario. Lei e la luce devono restare sopra il vetro.
func _lei() -> void:
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	Grafica.imposta(FormeColori.OPZIONE, true)
	var lei := MedusaAffacciata.new()
	lei.name = "LeiDavantiAlVetro"
	lei.model = LeiOblo.MODELLO
	lei.bell_material = LeiOblo.CAMPANA
	lei.material_map = LeiOblo.MATERIALI.duplicate()
	lei.animazioni_inseguimento = true
	lei.animazione = &"inseguimento/incombe"
	_radice.add_child(lei)
	var luce := OmniLight3D.new()
	luce.name = "LuceRosa"
	luce.light_color = Color(1.0, 0.45, 0.75)
	luce.light_energy = 3.0
	luce.omni_range = 5.0
	lei.add_child(luce)
	luce.position = Vector3(0.0, 1.2, 0.4)
	await _fisica(30)
	var blu := _ea.get_node(^"AcquarioBlu") as WaterTank
	var c := _centro(blu)
	var r := blu.inner_size.x * 0.5
	for v in [["davanti", Vector3(0.0, 0.0, r + 0.6), Vector3(0.6, 0.0, r + 4.5)],
			["di_fianco", Vector3(r + 0.9, 0.0, 0.0), Vector3(1.2, 0.0, r + 5.0)]]:
		var pos: Vector3 = Vector3(c.x, 0.0, c.z) + v[1]
		lei.global_position = pos
		var verso: Vector3 = Vector3(c.x, 0.0, c.z) + v[2] - pos
		lei.rotation.y = atan2(verso.x, verso.z)
		await _fisica(10)
		for ordine in ["prima", "dopo"]:
			await _guarda(Vector3(c.x, 0.0, c.z) + v[2], pos + Vector3.UP * 1.4, "lei_%s_blu_buio_%s" % [v[0], ordine], ordine,
					c + Vector3(0.0, 0.0, r))


# --- Come scatti_forme ---------------------------------------------------------------------------------------------

func _giocatore(padre: Node) -> Player:
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	padre.add_child(p)
	GameState.player = p
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	return p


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


## Ogni mesh della sala che entra nella scena parte spenta (se non è fra quelle accese, o del giocatore).
func _aggiunto(n: Node) -> void:
	if n is GeometryInstance3D and _radice and _radice.is_ancestor_of(n) and not _accese.has(n) and _della_sala(n):
		if not _prima.has(n):
			_prima[n] = (n as GeometryInstance3D).visible
		(n as GeometryInstance3D).visible = false


func _della_sala(n: Node) -> bool:
	return not (GameState.player and is_instance_valid(GameState.player) and GameState.player.is_ancestor_of(n))


## Accende le mesh entro raggio m dalla camera o dal punto guardato (il resto spento; il giocatore com'è).
func _accendi(da: Vector3, a: Vector3) -> void:
	_accese.clear()
	for n in _radice.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not _della_sala(g):
			continue
		if not _prima.has(g):
			_prima[g] = g.visible
		var bb := g.global_transform * g.get_aabb()
		var vicino := (da.clamp(bb.position, bb.end).distance_to(da) < raggio or a.clamp(bb.position, bb.end).distance_to(a) < raggio) \
				and bool(_prima[g])
		if vicino:
			_accese[g] = true
		g.visible = vicino
