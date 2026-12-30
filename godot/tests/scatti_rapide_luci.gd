extends "res://tests/scatti_rapide.gd"
## Le stesse viste, una lampada alla volta, senza tono né grado (luce lineare): da qui le energie si provano fuori dal motore, in un secondo,
## sommando le luci e rifacendo tono, LUT e vignetta. Prima esce la tavola dei toni (tono.png): 24 livelli per canale.
##   res://tests/scatti_rapide_luci.gd <cartella> viste=... largo=384 [fotogrammi=4]

var _env: Environment
var _tavola := false
var _prof: MeshInstance3D


func _fotografa(n: String, v: Array, prova: bool, cart: String) -> void:
	_env = get_viewport().find_world_3d().environment
	if not _tavola:
		_tavola = true
		await _fai_tavola(cart)
	var g := z.giro
	var vp := get_viewport()
	var gruppi := {"em": [], "amb": []}
	var note := {"sole": z.sole.luce, "lampo": z.sole._luce_lampo, "lava": g.luce_lava, "bocca": g.luce_bocca, "gola": g.luce_gola, "uscita": g._luce_uscita,
		"rossa_nastro": g._rossa_nastro, "riverbero": z.guscio._riverbero, "gabbia": z.guscio._gabbia}
	var di := {}
	for k: String in note:
		if note[k]:
			di[note[k]] = k
	for l in z.guscio._luci_torce:
		di[l] = "torce"
	for l in z.guscio._lucine:
		di[l] = "lucine"
	for l in z.guscio._rosse:
		di[l] = "rosse"
	var tutte: Array[Light3D] = []
	var era := {}
	for l: Light3D in z.find_children("*", "Light3D", true, false):
		if l.is_visible_in_tree() and l.light_energy > 0.0:
			tutte.append(l)
			era[l] = [l.light_energy, l.visible]
			var k: String = di.get(l, "altre")
			if not gruppi.has(k):
				gruppi[k] = []
			gruppi[k].append(l)
	for k: String in gruppi:
		for l: Light3D in gruppi[k]:
			print("LUCE %s %s %s energia %.3f portata %.1f att %.2f colore %s posto %s" % [n, k, l.name, l.light_energy, l.get(&"omni_range") if l is OmniLight3D else l.get(&"spot_range"),
					l.get(&"omni_attenuation") if l is OmniLight3D else l.get(&"spot_attenuation"), l.light_color, l.global_position])
	# lineare, senza niente sopra
	var prima := [_env.tonemap_mode, _env.adjustment_enabled, _env.ambient_light_energy, _env.volumetric_fog_temporal_reprojection_enabled]
	var luce_amb := _env.ambient_light_energy
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.adjustment_enabled = false
	_env.volumetric_fog_temporal_reprojection_enabled = false
	Grafica._post_layer.visible = false
	var viola: float = Grafica.nebbia_viola.quanto
	Grafica.nebbia_viola.quanto = 0.0
	vp.use_hdr_2d = true
	var cielo := z.guscio.materiali_cielo()
	var tela := Vector4(0.40, 0.16, 2.0, 0.70)
	var m := z.guscio.m_roccia
	for k: String in gruppi:
		for l in tutte:
			l.visible = l in gruppi[k]
			if l.visible and k != "altre":
				l.light_energy = 1.0
		_env.ambient_light_energy = luce_amb if k == "amb" else 0.0
		await _salva(cart, n, k)
	for l in tutte:
		l.visible = false
	_env.ambient_light_energy = 0.0
	# il telo a pezzi: senza fascia, senza orizzonte, senza petrolio, senza disco, senza il filo sulle rocce (si sottraggono da «em»)
	if z.sole.notte < 0.5 or prova:
		for q: Array in [["senza_fascia", Vector4(0, tela.y, tela.z, tela.w)], ["senza_orizzonte", Vector4(tela.x, 0, tela.z, tela.w)], ["senza_petrolio", Vector4(tela.x, tela.y, 0, tela.w)], ["senza_disco", Vector4(tela.x, tela.y, tela.z, 0)]]:
			for c in cielo:
				c.set_shader_parameter(&"rap_tela", q[1])
			await _salva(cart, n, q[0])
		for c in cielo:
			c.set_shader_parameter(&"rap_tela", tela)
		m.set_shader_parameter(&"filo", 0.0)
		await _salva(cart, n, "senza_filo")
		m.set_shader_parameter(&"filo", 0.20)
	# la roccia: rosso dove è asciutta, verde dove è bagnata
	m.set_shader_parameter(&"maschera", 1.0)
	await _salva(cart, n, "roccia")
	m.set_shader_parameter(&"maschera", 0.0)
	_metti_prof(true)
	await _salva(cart, n, "prof")
	_metti_prof(false)
	print("CAMERA %s %s fov %.2f nebbia_viola %s" % [n, cam.global_transform, cam.fov, viola])
	for l: Light3D in era:
		l.light_energy = era[l][0]
		l.visible = era[l][1]
	vp.use_hdr_2d = false
	_env.tonemap_mode = prima[0]
	_env.adjustment_enabled = prima[1]
	_env.ambient_light_energy = prima[2]
	_env.volumetric_fog_temporal_reprojection_enabled = prima[3]
	Grafica._post_layer.visible = true
	Grafica.nebbia_viola.quanto = viola
	# e l'immagine com'è, per controllo
	await super(n, v, prova, cart)


func _salva(cart: String, n: String, k: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in int(o.get("fotogrammi", "4")):
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	if k == "em":
		print("FORMATO ", img.get_format(), " ", img.get_size())
	img.convert(Image.FORMAT_RGBE9995)
	var f := FileAccess.open(cart.path_join("%s.%s.rgbe.gz" % [n, k]), FileAccess.WRITE)
	f.store_buffer(img.get_data().compress(FileAccess.COMPRESSION_GZIP))
	f.close()


func _metti_prof(si: bool) -> void:
	if _prof == null:
		_prof = _quad("""shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D prof : hint_depth_texture, filter_nearest;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() { float d = texture(prof, SCREEN_UV).x; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(d, 1e-6), 1.0); ALBEDO = vec3(length(v.xyz / v.w) * 0.01); ALPHA = 1.0; }""")
	_prof.visible = si


func _quad(codice: String) -> MeshInstance3D:
	var s := Shader.new()
	s.code = codice
	var m := ShaderMaterial.new()
	m.shader = s
	m.render_priority = Material.RENDER_PRIORITY_MAX
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	q.mesh = qm
	q.material_override = m
	q.extra_cull_margin = 16384.0
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	return q


## La tavola dei toni: una casella di 8 pixel per ogni colore, dal nero a 4,6, passata per tono, regolazioni e LUT del gioco (senza vignetta).
func _fai_tavola(cart: String) -> void:
	var win := get_window()
	var era := win.size
	win.size = Vector2i(1280, 720)
	Grafica._post_layer.visible = false
	var viola: float = Grafica.nebbia_viola.quanto
	Grafica.nebbia_viola.quanto = 0.0
	var q := _quad("""shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;
float liv(int k) { return k == 0 ? 0.0 : exp2(-11.0 + 0.6 * float(k - 1)); }
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() { ivec2 c = ivec2(FRAGCOORD.xy) / 8; int i = c.x + 160 * c.y; ALBEDO = vec3(liv(i % 24), liv((i / 24) % 24), liv(i / 576)); ALPHA = 1.0; }""")
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(cart.path_join("tono.png"))
	print("TAVOLA ", get_viewport().get_texture().get_size(), " tono ", _env.tonemap_mode, " esposizione ", _env.tonemap_exposure, " bianco ", _env.tonemap_white, " contrasto ", _env.adjustment_contrast, " sat ", _env.adjustment_saturation)
	RenderingServer.render_loop_enabled = false
	q.queue_free()
	Grafica._post_layer.visible = true
	Grafica.nebbia_viola.quanto = viola
	win.size = era
	await get_tree().process_frame
