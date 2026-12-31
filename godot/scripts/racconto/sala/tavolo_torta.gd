extends Node3D
## La torta di sale nella sala (innesto): un tavolino basso da bambini, tondo, contro il muro sud, fuori dalla strada. Una tovaglia di carta,
## cinque piattini, uno solo sporco: quello con la balena. Senza sedie: niente posti in più.
## La prima volta che ci si avvicina una candelina si spegne da sola. Poi, ogni volta che si torna, ne manca un'altra; cinque in tutto.
## Prima del blackout non c'è (SalaDiPrima).

const DOVE := Vector3(-9.0, 0.0, 19.0)
const RAGGIO := 0.46
const PIANO := 0.5
## Quanto vicino per la prima, quanto lontano (e senza vederla) perché al ritorno ne manchi un'altra (m).
const VICINO := 2.0
const LONTANO := 7.0
const QUANTE := 5

var torta: TortaDiSale
var _attesa := 0.0
var _pronta := false      # (chi è stato vicino e se ne va, al ritorno ne trova una in meno)


func _ready() -> void:
	add_to_group(&"persist")
	global_position = DOVE
	rotation.y = 0.4
	var piano: Material = Superfici.materiale("vernice", "sala", {"tinta": Color(0.42, 0.30, 0.08), "usura": 0.03, "proiezione": 1})
	var ferro: Material = Superfici.materiale("zinco", "sala", {"tinta": Color(0.42, 0.42, 0.40), "proiezione": 1})
	_tondo(RAGGIO - 0.03, 0.035, 0.4805, piano)     # (più stretto della tovaglia, che sull'orlo fa la curva)
	_tondo(RAGGIO - 0.045, 0.05, 0.44, ferro)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var c := CylinderMesh.new()
		c.top_radius = 0.018
		c.bottom_radius = 0.016
		c.height = 0.44
		var g := MeshInstance3D.new()
		g.mesh = c
		g.position = Vector3(cos(a) * 0.36, 0.22, sin(a) * 0.36)
		g.material_override = ferro
		add_child(g)
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := CylinderShape3D.new()
	f.radius = RAGGIO + 0.02
	f.height = 0.72
	cs.shape = f
	cs.position.y = 0.36
	b.add_child(cs)
	add_child(b)
	_tovaglia()
	_piattini()
	torta = TortaDiSale.nuova()
	torta.position.y = PIANO
	add_child(torta)
	SalaDiPrima.nascondi([self], SalaDiPrima.Tempo.BUIO)


func _physics_process(delta: float) -> void:
	var g := GameState.player
	if g == null or not is_instance_valid(g) or GameState.luci != GameState.Luci.BLACKOUT or torta.spente >= QUANTE:
		return
	var d := Vector2(g.global_position.x - global_position.x, g.global_position.z - global_position.z).length()
	if absf(g.global_position.y - global_position.y) > 2.5:
		d = 99.0
	if d < VICINO:
		_pronta = true
		if torta.spente == 0:
			# (un attimo dopo che ci sei, e solo se la stai guardando)
			_attesa += delta
			if _attesa > 0.7 and Vista.vede(torta):
				torta.spegni_una()
	elif d > LONTANO and _pronta and torta.spente > 0 and not Vista.vede(torta):
		_pronta = false
		torta.spegni_una(false)


func save_state() -> Dictionary:
	return {"spente": torta.spente, "pronta": _pronta}


func load_state(dati: Dictionary) -> void:
	while torta.spente < mini(int(dati.get("spente", 0)), QUANTE):
		torta.spegni_una(false)
	_pronta = bool(dati.get("pronta", false))


## Un quadrato di carta da un metro, coi quattro angoli che ricadono e le pieghe di quando era nel pacco.
func _tovaglia() -> void:
	const N := 40
	const L := 0.56
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N + 1:
		for j in N + 1:
			var p := Vector2(lerpf(-L, L, float(i) / N), lerpf(-L, L, float(j) / N))
			var r := p.length()
			var q := Vector3(p.x, PIANO - 0.0005, p.y)
			if r > RAGGIO:
				# oltre l'orlo scende, e fa due pieghe larghe
				var fuori := r - RAGGIO
				var a := p.angle()
				var v := p / r * (RAGGIO + 0.006 + fuori * (0.16 + 0.10 * sin(a * 12.0)))
				q = Vector3(v.x, PIANO - 0.0005 - fuori * 0.97, v.y)
			st.set_uv(Vector2(float(i) / N, float(j) / N))
			st.add_vertex(q)
	for i in N:
		for j in N:
			var k := i * (N + 1) + j
			for x: int in [k, k + N + 1, k + 1, k + 1, k + N + 1, k + N + 2]:
				st.add_index(x)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/racconto/sala/tovaglia_carta.gdshader")
	_mesh(st.commit(), m, "Tovaglia")


## Cinque piattini di carta attorno alla torta. Quattro nuovi; quello con la balena ha le briciole, e una macchia dove c'era la fetta.
func _piattini() -> void:
	var carta := StandardMaterial3D.new()
	carta.albedo_color = Color(0.78, 0.76, 0.70)
	carta.roughness = 0.8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var caso := RandomNumberGenerator.new()
	caso.seed = 5
	for i in 5:
		var a := TAU * i / 5.0 + 0.55
		var dove := Vector3(cos(a), 0, sin(a)) * 0.345 + Vector3.UP * PIANO
		for d: Array in [[0.058, 0.062, 0.004, 0.002], [0.062, 0.082, 0.007, 0.0065]]:      # (il fondo, e l'orlo che sale)
			var c := CylinderMesh.new()
			c.bottom_radius = d[0]
			c.top_radius = d[1]
			c.height = d[2]
			c.radial_segments = 28
			c.rings = 0
			c.cap_top = d[0] < 0.06
			st.append_from(c, 0, Transform3D(Basis(), dove + Vector3.UP * float(d[3])))
		if i != 0:
			continue
		var b := Contrassegni.segno(&"balena", 0.075)
		b.basis = Basis(Vector3.UP, -a + PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0)
		b.position = dove + Vector3.UP * 0.0045
		add_child(b)
		var briciole := SurfaceTool.new()
		briciole.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 34:
			var l := caso.randf_range(0.0018, 0.0062) * (1.0 if k > 5 else 1.7)
			var r := sqrt(caso.randf()) * 0.052
			var o := caso.randf_range(-0.6, 2.2)
			var cubo := BoxMesh.new()
			cubo.size = Vector3.ONE
			briciole.append_from(cubo, 0, Transform3D(Basis.from_euler(Vector3(caso.randf(), caso.randf(), caso.randf()) * 3.0).scaled(Vector3(l, l * 0.7, l)), dove + Vector3(cos(o) * r, 0.0045 + l * 0.35, sin(o) * r)))
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.66, 0.46, 0.40)
		m.roughness = 0.85
		_mesh(briciole.commit(), m, "Briciole")
	carta.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(st.commit(), carta, "Piattini")


func _mesh(mesh: Mesh, m: Material, nome: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	mi.material_override = m
	add_child(mi)


func _tondo(r: float, h: float, y: float, m: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 40
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.position.y = y
	mi.material_override = m
	add_child(mi)
