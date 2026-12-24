extends Node3D
## Prova prima/dopo sul corridoio vero del risveglio (assets/ambienti_interni/corridoio.gltf), luci come LookInterni.
## argomenti dopo --: modo=vecchio|nuovo lei=0..1 viste=v1,v2 fuori=/cartella nome=x rollio=0

var modo := "nuovo"
var lei := 0.0
var serie_lei := PackedStringArray(["0"])
var rollio := 0.0
var cera := -1.0
var viste := PackedStringArray(["risveglio", "muro", "radente", "porta"])
var fuori := "/tmp"
var nome := "x"
var luce_nebbia := false
const RETT := Vector4(13.3, -2.25, 2.2, 1.8)   # x, -y in alto, largo, alto
const VISTE := {
	"cera": [Vector3(14.30, 1.55, -1.05), Vector3(14.35, 1.42, -2.6)],
	"cera_lato": [Vector3(12.9, 1.60, -1.45), Vector3(14.5, 1.40, -2.6)],
	"risveglio": [Vector3(20.4, 1.62, -1.25), Vector3(8.0, 1.15, -1.35)],
	"muro": [Vector3(13.25, 1.55, -1.15), Vector3(13.45, 1.30, -2.6)],
	"radente": [Vector3(20.9, 1.50, -1.75), Vector3(15.6, 1.02, -2.62)],
	"porta": [Vector3(15.2, 1.60, -1.95), Vector3(17.6, 1.10, 0.0)],
	"valvola": [Vector3(16.6, 1.55, -1.0), Vector3(15.7, 1.55, -2.6)],
	"vicino": [Vector3(12.95, 1.42, -2.02), Vector3(13.15, 1.33, -2.6)],
}
var bib_a: Texture2DArray
var bib_b: Texture2DArray
var memoria: ImageTexture3D
var tex := {}
var mat_cera: ShaderMaterial
var mats_muro: Array[ShaderMaterial] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var k := a.get_slice("=", 0)
		var v := a.get_slice("=", 1)
		match k:
			"modo": modo = v
			"lei": serie_lei = v.split(",")
			"rollio": rollio = float(v)
			"cera": cera = float(v)
			"viste": viste = v.split(",")
			"fuori": fuori = v
			"nome": nome = v
	_run.call_deferred()


func _img(p: String, mip := true) -> Image:
	var im := Image.load_from_file(ProjectSettings.globalize_path("res://" + p))
	if mip:
		im.generate_mipmaps()
	return im


func _tex(p: String) -> Texture2D:
	if not tex.has(p):
		tex[p] = ImageTexture.create_from_image(_img(p))
	return tex[p]


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	RenderingServer.global_shader_parameter_set(&"lei_presenza", lei)
	RenderingServer.global_shader_parameter_set(&"lei_battito", 0.35)
	RenderingServer.global_shader_parameter_set(&"nave_rollio", rollio)
	if modo == "banco":
		await _banco()
		return
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var err := doc.append_from_file(ProjectSettings.globalize_path("res://modelli/corridoio.gltf"), st)
	if err != OK:
		push_error("gltf %d" % err)
		get_tree().quit(1)
		return
	var corr := doc.generate_scene(st)
	add_child(corr)
	if modo == "nuovo":
		_biblioteca()
	_materiali(corr)
	_luci(corr)
	if modo == "nuovo" and not serie_lei == PackedStringArray(["0"]):
		_fiumi()
	if cera >= 0.0:
		_cera()
	_ambiente()
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.05
	add_child(cam)
	cam.current = true
	print("pronto in ", Time.get_ticks_msec() - t0, " ms")
	for sl in serie_lei:
		RenderingServer.global_shader_parameter_set(&"lei_presenza", float(sl))
		for v in viste:
			cam.look_at_from_position(VISTE[v][0], VISTE[v][1])
			for stato in ([0, 1] if v.begins_with("cera") and mat_cera else [0]):
				if mat_cera:
					mat_cera.set_shader_parameter("quanto", float(stato))
					for m in mats_muro:
						m.set_shader_parameter("viva_rett", RETT if stato == 1 else Vector4.ZERO)
				for i in 4:
					await get_tree().process_frame
				var a := Time.get_ticks_usec()
				for i in 2:
					await get_tree().process_frame
				var ms := (Time.get_ticks_usec() - a) / 2000.0
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				var f := fuori.path_join("%s_%s_%s%s.png" % [nome, sl, v, "_bagnato" if stato == 1 else ""])
				im.save_png(f)
				print("salvato ", f, " fotogramma ", ms, " ms")
	print("pipeline: surface ", Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE), " draw ", Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), " mesh ", Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))
	print("memoria texture ", Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6, " MB")
	get_tree().quit()


func _biblioteca() -> void:
	var a: Array[Image] = []
	var b: Array[Image] = []
	for i in 4:
		a.append(_img("tex/A_%02d.png" % i))
		b.append(_img("tex/B_%02d.png" % i))
	bib_a = Texture2DArray.new()
	bib_a.create_from_images(a)
	bib_b = Texture2DArray.new()
	bib_b.create_from_images(b)
	var dati := FileAccess.get_file_as_bytes("res://tex/memoria.bin")
	var fette: Array[Image] = []
	var n := 230 * 31 * 4
	for d in 32:
		fette.append(Image.create_from_data(230, 31, false, Image.FORMAT_RGBA8, dati.slice(d * n, (d + 1) * n)))
	memoria = ImageTexture3D.new()
	memoria.create(Image.FORMAT_RGBA8, 230, 31, 32, false, fette)


func _nuovo(tinta: Color, d := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/jub_superficie.gdshader")
	m.set_shader_parameter("bib_a", bib_a)
	m.set_shader_parameter("bib_b", bib_b)
	m.set_shader_parameter("colature", _tex("tex/M_00.png"))
	m.set_shader_parameter("rumore", _tex("tex/M_01.png"))
	m.set_shader_parameter("fili", _tex("tex/fili.png"))
	m.set_shader_parameter("memoria", memoria)
	m.set_shader_parameter("mem_min", Vector3(-0.4, -0.15, -2.80))
	m.set_shader_parameter("mem_misura", Vector3(23.0, 3.1, 3.2))
	m.set_shader_parameter("tinta", tinta)
	if cera > 0.0:
		m.set_shader_parameter("viva", _tex("tex/viva.png"))
		mats_muro.append(m)
	for k in d:
		m.set_shader_parameter(k, d[k])
	return m


func _vecchio(n: String) -> ShaderMaterial:
	var P := {
		"lamiera_crema": [Color(0.55, 0.52, 0.44), 0.22, 0.42, 0.45, 2.25],
		"lamiera_petrolio": [Color(0.13, 0.24, 0.23), 0.3, 0.4, 0.6, 2.25],
		"soffitto_lamiera": [Color(0.40, 0.39, 0.36), 0.3, 0.55, 0.45, 99.0]}
	var T := "modelli/texture/"
	var m := ShaderMaterial.new()
	if P.has(n):
		m.shader = load("res://shader/parete.gdshader")
		m.set_shader_parameter("colore_vernice", P[n][0])
		m.set_shader_parameter("scrostatura", P[n][1])
		m.set_shader_parameter("lucidita_vernice", P[n][2])
		m.set_shader_parameter("fascia_bassa", P[n][3])
		m.set_shader_parameter("quota_tubi", P[n][4])
		m.set_shader_parameter("scrostata_albedo", _tex(T + n + "_col.jpg"))
		m.set_shader_parameter("scrostata_normal", _tex(T + n + "_nrm.jpg"))
		m.set_shader_parameter("scrostata_rough", _tex(T + n + "_met-" + n + "_rgh.jpg"))
		m.set_shader_parameter("lamiera_normal", _tex("tex/lamiera_nrm.jpg"))
		m.set_shader_parameter("colature", _tex("tex/colature.png"))
		m.set_shader_parameter("rumore", _tex("tex/rumore.png"))
		return m
	if modo == "nuovo":
		m.shader = load("res://shader/jub_mattonelle.gdshader")
		m.set_shader_parameter("bib_a", bib_a)
		m.set_shader_parameter("bib_b", bib_b)
		m.set_shader_parameter("fili", _tex("tex/fili.png"))
		m.set_shader_parameter("memoria", memoria)
		m.set_shader_parameter("mem_min", Vector3(-0.4, -0.15, -2.80))
		m.set_shader_parameter("mem_misura", Vector3(23.0, 3.1, 3.2))
	else:
		m.shader = load("res://shader/piastrelle.gdshader")
	m.set_shader_parameter("albedo_tex", _tex("tex/mazzo_col.png") if modo == "nuovo" else _tex(T + "piastrelle_pavimento_col.jpg"))
	m.set_shader_parameter("normal_tex", _tex(T + "piastrelle_pavimento_nrm.jpg"))
	m.set_shader_parameter("rough_tex", _tex(T + "piastrelle_pavimento_met-piastrelle_pavimento_rgh.jpg"))
	m.set_shader_parameter("altezza_tex", _tex("tex/piastrelle_pavimento_alt.png"))
	m.set_shader_parameter("rumore", _tex("tex/rumore.png"))
	m.set_shader_parameter("piastrelle_per_lato", 8.0)
	m.set_shader_parameter("bagnato", 0.5)
	return m


func _materiali(radice: Node) -> void:
	var ricette := {
		"lamiera_crema": [Color(0.55, 0.52, 0.44), {"lucido": -0.04}],
		"lamiera_petrolio": [Color(0.13, 0.24, 0.23), {"lucido": -0.10}],
		"soffitto_lamiera": [Color(0.40, 0.39, 0.36), {"lucido": 0.12, "pannelli": false}],
		"porta_lamiera": [Color(0.30, 0.31, 0.29), {"pannelli": false}],
		"battiscopa": [Color(0.05, 0.07, 0.07), {"pannelli": false, "usura_spigoli": 0.006}],
	}
	for n in radice.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if String(mi.name).begins_with("acqua") or "colonly" in String(mi.name) or "collisione" in String(mi.name) or "rampa" in String(mi.name):
			mi.visible = false
			continue
		var mesh := mi.mesh as ArrayMesh
		var nuova: ArrayMesh = null
		for s in mesh.get_surface_count():
			var mat := mesh.surface_get_material(s)
			var nm := mat.resource_name if mat else ""
			if modo == "vecchio":
				if nm in ["lamiera_crema", "lamiera_petrolio", "soffitto_lamiera", "piastrelle_pavimento"]:
					mi.set_surface_override_material(s, _vecchio(nm))
			else:
				if nm in ricette:
					if nuova == null:
						nuova = ArrayMesh.new()
				elif nm == "piastrelle_pavimento":
					mi.set_surface_override_material(s, _vecchio(nm))
		if nuova:
			var mats: Array[Material] = []
			for s in mesh.get_surface_count():
				var mat := mesh.surface_get_material(s)
				var nm := mat.resource_name if mat else ""
				if nm in ricette:
					nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, con_bordi(mesh, s), [], {},
							Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
					mats.append(_nuovo(ricette[nm][0], ricette[nm][1]))
				else:
					nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(s))
					mats.append(_vecchio(nm) if nm == "piastrelle_pavimento" else mat)
			mi.mesh = nuova
			for s in mats.size():
				mi.set_surface_override_material(s, mats[s])


## La mesh coi triangoli separati e, in CUSTOM0, la distanza di ogni punto dai tre lati del triangolo (metri): positiva se il
## lato e' uno spigolo vivo, negativa se e' un angolo rientrante, 9 se il lato e' in piano. Lineare sul triangolo: esatta.
static func con_bordi(mesh: ArrayMesh, s: int) -> Array:
	var a := mesh.surface_get_arrays(s)
	var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var U: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var nt := I.size() / 3
	var fn := PackedVector3Array()
	fn.resize(nt)
	var lati := {}
	for t in nt:
		var p := [V[I[t * 3]], V[I[t * 3 + 1]], V[I[t * 3 + 2]]]
		# (in Godot la faccia davanti gira in senso orario: la normale e' quella dei vertici)
		fn[t] = (N[I[t * 3]] + N[I[t * 3 + 1]] + N[I[t * 3 + 2]]).normalized()
		for k in 3:
			var q0 := Vector3i((p[(k + 1) % 3] as Vector3 * 2000.0).round())
			var q1 := Vector3i((p[(k + 2) % 3] as Vector3 * 2000.0).round())
			var ch := [q0, q1] if q0 < q1 else [q1, q0]
			if not lati.has(ch):
				lati[ch] = PackedInt32Array()
			lati[ch].append(t * 3 + k)
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var u2 := PackedVector2Array()
	var c2 := PackedFloat32Array()
	for t in nt:
		var p := [V[I[t * 3]], V[I[t * 3 + 1]], V[I[t * 3 + 2]]]
		var d := [9.0, 9.0, 9.0]
		var alt := [9.0, 9.0, 9.0]
		for k in 3:
			var e0: Vector3 = p[(k + 1) % 3]
			var e1: Vector3 = p[(k + 2) % 3]
			var L := e0.distance_to(e1)
			if L < 1e-5:
				continue
			var h := ((p[k] as Vector3) - e0).cross(e1 - e0).length() / L
			var q0 := Vector3i((e0 * 2000.0).round())
			var q1 := Vector3i((e1 * 2000.0).round())
			var ch := [q0, q1] if q0 < q1 else [q1, q0]
			for o in lati[ch]:
				var t2: int = o / 3
				if t2 == t or fn[t].dot(fn[t2]) > 0.86:
					continue
				var opp := V[I[o]]
				var lato := (opp - e0).dot(fn[t])
				if lato < -1e-4:
					d[k] = 1.0
					alt[k] = h
				elif lato > 1e-4:
					d[k] = -1.0
					alt[k] = h
				break
		for k in 3:
			var i := I[t * 3 + k]
			v2.append(V[i])
			n2.append(N[i])
			u2.append(U[i] if U.size() else Vector2.ZERO)
			for j in 3:
				if d[j] == 9.0:
					c2.append(9.0)
				else:
					c2.append(d[j] * alt[j] if j == k else (0.0 if d[j] > 0.0 else -1e-6))
			c2.append(0.0)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v2
	out[Mesh.ARRAY_NORMAL] = n2
	out[Mesh.ARRAY_TEX_UV] = u2
	out[Mesh.ARRAY_CUSTOM0] = c2
	return out


func _luci(radice: Node) -> void:
	for l in radice.find_children("*", "Light3D", true, false):
		l.visible = false
	var i := 0
	for n in radice.find_children("luce_emergenza_*_luce*", "Node3D", true, false):
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.05, 0.03)
		o.light_energy = 2.8
		o.omni_range = 4.2
		o.omni_attenuation = 1.8
		o.light_specular = 0.5
		o.shadow_enabled = i % 2 == 0
		add_child(o)
		o.global_position = (n as Node3D).global_position
		i += 1
	print("luci rosse ", i)
	var ne := OmniLight3D.new()
	ne.light_color = Color(0.76, 0.98, 0.9)
	ne.light_energy = 6.0 * 0.4
	ne.omni_range = 7.5
	ne.omni_attenuation = 1.4
	ne.shadow_enabled = true
	ne.shadow_blur = 1.5
	add_child(ne)
	ne.position = Vector3(10.0, 2.36, -1.3)
	# il neon della partita vera e' a x 10; nella prova se ne accende uno anche a x 15,5 per vedere il muro (uguale nei due modi)
	var n2 := ne.duplicate() as OmniLight3D
	n2.light_energy = 6.0 * 0.4 * 0.7
	add_child(n2)
	n2.position = Vector3(15.5, 2.18, -1.3)
	for m in radice.find_children("*plafoniera*", "MeshInstance3D", true, false) + radice.find_children("neon_*", "MeshInstance3D", true, false) + radice.find_children("luce_emergenza*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ambiente() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.1, 0.17, 0.19)
	e.ambient_light_energy = 0.85
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.set("tonemap_agx_contrast", 1.2)
	e.ssao_enabled = true
	e.ssao_radius = 0.9
	e.ssao_detail = 0.7
	e.ssao_light_affect = 0.15
	e.ssr_enabled = true
	e.ssr_max_steps = 48
	e.ssr_fade_in = 0.1
	e.ssr_fade_out = 1.5
	e.ssr_depth_tolerance = 0.2
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)


func _fiumi() -> void:
	var f := FileAccess.open("res://tex/fiumi.bin", FileAccess.READ)
	var n := f.get_32()
	var m := f.get_32()
	var d := f.get_buffer(n * 8 * 4).to_float32_array()
	var seg := f.get_buffer(m * 2 * 4).to_int32_array()
	const LATI := 5
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var T := PackedFloat32Array()
	var C := PackedFloat32Array()
	var I := PackedInt32Array()
	var padre := PackedInt32Array()
	padre.resize(n)
	padre.fill(-1)
	for i in m:
		padre[seg[i * 2 + 1]] = seg[i * 2]
	for i in n:
		var p := Vector3(d[i * 8], d[i * 8 + 1], d[i * 8 + 2])
		var nn := Vector3(d[i * 8 + 3], d[i * 8 + 4], d[i * 8 + 5])
		var r := d[i * 8 + 6]
		var q := padre[i]
		var tg := (p - Vector3(d[q * 8], d[q * 8 + 1], d[q * 8 + 2])) if q >= 0 else Vector3.UP
		tg = (tg - nn * tg.dot(nn)).normalized() if tg.length() > 1e-5 else Vector3.UP
		var lato := tg.cross(nn).normalized()
		for k in LATI:
			var a := PI * k / float(LATI - 1)
			var o := lato * cos(a) * r * 1.2 + nn * (sin(a) * r * 1.05 - r * 0.12)
			V.append(p + o)
			N.append((lato * cos(a) + nn * sin(a)).normalized())
			T.append_array([tg.x, tg.y, tg.z, 1.0])
			C.append_array([o.x, o.y, o.z, d[i * 8 + 7]])
	for i in m:
		var a := seg[i * 2] * LATI
		var b := seg[i * 2 + 1] * LATI
		for k in LATI - 1:
			I.append_array([a + k, b + k, a + k + 1, a + k + 1, b + k, b + k + 1])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = V
	ar[Mesh.ARRAY_NORMAL] = N
	ar[Mesh.ARRAY_TANGENT] = T
	ar[Mesh.ARRAY_CUSTOM0] = C
	ar[Mesh.ARRAY_INDEX] = I
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shader/jub_lei.gdshader")
	mat.set_shader_parameter("rumore", _tex("tex/M_01.png"))
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-1, -1, -4), Vector3(25, 5, 6))
	add_child(mi)
	print("fiumi: vertici ", V.size(), " triangoli ", I.size() / 3)


func _cera() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(1.4, 0.7)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.position = Vector3(14.35, 1.47, -2.597)
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/jub_cera.gdshader")
	m.set_shader_parameter("disegno", _tex("tex/disegno.png"))
	m.set_shader_parameter("bagnato", _tex("tex/viva.png"))
	m.set_shader_parameter("rett", RETT)
	m.set_shader_parameter("rumore", _tex("tex/M_01.png"))
	m.set_shader_parameter("quanto", cera)
	mi.material_override = m
	mat_cera = m
	add_child(mi)


## Un muro a tutto schermo (4 x 2,25 m a 2 m), due luci senza ombre, niente effetti: millisecondi per fotogramma a turno.
func _banco() -> void:
	_biblioteca()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var q := [Vector3(12.0, 2.6, -2.6), Vector3(17.0, 2.6, -2.6), Vector3(17.0, 0.0, -2.6), Vector3(12.0, 0.0, -2.6)]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3(0, 0, 1))
		st.set_uv(Vector2(q[i].x, -q[i].y) / 1.5)
		st.add_vertex(q[i])
	st.index()
	st.generate_tangents()
	var base := st.commit()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, con_bordi(base, 0), [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var piatto := StandardMaterial3D.new()
	piatto.albedo_color = Color(0.5, 0.5, 0.45)
	var tri := StandardMaterial3D.new()
	var T := "modelli/texture/"
	tri.albedo_texture = _tex(T + "cemento_col.jpg")
	tri.normal_enabled = true
	tri.normal_texture = _tex(T + "cemento_nrm.jpg")
	tri.roughness_texture = _tex(T + "cemento_met-cemento_rgh.jpg")
	tri.uv1_triplanar = true
	tri.uv1_world_triplanar = true
	var prove := {"tinta unita": [base, piatto], "triplanare di Godot (infermeria, pozze, risalita)": [base, tri],
			"parete.gdshader (interni oggi)": [base, _vecchio("lamiera_crema")], "jub_superficie, lei spenta": [am, _nuovo(Color(0.55, 0.52, 0.44))]}
	var mi := MeshInstance3D.new()
	add_child(mi)
	for x in [13.5, 15.5]:
		var o := OmniLight3D.new()
		o.position = Vector3(x, 1.8, -1.2)
		o.omni_range = 5.0
		add_child(o)
	var cam := Camera3D.new()
	cam.fov = 58.0
	add_child(cam)
	cam.look_at_from_position(Vector3(14.5, 1.3, -0.75), Vector3(14.5, 1.3, -2.6))
	cam.current = true
	var tempi := {}
	for giro in 7:
		for n in prove:
			mi.mesh = prove[n][0]
			mi.material_override = prove[n][1]
			for i in 3:
				await get_tree().process_frame
			var a := Time.get_ticks_usec()
			for i in 6:
				await get_tree().process_frame
			if not tempi.has(n):
				tempi[n] = []
			tempi[n].append((Time.get_ticks_usec() - a) / 6000.0)
	for n in tempi:
		var v: Array = tempi[n]
		v.sort()
		print("BANCO %-55s mediana %.1f ms, minimo %.1f ms" % [n, v[v.size() / 2], v[0]])
	get_tree().quit()
