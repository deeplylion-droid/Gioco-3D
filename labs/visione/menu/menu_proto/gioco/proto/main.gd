extends Node3D
## Banco di prova del menu «Il vetro» (visione/menu.md). Uso:
##   godot --path . --rendering-driver vulkan --resolution 1280x720 -- <scatto> [fotogrammi]

const VETRO := 0.65
var scatto := "bassa"
var fotogrammi := 40
var cam: Camera3D
var acqua: WaterBody
var sotto: UnderwaterEffect
var statua: Node3D
var tempesta: Tempesta
var luce_mare: WaterGlowLight
var vene: ShaderMaterial
var env: Environment
var S := {}

const SCATTI := {
	# L, raggio, angolo, mira_y, spostamento, lampo, vita, [luce del mare], rollio
	"bassa": {"L": 2.05, "r": 6.7, "a": -0.10, "m": 3.42, "s": -1.70, "lampo": 0.0, "vita": 1.0, "sale": 0.0, "luce": Vector3(-1.9, 1.35, 2.6), "roll": 1.2, "voce": 0},
	"lampo": {"L": 2.05, "r": 6.7, "a": -0.10, "m": 3.42, "s": -1.70, "lampo": 0.85, "vita": 1.0, "sale": 0.0, "luce": Vector3(0.6, 1.2, 2.2), "roll": -1.6, "voce": 1},
	"possessione": {"L": 2.95, "r": 6.0, "a": -0.06, "m": 4.25, "s": -1.50, "lampo": 0.0, "vita": 1.6, "sale": 0.9, "luce": Vector3(0.0, 2.35, 0.9), "roll": 0.8, "voce": 0, "campana": 3.0, "sguardo": true},
	"emersione": {"L": 2.05, "r": 5.2, "a": -0.10, "m": 3.9, "s": -1.2, "lampo": 0.8, "vita": 1.0, "sale": 0.0, "luce": Vector3(0.9, 1.0, 1.9), "roll": 0.0, "voce": -1, "giu": 0.95},
	"vetro": {"L": 3.40, "r": 5.4, "a": 0.0, "m": 3.62, "s": -1.0, "lampo": 0.0, "vita": 1.3, "sale": 0.2, "luce": Vector3(0.9, 2.55, 3.7), "roll": 0.6, "voce": 0, "al_vetro": "schiacciata", "condensa": 1.0, "disegno": 1.0},
	"occhio": {"L": 3.40, "r": 5.4, "a": 0.0, "m": 3.62, "s": -1.0, "lampo": 0.0, "vita": 1.3, "sale": 0.2, "luce": Vector3(0.9, 2.55, 3.7), "roll": 0.0, "voce": 1, "al_vetro": "schiacciata", "bambino": 1.0},
	"crepa": {"L": 2.05, "r": 6.7, "a": -0.10, "m": 3.42, "s": -1.70, "lampo": 0.45, "vita": 1.0, "sale": 0.0, "luce": Vector3(0.4, 1.35, 3.6), "roll": 2.0, "voce": 1, "crepa": 1.0},
	"morti": {"L": 2.05, "r": 6.7, "a": -0.10, "m": 3.42, "s": -1.70, "lampo": 0.0, "vita": 1.0, "sale": 0.0, "luce": Vector3(-1.2, 1.3, 3.0), "roll": -0.8, "voce": 0, "crepa": 1.0, "cerotti": 7},
}


var mondo: Node3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 1:
		fotogrammi = int(a[1])
	_giro.call_deferred((a[0] if a.size() > 0 else "bassa").split(","))


func _giro(nomi: PackedStringArray) -> void:
	for n in nomi:
		scatto = n
		mondo = Node3D.new()
		add_child(mondo)
		_prepara()
		await _vai()
		mondo.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _prepara() -> void:
	S = SCATTI[scatto]
	_ambiente()
	_cupola()
	_statua()
	_acqua()
	_luci()
	_camera()
	if S.has("al_vetro"):
		_al_vetro(S["al_vetro"])
	_vetro()
	_ui()


func _vai() -> void:
	for i in 6:
		await get_tree().process_frame
	if float(S["lampo"]) > 0.0:
		tempesta.automatica = false
	for i in fotogrammi:
		if float(S["lampo"]) > 0.0:
			_tieni_lampo(float(S["lampo"]))
		await get_tree().process_frame
	if float(S["lampo"]) > 0.0:
		_tieni_lampo(float(S["lampo"]))
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://out/%s.png" % scatto)
	print("SCATTO ", scatto, " ", img.get_size(), " memoria video MB: ", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) >> 20, " t=", Time.get_ticks_msec() / 1000)


func _tieni_lampo(i: float) -> void:
	tempesta._impulsi.clear()
	tempesta.luce.visible = true
	tempesta.luce.light_energy = tempesta.energia_lampo * i
	tempesta._elevazione = deg_to_rad(38.0)
	tempesta._imposta_direzione(PI * 0.82)
	tempesta._seme = 3.0
	tempesta._imposta_parametri(i, 1.0)


func _ambiente() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var cielo := ShaderMaterial.new()
	cielo.shader = load("res://addons/grafica/cielo_tempesta.gdshader")
	cielo.set_shader_parameter(&"colore_alto", Color(0.035, 0.045, 0.07))
	cielo.set_shader_parameter(&"colore_orizzonte", Color(0.06, 0.07, 0.095))
	cielo.set_shader_parameter(&"colore_lampo", Color(0.5, 0.56, 0.7))
	var sky := Sky.new()
	sky.sky_material = cielo
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.38, 0.5)
	env.ambient_light_energy = 0.05
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.3
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.035
	env.volumetric_fog_albedo = Color(0.62, 0.68, 0.76)
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 40.0
	env.volumetric_fog_ambient_inject = 0.1
	env.volumetric_fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	mondo.add_child(we)
	tempesta = Tempesta.new()
	tempesta.energia_lampo = 2.4
	tempesta.automatica = false
	tempesta.cielo = cielo
	mondo.add_child(tempesta)


func _cupola() -> void:
	var glb: Node3D = (load("res://assets/ambiente/sala/sala_cupola.glb") as PackedScene).instantiate()
	mondo.add_child(glb)
	glb.position = Vector3(0.0, 9.0 - 12.5, 0.0)
	var vetro := (load("res://assets/materials/sala/vetro_cupola.tres") as ShaderMaterial).duplicate() as ShaderMaterial
	vetro.set_shader_parameter(&"colore_lampo", Color(0.36, 0.4, 0.5))
	for mi in glb.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).contains("vetro"):
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				(mi as MeshInstance3D).set_surface_override_material(i, vetro)
	tempesta.materiali.append(vetro)
	var muro := StandardMaterial3D.new()
	muro.albedo_color = Color(0.13, 0.13, 0.14)
	muro.roughness = 0.75
	var lati := 32
	var largo := 2.0 * 13.0 * tan(PI / lati) + 0.05
	var centro := Vector3(0, 0, -5)
	for k in lati:
		var a := TAU * k / lati
		var c := centro + Vector3(cos(a), 0, sin(a)) * 13.2
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(largo, 9.0, 0.4)
		mi.mesh = b
		mi.material_override = muro
		mondo.add_child(mi)
		mi.transform = Transform3D(Basis.looking_at(centro - Vector3(c.x, 0, c.z), Vector3.UP), c + Vector3.UP * 4.5)
	var torre := MeshInstance3D.new()
	torre.mesh = load("res://assets/menu/sagoma_torre.res")
	var nero := StandardMaterial3D.new()
	nero.albedo_color = Color.BLACK
	nero.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nero.disable_fog = true
	torre.material_override = nero
	torre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mondo.add_child(torre)
	torre.position = Vector3(0.0, 18.0, -30.0)
	var pav := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	pav.mesh = pm
	pav.material_override = load("res://addons/acqua/materials/piastrelle_vasca.tres")
	mondo.add_child(pav)


func _materiali(istanza: Node3D, bagnata: bool) -> void:
	var b := "res://assets/models/medusa/"
	var suf := "_bagnata" if bagnata else ""
	var per := {
		"M_campana": b + "medusa_campana.tres", "M_tentacoli": b + "medusa_tentacoli%s.tres" % suf, "M_pelle": b + "medusa_pelle%s.tres" % suf,
		"M_orbita": b + "medusa_orbita%s.tres" % suf, "M_ciocche": b + "medusa_ciocche%s.tres" % suf, "M_mani": b + "medusa_mani%s.tres" % suf,
		"M_occhio_bulbo": b + "medusa_occhio.tres"}
	if bagnata:
		per["M_capelli"] = b + "medusa_capelli_bagnata.tres"
	for mi in istanza.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if String(mi.name) in ["Medusa_Gola", "Medusa_Denti", "Medusa_Strappo"]:
			mi.visible = false
		for s in m.get_surface_count():
			var mat := m.surface_get_material(s)
			if mat and per.has(mat.resource_name):
				var nuovo := (load(per[mat.resource_name]) as Material).duplicate() as Material
				if mat.resource_name == "M_campana":
					(nuovo as ShaderMaterial).set_shader_parameter(&"pulsazione_al_secondo", 0.0)
					(nuovo as ShaderMaterial).set_shader_parameter(&"luce_canali", float(S.get("campana", 0.4)))
				if mat.resource_name == "M_tentacoli":
					(nuovo as StandardMaterial3D).emission_energy_multiplier = 0.25
					nuovo.next_pass = vene
				if mat.resource_name == "M_occhio_bulbo":
					var o := ShaderMaterial.new()
					o.shader = load("res://proto/occhio_riflesso.gdshader")
					o.set_shader_parameter(&"tex_calmo", load(b + "occhio_bulbo_calmo.png"))
					o.set_shader_parameter(&"rifl_ui", load("res://proto/tex/riflesso_ui.png"))
					o.set_shader_parameter(&"rifl_stanza", load("res://proto/tex/riflesso_stanza.png"))
					o.set_shader_parameter(&"voce", float(maxi(int(S["voce"]), 0)))
					o.set_shader_parameter(&"bambino", float(S.get("bambino", 0.0)))
					o.set_shader_parameter(&"forza_riflesso", 1.0 if S.has("al_vetro") else 0.0)
					nuovo = o
				(mi as MeshInstance3D).set_surface_override_material(s, nuovo)


func _statua() -> void:
	vene = ShaderMaterial.new()
	vene.shader = load("res://proto/vene.gdshader")
	vene.set_shader_parameter(&"tex", load("res://assets/models/medusa/tentacoli_emissione.jpg"))
	vene.set_shader_parameter(&"pelo", float(S["L"]))
	vene.set_shader_parameter(&"sale", float(S["sale"]))
	vene.set_shader_parameter(&"vita", float(S["vita"]))
	var pie: Node3D = (load("res://assets/menu/piedistallo.glb") as PackedScene).instantiate()
	mondo.add_child(pie)
	if not S.has("al_vetro"):
		statua = (load("res://assets/models/medusa/medusa.glb") as PackedScene).instantiate()
		mondo.add_child(statua)
		statua.position = Vector3(0, 1.15, 0)
		_materiali(statua, false)


## Lei al vetro: le pose fatte per gli oblò (LeiOblo): il vetro sta 0,95 m davanti alla sua origine e 4,62 m sopra.
func _al_vetro(posa: String) -> void:
	statua = (load("res://assets/models/medusa/medusa.glb") as PackedScene).instantiate()
	mondo.add_child(statua)
	_materiali(statua, true)
	var ap := statua.find_child("AnimationPlayer", true, false) as AnimationPlayer
	ap.add_animation_library(&"inseguimento", load("res://assets/models/medusa/medusa_inseguimento.res"))
	ap.play(&"inseguimento/oblo_" + posa)
	ap.seek(0.5, true)
	ap.pause()
	var f := -cam.global_basis.z
	var avanti := Vector3(f.x, 0, f.z).normalized()
	var destra := cam.global_basis.x
	var centro := cam.global_position + avanti * (VETRO + 0.10) + destra * 0.21 + Vector3.UP * float(S.get("alza", 0.03))
	statua.global_basis = Basis.looking_at(avanti, Vector3.UP)      # lei guarda +Z: verso la camera
	statua.global_position = centro - Vector3.UP * 4.62 + avanti * 0.95


func _acqua() -> void:
	var st := (load("res://addons/acqua/presets/stile_3_scura.tres") as Resource).duplicate()
	st.set(&"absorption", Vector3(0.42, 0.17, 0.15))
	st.set(&"turbidity", 0.10)
	st.set(&"underwater_fog_color", Color(0.004, 0.014, 0.020))
	st.set(&"scatter_color", Color(0.012, 0.035, 0.040))
	st.set(&"underwater_distortion", 0.004)
	st.set(&"foam_shore_amount", 0.15)
	st.set(&"wave_strength_a", 0.09)
	st.set(&"wave_strength_b", 0.06)
	acqua = WaterBody.new()
	acqua.size = Vector2(27, 27)
	acqua.bottom = 0.0
	acqua.max_level = 6.0
	acqua.simulate_ripples = false
	acqua.env_box_min = Vector3(-13, 0, -18)
	acqua.env_box_max = Vector3(13, 16, 8)
	acqua.style = st
	acqua.level = float(S["L"])
	mondo.add_child(acqua)
	acqua.global_position = Vector3(0, 0, -4)
	acqua.level = float(S["L"])
	acqua.material.set_shader_parameter(&"distanza_vetro", VETRO)


func _luci() -> void:
	luce_mare = WaterGlowLight.new()
	luce_mare.light_color = Color(1.0, 0.32, 0.62)
	luce_mare.light_energy = 2.4
	luce_mare.omni_range = 5.0
	luce_mare.omni_attenuation = 1.2
	luce_mare.glow_strength = 3.4
	luce_mare.glow_radius = 6.5
	luce_mare.light_volumetric_fog_energy = 0.0
	mondo.add_child(luce_mare)
	luce_mare.global_position = S["luce"]
	# il controluce freddo dalla cupola
	_faro(Vector3(-2.2, 10.5, -5.5), Vector3(0, 4.6, 0), Color(0.62, 0.78, 1.0), 9.0, 16.0, 16.0, 1.6, true)
	# il faro della galleria, caldo e stanco, sul viso
	_faro(Vector3(3.4, 7.6, 6.4), Vector3(0, 4.9, 0.2), Color(1.0, 0.86, 0.68), 2.0, 16.0, 9.0, 0.5, true)
	# le due luci d'emergenza della nave sul muro
	for p in [Vector3(-8.6, 4.2, -13.2), Vector3(7.4, 4.6, -14.0)]:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.07, 0.03)
		o.light_energy = 3.2
		o.omni_range = 11.0
		o.omni_attenuation = 1.3
		o.light_volumetric_fog_energy = 1.3
		mondo.add_child(o)
		o.position = p
		var g := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.11
		sm.height = 0.22
		g.mesh = sm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(2.6, 0.45, 0.22)
		g.material_override = m
		mondo.add_child(g)
		g.position = p


func _faro(da: Vector3, a: Vector3, c: Color, en: float, port: float, ang: float, neb: float, ombra: bool) -> void:
	var s := SpotLight3D.new()
	s.light_color = c
	s.light_energy = en
	s.spot_range = port
	s.spot_angle = ang
	s.spot_angle_attenuation = 0.8
	s.light_volumetric_fog_energy = neb
	s.shadow_enabled = ombra
	mondo.add_child(s)
	s.look_at_from_position(da, a, Vector3.UP)


func _camera() -> void:
	cam = Camera3D.new()
	cam.fov = 42.0
	cam.near = 0.08
	cam.far = 90.0
	mondo.add_child(cam)
	var a: float = S["a"]
	var pos := Vector3(sin(a) * float(S["r"]), float(S["L"]) + 0.02 - float(S.get("giu", 0.0)), cos(a) * float(S["r"]))
	var guarda := Vector3(0, float(S["m"]), 0)
	var av := guarda - pos
	av.y = 0
	guarda += av.normalized().cross(Vector3.UP) * float(S["s"])
	cam.look_at_from_position(pos, guarda, Vector3.UP)
	cam.rotate_object_local(Vector3.BACK, deg_to_rad(float(S["roll"]) * 0.6))
	cam.make_current()
	sotto = UnderwaterEffect.new()
	sotto.bubbles = false
	cam.add_child(sotto)
	var m: ShaderMaterial = sotto.get(&"_mat")
	m.set_shader_parameter(&"distanza_vetro", VETRO)
	m.set_shader_parameter(&"menisco", 0.007)
	var d := cam.global_basis.x
	m.set_shader_parameter(&"pendenza", Vector2(d.x, d.z) * tan(deg_to_rad(float(S["roll"]))))
	if scatto == "emersione":
		m.set_shader_parameter(&"density", 0.8)


func _vetro() -> void:
	var l := CanvasLayer.new()
	l.layer = 45
	mondo.add_child(l)
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = load("res://proto/vetro_menu.gdshader")
	m.set_shader_parameter(&"rumore", load("res://addons/acqua/textures/noise_rgba.png"))
	m.set_shader_parameter(&"sorriso", load("res://proto/tex/sorriso.png"))
	m.set_shader_parameter(&"tex_crepa", load("res://proto/tex/crepa.png"))
	m.set_shader_parameter(&"tex_omini", load("res://proto/tex/omini.png"))
	m.set_shader_parameter(&"condensa", float(S.get("condensa", 0.0)))
	m.set_shader_parameter(&"disegno", float(S.get("disegno", 0.0)))
	m.set_shader_parameter(&"crepa", float(S.get("crepa", 0.0)))
	m.set_shader_parameter(&"quanti_omini", float(S.get("omini", 0.0)))
	r.material = m
	l.add_child(r)
	# i cerotti dei bambini sulla crepa, dall'altra parte del vetro: uno per morte
	var posti := [[851, 338, 18], [1012, 246, -38], [706, 292, 52], [1092, 432, 12], [640, 424, -14], [948, 486, 64], [1160, 150, -52]]
	for i in int(S.get("cerotti", 0)):
		var at := AtlasTexture.new()
		at.atlas = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://proto/tex/cerotti.png")))
		at.region = Rect2((i % 4) * 384, int(i / 4.0) * 144, 384, 144)
		var t := TextureRect.new()
		t.texture = at
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.size = Vector2(146, 55)
		t.pivot_offset = t.size * 0.5
		t.position = Vector2(posti[i][0], posti[i][1]) - t.size * 0.5
		t.rotation = deg_to_rad(float(posti[i][2]))
		t.modulate = Color(0.46, 0.49, 0.56)
		l.add_child(t)


func _ui() -> void:
	if int(S["voce"]) < 0:
		return
	var l0 := CanvasLayer.new()
	l0.layer = 40
	mondo.add_child(l0)
	var ombra := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.gradient.colors = PackedColorArray([Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.38), Color(0, 0, 0, 0)])
	ombra.texture = g
	ombra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ombra.stretch_mode = TextureRect.STRETCH_SCALE
	ombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ombra.anchor_right = 0.52
	l0.add_child(ombra)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/logo/logo_jilly_jubilee.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = Vector2(91, 30)
	logo.size = Vector2(431, 225)
	logo.pivot_offset = Vector2(215, -60)
	logo.rotation = deg_to_rad(float(S["roll"]) * 0.45)
	l0.add_child(logo)
	var l := CanvasLayer.new()
	l.layer = 100
	mondo.add_child(l)
	var ff := FontVariation.new()
	ff.base_font = load("res://ui/fonts/Oswald.ttf")
	ff.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 400}
	ff.spacing_glyph = 3
	var ver := Label.new()
	ver.text = "Capitolo 1 · demo"
	ver.position = Vector2(170, 268)
	ver.add_theme_font_override("font", load("res://ui/fonts/Barlow-Regular.ttf"))
	ver.add_theme_font_size_override("font_size", 18)
	ver.add_theme_color_override("font_color", Color(0.5, 0.56, 0.6))
	l.add_child(ver)
	var ln := ColorRect.new()
	ln.color = Color(0.93, 0.14, 0.09)
	ln.position = Vector2(84, 279)
	ln.size = Vector2(72, 3)
	l.add_child(ln)
	var voci := ["CONTINUA", "NUOVA PARTITA", "POLAROID", "OPZIONI", "COMANDI", "ESCI"]
	var tinte := [Color(1.0, 0.36, 0.66), Color(1.0, 0.36, 0.66), Color(0.25, 0.85, 0.82), Color(1.0, 0.74, 0.36), Color(0.25, 0.85, 0.82), Color(0.93, 0.14, 0.09)]
	for i in voci.size():
		var y := 312 + 52 * i
		if i == int(S["voce"]):
			var t := TextureRect.new()
			var gg := GradientTexture2D.new()
			gg.gradient = Gradient.new()
			var c: Color = tinte[i]
			gg.gradient.offsets = PackedFloat32Array([0.0, 0.014, 0.018, 0.5, 1.0])
			gg.gradient.colors = PackedColorArray([c, c, Color(c, 0.30), Color(c, 0.07), Color(c, 0.0)])
			gg.width = 512
			t.texture = gg
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_SCALE
			t.position = Vector2(56, y)
			t.size = Vector2(400, 48)
			l.add_child(t)
		var b := Label.new()
		b.text = voci[i]
		b.position = Vector2(86, y)
		b.add_theme_font_override("font", ff)
		b.add_theme_font_size_override("font_size", 30)
		b.add_theme_color_override("font_color", Color.WHITE if i == int(S["voce"]) else Color(0.72, 0.76, 0.79))
		b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
		b.add_theme_constant_override("shadow_offset_x", 0)
		b.add_theme_constant_override("shadow_offset_y", 2)
		l.add_child(b)
