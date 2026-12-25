extends Node
## Scatti veri della lancia e della tanica di acqua viva, dagli occhi del giocatore.
## Uso: xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --fixed-fps 60 --resolution 1280x720 \
##        --script res://tests/run.gd -- res://tests/scatti_lancia.gd <cartella> <file.json> [preset]
## Il file: {"livello": "res://...", "blackout": true, "scatti": [{"nome", "pos": [x,y,z], "guarda": [x,y,z], "litri", "viva",
##   "azione": "spray"|"suck"|"copri"|"", "tieni": tick con l'azione prima dello scatto, "attesa": fotogrammi prima, "batte": 0-1,
##   "imposta": {"ombre": 2}: impostazioni grafiche da qui in poi, "cubo": ombra della tanica a cubo o no}]}

var _cart := ""
var _d := {}
var _preset := "alto"


func _ready() -> void:
	Engine.set_meta(&"precarica_torre_spento", true)
	var a := OS.get_cmdline_user_args()
	_cart = a[1]
	_d = JSON.parse_string(FileAccess.get_file_as_string(a[2]))
	if a.size() > 3:
		_preset = a[3]
	DirAccess.make_dir_recursive_absolute(_cart)
	_run.call_deferred()


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(_preset)
	if String(_d.livello).ends_with(".gltf"):
		await _prova()
	else:
		get_tree().change_scene_to_file(_d.livello)
	await _f(10)
	get_tree().paused = false
	var lv := get_tree().current_scene
	var p: Player = GameState.player
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	if _d.get("blackout", true):
		var look := lv.find_child("LuciTecnici", true, false)
		if look is LookTecnici:
			(look as LookTecnici).imposta_stato(LookTecnici.Stato.BLACKOUT)
	p.water_pack.set_equipped(true, false)
	for s: Dictionary in _d.scatti:
		for v: String in s.get("imposta", {}):
			Grafica.imposta(v, s.imposta[v])
		if s.has("cubo") and LanternaViva.attuale:
			LanternaViva.attuale._omni.omni_shadow_mode = OmniLight3D.SHADOW_CUBE if s.cubo else OmniLight3D.SHADOW_DUAL_PARABOLOID
		var z := p.water_pack
		z.set_tank_amount(0.0)
		p.teleport(_v(s.pos), 0.0, 0.0)
		p.look_at_point(_v(s.guarda))
		var l := float(s.get("litri", 20.0))
		z.set_tank_amount(l)
		var viva := float(s.get("viva", 0.0))
		if viva > 0.0:
			z.set_water_mix({WaterMix.VIVA: viva / l})
		z.pressione = 1.0
		await _f(int(s.get("attesa", 30)))
		var az := String(s.get("azione", ""))
		if az != "":
			Input.action_press(az)
			await _f(int(s.get("tieni", 30)))
		var lan := LanternaViva.attuale
		if lan and viva > 0.0:
			lan.set(&"_fase", float(s.get("batte", 0.12)))
			await _f(1)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(_cart.path_join(String(s.nome) + ".jpg"), 0.92)
		print("salvato ", s.nome, " mix ", z.water_mix, " l ", z.tank_amount, " materia ", z.impatti.materia if &"impatti" in z else &"")
		if az != "":
			Input.action_release(az)
		await _f(8)
	get_tree().quit()


## Una stanza vera senza la sua logica, per girare in fretta: il modello, l'ambiente degli interni tecnici dopo il
## blackout, una luce d'emergenza dove si vuole ("rossa") e il giocatore. La GI è spenta: per le consegne si usa il livello.
func _prova() -> void:
	Grafica.imposta("gi", 0)
	var r := Node3D.new()
	r.name = "Prova"
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	for f: String in [_d.livello] + (_d.get("altri", []) as Array):
		r.add_child((load(f) as PackedScene).instantiate())
	for l in r.find_children("*", "Light3D", true, false):
		(l as Light3D).visible = false
	var e := AmbienteHorror.crea(false)
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_energy = 0.0
	if _d.has("diagnosi"):      # tutto acceso su fondo magenta: quello che manca si vede
		e.background_color = Color.MAGENTA
		e.ambient_light_color = Color.WHITE
		e.ambient_light_energy = 0.6
	e.volumetric_fog_density = 0.03
	var we := WorldEnvironment.new()
	we.environment = e
	r.add_child(we)
	if _d.has("rossa"):
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.12, 0.05)
		l.light_energy = float(_d.get("energia", 1.2))
		l.omni_range = 7.0
		l.shadow_enabled = true
		r.add_child(l)
		l.global_position = _v(_d.rossa)
	var p: Node3D = load("res://scenes/player/player.tscn").instantiate()
	r.add_child(p)
	await _f(2)


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame
