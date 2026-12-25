extends SceneTree
# Prove del reparto atmosfera (solo scratchpad): pezzi veri della sala + oblo' col mare, pioggia dai buchi, rollio.
# godot --path . --script prova.gd -- <uscita.jpg> <vista> <rollio_gradi> <lampo> <t> [opzioni: prima ombra disegno]
var arg: PackedStringArray
var radice: Node3D
var env: Environment
const BUCHI := [Vector3(6.89, 15.65, -10.66), Vector3(1.04, 14.53, -15.60), Vector3(-3.24, 17.26, -8.95), Vector3(-3.95, 17.26, -8.24),
	Vector3(-12.20, 13.22, -3.80), Vector3(-6.76, 14.53, 3.24), Vector3(1.04, 14.53, 5.60), Vector3(1.96, 17.73, -2.61)]
const LASTRE := [1.75, 2.09, 1.0, 1.0, 2.41, 2.09, 2.09, 0.61]
const VISTE := {
	"ingresso": [Vector3(0.0, 1.6, 18.6), Vector3(-8.0, 2.2, -4.0)],
	"ovest": [Vector3(-14.5, 1.6, 12.5), Vector3(-20.0, 1.55, 3.0)],
	"oblo": [Vector3(-18.2, 1.6, 9.9), Vector3(-20.07, 1.5, 9.0)],
	"vasca": [Vector3(-8.0, 1.6, 9.5), Vector3(-15.0, 0.2, 0.0)],
	"buco": [Vector3(1.2, 1.6, 7.6), Vector3(-3.0, 4.6, -8.0)],
	"oblo_vicino": [Vector3(-19.0, 1.62, 9.25), Vector3(-20.07, 1.52, 9.0)],
	"oblo_fila": [Vector3(-16.8, 1.6, 11.6), Vector3(-20.0, 1.5, 6.4)],
	"conca": [Vector3(4.6, 1.75, 5.4), Vector3(-1.0, -1.2, -5.0)],
	"fiato": [Vector3(3.6, 1.6, 6.6), Vector3(-5.5, 2.6, -4.0)],
	"pavimento": [Vector3(3.0, 1.6, 17.5), Vector3(-6.0, 0.0, 3.0)],
}
func _initialize() -> void:
	arg = OS.get_cmdline_user_args()
	_run.call_deferred()
func glb(p: String) -> Node3D:
	var d := GLTFDocument.new(); var st := GLTFState.new()
	d.append_from_file(p, st)
	var n := d.generate_scene(st) as Node3D
	for c in n.find_children("*", "Node3D", true, false):
		if String(c.name).contains("convcolonly") or String(c.name).contains("colonly"): c.queue_free()
	return n
var luna: DirectionalLight3D
var fulmine: DirectionalLight3D
var vetro: ShaderMaterial
var cup: ShaderMaterial
var obloi: MeshInstance3D
var i_vetro := 0
var piove: Array = []       # [nodo pioggia, piastra, volume, buco, y]
var ombra_mi: MeshInstance3D
var cam: Camera3D
var sospese: MultiMeshInstance3D
var rosa: OmniLight3D
func _sospese() -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
	var q := QuadMesh.new(); q.size = Vector2(1, 1); mm.mesh = q; mm.instance_count = 5200
	for k in mm.instance_count:
		mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3.ZERO)); mm.set_instance_custom_data(k, Color(randf(), randf(), randf(), randf()))
	sospese = MultiMeshInstance3D.new(); sospese.multimesh = mm; radice.add_child(sospese); sospese.position = Vector3(-1.0, 10.0, -3.0)
	var m := ShaderMaterial.new(); m.shader = load("res://nave/pioggia_buco.gdshader"); m.set_shader_parameter("lastra", Vector2(18.0, 20.0)); m.set_shader_parameter("ferma", 1.0)
	sospese.material_override = m; sospese.extra_cull_margin = 40.0
	rosa = OmniLight3D.new(); radice.add_child(rosa); rosa.position = Vector3(-3.2, 1.7, -3.2); rosa.light_color = Color(1.0, 0.45, 0.75); rosa.light_energy = 5.0; rosa.omni_range = 11.0
	rosa.shadow_enabled = true; rosa.light_volumetric_fog_energy = 2.0
func _run() -> void:
	root.size = Vector2i(960, 540)
	radice = Node3D.new(); root.add_child(radice)
	for n in ["sala_architettura", "sala_cupola", "sala_piscina", "sala_oggetti", "sala_vasca_centrale"]:
		var g := glb("res://glb/%s.glb" % n); g.name = n; radice.add_child(g)
	await process_frame
	_materiali(false)
	_ambiente(0.0)
	_luci(Vector3.DOWN, 0.0, 0.0, false)
	_pioggia(Vector3.DOWN)
	_acqua()
	_ombra()
	_sospese()
	cam = Camera3D.new(); radice.add_child(cam); cam.fov = 62.0; cam.current = true
	for riga in arg:
		var c := riga.split(",")
		await _scatto(c[0], c[1], float(c[2]), float(c[3]), float(c[4]), c[5].split("+") if c.size() > 5 else PackedStringArray())
	quit()
func _scatto(nome: String, vista: String, gradi: float, lampo: float, t: float, op: PackedStringArray) -> void:
	var prima := op.has("prima")
	var a := deg_to_rad(gradi)
	var giu := Vector3(sin(a), -cos(a), 0.0).normalized()
	var az := -PI * 0.5 + 0.25
	RenderingServer.global_shader_parameter_set("nave_giu", Vector4(giu.x, giu.y, giu.z, 0.7))
	RenderingServer.global_shader_parameter_set("nave_moto", Vector4(a, 0, 0, t))
	RenderingServer.global_shader_parameter_set("nave_cielo", Vector4(lampo, az, 1.0, 0.6))
	obloi.set_surface_override_material(i_vetro, null if prima else vetro)
	obloi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if prima else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vetro.set_shader_parameter("disegno", 1.0 if op.has("disegno") else 0.0)
	vetro.set_shader_parameter("disegno_z", 9.0 if op.has("disegno") else 1e6)
	cup.set_shader_parameter("lampo", lampo)
	env.sky.sky_material.set_shader_parameter("lampo", lampo)
	var d := Vector3(0.25, -1.0, 0.18).normalized()
	if not prima:
		d = Basis(Quaternion(Vector3.DOWN, Vector3(giu.x * 2.0, giu.y, 0.0).normalized())) * d
	luna.look_at_from_position(Vector3.ZERO, d, Vector3.FORWARD)
	fulmine.visible = lampo > 0.0
	fulmine.light_energy = 7.0 * lampo * (0.4 if prima else 1.0)
	var el := deg_to_rad(66.0 if (prima or op.has("alto")) else 21.0)
	var v := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))
	fulmine.look_at_from_position(Vector3.ZERO, -v, Vector3.UP)
	for p in piove:
		var arrivo: Vector3 = p[3] + giu * ((p[3].y - p[4]) / -giu.y)
		for k in 3: (p[k] as Node3D).visible = not prima
		(p[1] as Node3D).position = arrivo + Vector3.UP * 0.02
		(p[2] as Node3D).position = (p[3] + arrivo) * 0.5
		(p[2] as Node3D).basis = Basis(Quaternion(Vector3.DOWN, giu))
	ombra_mi.visible = op.has("ombra")
	var fiato := op.has("fiato")
	for p in piove:
		((p[0] as MultiMeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("ferma", 1.0 if fiato else 0.0)
	sospese.visible = fiato; rosa.visible = fiato
	RenderingServer.global_shader_parameter_set("nave_richiamo", Vector4(rosa.position.x, rosa.position.y, rosa.position.z, 1.0 if fiato else 0.0))
	cam.look_at_from_position(VISTE[vista][0], VISTE[vista][1])
	if op.has("camera"): cam.rotate_object_local(Vector3.BACK, a * 0.15)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://scatti/%s.jpg" % nome, 0.9)
	print("SCATTO ", nome)
func _materiali(prima: bool) -> void:
	vetro = ShaderMaterial.new(); vetro.shader = load("res://nave/oblo_mare.gdshader")
	cup = ShaderMaterial.new(); cup.shader = load("res://addons/grafica/vetro_cupola.gdshader"); cup.set_shader_parameter("opacita", 0.16)
	for n in radice.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m == null: continue
			if m.resource_name == "M_amb_vetro_oblo" and String(mi.name).contains("obloi"):
				obloi = mi; i_vetro = i
			elif m.resource_name == "M_amb_vetro_cupola":
				mi.set_surface_override_material(i, cup); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif m.resource_name == "M_amb_pavimento" and m is BaseMaterial3D:
				(m as BaseMaterial3D).roughness = 0.35
func _ambiente(lampo: float) -> void:
	env = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate(true)
	env.glow_enabled = false; env.volumetric_fog_temporal_reprojection_enabled = false; env.ssil_enabled = false
	env.sky.sky_material.set_shader_parameter("lampo_dir", Vector3(-0.8, 0.4, 0.2))
	var we := WorldEnvironment.new(); we.environment = env; radice.add_child(we)
func _luci(giu: Vector3, lampo: float, az: float, prima: bool) -> void:
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://sala_dati.json"))
	for l in dati["luci"]:
		var nome: String = l["nome"]
		if not l.has("godot"): continue
		var g: Array = l["godot"]; var p := Vector3(g[0], g[1], g[2])
		if nome.begins_with("luce_emergenza"):
			var o := OmniLight3D.new(); radice.add_child(o); o.position = p; o.light_color = Color(1.0, 0.035, 0.02)
			o.light_energy = 5.5; o.omni_range = 7.0; o.omni_attenuation = 1.8; o.light_volumetric_fog_energy = 2.5
		elif nome.begins_with("luce_neon"):
			var s := SpotLight3D.new(); radice.add_child(s); s.position = p; s.rotation_degrees.x = -90; s.light_color = Color(0.78, 1.0, 0.9)
			s.light_energy = 3.0 * 0.4; s.spot_range = 8.0; s.spot_angle = 62.0; s.spot_angle_attenuation = 1.2; s.light_volumetric_fog_energy = 0.6
	luna = DirectionalLight3D.new(); radice.add_child(luna); luna.light_color = Color(0.55, 0.66, 1.0); luna.light_energy = 0.3
	luna.shadow_enabled = true; luna.light_angular_distance = 1.3; luna.directional_shadow_max_distance = 60.0; luna.light_volumetric_fog_energy = 0.35
	fulmine = DirectionalLight3D.new(); radice.add_child(fulmine); fulmine.light_color = Color(0.74, 0.82, 1.0); fulmine.shadow_enabled = true
	fulmine.light_angular_distance = 0.2; fulmine.directional_shadow_max_distance = 60.0; fulmine.light_volumetric_fog_energy = 1.2; fulmine.visible = false
func _pioggia(giu: Vector3) -> void:
	var sh := ShaderMaterial.new(); sh.shader = load("res://nave/pioggia_buco.gdshader")
	var ce := ShaderMaterial.new(); ce.shader = load("res://nave/cerchi_pioggia.gdshader")
	for i in BUCHI.size():
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
		var q := QuadMesh.new(); q.size = Vector2(1, 1); mm.mesh = q; mm.instance_count = 260
		for k in mm.instance_count:
			mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3.ZERO)); mm.set_instance_custom_data(k, Color(randf(), randf(), randf(), randf()))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; radice.add_child(mi); mi.position = BUCHI[i]
		var m := sh.duplicate() as ShaderMaterial; m.set_shader_parameter("lastra", Vector2(LASTRE[i], 1.6))
		var y := 0.0
		if absf(BUCHI[i].x) < 7.0 and BUCHI[i].z > -13.0 and BUCHI[i].z < 5.0: y = -1.6 if BUCHI[i].z > -6.0 else -0.8
		m.set_shader_parameter("fino_a", y); mi.material_override = m; mi.extra_cull_margin = 30.0
		var arrivo: Vector3 = BUCHI[i] + giu * ((BUCHI[i].y - y) / -giu.y)
		var pia := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(LASTRE[i] + 0.8, 2.4); pia.mesh = pm; pia.material_override = ce
		radice.add_child(pia); pia.position = arrivo + Vector3.UP * 0.02
		var fv := FogVolume.new(); fv.shape = RenderingServer.FOG_VOLUME_SHAPE_CYLINDER; fv.size = Vector3(LASTRE[i] + 0.6, BUCHI[i].y - y, 2.2)
		var fm := FogMaterial.new(); fm.density = 0.05; fm.albedo = Color(0.75, 0.82, 0.9); fm.edge_fade = 0.7; fv.material = fm; radice.add_child(fv)
		fv.position = (BUCHI[i] + arrivo) * 0.5
		piove.append([mi, pia, fv, BUCHI[i], y])
func _acqua() -> void:
	var wb = load("res://addons/acqua/scripts/water_body.gd").new()
	wb.size = Vector2(7.0, 10.0); wb.level = -0.22; wb.bottom = -1.1; wb.max_level = -0.1; wb.simulate_ripples = false; wb.capture_env_cubemap = false
	wb.style = load("res://addons/acqua/presets/stile_3_scura.tres")
	radice.add_child(wb); wb.position = Vector3(-12.5, 0.0, 2.0)
	var l := OmniLight3D.new(); radice.add_child(l); l.position = Vector3(-12.5, -0.7, -1.5); l.light_color = Color(0.2, 0.9, 0.75); l.light_energy = 3.0; l.omni_range = 6.0
# la cosa fuori: nastri stesi sulla cupola, solo ombra
func _ombra() -> void:
	var c := Vector3(0.0, -0.114, -5.0); var R := 18.35
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 9:
		var a0 := TAU * k / 9.0 + 0.3; var prec: Array = []
		for i in 41:
			var u := i / 40.0
			var phi := lerpf(0.02, 0.86, u); var th := a0 + 0.55 * sin(u * 3.0 + k * 1.7) + 0.12 * sin(u * 9.0 + k)
			var w := lerpf(0.85, 0.16, pow(u, 0.8)) * (1.0 + 0.18 * sin(u * 30.0 + k * 2.0))
			var n := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var tan := Vector3(-sin(th), 0.0, cos(th))
			var p := c + n * R
			if i > 0:
				for v in [prec[0], prec[1], p + tan * w, prec[0], p + tan * w, p - tan * w]: st.add_vertex(v)
			prec = [p - tan * w, p + tan * w]
	for i in 48:   # il corpo sulla cima
		var b0 := TAU * i / 48.0; var b1 := TAU * (i + 1) / 48.0
		st.add_vertex(c + Vector3.UP * (R + 0.3)); st.add_vertex(c + Vector3(cos(b0) * 3.1, R - 0.1, sin(b0) * 2.6)); st.add_vertex(c + Vector3(cos(b1) * 3.1, R - 0.1, sin(b1) * 2.6))
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var m := StandardMaterial3D.new(); m.cull_mode = BaseMaterial3D.CULL_DISABLED; mi.material_override = m; radice.add_child(mi); ombra_mi = mi
