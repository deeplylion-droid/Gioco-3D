extends SceneTree
const BaseGola := preload("res://base.gd")
var linee := {}
var rad: Node3D
var cam: Camera3D
var env: Environment
var rumore: ImageTexture
func _initialize() -> void:
	_vai.call_deferred()

func attendi(n: int) -> void:
	for i in n: await process_frame

func scatto(nome: String, n := 5) -> void:
	await attendi(n)
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image(); im.save_jpg("res://scatti/" + nome + ".jpg", 0.9)
	print("scatto ", nome, " ", Time.get_ticks_msec())

func materiale() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://gola_vetroresina.gdshader"); m.set_shader_parameter("rumore", rumore); return m

func _vai() -> void:
	linee = BaseGola.linee()
	var im := Image.load_from_file("res://rumore.png"); im.convert(Image.FORMAT_R8); im.generate_mipmaps(); rumore = ImageTexture.create_from_image(im)
	rad = Node3D.new(); root.add_child(rad)
	var we := WorldEnvironment.new(); env = Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.05, 0.06, 0.08); env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.4
	env.ssao_enabled = false
	env.volumetric_fog_enabled = true; env.volumetric_fog_density = 0.015; env.volumetric_fog_length = 40; env.volumetric_fog_albedo = Color(0.72, 0.76, 0.8)
	we.environment = env; rad.add_child(we)
	cam = Camera3D.new(); cam.fov = 74; cam.near = 0.05; cam.far = 200; rad.add_child(cam); cam.current = true
	var quali := OS.get_cmdline_user_args()
	if quali.has("ombra") or quali.is_empty(): await ombra()
	quit()

func metti_camera(l: PackedVector3Array, s: float, th := 0.0, alto := 0.62, giu := -4.0, indietro := false) -> void:
	var f := BaseGola.telaio(l, s); var c := BaseGola.punto(l, s)
	var raggio := BaseGola.R - alto
	var fuori := (f.x * sin(th) - f.y * cos(th))
	var su := (f.y * 0.6 - fuori * 0.4).normalized()
	cam.global_position = c + fuori * raggio
	var dir := f.z if indietro else -f.z
	cam.look_at(cam.global_position + dir.rotated(f.x, deg_to_rad(giu) * (-1.0 if indietro else 1.0)), su)

func ombra() -> void:
	var l: PackedVector3Array = linee["G1"]; var s := 141.0
	var mt := materiale(); mt.set_shader_parameter("colore_a", Color(0.85, 0.13, 0.04)); mt.set_shader_parameter("colore_b", Color(0.95, 0.60, 0.10))
	var tb := MeshInstance3D.new(); tb.mesh = BaseGola.tubo(l, 100, 200); tb.material_override = mt; rad.add_child(tb)
	tb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	var corpo := BaseGola.corpo(); rad.add_child(corpo)
	var fr := BaseGola.telaio(l, s); corpo.global_transform = Transform3D(fr, BaseGola.punto(l, s) - fr.y * BaseGola.R)
	var luce := SpotLight3D.new(); luce.light_color = Color(1.0, 0.24, 0.55); luce.spot_angle = 62; luce.spot_range = 45; luce.spot_attenuation = 0.35; luce.spot_angle_attenuation = 0.4
	luce.shadow_enabled = true; luce.shadow_bias = 0.04; luce.shadow_normal_bias = 1.0; luce.light_volumetric_fog_energy = 0.8; rad.add_child(luce)
	var mani := BaseGola.mani(); rad.add_child(mani)
	metti_camera(l, s)
	for d in [14.0, 7.0, 3.2]:
		var sl: float = s - d
		mt.set_shader_parameter("lei_s", sl)
		var fl := BaseGola.telaio(l, sl); var c := BaseGola.punto(l, sl)
		luce.global_position = c + fl.y * 0.12; luce.look_at(BaseGola.punto(l, sl + 6.0) + fl.y * 0.05, Vector3.UP)
		luce.light_energy = 16.0
		mani.global_transform = Transform3D(fl, c)
		await scatto("ombra_%02d" % int(d), 6)
	luce.visible = false; mt.set_shader_parameter("lei_forza", 0.0)
	await scatto("ombra_senza_lei", 4)
	mt.set_shader_parameter("lampo", 1.0)
	await scatto("ombra_lampo", 4)
