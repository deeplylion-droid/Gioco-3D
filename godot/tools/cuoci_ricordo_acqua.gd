extends Node
## Cuoce il ricordo della piscina: la sala dello spot (com'era: pulita, accesa, con Jilly) vista dal pelo dell'acqua, coi sei
## bambini seduti sul bordo a sud e un posto vuoto. Una striscia di sei facce, che l'acqua specchia dietro un'onda
## (RicordoAcqua). Luce compressa c/(1+c), così le lampade non si bruciano in 8 bit.
## Uso: RISOLUZIONE=320x180 tools/scatto_sicuro.sh res://tools/cuoci_ricordo_acqua.gd <file.png> [lato]

const SPOT := "res://scenes/spot/sala_spot.tscn"
## Il centro della piscina, poco sopra il pelo di allora: era piena fino al bordo (quota 0).
const DA := Vector3(0.0, 0.45, 0.35)
## Sette posti sul bordo a sud (z 5): uno resta vuoto.
const POSTI := [-4.3, -3.05, -1.8, -0.55, 1.15, 2.85, 4.1]
## Nel ricordo sono più grandi del vero: dalla spiaggia stanno a 13 metri e devono leggersi.
const GRANDI := 1.8
## Lo strato dei bambini mentre si cuoce: li prende solo il controluce, così sono sagome scure col bordo acceso.
const SAGOME := 1 << 8
const CHI := [2, 5, 0, 1, -1, 3, 4]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var lato := int(a[2]) if a.size() > 2 else 512
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	var sala := (load(SPOT) as PackedScene).instantiate()
	# (la finestra non disegna la sala: la memoria basta per una camera sola. E niente sonde: ognuna sono sei disegni)
	get_tree().root.disable_3d = true
	for l in sala.find_children("*", "LookSala", true, false) + [sala.get_node(^"LuciSala")]:
		l.crea_sonde = false
	for w in sala.find_children("*", "WaterBody", true, false):
		w.capture_env_cubemap = false
	get_tree().root.add_child(sala)
	var acqua := sala.find_child("AcquaOnde", true, false) as Node3D
	if acqua:
		acqua.visible = false
	# Jilly guarda la festa da dietro: in controluce come loro, altrimenti è lei la prima cosa che si vede
	var ombra := StandardMaterial3D.new()
	ombra.albedo_color = Color(0.10, 0.05, 0.04)
	ombra.roughness = 0.55
	ombra.rim_enabled = true
	ombra.rim = 0.6
	for g in sala.get_node(^"Jilly").find_children("*", "GeometryInstance3D", true, false):
		g.material_override = ombra
		g.layers = SAGOME   # strati: fuori scena (solo la cottura)
	seed(7)
	var i := 0
	for x: float in POSTI:
		if CHI[i] >= 0:
			var b := AttoreFinale.crea(CHI[i])
			sala.add_child(b)
			b.global_transform = Transform3D(Basis(Vector3.UP, PI + randf_range(-0.12, 0.12)).scaled(Vector3.ONE * GRANDI), Vector3(x, 0.02, 5.22))
			for g in b.find_children("*", "GeometryInstance3D", true, false):
				g.layers = SAGOME   # strati: fuori scena (solo la cottura)
			for p in b.pose:
				p.giu = 1.0
				p.mira = DA
				p.guarda = 0.9
		i += 1
	var vp := SubViewport.new()
	vp.size = Vector2i(96, 96)      # piccola finché la sala si assesta
	vp.use_hdr_2d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sala.add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 90.0
	cam.near = 0.05
	cam.cull_mask = 0xFFFFF & ~WaterBody.WATER_LAYER
	vp.add_child(cam)
	cam.current = true
	var we := sala.find_children("*", "WorldEnvironment", true, false)
	var env: Environment = we[0].environment.duplicate() if not we.is_empty() else Environment.new()
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	env.glow_enabled = false
	env.ssr_enabled = false
	env.volumetric_fog_enabled = false
	env.adjustment_enabled = false
	# il ricordo ha una luce sua, d'oro: la sala dello spot conta sull'esposizione della sua camera, qui non c'è
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.70, 0.40)
	env.ambient_light_energy = 0.05
	env.sdfgi_enabled = false
	for l: Array in [[Vector3(-9, 4.5, 16.5), 24.0, 14.0], [Vector3(9, 4.5, 16.5), 24.0, 14.0], [Vector3(-17, 4, 2), 16.0, 14.0],
			[Vector3(17, 4, 2), 16.0, 14.0], [Vector3(0, 9, 0), 14.0, 26.0], [Vector3(-3.5, 2.2, 12.5), 18.0, 12.0], [Vector3(4.0, 2.2, 12.5), 18.0, 12.0],
			[Vector3(0, 5.5, 13.5), 16.0, 14.0]]:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.66, 0.28)
		o.light_energy = l[1]
		o.omni_range = l[2]
		o.omni_attenuation = 0.8
		o.shadow_enabled = false
		sala.add_child(o)
		o.global_position = l[0]
	for l: Light3D in sala.find_children("*", "Light3D", true, false):
		l.light_cull_mask &= ~SAGOME   # strati: fuori scena (solo la cottura)
	for x: float in [-3.6, -0.6, 3.4]:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.80, 0.48)
		o.light_energy = 9.0
		o.omni_range = 6.0
		o.shadow_enabled = false
		o.light_cull_mask = SAGOME   # strati: fuori scena (solo la cottura)
		sala.add_child(o)
		o.global_position = Vector3(x, 2.3, 7.2)
	cam.environment = env
	cam.global_position = DA
	for k in 12:
		await get_tree().process_frame
	vp.size = Vector2i(lato, lato)
	var striscia := Image.create_empty(lato * 6, lato, false, Image.FORMAT_RGB8)
	var f := 0
	for faccia in WaterEnvCapture.FACES:
		cam.global_transform = Transform3D(Basis.looking_at(faccia[0], -(faccia[1] as Vector3)), DA)
		for k in 2:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.flip_x()
		for y in lato:
			for x in lato:
				var c := img.get_pixel(x, y)
				striscia.set_pixel(f * lato + x, y, Color(c.r / (1.0 + c.r), c.g / (1.0 + c.g), c.b / (1.0 + c.b)).linear_to_srgb())
		print("faccia ", f)
		f += 1
	striscia.save_png(a[1])
	for b in sala.get_children():
		if b is AttoreFinale:
			print(b.name, " ", b.global_position, " ossa ", b.pose.size(), " visibile ", b.corpo.is_visible_in_tree())
	print("salvato ", a[1])
	print("memoria massima del processo")
	OS.kill(OS.get_process_id())
