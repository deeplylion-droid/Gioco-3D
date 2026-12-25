class_name GalleriaNanna
extends Node3D
## La Galleria della nanna (docs/visione/reparti/risalita_fiume.md, 8): dopo il bivio 3 la corrente porta in un tunnel basso
## dipinto di blu, scende lungo un'isola coi sei letti-ciambella dei bambini, gira e torna su dall'altra parte, fino
## all'approdo. All'entrata scatta la luce nera e si accendono, a onda, le stelline fosforescenti da cameretta. I sei sono
## secchielli col viso a pastello: dalla corsia dell'andata hanno gli occhi chiusi, da quella del ritorno li hanno aperti.
## Il settimo letto è quello su cui sei seduto. Coordinate locali del nodo Fiume; la costruisce fiume_gioco.gd (NANNA).

const F := preload("res://scripts/risalita/fiume_gioco.gd")
const DIR := "res://assets/fiume_stupore/"
## La stanza: da x0 a x1, da z0 (i due portali, verso l'approdo) a z1; il soffitto.
const X0 := -40.96
const X1 := -30.69
const Z0 := 2.6
const Z1 := 25.4
const ALTO := 3.3
## Gli assi delle due corsie e l'isola fra loro.
const ANDATA := -33.1
const RITORNO := -38.2
const ISOLA := -35.65
## Dove la corrente si ferma (metri del tratto Uscita): sopra c'è la costellazione che hanno fatto loro.
const FERMATA_S := 24.0
const CHI := [&"rosso", &"verde", &"viola", &"blu", &"bianco", &"turchese"]

var casa: Node3D
var letti: Array[Node3D] = []
var secchielli: Array[Node3D] = []
var _mat_volta: ShaderMaterial
var _mat_muri: ShaderMaterial
var _viola: Array[OmniLight3D] = []
var _tubi: Array[MeshInstance3D] = []
var _accesa := false
var _forza := 0.0
var _onda := -10.0
var _uv: StandardMaterial3D
var _mat_letti: Array[BaseMaterial3D] = []


func costruisci(pausa: Callable) -> void:
	_guscio()
	await pausa.call()
	_letti()
	await pausa.call()
	_lampade()
	_metti_stelle()
	accendi(0.0)


func _piano(nome: String, size: Vector2, xf: Transform3D, m: Material, ombra := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = m
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _muro(nome: String, size: Vector3, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = _mat_muri
	mi.position = pos
	add_child(mi)
	var corpo := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	f.shape = bs
	corpo.add_child(f)
	mi.add_child(corpo)


## Il soffitto basso, i muri, il fondo e la parete dei due portali.
func _guscio() -> void:
	_mat_volta = ShaderMaterial.new()
	_mat_volta.shader = load("res://shaders/fiume/volta_stelle.gdshader")
	_mat_volta.set_shader_parameter(&"stelle_tex", load(DIR + "stelle_cameretta.png"))
	_mat_volta.set_shader_parameter(&"stelle_piano", Vector4(-41.0, Z0, 1.0 / 10.35, 1.0 / 22.8))
	_mat_muri = _mat_volta.duplicate()
	_mat_muri.set_shader_parameter(&"muro", true)
	var cx := (X0 + X1) * 0.5
	var cz := (Z0 + Z1) * 0.5
	var s := MeshInstance3D.new()
	s.name = "VoltaStelle"
	var b := BoxMesh.new()
	# (finisce dentro lo spessore dei due muri della Galleria, senza entrare nel cemento del capannone)
	b.size = Vector3(X1 - X0 - 0.02, 0.12, Z1 - Z0 + 0.3)
	s.mesh = b
	s.material_override = _mat_volta
	s.position = Vector3(cx, ALTO + 0.06, cz)
	add_child(s)
	_muro("MuroOvest", Vector3(0.06, ALTO, Z1 - Z0), Vector3(X0 - 0.01, ALTO * 0.5, cz))
	_muro("MuroEst", Vector3(0.06, ALTO, Z1 - Z0), Vector3(X1 + 0.01, ALTO * 0.5, cz))
	_muro("MuroFondo", Vector3(X1 - X0, ALTO, 0.2), Vector3(cx, ALTO * 0.5, Z1 + 0.1))
	# la parete coi due portali: tre pilastri fino a terra e l'architrave a 2,45 m
	var w := F.W * 0.5 + 0.08
	for q in [[X0, RITORNO - w], [RITORNO + w, ANDATA - w], [ANDATA + w, X1]]:
		_muro("Pilastro", Vector3(q[1] - q[0], ALTO, 0.24), Vector3((q[0] + q[1]) * 0.5, ALTO * 0.5, Z0))
	for x in [RITORNO, ANDATA]:
		_muro("Architrave", Vector3(w * 2.0, ALTO - 2.45, 0.24), Vector3(x, (ALTO + 2.45) * 0.5, Z0))


## I sei letti in fila sull'isola, e su ogni cuscino un secchiello capovolto col viso.
func _letti() -> void:
	var letto := load(DIR + "letto_ciambella.glb") as PackedScene
	var visi := load(DIR + "secchielli_visi.jpg") as Texture2D
	for i in 6:
		var l := letto.instantiate() as Node3D
		l.name = "Letto%d" % (i + 1)
		l.position = Vector3(ISOLA + 0.05 * sin(i * 2.3), 0.0, 5.0 + 2.72 * i)
		l.rotation.y = 0.09 * sin(i * 4.1)
		add_child(l)
		letti.append(l)
		for mi: MeshInstance3D in l.find_children("*", "MeshInstance3D", true, false):
			for k in mi.mesh.get_surface_count():
				var m := (mi.mesh.surface_get_material(k) as StandardMaterial3D).duplicate() as StandardMaterial3D
				# (sotto la luce nera il cotone lavato mille volte s'illumina appena)
				m.emission_enabled = true
				m.emission_texture = m.albedo_texture
				m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				m.emission = Color(0.30, 0.34, 1.0)
				m.emission_energy_multiplier = 0.0
				mi.set_surface_override_material(k, m)
				_mat_letti.append(m)
		var s := testa(i, visi, _mat_letti)
		# il cuscino sta verso la testa del letto (-Z del modello), a 40 cm da terra
		s.transform = Transform3D(Basis(Vector3.RIGHT, 0.10) * Basis(Vector3.UP, 0.12 * sin(i * 1.7)), Vector3(0.0, 0.419 if CHI[i] == &"turchese" else 0.41, -0.40))
		l.add_child(s)
		secchielli.append(s)


## La testa di uno dei sei: un secchiello da spiaggia capovolto, il manico sotto il mento; quella del cubo è una scatola.
## Il viso con gli occhi chiusi guarda +X (l'andata), quello con gli occhi aperti -X.
static func testa(i: int, visi: Texture2D, materiali: Array[BaseMaterial3D]) -> Node3D:
	var n := Node3D.new()
	n.name = "Testa_" + String(CHI[i])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v0 := i / 8.0
	var v1 := (i + 1) / 8.0
	if CHI[i] == &"turchese":
		var h := 0.24
		var r := 0.13
		# quattro facce: u 0,25 al centro di +X, 0,75 di -X
		for k in 4:
			var a := TAU * (k * 0.25)
			var nn := Vector3(sin(a), 0, cos(a))
			var t := Vector3(cos(a), 0, -sin(a))
			var u := k * 0.25
			var q := [nn * r - t * r, nn * r + t * r, nn * r + t * r + Vector3.UP * h, nn * r - t * r + Vector3.UP * h]
			var uv := [Vector2(u - 0.125, v1), Vector2(u + 0.125, v1), Vector2(u + 0.125, v0), Vector2(u - 0.125, v0)]
			for j in [0, 2, 1, 0, 3, 2]:
				st.set_normal(nn)
				st.set_uv(uv[j])
				st.add_vertex(q[j])
		for j in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.45 + 0.03 * j[0], lerpf(v0, v1, 0.1)))
			st.add_vertex(Vector3(j[0] * r, h, j[1] * r))
	else:
		# capovolto: la bocca larga in basso, il fondo in alto, il bordo che gira
		var prof := [Vector2(0.142, 0.0), Vector2(0.146, 0.012), Vector2(0.133, 0.022), Vector2(0.128, 0.03), Vector2(0.104, 0.225),
				Vector2(0.098, 0.236), Vector2(0.0, 0.238)]
		var giri := 28
		for a in prof.size() - 1:
			for k in giri:
				for j in [[0, 0], [1, 1], [0, 1], [0, 0], [1, 0], [1, 1]]:
					var pr: Vector2 = prof[a + j[0]]
					var u := float(k + j[1]) / giri
					var ang := TAU * u
					var d := Vector3(sin(ang), 0, cos(ang))
					var pend: Vector2 = prof[a + 1] - prof[a]
					st.set_normal((d * pend.y + Vector3.UP * -pend.x).normalized())
					st.set_uv(Vector2(u, lerpf(v1, v0, clampf(pr.y / 0.238, 0.02, 0.98))))
					st.add_vertex(d * pr.x + Vector3.UP * pr.y)
	var mi := MeshInstance3D.new()
	mi.name = "Secchiello"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = visi
	m.roughness = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true
	m.emission_texture = visi
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission = Color(0.55, 0.45, 1.0)
	m.emission_energy_multiplier = 0.0
	mi.material_override = m
	materiali.append(m)
	n.add_child(mi)
	if CHI[i] == &"bianco":
		# le orecchie di spugna dell'agnellino
		var sp := StandardMaterial3D.new()
		sp.albedo_color = Color(0.85, 0.62, 0.68)
		sp.roughness = 1.0
		for lato in [-1.0, 1.0]:
			var o := MeshInstance3D.new()
			var c := CapsuleMesh.new()
			c.radius = 0.035
			c.height = 0.17
			c.radial_segments = 10
			c.rings = 3
			o.mesh = c
			o.material_override = sp
			o.transform = Transform3D(Basis(Vector3.RIGHT, lato * 1.2), Vector3(0, 0.2, lato * 0.13))
			n.add_child(o)
	elif CHI[i] != &"turchese":
		var filo := StandardMaterial3D.new()
		filo.albedo_color = Color(0.7, 0.7, 0.68)
		filo.roughness = 0.4
		filo.metallic = 0.6
		var man := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.138
		tor.outer_radius = 0.145
		tor.rings = 24
		tor.ring_segments = 5
		man.mesh = tor
		man.material_override = filo
		man.transform = Transform3D(Basis(Vector3.BACK, 0.10), Vector3(0, 0.008, 0))
		n.add_child(man)
	return n


## Tre lampade di Wood appese al soffitto sopra l'isola: quasi non illuminano, fanno accendere quello che è bianco.
func _lampade() -> void:
	var glb := load(DIR + "lampada_wood.glb") as PackedScene
	_uv = StandardMaterial3D.new()
	_uv.albedo_color = Color(0.05, 0.02, 0.1)
	_uv.emission_enabled = true
	_uv.emission = Color(0.32, 0.10, 1.0)
	_uv.emission_energy_multiplier = 0.0
	for z: float in [4.6, 12.0, 19.6]:
		var l := glb.instantiate() as Node3D
		l.name = "LampadaWood"
		l.position = Vector3(ISOLA, ALTO - 0.36, z)
		add_child(l)
		var t := MeshInstance3D.new()
		t.name = "TuboViola"
		var c := CylinderMesh.new()
		c.top_radius = 0.016
		c.bottom_radius = 0.016
		c.height = 0.72
		c.radial_segments = 10
		c.rings = 0
		t.mesh = c
		t.material_override = _uv
		t.rotation.z = PI * 0.5
		t.position = Vector3(0, 0.10, 0.02)
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.add_child(t)
		_tubi.append(t)
		var o := OmniLight3D.new()
		o.name = "LuceNeraViola"
		o.position = Vector3(ISOLA, ALTO - 0.45, z)
		o.light_color = Color(0.36, 0.18, 1.0)
		o.omni_range = 6.5
		o.omni_attenuation = 0.9
		o.light_energy = 0.0
		o.light_specular = 0.4
		o.distance_fade_enabled = true
		o.distance_fade_begin = 22.0
		o.distance_fade_length = 5.0
		o.set_meta(&"risveglio_ignora", true)
		add_child(o)
		_viola.append(o)


## Le stelle anche nell'acqua: gli stessi numeri del soffitto (il riflesso è calcolato).
func _metti_stelle() -> void:
	var inv := (casa as Node3D).global_transform.affine_inverse()
	for m: ShaderMaterial in [_mat_volta, _mat_muri]:
		m.set_shader_parameter(&"al_fiume", inv)
	for m: ShaderMaterial in casa.acqua.materiali:
		m.set_shader_parameter(&"stelle_tex", load(DIR + "stelle_cameretta.png"))
		m.set_shader_parameter(&"al_fiume", inv)
		m.set_shader_parameter(&"stelle_quota", ALTO)
		m.set_shader_parameter(&"stelle_piano", Vector4(-41.0, Z0, 1.0 / 10.35, 1.0 / 22.8))
		m.set_shader_parameter(&"stelle_zona", Vector4(X0, Z0, X1, Z1))


## Quanto è accesa tutta la Galleria, subito (0-1).
func accendi(forza: float, onda := 99.0) -> void:
	_forza = forza
	_onda = onda
	_aggiorna()


## Sei entrato: clac, la luce nera sfarfalla, e le stelle si accendono a onda davanti a te.
func si_accende() -> void:
	if _accesa:
		return
	_accesa = true
	Audio.suona(&"rele_clac", to_global(Vector3(ISOLA, ALTO, Z0 + 1.0)), 0.0)
	_onda = Z0 - 1.0
	var t := create_tween()
	for f: float in [0.5, 0.05, 0.8, 0.2]:
		t.tween_callback(func() -> void:
			_forza = f
			_aggiorna()).set_delay(0.09)
	t.tween_method(func(k: float) -> void:
		_forza = k
		_aggiorna(), 0.4, 1.0, 0.8)
	var o := create_tween()
	o.tween_method(func(k: float) -> void:
		_onda = k
		_aggiorna(), Z0 - 1.0, Z1 + 3.0, 5.5).set_delay(0.5)


func spegni() -> void:
	_accesa = false
	accendi(0.0, -10.0)


func _aggiorna() -> void:
	_mat_volta.set_shader_parameter(&"forza", _forza * 3.2)
	_mat_volta.set_shader_parameter(&"onda", _onda)
	_mat_muri.set_shader_parameter(&"forza", _forza * 2.2)
	_mat_muri.set_shader_parameter(&"onda", _onda)
	for m: ShaderMaterial in casa.acqua.materiali:
		m.set_shader_parameter(&"stelle_forza", _forza * 3.2)
		m.set_shader_parameter(&"stelle_onda", _onda)
	for l in _viola:
		l.light_energy = 1.8 * _forza
	_uv.emission_energy_multiplier = 2.2 * _forza
	for m in _mat_letti:
		m.emission_energy_multiplier = 0.55 * _forza
