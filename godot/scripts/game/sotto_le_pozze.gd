class_name SottoLePozze
extends Node3D
## Il mare sotto la stanza delle pozze, il set della morte «La visita» (MorteVisita). Sta 40 m più in basso, nascosto, figlio
## di AcquaDiLei: la vetrata vista da sotto (gli stessi 25 colori di VetrataPozze, coi buchi dei colori che hai spento tu),
## i fasci di luce che scendono, la neve marina, e in controluce le cose che lei ha raccolto. Lei e la sua luce sono quelle
## della zona, prese in prestito.

const LIBRERIA := "res://assets/models/medusa/medusa_infermeria.res"
## La posa «visita» (tools/blender/medusa_infermeria.py): dove stanno gli occhi del giocatore nel modello di lei (m).
const OCCHI_NEL_MODELLO := Vector3(-0.006, 4.696, 1.618)
const GIU := 40.0
## Quota degli occhi alla fine, sotto il soffitto (m), e quanto affondi per arrivarci.
const QUOTA := 1.75
var scende := 1.35

var _soffitto: ShaderMaterial
var _fasci: ShaderMaterial
var _env: Environment
var _occhi := Transform3D.IDENTITY
var _lei: MedusaAffacciata
var _luci: Array[Light3D] = []
var _cose: Array[Node3D] = []
var _ap: AnimationPlayer
var _pupilla_mat: ShaderMaterial
var _guarda := Vector3.ZERO
var _sk: Skeleton3D
var _t := 0.0


func _ready() -> void:
	# (guarda sempre dopo di lei: se no il suo sguardo torna sulla camera)
	process_priority = 850
	visible = false
	_soffitto = ShaderMaterial.new()
	_soffitto.shader = preload("res://shaders/pozze/sotto_griglia.gdshader")
	var pm := PlaneMesh.new()
	pm.size = Vector2(22, 22)
	pm.material = _soffitto
	var s := MeshInstance3D.new()
	s.name = "Soffitto"
	s.mesh = pm
	add_child(s)
	_fasci = ShaderMaterial.new()
	_fasci.shader = preload("res://shaders/pozze/sotto_fascio.gdshader")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := BoxMesh.new()
	b.size = Vector3(0.94, 1.0, 0.94)
	b.subdivide_height = 6
	b.material = _fasci
	mm.mesh = b
	mm.instance_count = 25
	for i in 25:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, 5.5, 1)), Vector3((i % 5 - 2) * 1.1, -2.77, (i / 5 - 2) * 1.1)))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Fasci"
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-6, -7, -6), Vector3(12, 8, 12))
	add_child(mi)
	_neve()
	_raccolte()
	for d in [["LuceAlto", Vector3(0, 1.15, 0.35), 5.0], ["LuceViso", Vector3(-0.55, 0.30, -0.15), 2.6], ["LuceDietro", Vector3(0.75, 0.55, -2.1), 3.4], ["LuceGola", Vector3(0, -0.42, -0.62), 1.3]]:
		var l := OmniLight3D.new()
		l.name = d[0]
		l.position = d[1]
		l.omni_range = d[2]
		l.light_energy = 0.0
		l.shadow_enabled = d[0] == "LuceAlto"
		l.set_meta(&"risveglio_ignora", true)
		add_child(l)
		_luci.append(l)


func _neve() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.012)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 32
	g.height = 32
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	g.gradient = gr
	m.albedo_texture = g
	q.material = m
	mm.mesh = q
	mm.instance_count = 420
	var r := RandomNumberGenerator.new()
	r.seed = 12081997
	for i in mm.instance_count:
		var p := Vector3(r.randf_range(-3.5, 3.5), r.randf_range(-4.5, -0.2), r.randf_range(-3.5, 3.5))
		var sc := r.randf_range(0.35, 1.5) * (3.0 if r.randf() < 0.03 else 1.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * sc), p))
		mm.set_instance_color(i, Color(0.62, 0.74, 0.76, r.randf_range(0.05, 0.40)))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Neve"
	mi.multimesh = mm
	add_child(mi)


## Le cose che ha raccolto, sospese, solo sagome contro la luce.
func _raccolte() -> void:
	var nero := StandardMaterial3D.new()
	nero.albedo_color = Color(0.012, 0.018, 0.022)
	nero.roughness = 0.7
	for d in [["sala_attesa/sandaletti", Vector3(-1.5, -0.95, -2.3), 1.6], ["sala_attesa/seggiolina", Vector3(1.75, -0.85, -2.7), 1.0],
			["trenino_N", Vector3(-1.9, -1.55, -1.7), 1.0], ["orsetto_N", Vector3(1.35, -1.9, -1.9), 1.0], ["cavallo_dondolo_N", Vector3(-0.7, -0.75, -3.6), 1.0]]:
		var n := (load("res://assets/infermeria/%s.glb" % d[0]) as PackedScene).instantiate() as Node3D
		n.name = "Raccolta" + String(d[0]).get_file().capitalize().replace(" ", "")
		n.position = d[1]
		n.rotation = Vector3(0.5, float(d[2]) * 2.0, 0.35)
		n.scale = Vector3.ONE * float(d[2])
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = nero
		add_child(n)
		_cose.append(n)


## L'ambiente della camera sotto: nero-verde, senza nebbia volumetrica (costerebbe, e qui la fanno i fasci).
func ambiente() -> Environment:
	if _env == null:
		var base := get_world_3d().environment if is_inside_tree() else null
		_env = base.duplicate() as Environment if base else Environment.new()
		_env.background_mode = Environment.BG_COLOR
		_env.background_color = Color(0.004, 0.010, 0.013)
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = Color(0.10, 0.17, 0.22)
		_env.ambient_light_energy = 0.35
		_env.volumetric_fog_enabled = false
		_env.fog_enabled = true
		_env.fog_light_color = Color(0.006, 0.014, 0.018)
		_env.fog_density = 0.10
		_env.sdfgi_enabled = false
		_env.ssr_enabled = false
	return _env


## Dove finiscono gli occhi del giocatore, girati verso di lei.
func occhi() -> Transform3D:
	return _occhi


## Lei nel set: sotto la pozza da cui sei caduto ([param q], il punto d'uscita), dalla parte del centro della griglia.
func accendi(q: Transform3D, lei: MedusaAffacciata) -> void:
	_lei = lei
	visible = true
	var vp := get_tree().get_first_node_in_group(&"vetrata_pozze") as VetrataPozze
	var v := vp.valori() if vp else PackedVector4Array()
	if vp:
		for m in [_soffitto, _fasci]:
			m.set_shader_parameter(&"pozze", v)
	var qui := global_transform.affine_inverse() * (q * Vector3(0.0, 0.0, -0.55))
	qui.y = -QUOTA
	var verso := Vector3(-qui.x, 0.0, -qui.z)
	verso = verso.normalized() if verso.length() > 0.3 else Vector3.FORWARD
	# (non dritto: in diagonale si vedono più finestre)
	verso = verso.rotated(Vector3.UP, 0.22)
	_occhi = global_transform * Transform3D(Basis.looking_at(verso, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(4.5)), qui)
	var b := global_basis * Basis.looking_at(verso, Vector3.UP)
	lei.reparent(self, false)
	lei.global_transform = Transform3D(b, _occhi.origin - b * OCCHI_NEL_MODELLO)
	lei.visible = true
	lei.segui_con_la_testa(0.0, 0.01)
	_ap = lei.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _ap and not _ap.has_animation_library(&"infermeria"):
		_ap.add_animation_library(&"infermeria", load(LIBRERIA) as AnimationLibrary)
	if _ap:
		_ap.play(&"infermeria/visita")
		_ap.pause()
		# (l'occhio vero, nella posa in cui ti guarda, davanti a quelli del giocatore: vale per qualunque modello)
		_ap.seek(2.2, true)
		var sk := lei.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		_sk = sk
		for m in sk.find_children("SguardoOcchio", "LookAtModifier3D", true, false):
			(m as LookAtModifier3D).active = false
		var occhio := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("occhio")).origin
		lei.global_position += _occhi.origin + b * Vector3(0.0, -0.02, -1.05) - occhio
		_ap.seek(0.0, true)
	# le luci e le cose raccolte, intorno a lei come li vede la camera
	var ref := Transform3D(b, _occhi.origin)
	for l in _luci:
		var p: Vector3 = {"LuceAlto": Vector3(0.10, 1.25, -0.75), "LuceViso": Vector3(-0.50, 0.28, 0.05), "LuceDietro": Vector3(0.55, 0.42, -1.75), "LuceGola": Vector3(0.0, -0.36, -0.52)}[String(l.name)]
		l.global_position = ref * p
	var c := _colore_medio(v)
	_luci[0].light_color = c
	_luci[1].light_color = c.lerp(Color(1.0, 0.62, 0.78), 0.55)
	_luci[2].light_color = Color(1.0, 0.42, 0.72)
	_luci[3].light_color = Color(1.0, 0.16, 0.30)
	var k := 0
	for n in _cose:
		var o := [Vector3(-1.25, 0.55, -2.3), Vector3(1.55, 0.35, -2.9), Vector3(-1.75, -0.35, -2.4), Vector3(1.20, -0.55, -2.2), Vector3(-0.45, 0.95, -3.7)][k] as Vector3
		n.global_position = ref * o
		k += 1


static func _colore_medio(v: PackedVector4Array) -> Color:
	var s := Vector3(0.02, 0.03, 0.03)
	for q in v:
		s += Vector3(q.x, q.y, q.z)
	var m := maxf(maxf(s.x, s.y), s.z)
	return Color(s.x / m, s.y / m, s.z / m).linear_to_srgb()


## La scena al secondo [param s] del set (0 = appena sotto).
func aggiorna(s: float, _delta: float) -> void:
	_t = s
	# (in pausa current_animation è vuota: vale quella assegnata)
	if _ap and _ap.assigned_animation == "infermeria/visita":
		_ap.seek(clampf(s, 0.0, _ap.get_animation(&"infermeria/visita").length - 0.001), true)
	var su := smoothstep(0.0, 0.5, s)
	var viso := smoothstep(1.2, 2.1, s)
	var fauce := smoothstep(4.55, 4.68, s)
	_luci[0].light_energy = 2.4 * su
	_luci[1].light_energy = 0.85 * viso * (1.0 - 0.4 * smoothstep(4.1, 4.5, s))
	_luci[2].light_energy = 2.4 * smoothstep(0.7, 1.8, s)
	_luci[3].light_energy = 0.6 * smoothstep(4.1, 4.5, s) + 1.3 * fauce
	var i := 0
	for n in _cose:
		n.rotation.y += _delta * (0.12 + 0.05 * i)
		n.position.y += sin(s * 0.8 + i) * _delta * 0.03
		i += 1


## Dove guarda l'iride (mondo).
func sguardo(p: Vector3) -> void:
	_guarda = p


## L'iride sul bersaglio, scritta sull'osso dopo la posa (lo sguardo di sempre segue la testa del giocatore, col suo ritardo).
func _process(_d: float) -> void:
	if not visible or _sk == null or not is_instance_valid(_sk):
		return
	var i := _sk.find_bone("occhio")
	var g := _sk.get_bone_global_pose(i)
	var l := _sk.global_transform.affine_inverse() * _guarda
	var vuole := (l - g.origin).normalized()
	var ha := g.basis.y.normalized()
	var a := minf(ha.angle_to(vuole), deg_to_rad(16.0))
	var asse := ha.cross(vuole)
	if asse.length() < 1e-5:
		return
	var nuovo := Basis(asse.normalized(), a) * g.basis.orthonormalized()
	var padre := _sk.get_bone_global_pose(_sk.get_bone_parent(i)).basis.orthonormalized()
	_sk.set_bone_pose_rotation(i, (padre.inverse() * nuovo).get_rotation_quaternion())


func pupilla(secondi: float) -> void:
	var o := _lei.find_child("Medusa_Occhio", true, false) as MeshInstance3D
	if o:
		create_tween().tween_method(func(v: float): o.set_instance_shader_parameter(&"pupilla", v), 1.0, 1.9, secondi)


func spegni() -> void:
	visible = false
	for l in _luci:
		l.light_energy = 0.0
