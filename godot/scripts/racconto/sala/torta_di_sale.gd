class_name TortaDiSale
extends Node3D
## La torta della festa mai cominciata (racconto.md, 3): il mare l'ha fatta di sale. Le candeline
## sono cinque più gli anni passati (NottiVere.candeline). Si appoggia su un tavolo: origine al centro, sul piano. [method accendi] al blackout.

const FIAMMA := Color(1.0, 0.68, 0.30)

var _fiamme: MultiMeshInstance3D
var _mat: StandardMaterial3D
var _pasta: Array[StandardMaterial3D] = []
var _luce: OmniLight3D
var _k := 0.0
var _vuole := 0.0
## Quante candeline si sono già spente da sole ([method spegni_una]).
var spente := 0


static func nuova() -> TortaDiSale:
	var t := TortaDiSale.new()
	t.name = "TortaDiSale"
	return t


func _ready() -> void:
	var sale := StandardMaterial3D.new()
	sale.albedo_color = Color(0.66, 0.64, 0.62)
	sale.roughness = 0.55
	sale.rim_enabled = true
	sale.rim = 0.35
	var rosa := StandardMaterial3D.new()
	rosa.albedo_color = Color(0.68, 0.60, 0.58)
	rosa.roughness = 0.7
	# (la luce delle candeline nella pasta e nel sale, che da vicino la fanno passare)
	for m: StandardMaterial3D in [sale, rosa]:
		m.emission_enabled = true
		m.emission = m.albedo_color * FIAMMA
		m.emission_energy_multiplier = 0.0
		_pasta.append(m)
	var caso := RandomNumberGenerator.new()
	caso.seed = 812
	# due piani, e il sale che è colato e cresciuto a grumi lungo l'orlo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sg := SurfaceTool.new()
	sg.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piano: Array in [[0.175, 0.0, 0.095], [0.115, 0.095, 0.080]]:
		var c := CylinderMesh.new()
		c.bottom_radius = piano[0]
		c.top_radius = float(piano[0]) * 0.985
		c.height = piano[2]
		c.radial_segments = 36
		st.append_from(c, 0, Transform3D(Basis(), Vector3(0, float(piano[1]) + float(piano[2]) * 0.5, 0)))
		for i in 54:
			var a := caso.randf() * TAU
			var alto := caso.randf() < 0.65
			var r := float(piano[0]) * (caso.randf_range(0.90, 1.0) if alto else 1.0)
			var y := float(piano[1]) + (float(piano[2]) if alto else caso.randf_range(0.004, float(piano[2])))
			var g: PrimitiveMesh = BoxMesh.new() if caso.randf() < 0.6 else SphereMesh.new()
			if g is SphereMesh:
				(g as SphereMesh).radial_segments = 6
				(g as SphereMesh).rings = 3
			var l := caso.randf_range(0.006, 0.019)
			sg.append_from(g, 0, Transform3D(Basis.from_euler(Vector3(caso.randf() * 3, caso.randf() * 3, caso.randf() * 3)).scaled(Vector3(l, l * caso.randf_range(0.8, 1.9), l)), Vector3(cos(a) * r, y, sin(a) * r)))
	_mesh(st, rosa)
	_mesh(sg, sale)
	var piatto := CylinderMesh.new()
	piatto.top_radius = 0.235
	piatto.bottom_radius = 0.200
	piatto.height = 0.010
	var sp := SurfaceTool.new()
	sp.begin(Mesh.PRIMITIVE_TRIANGLES)
	sp.append_from(piatto, 0, Transform3D(Basis(), Vector3(0, 0.005, 0)))
	_mesh(sp, sale)
	# le candeline: troppe per un bambino. Prima il giro di sotto, poi quello di sopra
	var n := NottiVere.candeline()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var cera := CylinderMesh.new()
	cera.top_radius = 0.0032
	cera.bottom_radius = 0.0036
	cera.height = 0.052
	cera.radial_segments = 7
	mm.mesh = cera
	mm.instance_count = n
	var mf := MultiMesh.new()
	mf.transform_format = MultiMesh.TRANSFORM_3D
	var fiamma := SphereMesh.new()
	fiamma.radius = 0.0042
	fiamma.height = 0.019
	fiamma.radial_segments = 8
	fiamma.rings = 6
	mf.mesh = fiamma
	mf.instance_count = n
	var sotto := mini(n, 5 + (n - 5) * 3 / 5)
	for i in n:
		var su := i >= sotto
		var quanti := (n - sotto) if su else sotto
		var a := TAU * (i - (sotto if su else 0)) / maxf(quanti, 1) + caso.randf_range(-0.05, 0.05)
		var r := (0.088 if quanti > 6 else 0.05) if su else 0.148
		if su and i % 3 == 0:
			r *= 0.5
		var base := Vector3(cos(a) * r, 0.175 if su else 0.095, sin(a) * r)
		var storta := Basis.from_euler(Vector3(caso.randf_range(-0.10, 0.10), 0, caso.randf_range(-0.10, 0.10)))
		mm.set_instance_transform(i, Transform3D(storta, base + storta.y * 0.024))
		mm.set_instance_color(i, [Color(0.62, 0.30, 0.34), Color(0.30, 0.46, 0.60), Color(0.66, 0.58, 0.30), Color(0.62, 0.60, 0.56)][i % 4])
		mf.set_instance_transform(i, Transform3D(Basis(), base + storta.y * 0.060))
	var mc := StandardMaterial3D.new()
	mc.vertex_color_use_as_albedo = true
	mc.roughness = 0.5
	var candele := MultiMeshInstance3D.new()
	candele.name = "Candeline"
	candele.multimesh = mm
	candele.material_override = mc
	add_child(candele)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color.BLACK
	_mat.emission_enabled = true
	_mat.emission = FIAMMA
	_mat.emission_energy_multiplier = 0.0
	_fiamme = MultiMeshInstance3D.new()
	_fiamme.name = "Fiammelle"
	_fiamme.multimesh = mf
	_fiamme.material_override = _mat
	_fiamme.visible = false
	add_child(_fiamme)
	_luce = OmniLight3D.new()
	_luce.light_color = FIAMMA
	_luce.light_energy = 0.0
	_luce.omni_range = 3.2
	_luce.position = Vector3(0, 0.40, 0.05)
	_luce.distance_fade_enabled = true
	_luce.distance_fade_begin = 22.0
	_luce.distance_fade_length = 6.0
	add_child(_luce)
	GameState.luci_cambiate.connect(func(f: GameState.Luci): accendi(f == GameState.Luci.BLACKOUT))
	accendi(GameState.luci == GameState.Luci.BLACKOUT, true)


func accendi(si: bool, subito := false) -> void:
	_vuole = 1.0 if si else 0.0
	_fiamme.visible = si
	if subito:
		_k = _vuole
	set_process(true)


## Se ne spegne una, sempre del giro di sotto, dal davanti. Con [param si_vede] resta un filo di fumo e un soffio.
func spegni_una(si_vede := true) -> void:
	var mf := _fiamme.multimesh
	if spente >= mf.instance_count:
		return
	var t := mf.get_instance_transform(spente)
	mf.set_instance_transform(spente, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), t.origin))
	spente += 1
	if si_vede:
		_fumo(t.origin)
		var s := AudioStreamPlayer3D.new()
		s.stream = load("res://audio/finale/candelina.ogg")
		s.bus = &"Effetti"
		s.unit_size = 2.0
		s.max_distance = 9.0
		s.finished.connect(s.queue_free)
		add_child(s)
		s.position = t.origin
		s.play()


## Un filo di fumo che sale storto e si perde in due secondi.
func _fumo(da: Vector3) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.22)
	q.center_offset = Vector3(0, 0.11, 0)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/racconto/sala/filo_di_fumo.gdshader")
	var mi := MeshInstance3D.new()
	mi.name = "FiloDiFumo"
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = da
	add_child(mi)
	var tw := create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter(&"vita", v), 0.0, 1.0, 2.6)
	tw.tween_callback(mi.queue_free)


func _process(delta: float) -> void:
	_k = move_toward(_k, _vuole, delta * 0.4)
	var t := Time.get_ticks_msec() * 0.001
	var trema := 0.90 + 0.07 * sin(t * 9.1) * sin(t * 5.3) + 0.03 * sin(t * 23.0)
	_mat.emission_energy_multiplier = 4.0 * _k * trema
	_luce.light_energy = 0.9 * _k * trema * (1.0 - 0.05 * spente)
	for m in _pasta:
		m.emission_energy_multiplier = 0.16 * _k * trema
	if _k <= 0.0 and _vuole <= 0.0:
		_luce.light_energy = 0.0
		set_process(false)


func _mesh(st: SurfaceTool, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	add_child(mi)
