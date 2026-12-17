extends Node
## Scatti dagli occhi del giocatore delle forme sui colori (build 0.6.0, «Le finiture», FormeColori), con l'opzione
## accesa, uno per ogni tipo di elemento (consegna approvata dal coordinatore il 17 dicembre), più quelli con l'opzione
## spenta dagli stessi punti per le pozze e il cartello. La versione in grigi si fa dopo, dagli stessi file.
## Tre modi, ognuno un processo (la sala intera sul renderer software non sta nei 15 GB):
## - risalita: la Risalita da sola sotto l'ambiente della sala, con le stanze pronte (come scatti_storia_fiume, df_vano):
##   una pozza vista dalla passerella; il cartello delle pozze da 1,2 m e da 0,6 m;
## - sala: le parti della sala che servono, con gli stessi nomi (la sala, le sue luci, gli acquari, la piscina; come
##   scatti_bambino_acquari), con le mesh accese solo entro [member raggio] m dalla camera: a piscina vuota i cerchi
##   dei giocattoli dal fondo, il disegno guida sulla struttura di gioco, la spia gialla e verde; poi al buio del
##   ritorno (tappa 8 finita) gli acquari col foglio, il foglio da vicino, il miscuglio torbido e quello verde;
## - tecnici: gli ambienti tecnici da soli (luci di LookTecnici prima del risveglio, come scatti_tecnici_luci): le turbine
##   e lo schema delle pompe.
## Ogni scatto dopo 12 fotogrammi disegnati.
## Uso (renderer vero, sotto il render.lock, con almeno 13,5 GB liberi):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##     --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/scatti_forme.gd <cartella> <risalita|sala|tecnici> \
##     [scatti]
## [scatti]: solo quelli con questi nomi, separati da virgole (per esempio foglio_acquari_forme_accese).

const SALA := "res://scenes/sala_principale.tscn"
const PARTI := ["Sala", "LuciSala", "Gioco/EnigmaAcquari", "Piscina", "Polaroid/Polaroid05"]

var cartella := ""
var raggio := 22.0
var _radice: Node3D
var _prima := {}
var _accese := {}
var _solo := PackedStringArray()


func _ready() -> void:
	_run.call_deferred()


func _scatta(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.9)
	print("SCATTO %s" % nome)
	RenderingServer.render_loop_enabled = false


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1] if a.size() > 1 else OS.get_user_data_dir()
	var modo := a[2] if a.size() > 2 else "risalita"
	if a.size() > 3:
		_solo = a[3].split(",")
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Engine.set_meta(&"precarica_torre_spento", true)
	match modo:
		"risalita":
			await _risalita()
		"sala":
			await _sala()
		"tecnici":
			await _tecnici()
	print("memoria massima del processo %d MB" % (OS.get_static_memory_peak_usage() / 1048576))
	print("SCATTI FINITI")
	get_tree().quit()


func _giocatore(padre: Node) -> Player:
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	padre.add_child(p)
	GameState.player = p
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	return p


func _guarda(p: Player, piedi: Vector3, punto: Vector3, nome: String, cadi := 4) -> void:
	if not _solo.is_empty() and not _solo.has(nome):
		return
	RenderingServer.render_loop_enabled = false
	p.teleport(piedi, 0.0, 0.0)
	await _fisica(cadi)
	p.look_at_point(punto)
	if _radice:
		_accendi(p.get_eye_position(), punto)
	await _fisica(2)
	print("  (%s: occhi %s, guarda %s)" % [nome, p.get_eye_position(), punto])
	await _scatta(nome)


# --- La Risalita: le pozze e il cartello -------------------------------------------------------

func _risalita() -> void:
	var radice := Node3D.new()
	radice.name = "Radice"
	add_child(radice)
	var we := WorldEnvironment.new()
	we.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	RenderingServer.render_loop_enabled = false
	var ris := (load("res://scenes/risalita/risalita.tscn") as PackedScene).instantiate() as Node3D
	radice.add_child(ris)
	var p := _giocatore(radice)
	# (le stanze sempre, come nelle scene di prova: col giocatore lontano la Risalita le toglierebbe)
	ris.set(&"a_richiesta", false)
	await _fisica(10)
	ris.call(&"carica_subito")
	var t0 := Time.get_ticks_msec()
	while not AttesaZone.e_pronta(&"risalita") and Time.get_ticks_msec() - t0 < 900000:
		await get_tree().physics_frame
	await _fisica(60)
	p.camera.make_current()
	Grafica.imposta("fov", 75.0)
	var stanza := ris.get(&"pozze") as Node3D
	var cartello := ris.find_child("CartelloPozzeColorate", true, false) as Node3D
	print("  (stanza %s, cartello %s, forme %d)" % [stanza != null, cartello != null, get_tree().get_nodes_in_group(FormeColori.GRUPPO).size()])
	for acceso in [true, false]:
		Grafica.imposta(FormeColori.OPZIONE, acceso)
		var nome := "accese" if acceso else "spente"
		# una pozza dalla passerella sud: la pozza di fuori in mezzo (colonna 2, riga 4) e quella accanto
		if stanza:
			await _guarda(p, stanza.to_global(Vector3(0.7, 0.0, 3.8)), stanza.to_global(Vector3(-0.1, -0.35, 2.55)), "pozza_forme_%s" % nome)
		# il cartello delle pozze, da 1,2 m e da 0,6 m davanti
		if cartello:
			for d in [1.2, 0.6]:
				var davanti := cartello.global_transform * Vector3(0.0, 0.0, d)
				await _guarda(p, Vector3(davanti.x, cartello.global_position.y - 1.5, davanti.z),
					cartello.global_position + Vector3.DOWN * 0.05, "cartello_%s_forme_%s" % ["1m2" if d > 1.0 else "0m6", nome])


# --- La sala: giocattoli, spia, acquari, miscuglio -----------------------------------------------

func _sala() -> void:
	var radice := Node3D.new()
	radice.name = "SalaPerForme"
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
	var p := _giocatore(radice)
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	RenderingServer.render_loop_enabled = false
	for i in 30:
		await get_tree().process_frame
	p.camera.make_current()
	Grafica.imposta("fov", 75.0)
	Grafica.imposta(FormeColori.OPZIONE, true)
	var ea := radice.get_node(^"Gioco/EnigmaAcquari") as EnigmaAcquari
	var eg := radice.get_node(^"Piscina/EnigmaGiocattoli") as EnigmaGiocattoli
	var sp := radice.get_node(^"Piscina/SvuotaPiscina") as PiscinaOnde
	print("  (forme %d)" % get_tree().get_nodes_in_group(FormeColori.GRUPPO).size())
	# la piscina vuota: dopo il ritardo il lampeggiante si accende (giallo, la serratura è chiusa)
	var vasca := sp.vasca as WaterTank
	if vasca:
		vasca.fill = 0.0
	await _fisica(60 * 4)
	print("  (spia accesa %s)" % sp.attivo)
	# i cerchi dei giocattoli dal fondo vuoto: il giallo e il blu, a un paio di metri
	var cg := eg.cerchio(0).global_position
	var cb := eg.cerchio(2).global_position
	var mezzo := (cg + cb) * 0.5
	await _guarda(p, mezzo + Vector3(2.0, 0.05, 0.0), mezzo, "giocattoli_forme_accese", 20)
	# il disegno guida sulla struttura di gioco, da 1,3 m
	var dis := eg.disegno()
	if dis:
		var davanti := dis.global_transform * Vector3(0.0, 0.0, 1.3)
		await _guarda(p, Vector3(davanti.x, dis.global_position.y - 1.79, davanti.z), dis.global_position, "disegno_piscina_forme_accese", 20)
	# la spia: gialla (sole) e verde (foglia), dal fondo vuoto a un paio di metri
	var vetro := sp.vetro_lampeggiante
	if vetro:
		var c := vetro.global_transform * vetro.get_aabb().get_center()
		var fuori := (sp.pulsante as Node3D).global_basis.z.normalized()
		var piedi := c + fuori * 2.0 + fuori.cross(Vector3.UP) * 0.3
		await _guarda(p, Vector3(piedi.x, c.y - 0.6, piedi.z), c + fuori.cross(Vector3.UP) * 0.14, "spia_gialla_forme_accese", 30)
		eg.risolto_ok = true
		await _fisica(10)
		await _guarda(p, Vector3(piedi.x, c.y - 0.6, piedi.z), c + fuori.cross(Vector3.UP) * 0.14, "spia_verde_forme_accese", 30)
	# gli acquari al buio del ritorno, lei andata via (senza serranda e tappa 8, come nelle scene di prova); il bambino col
	# cubo qui non serve
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	if ea.bambino_disegno:
		ea.bambino_disegno.queue_free()
	ea.serranda = null
	ea.tappa8 = null
	await _fisica(30)
	var gi := (ea.get_node(^"AcquarioGiallo") as Node3D).global_position
	var a5 := deg_to_rad(5.0)
	await _guarda(p, Vector3(gi.x + sin(a5) * 4.3, 0.0, gi.z + cos(a5) * 4.3), Vector3(gi.x, 1.9, gi.z + 1.1), "acquari_forme_accese")
	var dm := ea.get_node(^"Disegno/Modello") as MeshInstance3D
	var cd := dm.global_transform * dm.get_aabb().get_center()
	var n28 := Vector3(sin(deg_to_rad(28.0)), 0.0, cos(deg_to_rad(28.0)))
	await _guarda(p, Vector3(cd.x, 0.0, cd.z) + n28 * 2.0, cd, "foglio_acquari_forme_accese")
	# il miscuglio: torbido e verde, dal lato della scala della pedana
	var misto := ea.get_node(^"AcquarioMisto") as WaterTank
	var punto := misto.to_global(EnigmaAcquari.FORMA_MISTO)
	var fm := EnigmaAcquari.FORMA_MISTO_FUORI.normalized()
	for v in [[EnigmaAcquari.Stato.TORBIDO, WaterMix.TORBIDA, "miscuglio_sbagliato_forme_accese"],
			[EnigmaAcquari.Stato.RISOLTO, WaterMix.VERDE, "miscuglio_giusto_forme_accese"]]:
		ea.stato = v[0]
		misto.fill = misto.max_fill
		misto.set_mix(WaterMix.pura(v[1]))
		await _fisica(10)
		await _guarda(p, Vector3(punto.x, 0.0, punto.z) + fm * 2.6, punto + Vector3.UP * 0.08, v[2])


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
	var n_accese := 0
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
			n_accese += 1
		g.visible = vicino
	print("mesh accese %d di %d" % [n_accese, _prima.size()])


# --- Gli ambienti tecnici: turbine e schema delle pompe ------------------------------------------

func _tecnici() -> void:
	get_tree().change_scene_to_file("res://scenes/tecnici/tecnici.tscn")
	for i in 10:
		await get_tree().process_frame
	get_tree().paused = false
	var level := get_tree().current_scene
	var p: Player = GameState.player
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	var look := level.find_child("LuciTecnici", true, false) as LookTecnici
	if look:
		look.imposta_stato(LookTecnici.Stato.PRIMA_DEL_RISVEGLIO)
	Grafica.imposta("fov", 75.0)
	Grafica.imposta(FormeColori.OPZIONE, true)
	await _fisica(30)
	var sala := level.get_node(^"Ambienti/SalaPompe") as Node3D
	# le turbine dal pavimento davanti alle pompe, a 2,1 m dal basamento (più indietro c'è la vasca di raccolta): la gialla
	# e la rossa insieme, poi la blu
	await _guarda(p, sala.to_global(Vector3(-3.25, 0.0, 1.0)), sala.to_global(Vector3(-3.25, 0.35, -1.1)), "turbine_forme_accese", 30)
	await _guarda(p, sala.to_global(Vector3(3.5, 0.0, 1.0)), sala.to_global(Vector3(3.5, 0.35, -1.1)), "turbina_blu_forme_accese", 30)
	# il sole sotto la turbina gialla dalla strada di chi arriva dal tunnel della camera delle onde: all'ingresso, davanti
	# alla pompa gialla e da davanti alla rossa (il tubo di gomma che sale sul basamento a x -5,3 non lo copre)
	var sole := sala.to_global(Vector3(-6.05, 0.2, -1.1))
	for v in [[Vector3(-9.0, 0.0, 2.2), "ingresso"], [Vector3(-5.5, 0.0, 0.6), "davanti"], [Vector3(-3.0, 0.0, 0.8), "da_est"]]:
		await _guarda(p, sala.to_global(v[0]), sole, "turbina_gialla_%s_forme_accese" % v[1], 30)
	# lo schema sul muro est, da 2,3 m davanti (lungo la sua normale vera)
	var schema := sala.find_child("SCHEMA_pompe", true, false) as MeshInstance3D
	var fs = FormeColori.punto_uv(schema, Vector2(0.5, 0.5)) if schema else null
	if fs != null:
		var g := schema.global_transform * (fs as Transform3D)
		var fuori := g.basis.y.normalized()
		var piedi := g.origin + fuori * 2.3
		await _guarda(p, Vector3(piedi.x, g.origin.y - 2.0, piedi.z), g.origin + Vector3.DOWN * 0.25, "schema_forme_accese", 30)
