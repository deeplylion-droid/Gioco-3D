extends Node3D
## Scatti ravvicinati del corpo di lei, coi materiali veri e la sua scena minima (il bordo, l'acqua): pochi secondi l'uno.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##     res://tests/lei/scatti_corpo.tscn -- lista=elenco.txt uscita=/percorso
## Ogni riga dell'elenco è uno scatto: nome=... luce=rossa|tempesta|sua|bianca vista=viso|busto|mano|tentacoli|statua|lontano
##   stato=bambola|curiosa|tenera|affamata|furiosa anim=... t=... d=... prima=1 (i materiali di prima, da res://_prima)
var elenco: Array[Dictionary] = []
var uscita := "user://"
var _scena: Node3D
var _cam: Camera3D
var _lei: MedusaAffacciata
const M := "res://assets/models/medusa/"


func _ready() -> void:
	var a := {}
	for x in OS.get_cmdline_user_args():
		var p := x.split("=", true, 1)
		if p.size() == 2:
			a[p[0]] = p[1]
	uscita = a.get("uscita", uscita)
	for riga in FileAccess.get_file_as_string(a.lista).split("\n", false):
		var d := {}
		for x in riga.split(" ", false):
			var p := x.split("=", true, 1)
			if p.size() == 2:
				d[p[0]] = p[1]
		if d.has("nome"):
			elenco.append(d)
	LuceDiLei.set_process(false)
	LuceDiLei._fase = 0.62          # il battito arriva al viso adesso
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	for d in elenco:
		await _scatta(d)
	get_tree().quit()


func _scatta(d: Dictionary) -> void:
	if _scena:
		_scena.queue_free()
		await get_tree().process_frame
	_scena = Node3D.new()
	add_child(_scena)
	_ambiente()
	_crea_lei(d)
	var vista: String = d.get("vista", "viso")
	if d.get("bordo", "1") == "1" and String(d.get("anim", "affacciata")) == "affacciata" or String(d.get("anim", "")).begins_with("gesti/") and d.get("bordo", "1") == "1":
		_bordo()
	_luci(d.get("luce", "rossa"), vista)
	for i in 3:
		await get_tree().process_frame
	_inquadra(vista, d)
	if d.get("guarda", "1") == "1":
		_lei._occhio.duration = 0.0
		_lei._bersaglio.global_position = _cam.global_position
	if d.get("sagoma", "0") == "1":        # nera su fondo rosa: si deve capire che ti vuole
		var nero := StandardMaterial3D.new()
		nero.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		nero.albedo_color = Color.BLACK
		for g: GeometryInstance3D in _lei.find_children("*", "GeometryInstance3D", true, false):
			g.material_override = nero
		(_scena.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment.background_color = Color(0.95, 0.35, 0.60)
	for i in int(d.get("n", "8")):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	if d.has("tempi"):
		# un foglio: la stessa scena a più istanti dell'animazione (tempi=0,0.5,1.2)
		var ap := _lei.get_model_instance().find_child("AnimationPlayer", true, false) as AnimationPlayer
		var tt: PackedStringArray = String(d.tempi).split(",")
		var w := im.get_width() / 2
		var h := im.get_height() / 2
		var col := int(d.get("colonne", "4"))
		var foglio := Image.create(w * col, h * ceili(tt.size() / float(col)), false, Image.FORMAT_RGB8)
		for i in tt.size():
			ap.seek(float(tt[i]), true)
			for k in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			im = get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(w, h, Image.INTERPOLATE_LANCZOS)
			foglio.blit_rect(im, Rect2i(0, 0, w, h), Vector2i(i % col * w, i / col * h))
		im = foglio
	im.save_png(uscita.path_join(d.nome + ".png"))
	print("SCATTO ", d.nome, " ms ", Time.get_ticks_msec(), " tri ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _crea_lei(d: Dictionary) -> void:
	var prima: bool = d.get("prima", "0") == "1"
	var da := "res://_prima/" if prima else M
	_lei = MedusaAffacciata.new()
	_lei.model = load(da + "medusa.glb")
	_lei.bell_material = load(da + "medusa_campana.tres")
	var mm := {"M_occhio_bulbo": load(da + "medusa_occhio.tres")}
	for n in ["pelle", "capelli", "orbita", "mani", "ciocche", "tentacoli"]:
		mm["M_" + n] = load(da + "medusa_%s_bagnata.tres" % n)
	_lei.material_map = mm
	_lei.animazioni_inseguimento = true
	_lei.animazione = StringName(d.get("anim", "affacciata"))
	_lei.morbidezza = float(d.get("morbidezza", "0"))
	_scena.add_child(_lei)
	if d.get("segue", "0") == "1":
		_lei.segui_con_la_testa(1.0, 0.01)
	var ap := _lei.get_model_instance().find_child("AnimationPlayer", true, false) as AnimationPlayer
	ap.seek(float(d.get("t", "0.5")), true)
	if d.get("ferma", "1") == "1":
		ap.pause()
	if d.has("fauce"):
		_lei._mostra_bocca(true)
	if _lei.vivo:
		_lei.vivo.stato(StringName(d.get("stato", "curiosa")), 0.001)
		if d.has("lume"):
			_lei.vivo.mette(&"luce", float(d.lume), 0.001)
		for k in ["crepe", "bagnato", "pupilla", "capillari", "preme", "cuore", "vene"]:
			if d.has(k):
				_lei.vivo.mette(StringName(k), float(d[k]), 0.001)
	elif d.get("stato", "") == "furiosa":
		var o := _lei.get_model_instance().find_child("Medusa_Occhio", true, false) as MeshInstance3D
		var m := (o.get_active_material(0) as ShaderMaterial).duplicate() as ShaderMaterial
		m.set_shader_parameter(&"venatura", 1.0)
		o.set_surface_override_material(0, m)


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
	var we := WorldEnvironment.new()
	we.environment = e
	_scena.add_child(we)
	_cam = Camera3D.new()
	_cam.fov = 60.0
	_scena.add_child(_cam)
	_cam.current = true


func _bordo() -> void:
	var acqua := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 7)
	acqua.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.01, 0.03, 0.035, 0.82)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.04
	acqua.material_override = m
	acqua.position = Vector3(0, 0.88, -1.4)
	_scena.add_child(acqua)
	var b := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(12, 0.93, 0.35)
	b.mesh = bm
	var mb := StandardMaterial3D.new()
	mb.albedo_color = Color(0.10, 0.13, 0.2)
	mb.roughness = 0.25
	b.material_override = mb
	b.position = Vector3(0, 0.455, 1.95)
	_scena.add_child(b)
	_muro(-9.0)


func _muro(z: float) -> void:
	var q := MeshInstance3D.new()
	var pm := QuadMesh.new()
	pm.size = Vector2(40, 16)
	q.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.05, 0.06)
	q.material_override = m
	q.position = Vector3(0, 5, z)
	_scena.add_child(q)


func _testa() -> Transform3D:
	var sk := _lei.get_model_instance().find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("occhio"))


func _omni(p: Vector3, c: Color, en: float, r: float, ombre := false) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = en
	l.omni_range = r
	l.shadow_enabled = ombre
	_scena.add_child(l)
	l.global_position = p


## Le tre luci del gioco: la nave che muore (rosso), la tempesta (azzurro dall'alto), la sua (rosa da sotto).
func _luci(quale: String, _vista: String) -> void:
	var o := _testa()
	var f := (o.basis.y * Vector3(1, 0, 1)).normalized()
	var lato := f.cross(Vector3.UP)
	var p := o.origin
	match quale:
		"rossa":
			_omni(p + f * 1.8 + lato * 1.9 + Vector3.UP * 1.3, ColoriLuce.NAVE, 1.6, 8.0, true)
			_omni(p - f * 1.6 - lato * 1.8 + Vector3.UP * 1.4, ColoriLuce.NAVE, 3.0, 8.0)
			_omni(p + f * 1.6 - lato * 1.0 + Vector3.UP * 0.3, Color(1.0, 0.72, 0.52), 1.6, 4.0)
		"tempesta":
			_omni(p + f * 1.2 - lato * 1.4 + Vector3.UP * 2.6, ColoriLuce.TEMPESTA, 3.4, 9.0, true)
			_omni(p - f * 1.8 + lato * 1.2 + Vector3.UP * 1.6, Color(0.45, 0.70, 1.0), 4.0, 8.0)
		"sua":
			_omni(p + f * 0.55 + Vector3.DOWN * 1.05, LuceDiLei.colore, 2.2, 4.5, true)
			_omni(p - f * 1.0 + Vector3.UP * 0.7, LuceDiLei.colore, 1.6, 3.5)
			_omni(p + f * 2.4 + lato * 1.6 + Vector3.UP * 0.9, Color(0.40, 0.75, 0.85), 1.1, 5.0)
		_:
			_omni(p + f * 1.6 + lato * 1.2 + Vector3.UP * 1.4, Color(1.0, 0.95, 0.9), 4.0, 9.0, true)
			_omni(p + f * 1.8 - lato * 1.6, Color(0.7, 0.8, 1.0), 1.2, 6.0)


func _inquadra(vista: String, d: Dictionary) -> void:
	var o := _testa()
	var f := (o.basis.y * Vector3(1, 0, 1)).normalized()
	var lato := f.cross(Vector3.UP)
	var p := o.origin
	var q := float(d.get("d", "1.0"))
	var gira := deg_to_rad(float(d.get("gira", "16")))
	var dir := (f * cos(gira) + lato * sin(gira) + Vector3.UP * float(d.get("su", "0.05"))).normalized()
	var mira := p + Vector3.UP * float(d.get("alza", "0.0"))
	if vista == "fissa":
		var c := String(d.cam).split(",")
		var m := String(d.mira).split(",")
		_cam.fov = float(d.get("fov", "45"))
		_cam.look_at_from_position(Vector3(float(c[0]), float(c[1]), float(c[2])), Vector3(float(m[0]), float(m[1]), float(m[2])), Vector3.UP)
		return
	match vista:
		"viso":
			mira += Vector3.UP * 0.02
		"lontano":
			mira += Vector3.DOWN * 0.6
		"tentacoli":
			mira = p + Vector3.DOWN * float(d.get("giu", "2.4"))
	_cam.fov = float(d.get("fov", "38"))
	_cam.look_at_from_position(mira + dir * (q + 0.24), mira, Vector3.UP)
