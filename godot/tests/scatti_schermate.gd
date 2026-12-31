extends Node
## Tutte le schermate dell'interfaccia, col renderer vero e sempre nelle stesse condizioni: lanciato in due versioni del gioco dà file con
## lo stesso nome da mettere a coppie (le schermate piatte su uno sfondo fisso: se l'interfaccia è uguale lo sono anche i file).
## Uso (serve un renderer vero):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --fixed-fps 60 --resolution 1280x720 \
##     --script res://tests/run.gd -- res://tests/scatti_schermate.gd <cartella> <gruppi separati da virgole>
## I gruppi:
##   titolo      il titolo a inizio e a fine salita, con «Continua», la domanda, le opzioni pagina per pagina, i comandi, F9
##   piatte      su uno sfondo fisso: opzioni, comandi, pausa, album, foto, riepilogo, calibrazione, caricamento a metà, attesa di una zona,
##               HUD (it, en, joypad)
##   spot        lo spot a tre momenti
##   inviti:<zona>   l'invito vero di ogni cosa da usare della zona (un .tscn, o un .gd che si crea con new()), dagli occhi del giocatore

const FONDO_A := Color(0.10, 0.22, 0.27)
const FONDO_B := Color(0.02, 0.03, 0.04)
## Da dove si guardano certe cose nelle zone (gli occhi, nello spazio della zona): dove si arriva giocando. Le altre: [method _davanti].
const OCCHI := {"quinte_show:Siediti": Vector3(0.95, 2.05, 12.75), "vasca_show:Argano/Uso": Vector3(0.35, 1.93, 0.45)}

var dove := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	dove = a[0]
	DirAccess.make_dir_recursive_absolute(dove)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Audio.salva_su_disco = false
	for m in [&"precarica_torre_spento", &"risalita_subito"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset("alto")
	Tasti.nota(_tasto())
	for g in (a[1] if a.size() > 1 else "titolo,piatte").split(",", false):
		print("== ", g)
		if g.begins_with("inviti:"):
			await _inviti(g.trim_prefix("inviti:"))
		else:
			await call(StringName("_gruppo_" + g))
	print("SCHERMATE: finito")
	get_tree().quit()


# --- Titolo --------------------------------------------------------------------------------

func _gruppo_titolo() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	var m: Node = await _apri_titolo()
	await _scatto("titolo_inizio")
	await _a_fine_salita(m)
	await _scatto("titolo")
	m.call(&"apri_opzioni")
	await _pagine(m.call(&"sottomenu"), "titolo_opzioni")
	m.call(&"apri_comandi")
	await _scatto("titolo_comandi")
	_esc()
	await _senza_disegnare(5)
	m.call(&"apri_prova")
	await _scatto("titolo_f9")
	_esc()
	await _senza_disegnare(5)
	m.queue_free()
	await _senza_disegnare(5)
	# con un salvataggio: c'è «Continua», e «Nuova partita» prima chiede
	var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string("res://assets/prova/risalita.json"))
	f.close()
	m = await _apri_titolo()
	await _a_fine_salita(m)
	await _scatto("titolo_continua")
	m.call(&"nuova_partita")
	await _scatto("titolo_domanda")
	m.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	await _senza_disegnare(5)


func _apri_titolo() -> Node:
	seed(1)
	var m := (load("res://scenes/ui/menu_principale.tscn") as PackedScene).instantiate()
	# (niente lampi: cadrebbero dove capita)
	m.get_node(^"Tempesta").set(&"intervallo_min", 9000.0)
	m.get_node(^"Tempesta").set(&"intervallo_max", 9001.0)
	get_tree().root.add_child(m)
	get_tree().current_scene = m
	await _senza_disegnare(170)     # (il velo nero si toglie in due secondi e mezzo)
	return m


## La camera è arrivata al viso: si salta la salita (40 secondi), senza il lampo che la chiude.
func _a_fine_salita(m: Node) -> void:
	m.set(&"_lampo_finale", true)
	m.set(&"_t", 41.0)
	await _senza_disegnare(20)


func _pagine(menu: CanvasLayer, nome: String) -> void:
	await _senza_disegnare(5)
	var o := menu.get_node(^"Menu")
	var schede := o.find_children("*", "TabContainer", true, false)
	var quante := (schede[0] as TabContainer).get_tab_count() if not schede.is_empty() else 1
	for i in quante:
		o.call(&"mostra_scheda", i)
		await _senza_disegnare(5)
		await _scatto("%s_%d" % [nome, i + 1])
	_esc()
	await _senza_disegnare(5)


# --- Le schermate piatte -------------------------------------------------------------------

func _gruppo_piatte() -> void:
	get_viewport().disable_3d = true
	Grafica.post_processing_visibile(false)
	var scena := Node3D.new()
	scena.name = "Piatta"
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	var strato := CanvasLayer.new()
	strato.layer = -10
	scena.add_child(strato)
	var t := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([FONDO_A, FONDO_B])
	g.fill_to = Vector2(1, 1)
	t.texture = g
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	strato.add_child(t)
	var terra := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	terra.add_child(cs)
	scena.add_child(terra)

	# prima di giocare: il caricamento a metà, il primo avvio, le opzioni e i comandi
	seed(1)
	var c := (load("res://scenes/ui/caricamento.tscn") as PackedScene).instantiate()
	c.set(&"scena", "res://tests/scene/prova_vuota.tscn")
	scena.add_child(c)
	c.set_process(false)
	var v := c.get(&"_video") as VideoStreamPlayer
	(c.get(&"_barra") as ProgressBar).value = 0.5
	(c.get(&"_percento") as Label).text = "50%"
	(c.get(&"_consiglio") as Label).text = c.call(&"consiglio", (c.get_script() as Script).get_script_constant_map()["CONSIGLI"][3])
	await _senza_disegnare(5)
	if v:
		v.paused = true
	await _scatto("caricamento")
	c.queue_free()
	await _senza_disegnare(60)      # (il velo che schiarisce)
	Grafica.post_processing_visibile(false)
	for lingua in ["it", "en"]:
		_lingua(lingua)
		var dopo := "" if lingua == "it" else "_en"
		var o := (load("res://addons/grafica/menu_opzioni.tscn") as PackedScene).instantiate()
		scena.add_child(o)
		await _pagine(o, "opzioni" + dopo)
		if is_instance_valid(o):
			o.queue_free()
		var k := (load("res://scenes/ui/comandi.tscn") as PackedScene).instantiate()
		scena.add_child(k)
		await _scatto("comandi" + dopo)
		k.queue_free()
		await _senza_disegnare(5)
	_lingua("it")
	var cal := (load("res://addons/grafica/calibrazione_luminosita.gd") as GDScript).new() as Node
	var strato_cal := CanvasLayer.new()
	strato_cal.layer = 105
	scena.add_child(strato_cal)
	strato_cal.add_child(cal)
	await _scatto("calibrazione")
	strato_cal.queue_free()

	# in gioco
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	scena.add_child(p)
	p.teleport(Vector3(0, 0.05, 0))
	await _senza_disegnare(30)
	var hud := p.get_node(^"HUD") as Hud
	await _scatto("gioco_niente")
	for lingua in ["it", "en"]:
		_lingua(lingua)
		var dopo := "" if lingua == "it" else "_en"
		for pad in [false, true]:
			Tasti.nota(_joy() if pad else _tasto())
			var con := dopo + ("_joypad" if pad else "")
			hud.mostra_comandi()
			await _senza_disegnare(40)
			await _scatto("gioco_comandi" + con)
			hud.mostra_comandi_zaino()
			await _senza_disegnare(40)
			await _scatto("gioco_zaino" + con)
			var cosa := Interactable.new()
			cosa.prompt = "Prendi lo zaino-pompa"
			scena.add_child(cosa)
			hud.call(&"_on_target_changed", cosa)
			await _senza_disegnare(20)
			await _scatto("gioco_invito" + con)
			hud.call(&"_on_target_changed", null)
			cosa.queue_free()
	_lingua("it")
	Tasti.nota(_tasto())
	GameState.reset_progress()
	for n in 5:
		GameState.collect(&"polaroid", PolaroidPhoto.NOMI_RACCOLTA[[0, 2, 3, 7, 12][n]])
	await _senza_disegnare(20)
	await _scatto("gioco_messaggio")
	p.water_pack.set_equipped(true, false)
	p.water_pack.set_tank_amount(p.water_pack.tank_capacity * 0.6)
	await _senza_disegnare(600)     # (i messaggi se ne vanno)
	await _scatto("gioco_serbatoio")
	for lingua in ["it", "en"]:
		_lingua(lingua)
		Game.set_paused(true)
		await _senza_disegnare(20)
		await _scatto("pausa" if lingua == "it" else "pausa_en")
		Game.set_paused(false)
		await _senza_disegnare(10)
	_lingua("it")
	Game.set_paused(true)
	var album := (load("res://scenes/ui/album_polaroid.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(album)
	await _senza_disegnare(10)
	await _scatto("album")
	(album.find_child("Polaroid03", true, false) as Button).pressed.emit()
	await _senza_disegnare(60)
	await _scatto("album_foto")
	_esc()
	await _senza_disegnare(10)
	album.queue_free()
	if ResourceLoader.exists("res://scripts/ui/foto_speciali.gd"):
		await _album_con_stampe()
	Game.set_paused(false)
	await _senza_disegnare(10)
	var attesa: CanvasLayer = Game.call(&"_mostra_attesa")
	await _senza_disegnare(5)
	await _scatto("attesa_zona")
	attesa.queue_free()
	GameState.tempo_gioco = 4325.0
	GameState.morti_totali = 7
	var r := RiepilogoCapitolo.mostra(scena)
	await _senza_disegnare(330)
	await _scatto("riepilogo")
	r.queue_free()
	scena.queue_free()
	await _senza_disegnare(5)
	get_viewport().disable_3d = false
	Grafica.post_processing_visibile(true)


## Le due stampe in più, che nella 0.6.1 non c'erano: con quelle l'album ha una riga in fondo.
func _album_con_stampe() -> void:
	var speciali := load("res://scripts/ui/foto_speciali.gd") as Script
	var im := Image.create(590, 590, false, Image.FORMAT_RGB8)
	im.fill(Color(0.25, 0.4, 0.5))
	for id in [&"palco", &"scivoli"]:
		speciali.call(&"tieni", id, speciali.call(&"incornicia", im))
	var album := (load("res://scenes/ui/album_polaroid.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(album)
	await _senza_disegnare(10)
	await _scatto("solo_nuovo_album_stampe")
	album.queue_free()
	for id in [&"palco", &"scivoli"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://foto/%s.jpg" % id))


# --- Spot ----------------------------------------------------------------------------------

func _gruppo_spot() -> void:
	var s := (load("res://scenes/spot/lettore_spot.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(s)
	var v := s.find_children("*", "VideoStreamPlayer", true, false)[0] as VideoStreamPlayer
	for t in [3.0, 12.0, 30.0]:
		while v.is_playing() and v.stream_position < t:
			await get_tree().process_frame
		await _scatto("spot_%02d" % int(t), 1)
	s.queue_free()


# --- Gli inviti delle zone -----------------------------------------------------------------

func _inviti(zona: String) -> void:
	var nome := zona.get_file().get_basename()
	var radice := Node3D.new()
	radice.name = "ZonaSola"
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color.BLACK
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	GameState.luci = GameState.Luci.BLACKOUT
	RenderingServer.render_loop_enabled = false
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	radice.add_child(p)
	p.camera.make_current()
	# (è fermo, senza la sua logica: quello che porta davanti agli occhi gli resterebbe sul viso)
	for n in p.camera.get_children():
		if n is Node3D:
			(n as Node3D).hide()
	var z: Node3D = (load(zona) as PackedScene).instantiate() if zona.ends_with(".tscn") else load(zona).new()
	if &"giocatore_proprio" in z:
		z.set(&"giocatore_proprio", false)
	if OS.has_environment("ORIGINE"):
		var o := OS.get_environment("ORIGINE").split_floats(",")
		z.position = Vector3(o[0], o[1], o[2])
	p.process_mode = Node.PROCESS_MODE_DISABLED
	p.get_node(^"HUD").process_mode = Node.PROCESS_MODE_ALWAYS
	if nome == "vasca_show":
		# (sull'isola in mezzo alla vasca, dov'è l'argano, con l'ambiente dello spettacolo)
		z.set(&"tappa_iniziale", &"isola")
		we.environment = load("res://scripts/show/livello_show.gd").call(&"ambiente")
	radice.add_child(z)
	if z.has_method(&"costruisci") and not z.get(&"costruita"):
		z.call(&"costruisci")
	await _assestata()
	Grafica.applica_tutto()
	var hud := p.get_node(^"HUD") as Hud
	var visti := {}
	for n in z.find_children("*", "Interactable", true, false):
		var it := n as Interactable
		var testo := it.get_prompt(p)
		if testo == "" or visti.has(testo):
			continue
		# (quelle che si accendono a un certo punto della scena si accendono qui: conta come si leggono)
		it.enabled = true
		var chiave := "%s:%s" % [nome, z.get_path_to(it)]
		if OCCHI.has(chiave):
			_occhi(p, z.to_global(OCCHI[chiave]), _centro(it))
		elif not _davanti(p, it):
			print("INVITO %s: «%s» %s non ho trovato da dove guardarlo" % [nome, testo, z.get_path_to(it)])
			continue
		visti[testo] = true
		await _senza_disegnare(30)
		p.interactor._physics_process(1.0 / 60.0)
		await _senza_disegnare(3)
		print("INVITO %s: %s = %s" % [nome, z.get_path_to(it), hud.invito()])
		await _scatto("invito_%s_%d" % [nome, visti.size()], 10)
	radice.queue_free()
	await _senza_disegnare(20)


## Il centro della cosa da usare (nella 0.6.1 gli oggetti non lo dicevano).
func _centro(it: Interactable) -> Vector3:
	return it.call(&"centro") if it.has_method(&"centro") else it.global_position


## Mette gli occhi del giocatore dove si vede [param it] come lo si vedrebbe giocando: in piedi, a un metro e mezzo, senza muri in mezzo.
func _davanti(p: Player, it: Interactable) -> bool:
	var c := _centro(it)
	var spazio := p.get_world_3d().direct_space_state
	for r: float in [1.5, 1.2, 1.8, 0.9]:
		for k in 24:
			var a := TAU * k / 24.0
			var q := c + Vector3(sin(a), 0.0, cos(a)) * r
			var giu := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.6, q + Vector3.DOWN * 3.0, Layers.WORLD | Layers.PROPS))
			if giu.is_empty() or giu.normal.y < 0.8 or c.y - giu.position.y > 2.3:
				continue
			var occhi: Vector3 = giu.position + Vector3.UP * 1.62
			var palla := PhysicsShapeQueryParameters3D.new()
			palla.shape = SphereShape3D.new()
			palla.shape.radius = 0.22
			palla.collision_mask = Layers.WORLD | Layers.PROPS
			palla.transform.origin = occhi
			if occhi.distance_to(c) > p.interactor.reach - 0.1 or not spazio.intersect_shape(palla, 1).is_empty():
				continue
			_occhi(p, occhi, c)
			p.interactor._physics_process(1.0 / 60.0)
			if p.interactor.current == it:
				return true
	return false


## Gli occhi in [param occhi], lo sguardo su [param mira]: il giocatore è fermo, senza gravità né comandi.
func _occhi(p: Player, occhi: Vector3, mira: Vector3) -> void:
	p.teleport(occhi - Vector3.UP * p.stand_eye_height)
	p.look_at_point(mira)
	p.camera.global_transform = p.get_aim_transform()


## Si va avanti quando da due secondi non nascono più nodi, o dopo un minuto e mezzo.
func _assestata() -> void:
	var massimo := 0
	var fermi := 0
	var da := Time.get_ticks_msec()
	while fermi < 120 and Time.get_ticks_msec() - da < 90000:
		await get_tree().process_frame
		fermi = 0 if get_tree().get_node_count() > massimo else fermi + 1
		massimo = maxi(massimo, get_tree().get_node_count())


# --- Comuni --------------------------------------------------------------------------------

func _tasto() -> InputEvent:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_W
	e.pressed = true
	return e


func _joy() -> InputEvent:
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	return e


func _esc() -> void:
	var e := InputEventAction.new()
	e.action = &"ui_cancel"
	e.pressed = true
	get_tree().root.push_input(e)


func _lingua(quale: String) -> void:
	Lingua.lingua = quale
	TranslationServer.set_locale(quale)


## Avanti [param n] fotogrammi senza disegnarli: sul renderer lento si aspetta molto meno.
func _senza_disegnare(n: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in n:
		await get_tree().process_frame


func _scatto(nome: String, disegni := 12) -> void:
	RenderingServer.render_loop_enabled = true
	for i in disegni:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dove.path_join(nome + ".jpg"), 0.92)
	print("SCATTO %s  %.0f s" % [nome, Time.get_ticks_msec() / 1000.0])
