class_name WaterEnvCapture
extends Node
## Cattura una cubemap della stanza da sopra il centro della vasca (una volta, all'avvio, o quando
## si chiama capture()). Lo shader dell'acqua la usa, con la proiezione su scatola, come riflesso di
## riserva dove SSR non trova niente (per esempio il soffitto fuori dallo schermo).
## Costo: 6 rendering della scena a `face_size` x `face_size`, solo al momento della cattura.

signal captured(cubemap: Cubemap)

var face_size := 128
## (solo per questa prova)
static var spia := Callable()
static var prova_nebbia := true
static var prova_attesa := 2
static var prova_sfondo := true

# Orientamenti delle sei facce nell'ordine dei layer delle cubemap (+X, -X, +Y, -Y, +Z, -Z).
# Ogni base e' (destra, su, indietro) della camera che guarda lungo la direzione della faccia;
# le immagini vengono poi ribaltate orizzontalmente perche' le cubemap usano un sistema sinistrorso.
const FACES := [
	[Vector3(1, 0, 0), Vector3(0, -1, 0)],
	[Vector3(-1, 0, 0), Vector3(0, -1, 0)],
	[Vector3(0, 1, 0), Vector3(0, 0, 1)],
	[Vector3(0, -1, 0), Vector3(0, 0, -1)],
	[Vector3(0, 0, 1), Vector3(0, -1, 0)],
	[Vector3(0, 0, -1), Vector3(0, -1, 0)],
]


func capture(body: Node3D) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(face_size, face_size)
	vp.use_hdr_2d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.audio_listener_enable_3d = false
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 90.0
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.near = 0.05
	# (e non lo strato 16, delle zone che il gioco prepara fuori vista: SalaTorre.STRATO_PREPARA)
	cam.cull_mask = 0xFFFFF & ~(WaterBody.WATER_LAYER | (1 << 15))
	vp.add_child(cam)
	cam.current = true
	var env: Environment
	# (solo di questo mondo: durante il caricamento c'è anche quello della camera nascosta, OcchioVuoto)
	var mondo := get_viewport().find_world_3d()
	var we := get_tree().root.find_children("*", "WorldEnvironment", true, false).filter(func(n: Node) -> bool: return n.get_viewport().find_world_3d() == mondo)
	if not we.is_empty() and we[0].environment:
		env = we[0].environment.duplicate()
	else:
		env = Environment.new()
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	env.glow_enabled = false
	env.ssr_enabled = false
	env.ssao_enabled = false
	env.ssil_enabled = false
	env.adjustment_enabled = false
	if not prova_nebbia:
		env.volumetric_fog_enabled = false
	if not prova_sfondo:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color.BLACK
	cam.environment = env
	var origin: Vector3 = body.global_position
	origin.y = body.level + body.env_capture_height
	var images: Array[Image] = []
	for f in FACES:
		var fwd: Vector3 = f[0]
		var up: Vector3 = -f[1]
		cam.global_transform = Transform3D(Basis.looking_at(fwd, up), origin)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		for i in prova_attesa:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		if spia.is_valid():
			spia.call(body, images.size(), img)
		img.flip_x()
		img.generate_mipmaps()
		images.append(img)
	# quanta luce arriva sul pelo dalla stanza (non dal basso): è quella che rimbalza sui muri in vene
	var media := Color(0, 0, 0)
	for i in [0, 1, 2, 2, 4, 5]:
		media += luce_media(images[i]) / 6.0
	body.luce_media = media
	var cm := Cubemap.new()
	var err := cm.create_from_images(images)
	vp.queue_free()
	if err != OK:
		push_warning("WaterEnvCapture: cubemap non creata (%d)" % err)
		return
	if body.material:
		body.material.set_shader_parameter("env_cubemap", cm)
		body.material.set_shader_parameter("env_cubemap_valid", true)
		body.material.set_shader_parameter("env_capture_pos", origin)
	captured.emit(cm)


## La luce media di una faccia, a campioni. Niente Image.resize: con una lampada molto forte in vista (mezzi float) dava
## valori negativi o non validi, e le vene sui muri toglievano luce invece di darla: macchie nere (25 dicembre).
static func luce_media(img: Image) -> Color:
	var somma := Vector3.ZERO
	var n := 16
	for y in n:
		for x in n:
			var c := img.get_pixel((x * 2 + 1) * img.get_width() / (n * 2), (y * 2 + 1) * img.get_height() / (n * 2))
			var v := Vector3(c.r, c.g, c.b)
			if v.is_finite():
				somma += v.clampf(0.0, 4.0)
	somma /= float(n * n)
	return Color(somma.x, somma.y, somma.z)
