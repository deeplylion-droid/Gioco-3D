class_name ArredoShow
extends Node3D
## Quello che riempie la vasca dello show: i sedili ribaltabili, il fondale di lenzuola cucite, le quinte di velluto, il
## grigliato sul canale, il castello del seguipersona, le ringhiere, i vetri della galleria, il nido di altoparlanti.

## Il guscio di un sedile, di profilo: (z, y) dal davanti della seduta alla cima dello schienale; mezza larghezza; di quanto salgono i fianchi.
const GUSCIO: Array[Vector2] = [Vector2(-0.24, 0.02), Vector2(-0.10, -0.012), Vector2(0.08, -0.018), Vector2(0.18, 0.02), Vector2(0.225, 0.12), Vector2(0.25, 0.30), Vector2(0.285, 0.42)]
const GUSCIO_LARGO := 0.24
const GUSCIO_CONCA := 0.035

var zona: Node3D
## Il nido di altoparlanti e la sua luce (LuciShow li mostra solo a chi sta sotto).
var nido: Array[Node3D] = []
## I piedi di chi sta in cabina, dietro il seguipersona.
var posto_cubo := Vector3.ZERO
var _ferro: StandardMaterial3D


## Vero: un pezzo per fotogramma, con [method costruisci]; se no tutto nel _ready.
var a_pezzi := false


func _ready() -> void:
	if not a_pezzi:
		costruisci()


func costruisci() -> void:
	_ferro = StandardMaterial3D.new()
	_ferro.albedo_color = Color(0.13, 0.13, 0.15)
	_ferro.metallic = 0.65
	_ferro.roughness = 0.5
	for f: Callable in [_sedili, _fondale, _quinte, _grigliato, _castello, _ringhiere, _scalette, _vetri, _nido, _segnapasso, _pareti, _retropalco]:
		f.call()
		if a_pezzi and is_inside_tree():
			await get_tree().process_frame
	# (il piano del castello resta da solo: ci sta in piedi il bambino della manovella)
	PezziVasca.unisci(self, ["TondoCastello", "Corrimano", "Montante", "Montante_scaletta", "Pomo_scaletta",
			"Fissaggio_scaletta", "Piolo", "AstaFondale", "TiranteFondale", "AstaQuinta", "TiranteQuinta", "Cinghia"])


## La pelle di sopra della seduta nel punto (x, z) di un sedile, rispetto al suo posto: chi ci siede sopra ci si appoggia (PubblicoCartone).
static func quota_sedile(x: float, z: float) -> float:
	var y := GUSCIO[0].y
	for i in 3:
		if z >= GUSCIO[i].x:
			y = lerpf(GUSCIO[i].y, GUSCIO[i + 1].y, minf((z - GUSCIO[i].x) / (GUSCIO[i + 1].x - GUSCIO[i].x), 1.0))
	return y + GUSCIO_CONCA * pow(minf(absf(x) / GUSCIO_LARGO, 1.0), 2.0)


func _sedili() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plastica := StandardMaterial3D.new()
	# (rossi da stadio, dopo dieci anni d'acqua: il colore è rimasto in fondo)
	plastica.albedo_color = Color(0.34, 0.085, 0.07)
	plastica.roughness = 0.30
	# un sedile a guscio anni '90: seduta, schienale curvo, piantana
	var fette := 8
	var prof := GUSCIO
	var punto := func(i: int, k: int, sotto: float) -> Vector3:
		var x := lerpf(-GUSCIO_LARGO, GUSCIO_LARGO, float(k) / fette)
		var q: Vector2 = prof[i]
		var bordo := GUSCIO_CONCA * pow(x / GUSCIO_LARGO, 2.0)
		return Vector3(x * (1.0 - 0.10 * maxf(q.y - 0.1, 0.0) * 3.0), q.y + (bordo if i < 4 else 0.0) - sotto * (1.0 if i < 4 else 0.0), q.x - (bordo if i >= 4 else 0.0) + sotto * (1.0 if i >= 4 else 0.0))
	for faccia in 2:
		for i in prof.size() - 1:
			for k in fette:
				var g := 0.0 if faccia == 0 else 0.018
				var a: Vector3 = punto.call(i, k, g)
				var b: Vector3 = punto.call(i, k + 1, g)
				var c: Vector3 = punto.call(i + 1, k + 1, g)
				var d: Vector3 = punto.call(i + 1, k, g)
				# (la pelle di sopra si vede da sopra, quella di sotto da sotto: erano girate, e il sedile sembrava due centimetri più basso)
				for v: Vector3 in ([a, b, c, a, c, d] if faccia == 0 else [a, c, b, a, d, c]):
					st.add_vertex(v)
	# il bordo del guscio, tutto attorno (se no sopra e sotto sono due pelli con l'aria in mezzo)
	var giro: Array[Vector2i] = []
	for k in fette + 1:
		giro.append(Vector2i(0, k))
	for i in range(1, prof.size()):
		giro.append(Vector2i(i, fette))
	for k in range(fette - 1, -1, -1):
		giro.append(Vector2i(prof.size() - 1, k))
	for i in range(prof.size() - 2, -1, -1):
		giro.append(Vector2i(i, 0))
	for j in giro.size() - 1:
		var a: Vector3 = punto.call(giro[j].x, giro[j].y, 0.0)
		var b: Vector3 = punto.call(giro[j + 1].x, giro[j + 1].y, 0.0)
		var c: Vector3 = punto.call(giro[j + 1].x, giro[j + 1].y, 0.018)
		var d: Vector3 = punto.call(giro[j].x, giro[j].y, 0.018)
		for v: Vector3 in [a, c, b, a, d, c]:
			st.add_vertex(v)
	st.generate_normals()
	st.set_material(plastica)
	var mesh := st.commit()
	var gambe := SurfaceTool.new()
	gambe.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b: Array in [[Vector3(0.05, 0.37, 0.05), Vector3(0, -0.255, 0.02)], [Vector3(0.18, 0.02, 0.18), Vector3(0, -0.43, 0.02)], [Vector3(0.40, 0.039, 0.05), Vector3(0, -0.0505, 0.02)]]:      # (la traversa tocca il guscio)
		var bm := BoxMesh.new()
		bm.size = b[0]
		gambe.append_from(bm, 0, Transform3D(Basis(), b[1]))
	gambe.set_material(_ferro)
	gambe.commit(mesh)
	var posti := PubblicoCartone.sedili()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = posti.size()
	var lista := []
	var corpo := StaticBody3D.new()
	corpo.name = "SediliCorpi"
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	add_child(corpo)
	for i in posti.size():
		var t := Transform3D(Basis(), posti[i]["pos"])
		mm.set_instance_transform(i, t)
		lista.append(t)
	# una collisione per blocco di fila, non una per sedile
	for f in StrutturaShow.FILE:
		for lato: float in [-1.0, 1.0]:
			var suoi := posti.filter(func(s): return s["fila"] == f and signf(s["pos"].x) == lato)
			if suoi.is_empty():
				continue
			var x0 := INF
			var x1 := -INF
			for s in suoi:
				x0 = minf(x0, s["pos"].x)
				x1 = maxf(x1, s["pos"].x)
			var p: Vector3 = suoi[0]["pos"]
			Graybox.box_shape(corpo, Vector3(x1 - x0 + 0.5, 0.86, 0.45), Vector3((x0 + x1) * 0.5, p.y - 0.01, p.z + 0.03))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Sedili"
	mi.multimesh = mm
	mi.set_meta(&"trasformazioni", lista)
	add_child(mi)
	_ciabatte(posti)


## Le scarpe vere: un paio di ciabatte da bambino allineate davanti a ogni sedile della prima fila, tranne al posto vuoto.
func _ciabatte(posti: Array) -> void:
	var s: Node = (load("res://assets/fiume_lento/ciabatta.glb") as PackedScene).instantiate()
	var fonte: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = PezziVasca.leggera(fonte.mesh, 700)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var lista := []
	for q in posti:
		if q["fila"] != 0 or Vector2i(q["fila"], q["col"]) == PubblicoCartone.VUOTO:
			continue
		for lato: float in [-1.0, 1.0]:
			var b := Basis(Vector3.UP, PI * 0.5 + rng.randf_range(-0.08, 0.08)).scaled(Vector3.ONE * 0.85)
			lista.append(Transform3D(b, Vector3(q["pos"].x + lato * 0.055, StrutturaShow.FILA_H, q["pos"].z - 0.33 + rng.randf_range(-0.01, 0.01))))
	mm.instance_count = lista.size()
	for i in lista.size():
		mm.set_instance_transform(i, lista[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Ciabatte"
	mi.multimesh = mm
	mi.visibility_range_end = 22.0
	mi.set_meta(&"trasformazioni", lista)
	add_child(mi)
	s.free()


## La nave allegra su sei lenzuola cucite, appesa in fondo al palco: un telo con le pieghe.
func _fondale() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/show/fondale.jpg")
	m.roughness = 0.95
	m.metallic_specular = 0.15
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = Color(0.12, 0.11, 0.10)
	var telo := _telo(14.6, 6.9, 0.10, 9.0, m)
	telo.name = "Fondale"
	telo.position = Vector3(0, StrutturaShow.PALCO + 0.04 + 3.45, -21.1)
	add_child(telo)
	var t := PezziVasca.cylinder(self, 0.04, 14.62, Vector3(0, StrutturaShow.PALCO + 0.04 + 6.9, -21.1), _ferro, "AstaFondale")
	t.rotation_degrees.z = 90
	for x: float in [-7.3, 0.0, 7.3]:
		PezziVasca.cylinder(self, 0.012, StrutturaShow.ALTO - 7.24, Vector3(x, (StrutturaShow.ALTO + 7.24) * 0.5, -21.1), _ferro, "TiranteFondale")


func _quinte() -> void:
	var v := StandardMaterial3D.new()
	v.albedo_texture = load("res://assets/show/velluto_col.jpg")
	v.normal_enabled = true
	v.normal_texture = load("res://assets/show/velluto_nrm.jpg")
	# (dieci anni d'acqua: il rosso è rimasto nelle pieghe)
	v.albedo_color = Color(0.36, 0.055, 0.07)
	v.uv1_scale = Vector3(1.2, 3.5, 1)
	v.roughness = 0.85
	v.rim_enabled = true
	v.rim = 0.12
	v.rim_tint = 0.8
	v.cull_mode = BaseMaterial3D.CULL_DISABLED
	for lato: float in [-1.0, 1.0]:
		for k in 2:
			var q := _telo(2.3 - k * 0.3, 6.85, 0.17, 16.0, v, 0.75, 1.3 + lato + k * 0.37)
			q.name = "Quinta"
			q.position = Vector3(lato * (7.85 + k * 1.0), StrutturaShow.PALCO + 0.02 + 3.425, -14.6 - k * 2.6)
			add_child(q, true)
			var t := PezziVasca.cylinder(self, 0.035, 2.6, q.position + Vector3(0, 3.42, 0), _ferro, "AstaQuinta")
			t.rotation_degrees.z = 90
			for k2: float in [-1.29, 1.29]:
				var su := q.position + Vector3(k2, 3.42, 0)
				PezziVasca.tra(self, su, Vector3(su.x, StrutturaShow.ALTO, su.z), 0.012, _ferro, "TiranteQuinta")
	# la mantovana in alto
	var m := _telo(18.0, 1.3, 0.13, 40.0, v, 0.30, 2.1)
	m.name = "Mantovana"
	m.position = Vector3(0, 7.2 - 0.63, -13.95)
	add_child(m)


## Un filo di luce sull'orlo di ogni gradino del corridoio: dall'isola la tribuna si legge.
func _segnapasso() -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3(1.30, 0.012, 0.025)
	bm.material = Graybox.lamp_material(Color(1.0, 0.60, 0.26), 0.35)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bm
	mm.instance_count = StrutturaShow.FILE * 2
	var lista := []
	for i in StrutturaShow.FILE * 2:
		lista.append(Transform3D(Basis(), Vector3(0, StrutturaShow.FILA_H * 0.5 * (i + 1) + 0.005, StrutturaShow.TRIBUNA_Z + i * StrutturaShow.FILA_P * 0.5 + 0.0135)))
		mm.set_instance_transform(i, lista[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Segnapasso"
	mi.multimesh = mm
	mi.set_meta(&"trasformazioni", lista)
	add_child(mi)


## Le pareti lunghe non sono nude: il filo di lampadine della festa da una lesena all'altra, due salvagenti al muro, un telo
## arrotolato per terra.
func _pareti() -> void:
	var x := StrutturaShow.EST - 0.22
	var lesene := [-5.8, -1.0, 3.8, 8.6, 13.4, 18.2, 23.0]
	var posti := []
	var tratti := []
	for i in lesene.size() - 1:
		var a := Vector3(x - 0.05, 4.3, lesene[i])
		var c := Vector3(x - 0.05, 4.3, lesene[i + 1])
		var prima := a
		for k in range(1, 9):
			var u := k / 8.0
			var q := a.lerp(c, u) + Vector3.DOWN * 0.42 * 4.0 * u * (1.0 - u)
			var su := (q - prima).normalized()
			var lato := su.cross(Vector3.RIGHT).normalized()
			tratti.append(Transform3D(Basis(lato, su * prima.distance_to(q), lato.cross(su)), (prima + q) * 0.5))
			if k < 8:
				posti.append(Transform3D(Basis(), q + Vector3.DOWN * 0.036))
			prima = q
	# (un pezzo solo di cavo ripetuto, e così i ganci: due chiamate di disegno invece di cinquantacinque)
	var cavo := CylinderMesh.new()
	cavo.top_radius = 0.006
	cavo.bottom_radius = 0.006
	cavo.height = 1.0
	cavo.radial_segments = 5
	cavo.rings = 1
	var gancio := BoxMesh.new()
	gancio.size = Vector3(0.06, 0.05, 0.05)
	var ganci := []
	for z: float in lesene:
		ganci.append(Transform3D(Basis(), Vector3(x - 0.028, 4.3, z)))
	for g: Array in [[cavo, tratti, "CavoFesta"], [gancio, ganci, "GanciFesta"]]:
		var mc := MultiMesh.new()
		mc.transform_format = MultiMesh.TRANSFORM_3D
		mc.mesh = g[0]
		mc.instance_count = (g[1] as Array).size()
		for i in mc.instance_count:
			mc.set_instance_transform(i, g[1][i])
		var mv := MultiMeshInstance3D.new()
		mv.name = g[2]
		mv.multimesh = mc
		mv.material_override = _ferro
		mv.set_meta(&"trasformazioni", g[1])
		mv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mv)
	var sm := SphereMesh.new()
	sm.radius = 0.034
	sm.height = 0.085
	sm.radial_segments = 8
	sm.rings = 4
	for viva: bool in [true, false]:
		# (una su quattro è ancora viva: le altre restano appese)
		var suoi := posti.filter(func(t: Transform3D): return (posti.find(t) % 4 == 2) == viva)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = sm
		mm.instance_count = suoi.size()
		for i in suoi.size():
			mm.set_instance_transform(i, suoi[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "LampadineFesta" if viva else "LampadineBruciate"
		mi.multimesh = mm
		mi.material_override = Graybox.lamp_material(Color(1.0, 0.66, 0.32), 1.6) if viva else _ferro
		mi.set_meta(&"trasformazioni", suoi)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	for z: float in [6.2, 15.9]:
		var s := (load("res://assets/fiume_lento/salvagente.glb") as PackedScene).instantiate() as Node3D
		s.name = "Salvagente"
		s.basis = Basis(Vector3.UP, -PI * 0.5)
		s.position = Vector3(StrutturaShow.EST - 0.0892, 0.95, z)
		add_child(s, true)
	var tela := StandardMaterial3D.new()
	tela.albedo_color = Color(0.20, 0.36, 0.40)
	tela.roughness = 0.9
	var r := PezziVasca.cylinder(self, 0.15, 2.6, Vector3(StrutturaShow.EST - 0.152, 0.15, 15.5), tela, "TeloArrotolato")
	r.rotation_degrees.x = 90
	for z: float in [14.7, 16.3]:
		var l := PezziVasca.cylinder(self, 0.156, 0.04, Vector3(StrutturaShow.EST - 0.158, 0.156, z), _ferro, "Cinghia")
		l.rotation_degrees.x = 90


func _retropalco() -> void:
	var r := ParetePalco.new()
	r.name = "ParetePalco"
	add_child(r)


## Il sipario della porta in cima alla tribuna: aperto finché si sta lì, tirato appena si scende (di là il teatro non c'è più).
func sipario_porta() -> StaticBody3D:
	var c := StaticBody3D.new()
	c.name = "SiparioPorta"
	c.collision_layer = Layers.WORLD
	c.collision_mask = 0
	c.position = Vector3(0, 3.75, StrutturaShow.SUD + 0.10)
	add_child(c)
	var v := StandardMaterial3D.new()
	v.albedo_texture = load("res://assets/show/velluto_col.jpg")
	v.normal_enabled = true
	v.normal_texture = load("res://assets/show/velluto_nrm.jpg")
	v.albedo_color = Color(0.85, 0.16, 0.14)
	v.roughness = 0.85
	v.cull_mode = BaseMaterial3D.CULL_DISABLED
	var t := _telo(1.20, 2.28, 0.07, 6.0, v)
	t.name = "Telo"
	t.rotation.y = PI
	c.add_child(t)
	var a := PezziVasca.cylinder(c, 0.018, 1.20, Vector3(0, 1.12, 0), _ferro, "Asta")
	a.rotation_degrees.z = 90
	Graybox.box_shape(c, Vector3(1.2, 2.3, 0.08), Vector3.ZERO)
	return c


## Un telo largo e alto così, con [param pieghe] pieghe profonde [param fondo] m, centrato nell'origine, che guarda +Z. Con [param strappi] (m)
## l'orlo di sotto è mangiato fin lì, e ogni tanto uno squarcio sale fra due pieghe; [param seme] li sposta.
func _telo(largo: float, alto: float, fondo: float, pieghe: float, mat: Material, strappi := 0.0, seme := 0.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := maxi(int(pieghe * 6.0), 30)
	var ny := 8
	var z := func(u: float, v: float) -> float:
		var a := u * pieghe * TAU
		return fondo * (0.35 + 0.65 * v) * (0.6 * sin(a + 0.7 * sin(a * 0.37 + 1.0)) + 0.25 * sin(a * 0.53 + v * 1.4))
	for i in ny + 1:
		for k in nx + 1:
			var u := float(k) / nx
			var v := float(i) / ny
			var e := 0.002
			var dx: float = (z.call(u + e, v) - z.call(u - e, v)) / (2.0 * e * largo)
			st.set_normal(Vector3(-dx, 0.0, 1.0).normalized())
			st.set_tangent(Plane(1, 0, 0, 1))
			st.set_uv(Vector2(u, v))
			var su := 0.0
			if i == ny and strappi > 0.0:
				su = strappi * pow(clampf(0.5 + 0.34 * sin(k * 0.61 + seme * 5.0) + 0.26 * sin(k * 1.73 + seme * 11.0), 0.0, 1.0), 2.4)
			st.add_vertex(Vector3((u - 0.5) * largo, (0.5 - v) * alto + su, z.call(u, v)))
	for i in ny:
		for k in nx:
			# (lo squarcio: una fessura fra due pieghe, da metà telo in giù)
			if strappi > 0.0 and i >= 3 + int(absf(sin(seme * 7.0)) * 2.9) and k % 41 == 17 + int(seme * 3.0) % 9:
				continue
			var a := i * (nx + 1) + k
			for j in [a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]:
				st.add_index(j)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


## Il grigliato sopra il canale di A: barre fitte, sotto si vede l'acqua (e lei che passa).
func _grigliato() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var barra := func(c: Vector3, s: Vector3):
		var b := BoxMesh.new()
		b.size = s
		st.append_from(b, 0, Transform3D(Basis(), c))
	var x := -15.15
	while x < -4.45:
		barra.call(Vector3(x, -0.018, 14.85), Vector3(0.008, 0.034, 3.48))
		x += 0.075
	for z: float in [13.12, 14.0, 14.85, 15.7, 16.58]:
		barra.call(Vector3(-9.8, -0.03, z), Vector3(10.75, 0.05, 0.03))
	for zz: float in [13.55, 14.4, 15.3, 16.15]:
		barra.call(Vector3(-9.8, -0.01, zz), Vector3(10.75, 0.012, 0.008))
	var mi := MeshInstance3D.new()
	mi.name = "Grigliato"
	mi.mesh = st.commit()
	mi.material_override = _ferro
	mi.set_meta(&"superficie", &"metallo")
	add_child(mi)


## Il castello di tubi in cima alla tribuna, col seguipersona e la cabina: dietro la lente una sagoma nera piccola.
func _castello() -> void:
	var c := LuciShow.CABINA
	# appeso al soffitto con quattro tondi: sotto si cammina fra i sedili
	var piano := c.y - 1.1
	for x: float in [c.x - 1.05, c.x + 1.55]:
		for z: float in [c.z - 0.34, 25.70]:
			PezziVasca.tra(self, Vector3(x, piano + 0.02, z), Vector3(x, StrutturaShow.ALTO, z), 0.03, _ferro, "TondoCastello")
	PezziVasca.box(self, Vector3(2.72, 0.06, 3.15), Vector3(c.x + 0.25, piano, 24.25), _ferro, "PianoCastello")
	# (il corrimano sta sotto la lente: un tubo davanti al faro le taglia la testa a metà)
	for z: float in [c.z - 0.34, 25.70]:
		PezziVasca.tra(self, Vector3(c.x - 1.05, piano + 0.45, z), Vector3(c.x + 1.55, piano + 0.45, z), 0.022, _ferro, "Corrimano")
	# il piede del faro, sotto il corpo
	PezziVasca.tra(self, Vector3(c.x, piano + 0.02, c.z), Vector3(c.x, c.y - 0.2505, c.z), 0.03, _ferro, "PiedeFaro")
	# (il bambino col cubo che gira la manovella lo mette la zona: Presenze)
	posto_cubo = Vector3(c.x + 0.1, piano + 0.03, c.z + 1.25)


func _ringhiere() -> void:
	# il parapetto fra il grigliato e il bacino di A: i montanti stanno sulla prima traversa del grigliato (dieci centimetri più in là finivano
	# sopra l'acqua, senza niente sotto)
	for r: Array in [[Vector3(-15.1, 0, 13.12), Vector3(-9.65, 0, 13.12)]]:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var n := int(a.distance_to(b) / 1.3) + 1
		for i in n + 1:
			PezziVasca.cylinder(self, 0.022, 1.08, a.lerp(b, float(i) / n) + Vector3.UP * 0.51, _ferro, "Montante")
		for y: float in [0.5, 1.05]:
			var t := PezziVasca.cylinder(self, 0.022, a.distance_to(b), (a + b) * 0.5 + Vector3.UP * y, _ferro, "Corrimano")
			t.rotation_degrees.z = 90


## Le due scalette d'acciaio per risalire, dal fondo: sul fianco est dell'isola e sul bordo.
func _scalette() -> void:
	var inox := StandardMaterial3D.new()
	inox.albedo_color = Color(0.72, 0.74, 0.76)
	inox.metallic = 0.9
	inox.roughness = 0.25
	# [base (a filo della parete), verso l'acqua, quota in cima]
	for q: Array in [[ReteShow.SCALETTA_ISOLA, Vector3.RIGHT, -0.13], [ReteShow.SCALETTA_BORDO, Vector3.FORWARD, 0.0]]:
		var base: Vector3 = q[0]
		var fuori: Vector3 = q[1]
		var cima: float = q[2]
		var lato := fuori.cross(Vector3.UP) * 0.24
		for s: float in [-1.0, 1.0]:
			var x := lato * s
			var giu := base + fuori * 0.10 + x + Vector3.UP * (StrutturaShow.FONDO + 0.05)
			# (il montante finisce sopra l'acqua, col pomo: niente maniglioni piegati sul bordo, dove si cammina)
			var su := base + fuori * 0.10 + x + Vector3.UP * (cima + 0.62)
			PezziVasca.tra(self, giu, su, 0.02, inox, "Montante_scaletta")
			PezziVasca.sfera(self, 0.032, su, inox, "Pomo_scaletta")
			PezziVasca.tra(self, base + fuori * 0.10 + x + Vector3.UP * (cima - 0.10), base + x + Vector3.UP * (cima - 0.10) - fuori * 0.03, 0.016, inox, "Fissaggio_scaletta")
			PezziVasca.tra(self, giu, giu - fuori * 0.13, 0.016, inox, "Fissaggio_scaletta")
		for k in int((cima - StrutturaShow.FONDO - 0.2) / 0.32):
			var y := cima - 0.18 - 0.32 * k
			PezziVasca.tra(self, base + fuori * 0.10 - lato + Vector3.UP * y, base + fuori * 0.10 + lato + Vector3.UP * y, 0.016, inox, "Piolo")


func _vetri() -> void:
	var v := StandardMaterial3D.new()
	v.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	v.albedo_color = Color(0.10, 0.28, 0.27, 0.22)
	v.roughness = 0.06
	v.metallic_specular = 0.7
	var c := StaticBody3D.new()
	c.name = "Vetri"
	c.collision_layer = Layers.WORLD
	c.collision_mask = 0
	add_child(c)
	for f in StrutturaShow.FINESTRE:
		var alto := StrutturaShow.FIN_Y1 - StrutturaShow.FIN_Y0
		var q := Vector3(StrutturaShow.GX0 - 0.12, (StrutturaShow.FIN_Y1 + StrutturaShow.FIN_Y0) * 0.5, f)
		var g := PezziVasca.box(c, Vector3(0.06, alto, StrutturaShow.FIN_L), q, v, "Vetro")
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Strati.metti(g, WaterBody.POOL_INTERIOR_LAYER)
		Graybox.box_shape(c, Vector3(0.10, alto, StrutturaShow.FIN_L), q)
		for s: float in [-1.0, 1.0]:
			var a := PezziVasca.box(c, Vector3(0.10, 0.09, StrutturaShow.FIN_L), Vector3(StrutturaShow.GX0 - 0.03, q.y + s * (alto * 0.5 - 0.045), f), _ferro, "Cornice")
			var b := PezziVasca.box(c, Vector3(0.10, alto, 0.09), Vector3(StrutturaShow.GX0 - 0.03, q.y, f + s * (StrutturaShow.FIN_L * 0.5 - 0.045)), _ferro, "Cornice")
			Strati.metti(a, WaterBody.POOL_INTERIOR_LAYER)
			Strati.metti(b, WaterBody.POOL_INTERIOR_LAYER)
	PezziVasca.unisci(c, ["Cornice"])


## Sul fondo della vasca, davanti alle finestre: una trentina di altoparlanti presi a tutta la nave, in tondo e in fila per
## grandezza, coi fili pettinati. Ecco perché qui non suona più niente.
func _nido() -> void:
	var g := (load("res://assets/fiume_lento/altoparlante.glb") as PackedScene).instantiate() as Node3D
	var sorgente: MeshInstance3D = null
	for m in g.find_children("*", "MeshInstance3D", true, false):
		sorgente = m
		break
	if sorgente == null:
		g.free()
		return
	var b := CassaShow._ingombro(g)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = PezziVasca.leggera(sorgente.mesh, 2000)
	var n := 32
	mm.instance_count = n
	var lista := []
	var centro := Vector3(5.2, StrutturaShow.FONDO, 1.6)
	var punti := mm.mesh.get_faces()
	for i in n:
		var a := i * 2.399
		var giro := 0.55 + 0.34 * sqrt(float(i)) 
		var k := lerpf(0.42, 1.0, float(i) / n) / maxf(b.size.x, 0.01)
		var dir := Vector3(cos(a), 0, sin(a))
		var bas := Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(-38.0))
		bas = bas.scaled(Vector3.ONE * k)
		var t := Transform3D(bas, centro + dir * giro)
		# appoggiato: il punto più basso della scatola ruotata tocca il fondo (o quelli sotto)
		var basso := INF
		for w in punti:
			basso = minf(basso, (t * w).y)
		t.origin.y += StrutturaShow.FONDO - basso - 0.004
		mm.set_instance_transform(i, t)
		lista.append(t)
	var mi := MultiMeshInstance3D.new()
	mi.name = "Nido"
	mi.multimesh = mm
	mi.material_override = sorgente.get_active_material(0)
	Strati.metti(mi, WaterBody.POOL_INTERIOR_LAYER)
	mi.set_meta(&"trasformazioni", lista)
	add_child(mi)
	nido.append(mi)
	g.free()
	var l := OmniLight3D.new()
	l.name = "LuceNido"
	l.position = centro + Vector3(0, 2.0, 0)
	l.light_color = Color(1.0, 0.62, 0.32)
	l.light_energy = 1.1
	l.omni_range = 5.0
	l.set_meta(&"risveglio_ignora", true)
	add_child(l)
	nido.append(l)
