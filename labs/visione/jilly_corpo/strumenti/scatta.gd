extends SceneTree
## Banco di prova del corpo di Jilly. Argomenti: modo=oggi|vivo  scena=statua|oblo|fossa|presa|occhio  uscita=nome  t=secondi  stato=...
var arg := {"modo": "oggi", "scena": "statua", "uscita": "prova", "t": "0.6", "stato": "", "w": "1280", "h": "720", "n": "10"}
var lei: Node3D
var ap: AnimationPlayer
var cam: Camera3D
var conta := 0
var radice: Node3D
const M := "res://assets/models/medusa/"

var base := {}
var lista: Array = []
var _avviato := false
var _misure: Array[float] = []

func _initialize() -> void:
	base = arg.duplicate()
	var rl := ""
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		if p.size() == 2:
			base[p[0]] = p[1]
			if p[0] == "lista":
				rl = p[1]
	if rl != "":
		for riga in FileAccess.get_file_as_string(rl).split("\n", false):
			if riga.begins_with("#"):
				continue
			var d := base.duplicate()
			for a in riga.split(" ", false):
				var p := a.split("=")
				if p.size() == 2:
					d[p[0]] = p[1]
			lista.append(d)
	else:
		lista.append(base)

func _monta() -> void:
	arg = lista.pop_front()
	conta = 0
	if radice:
		radice.queue_free()
		root.remove_child(radice)
	if not _avviato:
		_avviato = true
		var sv := SubViewport.new()
		sv.size = Vector2i(8, 8)
		sv.own_world_3d = true
		sv.use_taa = true
		sv.render_target_update_mode = SubViewport.UPDATE_ONCE
		var c0 := Camera3D.new()
		sv.add_child(c0)
		root.add_child(sv)
		c0.current = true
		RenderingServer.force_draw(false)
		sv.queue_free()
	root.size = Vector2i(int(arg.w), int(arg.h))
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	root.positional_shadow_atlas_size = 4096
	radice = Node3D.new()
	root.add_child(radice)
	_ambiente()
	var vivo: bool = arg.modo == "vivo"
	var ps := load(M + (arg.get("modello", "medusa_viva.glb") if vivo else "medusa.glb")) as PackedScene
	lei = ps.instantiate()
	radice.add_child(lei)
	ap = lei.find_child("AnimationPlayer", true, false)
	ap.add_animation_library(&"inseguimento", load(M + "medusa_inseguimento.res"))
	if vivo:
		load("res://vivo.gd").call("vesti", lei, arg)
	else:
		_vesti_oggi()
	call("_scena_" + String(arg.scena))
	cam.current = true

func _ambiente() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.004, 0.006, 0.01)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.06, 0.1, 0.11)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_agx_contrast = 1.15
	e.ssao_enabled = true
	e.ssao_radius = 1.4
	e.ssao_intensity = 2.4
	e.ssao_power = 1.7
	e.ssr_enabled = false
	e.glow_enabled = false
	e.volumetric_fog_enabled = arg.get("nebbia", "0") == "1"
	e.volumetric_fog_density = 0.015
	var we := WorldEnvironment.new()
	we.environment = e
	radice.add_child(we)
	cam = Camera3D.new()
	cam.fov = 62.0
	radice.add_child(cam)

func _vesti_oggi() -> void:
	var bagnata := {"M_capelli": "medusa_capelli_bagnata", "M_ciocche": "medusa_ciocche_bagnata", "M_mani": "medusa_mani_bagnata",
		"M_occhio_bulbo": "medusa_occhio", "M_orbita": "medusa_orbita_bagnata", "M_pelle": "medusa_pelle_bagnata",
		"M_tentacoli": "medusa_tentacoli_bagnata", "M_campana": "medusa_campana", "M_palpebre": "medusa_palpebre_bagnata"}
	for mi: MeshInstance3D in lei.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var n := mi.mesh.surface_get_material(s).resource_name
			if bagnata.has(n):
				mi.set_surface_override_material(s, load(M + bagnata[n] + ".tres"))
		if String(mi.name) in ["Medusa_Gola", "Medusa_Denti", "Medusa_Strappo"]:
			mi.visible = arg.scena in ["presa"]
	if arg.scena == "presa":
		_occhio("venatura", 1.0)

func _occhio(p: String, v: float) -> void:
	var o := lei.find_child("Medusa_Occhio", true, false) as MeshInstance3D
	var m := (o.get_active_material(0) as ShaderMaterial).duplicate() as ShaderMaterial
	m.set_shader_parameter(p, v)
	o.set_surface_override_material(0, m)

func _omni(p: Vector3, c: Color, en: float, r: float, ombre := false, padre: Node = null) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = en
	l.omni_range = r
	l.shadow_enabled = ombre
	l.light_volumetric_fog_energy = 2.0
	(padre if padre else radice).add_child(l)
	l.position = p
	return l

## La luce di lei com'e' nella proposta: un cuore dentro la campana (le ombre le fanno solo i tentacoli) e la gola quando si apre.
const STRATO_CORPO := 1 << 17
const STRATO_BOCCA := 1 << 18
func _luci_vive(cuore := 3.0, gola := 0.0) -> void:
	for mi: MeshInstance3D in lei.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name) in ["Medusa_Gola", "Medusa_Denti", "Medusa_Strappo"]:
			mi.layers = STRATO_BOCCA
		elif mi.name != "Medusa_Tentacoli":
			mi.layers = STRATO_CORPO
	var sk := lei.find_child("Skeleton3D", true, false) as Skeleton3D
	var ba := BoneAttachment3D.new()
	ba.bone_name = "campana"
	sk.add_child(ba)
	var l := _omni(Vector3.ZERO, Color(1.0, 0.36, 0.62), cuore, 9.0, true, ba)
	l.shadow_caster_mask = 0xFFFFFFFF & ~(STRATO_CORPO | STRATO_BOCCA)
	l.light_size = 0.25
	l.light_cull_mask = 0xFFFFFFFF & ~STRATO_BOCCA
	l.global_position = lei.global_transform * (sk.get_bone_global_pose(sk.find_bone("campana")).origin + Vector3(0, -0.35, 0))
	if gola > 0.0:
		var bt := BoneAttachment3D.new()
		bt.bone_name = "testa"
		sk.add_child(bt)
		var g := _omni(Vector3.ZERO, Color(1.0, 0.30, 0.52), gola, 1.7, false, bt)
		g.global_position = lei.global_transform * (sk.get_bone_global_pose(sk.find_bone("occhio")).origin + sk.get_bone_global_pose(sk.find_bone("occhio")).basis.y.normalized() * 0.12 + Vector3(0, -0.36, 0))
		g.light_size = 0.12
		g.light_cull_mask = 0xFFFFFFFF & ~STRATO_BOCCA

## L'acqua torbida dietro di lei accesa dalla sua luce: lei diventa sagoma (nel gioco: i veli di ObloLei, la nebbia o il volume d'acqua).
func _acqua_accesa(z: float, forza: float) -> void:
	for k in 2:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(9, 9)
		q.mesh = qm
		var m := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = "shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled; uniform float forza; uniform sampler3D trama : repeat_enable, filter_linear; uniform vec3 rosa : source_color; void fragment(){ vec2 p=(UV-0.5)*9.0; float d=length((p-vec2(0.0,1.6))*vec2(1.0,0.75)); float n=texture(trama, vec3(p*0.32,0.3)).b; float n2=texture(trama, vec3(p*0.9,0.7)).b; float g=exp(-d*0.95)*(0.35+1.3*n*n2*2.0); ALBEDO=rosa*g*forza*6.0; ALPHA=clamp(0.25+g,0.0,1.0)*0.7; }"
		m.shader = sh
		m.set_shader_parameter("forza", forza)
		m.set_shader_parameter("rosa", Color(1.0, 0.36, 0.62))
		m.set_shader_parameter("trama", load("res://vivo.gd").call("trama"))
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		radice.add_child(q)
		q.position = Vector3(0, 4.0, z - 0.45 * k)

func _spot(p: Vector3, verso: Vector3, c: Color, en: float, ang: float, ombre := true) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = c
	l.light_energy = en
	l.spot_range = 14.0
	l.spot_angle = ang
	l.shadow_enabled = ombre
	radice.add_child(l)
	l.look_at_from_position(p, verso, Vector3.UP)
	return l

func _nascondi(nome: String) -> void:
	(lei.find_child(nome, true, false) as Node3D).visible = false

func _posa(nome: String, t: float) -> void:
	if arg.get("via", "") != "":
		_nascondi(arg.via)
	if ap.has_animation(nome):
		ap.play(nome)
		ap.seek(t, true)
		ap.pause()
	else:
		push_error("niente animazione " + nome)

func _muro(z: float, c := Color(0.12, 0.13, 0.14)) -> void:
	var q := MeshInstance3D.new()
	var pm := QuadMesh.new()
	pm.size = Vector2(30, 14)
	q.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	q.material_override = m
	radice.add_child(q)
	q.position = Vector3(0, 5, z)

## Lontano nel tunnel: sagoma a D metri, buio, una lampada debole di lato.
func _scena_lontano() -> void:
	_posa(arg.get("anim", "inseguimento/insegue_aperta"), float(arg.t))
	_muro(-10.0, Color(0.05, 0.08, 0.09))
	if arg.modo == "oggi":
		_omni(Vector3(0, 2.6, 0.9), Color(1.0, 0.35, 0.6), 6.0, 9.0, true, lei)
	else:
		_luci_vive(3.0, 1.0)
		_acqua_accesa(-1.6, float(arg.get("acqua", "0.05")))
	_omni(Vector3(4.5, 3.0, 3.0), Color(0.35, 0.8, 0.85), 1.2, 6.0)
	var d := float(arg.get("d", "14"))
	cam.look_at_from_position(Vector3(0.6, 1.9, d), Vector3(0, 2.6, 0))

func _scena_statua() -> void:
	_posa("statua", 0.0)
	_muro(-4.0)
	_spot(Vector3(2.5, 6.0, 4.5), Vector3(0, 3.4, 0), Color(0.75, 0.85, 1.0), 5.0, 26.0)
	_omni(Vector3(4.0, 2.0, -2.5), Color(1.0, 0.08, 0.05), 3.0, 9.0)
	if arg.modo == "vivo" and arg.stato != "statua" and arg.stato != "finta":
		_luci_vive(float(arg.get("luce", "2.0")))
	cam.look_at_from_position(Vector3(0.7, 1.7, 5.2), Vector3(0.0, 2.75, 0.0))
	if arg.get("guanti", "0") != "0":
		_guanti(int(arg.guanti))

## I guanti del giocatore dentro la campana: uno per ogni volta che l'ha preso.
func _guanti(n: int) -> void:
	var ps := load("res://guanto/guanto_destro.glb") as PackedScene
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in n:
		var g := ps.instantiate() as Node3D
		radice.add_child(g)
		var a := k * 2.399963
		var rr := 0.30 + 0.16 * rng.randf()
		var b := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)) * Basis.from_scale(Vector3.ONE * float(arg.get("gscala", "1.0")))
		g.transform = Transform3D(b, Vector3(cos(a) * rr, 2.0 + 0.20 * rng.randf(), sin(a) * rr) - b * Vector3(0.017, -0.248, 0.522))
		if k == 0:
			for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
				print("guanto aabb ", m.get_aabb(), " tri ", m.mesh.get_faces().size() / 3)

## I pesci rossi: pezzi della giacca arancione del giocatore, uno per ogni volta che lei l'ha preso.
func _pesci(n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.36, 0.05)
	m.roughness = 0.55
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = Color(1.0, 0.35, 0.08)
	for k in n:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx := 14
		var ny := 5
		var pt := []
		var fase := rng.randf() * TAU
		for i in nx + 1:
			for j in ny + 1:
				var u := float(i) / nx
				var w := float(j) / ny * 2.0 - 1.0
				var largo := (0.055 * sin(PI * pow(u, 0.62)) + 0.050 * smoothstep(0.62, 1.0, u)) * (1.0 + 0.25 * sin(i * 5.1 + j * 3.3 + k))
				var x: float = (u - 0.5) * 0.24 + (0.010 * sin(j * 7.0 + k * 2.0) if u > 0.93 else 0.0)
				pt.append(Vector3(x, w * largo, 0.035 * sin(u * 5.0 + fase) * u + 0.012 * sin(w * 3.0 + u * 6.0)))
		for i in nx:
			for j in ny:
				var a: Vector3 = pt[i * (ny + 1) + j]
				var b: Vector3 = pt[(i + 1) * (ny + 1) + j]
				var c: Vector3 = pt[(i + 1) * (ny + 1) + j + 1]
				var d: Vector3 = pt[i * (ny + 1) + j + 1]
				for v in [a, b, c, a, c, d]:
					st.add_vertex(v)
		st.index()
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = m
		radice.add_child(mi)
		var a0 := k * 2.399963 + 0.4
		var rr := 0.24 + 0.22 * rng.randf()
		mi.position = Vector3(cos(a0) * rr, 1.98 + 0.34 * rng.randf(), sin(a0) * rr)
		mi.rotation = Vector3(rng.randf_range(-0.3, 0.3), -a0 + PI * 0.5 + rng.randf_range(-0.3, 0.3), rng.randf_range(-0.35, 0.35))

## Primo piano di una mano (le pozze, il vetro): d dalla mano destra.
func _scena_mano() -> void:
	_posa("inseguimento/oblo_schiacciata", 0.5)
	_muro(-1.75, Color(0.05, 0.07, 0.07))
	if arg.modo == "oggi":
		_omni(Vector3(0, 2.6, 0.4), Color(1.0, 0.35, 0.6), 4.0, 7.0, true, lei)
	else:
		_luci_vive(3.0)
		_acqua_accesa(-0.75, 0.13)
	await process_frame
	await process_frame
	var sk := lei.find_child("Skeleton3D", true, false) as Skeleton3D
	var o := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("medio_1.R"))).origin
	_omni(o + Vector3(0.5, 0.5, 0.9), Color(1.0, 0.75, 0.55), 0.7, 3.0)
	cam.fov = 45.0
	cam.look_at_from_position(o + Vector3(0.08, 0.02, 1.0).normalized() * float(arg.get("d", "0.45")), o, Vector3.UP)

func _scena_viso() -> void:
	_posa("statua", 0.0)
	_muro(-4.0)
	_spot(Vector3(2.5, 6.0, 4.5), Vector3(0, 3.4, 0), Color(0.75, 0.85, 1.0), 5.0, 26.0)
	_omni(Vector3(4.0, 2.0, -2.5), Color(1.0, 0.08, 0.05), 3.0, 9.0)
	cam.fov = 40.0
	cam.look_at_from_position(Vector3(0.45, 3.75, 2.0), Vector3(0.0, 3.8, 0.0))
	if arg.get("campana", "0") == "1":
		if arg.modo == "vivo" and not arg.stato in ["statua", "finta"]:
			_luci_vive(2.0)
		cam.look_at_from_position(Vector3(0.5, 2.05, 2.6), Vector3(0.0, 2.1, 0.0))
		if arg.get("guanti", "0") != "0":
			_guanti(int(arg.guanti))
		if arg.get("pesci", "0") != "0":
			_pesci(int(arg.pesci))

## Come negli oblò: buio, la sua luce rosa (LeiOblo._luce: 4,0, portata 7, a (0; 2,6; 0,4)), il rosso del corridoio davanti.
## Primo piano dell'occhio dietro il vetro: d = distanza della camera dalla cornea.
func _scena_occhio() -> void:
	_posa("inseguimento/oblo_occhio", 0.5)
	_muro(-1.75, Color(0.05, 0.07, 0.07))
	if arg.modo == "oggi":
		_omni(Vector3(0, 2.6, 0.4), Color(1.0, 0.35, 0.6), 4.0, 7.0, true, lei)
	else:
		_luci_vive(3.0)
		_acqua_accesa(-0.75, 0.10)
	await process_frame
	await process_frame
	var sk := lei.find_child("Skeleton3D", true, false) as Skeleton3D
	var o := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("occhio"))
	var p := o.origin + o.basis.y.normalized() * 0.1
	_omni(p + Vector3(0.9, 0.7, 1.4), Color(1.0, 0.12, 0.06), 1.0, 6.0)
	cam.fov = float(arg.get("fov", "62"))
	cam.look_at_from_position(p + (o.basis.y.normalized() + Vector3(0.10, 0.02, 0.0)).normalized() * float(arg.get("d", "0.6")), p, Vector3.UP)

func _scena_oblo() -> void:
	_posa("inseguimento/oblo_" + arg.get("posa", "schiacciata"), float(arg.t))
	_muro(-1.75, Color(0.05, 0.07, 0.07))
	if arg.modo == "oggi":
		_omni(Vector3(0, 2.6, 0.4), Color(1.0, 0.35, 0.6), 4.0, 7.0, true, lei)
	else:
		_luci_vive(float(arg.get("luce", "3.0")))
		_acqua_accesa(-0.75, float(arg.get("acqua", "0.10")))
	_omni(Vector3(1.5, 5.6, 4.0), Color(1.0, 0.12, 0.06), 1.2, 7.0)
	if arg.modo == "vivo":
		_omni(Vector3(-0.9, 5.3, -0.2), Color(1.0, 0.36, 0.62), 1.6, 3.0)      # il controluce dell'acqua accesa sui capelli e sulle spalle
	cam.look_at_from_position(Vector3(0.35, 4.55, 2.55), Vector3(0.0, 4.55, 0.95))

func _scena_fossa() -> void:
	_posa("affacciata", 0.0)
	for mi: MeshInstance3D in lei.find_children("*", "MeshInstance3D", true, false):
		var k := mi.find_blend_shape_by_name("campana_schiaccia")
		if k >= 0:
			mi.set_blend_shape_value(k, 1.0)
	var acqua := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 7)
	acqua.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.01, 0.03, 0.035, 0.82)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.04
	acqua.material_override = m
	radice.add_child(acqua)
	acqua.position = Vector3(0, 0.88, -1.4)
	var bordo := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(12, 0.93, 0.35)
	bordo.mesh = bm
	var mb := StandardMaterial3D.new()
	mb.albedo_color = Color(0.10, 0.13, 0.2)
	mb.roughness = 0.25
	bordo.material_override = mb
	radice.add_child(bordo)
	bordo.position = Vector3(0, 0.455, 1.95)
	_muro(-9.0, Color(0.05, 0.05, 0.06))
	_omni(Vector3(-5.5, 4.0, -5.0), Color(1.0, 0.1, 0.06), 5.0, 12.0)
	_omni(Vector3(5.5, 4.0, -4.0), Color(1.0, 0.1, 0.06), 4.0, 12.0)
	_spot(Vector3(3.5, 6.5, 5.5), Vector3(0, 1.4, 1.6), Color(0.55, 0.7, 1.0), 2.0, 24.0)
	var l := _omni(Vector3(0.0, 0.45, 0.9), Color(1.0, 0.45, 0.75), 2.6 if arg.modo == "oggi" else float(arg.get("luce", "2.6")), 4.5)
	cam.look_at_from_position(Vector3(float(arg.get("cx", "0.5")), 1.65, float(arg.get("cz", "4.4"))), Vector3(0.0, 1.45, 1.6))

func _scena_presa() -> void:
	_posa(arg.get("anim", "inseguimento/presa"), float(arg.t))
	_muro(-6.0, Color(0.04, 0.04, 0.05))
	if arg.modo == "oggi":
		_omni(Vector3(0, 2.4, 0.9), Color(1.0, 0.35, 0.6), 6.0, 9.0, true, lei)
	else:
		_luci_vive(float(arg.get("luce", "3.0")), float(arg.get("gola", "1.6")))
	_omni(Vector3(-3.5, 4.0, 1.0), Color(1.0, 0.1, 0.06), 2.0, 9.0)
	var d := float(arg.get("d", "1.5"))
	await process_frame
	await process_frame
	var sk := lei.find_child("Skeleton3D", true, false) as Skeleton3D
	var b := sk.find_bone("occhio")
	var o := sk.global_transform * sk.get_bone_global_pose(b).origin
	var bocca := o + Vector3.DOWN * float(arg.get("giu", "0.22"))
	cam.look_at_from_position(bocca + Vector3(0.1, 0.05, 1.0).normalized() * d, bocca, Vector3.UP)

var _cb: Camera3D
var _cornea: ShaderMaterial
var _vp: SubViewport

## Il giocatore e i bambini come li vede lei (strati 19 e 20): sagome semplici per la prova.
func _riflesso(chi: String) -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(256, 256)
	_vp.world_3d = root.find_world_3d()
	_vp.positional_shadow_atlas_size = 0
	_vp.use_hdr_2d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	radice.add_child(_vp)
	_cb = Camera3D.new()
	_cb.fov = 100.0
	_cb.cull_mask = (1 << 19) | 1
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.006, 0.004)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.3, 0.12, 0.12)
	e.ambient_light_energy = 0.6
	_cb.environment = e
	_vp.add_child(_cb)
	var occhi := cam.global_position
	var terra := occhi.y - 1.6
	var gruppi: Array = []
	if chi == "adulto":
		gruppi = [[Vector3(0, 0, 0), 1.72, Color(0.12, 0.13, 0.15), Color(0.95, 0.55, 0.1)]]
	elif chi == "bambino":
		gruppi = [[Vector3(0, 0, 0.55), 1.12, Color(0.16, 0.12, 0.10), Color(1.0, 0.36, 0.04)]]
	elif chi == "dietro":
		gruppi = [[Vector3(0, 0, 0), 1.72, Color(0.12, 0.13, 0.15), Color(0.95, 0.55, 0.1)]]
		for k in 6:
			gruppi.append([Vector3(-1.5 + 0.6 * k, 0, 1.5 + 0.12 * (k % 2)), 1.0 + 0.08 * ((k * 7) % 4), Color(0.10, 0.16, 0.17), Color(0.10, 0.16, 0.17)])
	var avanti := (cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	var destra := (cam.global_basis.x * Vector3(1, 0, 1)).normalized()
	for g in gruppi:
		var h: float = g[1]
		var c: Vector3 = Vector3(occhi.x, terra, occhi.z) + destra * (g[0] as Vector3).x + avanti * (g[0] as Vector3).z
		var pezzi := [[0.55 * h, 0.115 * h, 0.52 * h, g[3]], [0.90 * h, 0.085 * h, 0.17 * h, Color(0.45, 0.34, 0.30)], [0.17 * h, 0.075 * h, 0.36 * h, g[2]]]
		for p in pezzi:
			var mi := MeshInstance3D.new()
			var cm := CapsuleMesh.new()
			cm.radius = p[1]
			cm.height = maxf(p[2], 2.0 * p[1])
			mi.mesh = cm
			var m := StandardMaterial3D.new()
			m.albedo_color = p[3]
			m.roughness = 0.8
			mi.material_override = m
			mi.layers = 1 << 19
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			radice.add_child(mi)
			mi.global_position = c + Vector3.UP * p[0]
	var lampada := _omni(occhi + avanti * 1.2 + Vector3.UP * 0.9 + destra * 0.8, Color(1.0, 0.35, 0.2), 3.0, 6.0)
	lampada.light_cull_mask = 1 << 19
	var fronte := _omni(occhi - avanti * 0.8 + Vector3.UP * 0.2, Color(1.0, 0.55, 0.75), 1.6, 4.0)
	fronte.light_cull_mask = 1 << 19

func _aggiorna_riflesso() -> void:
	if _cb == null or not is_instance_valid(_cb):
		return
	var sk := lei.find_child("Skeleton3D", true, false) as Skeleton3D
	var o := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("occhio"))
	_cb.look_at_from_position(o.origin + o.basis.y.normalized() * 0.1, cam.global_position - Vector3.UP * (0.45 if arg.riflesso == "bambino" else 0.25), Vector3.UP)
	for mi: MeshInstance3D in lei.find_children("Medusa_Cornea", "MeshInstance3D", true, false):
		_cornea = mi.get_active_material(0) as ShaderMaterial
		if _cornea:
			_cornea.set_shader_parameter("riflesso", _vp.get_texture())
			_cornea.set_shader_parameter("verso_riflesso", _cb.global_basis.inverse())
			_cornea.set_shader_parameter("apertura", 0.5 / tan(deg_to_rad(50.0)))
			_cornea.set_shader_parameter("forza_riflesso", float(arg.get("fr", "0.9")))

func _process(_d: float) -> bool:
	if radice == null:
		_monta()
		return false
	conta += 1
	if conta == 1:
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	if conta > 3:
		_misure.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	if conta == 4 and arg.get("riflesso", "") != "":
		_riflesso(arg.riflesso)
	_aggiorna_riflesso()
	if conta == int(arg.n):
		var im := root.get_texture().get_image()
		var f := "res://out/%s.png" % arg.uscita
		im.save_png(f)
		print("salvato ", f, " ", im.get_size(), " fotogrammi ", conta, " ms ", Time.get_ticks_msec(), " gpu_ms ", snappedf(_misure.min() if not _misure.is_empty() else 0.0, 0.1), " tri ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draw ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		_misure.clear()
		if lista.is_empty():
			return true
		_monta()
	return false
