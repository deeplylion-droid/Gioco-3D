class_name MareFuori
extends Node3D
## Il mare fuori dal tunnel di vetro (squadra tunnel): la cupola d'acqua, la pancia della Jubilee sopra la testa, le
## costole d'acciaio delle vetrate, le alghe, la neve marina. Tutto sta oltre il vetro e non accende luci: il colore del
## mare è uno solo (shaders/mare/mare_comune.gdshaderinc). Acceso solo quando chi guarda è vicino a una vetrata.
## La regola: dentro non si alza niente, la luce sta fuori.
##
## Indietro: SalaSottomarino.vetrate = [] (il tunnel di mosaico della 0.6.1).

const DIR := "res://shaders/mare/"
## Da quanti metri di strada prima di una vetrata il mare si accende.
const VICINO := 25.0
## Lo scafo: mezza larghezza, chiglia, raggio della curva del ginocchio, da z a z.
const SCAFO_X := 25.0
const CHIGLIA := -14.0
const GINOCCHIO := 8.0
const SCAFO_DA := -130.0
const SCAFO_A := 210.0
## La pinna stabilizzatrice sul fianco: z della radice.
const PINNA_Z := 49.0

static var _materiali := {}

var sala: SalaSottomarino
## 0 basso, 1 medio, 2 alto: i passi della luce nell'acqua e quanta neve.
var _s := 0.0
var _neve: MultiMeshInstance3D
var _pinna: Node3D
var _acceso := true


## I materiali del fuori, uno per tipo: &"vetro", &"guscio", &"scafo", &"ferro", &"alghe", &"cupola".
static func materiale(nome: String) -> ShaderMaterial:
	if _materiali.has(nome):
		return _materiali[nome]
	var m := ShaderMaterial.new()
	m.resource_name = "mare_" + nome
	match nome:
		"vetro":
			m.shader = load(DIR + "vetro_tunnel.gdshader")
		"cupola":
			m.shader = load(DIR + "mare_cupola.gdshader")
			m.render_priority = -100
		"riflesso":
			m.shader = load(DIR + "riflesso_mare.gdshader")
		"neve":
			m.shader = load(DIR + "neve_mare.gdshader")
		_:
			m.shader = load(DIR + "mare_solido.gdshader")
			Superfici.precarica()
			m.set_shader_parameter(&"bib_a", Superfici._bib_a)
			m.set_shader_parameter(&"tipo", {"scafo": 1, "guscio": 2, "alghe": 3}.get(nome, 2))
			m.set_shader_parameter(&"colore", {"guscio": Color(0.20, 0.23, 0.24), "ferro": Color(0.26, 0.21, 0.17)}.get(nome, Color(0.2, 0.2, 0.2)))
	_materiali[nome] = m
	return m


## I passi della costruzione (uno per fotogramma, come quelli del tunnel).
func passi() -> Array:
	return [_cupola, _scafo, _tiranti, _alghe, _neve_marina, _riflessi, _cose]


func _cupola() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Cupola"
	var sf := SphereMesh.new()
	sf.radius = 1.0
	sf.height = 2.0
	sf.radial_segments = 16
	sf.rings = 8
	mi.mesh = sf
	mi.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	_metti(mi, "cupola")


func _metti(mi: GeometryInstance3D, mat: String) -> void:
	mi.material_override = materiale(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.set_meta(&"voluto", "mare fuori dal vetro")
	add_child(mi)


## La sezione dello scafo dal fianco destro (+x) al sinistro: [punto, normale].
static func sezione_scafo() -> Array:
	var out: Array = []
	for y: float in [8.0, 2.0, -2.0, -6.0]:
		out.append([Vector2(SCAFO_X, y), Vector2(1, 0)])
	for k in range(1, 9):
		var a := PI * 0.5 * float(k) / 8.0
		out.append([Vector2(SCAFO_X - GINOCCHIO + cos(a) * GINOCCHIO, CHIGLIA + GINOCCHIO - sin(a) * GINOCCHIO), Vector2(cos(a), -sin(a))])
	for x: float in [8.0]:
		out.append([Vector2(x, CHIGLIA), Vector2(0, -1)])
	var n := out.size()
	for i in range(n - 1, -1, -1):
		var p: Vector2 = out[i][0]
		var v: Vector2 = out[i][1]
		out.append([Vector2(-p.x, p.y), Vector2(-v.x, v.y)])
	return out


## Quanto sta sotto lo scafo a [param x] (INF se fuori).
static func quota_scafo(x: float) -> float:
	var d := absf(x) - (SCAFO_X - GINOCCHIO)
	if d <= 0.0:
		return CHIGLIA
	return INF if d >= GINOCCHIO else CHIGLIA + GINOCCHIO - sqrt(GINOCCHIO * GINOCCHIO - d * d)


func _scafo() -> void:
	var sez := sezione_scafo()
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var idx := PackedInt32Array()
	var zz: Array[float] = []
	var z := SCAFO_DA
	while z <= SCAFO_A + 0.1:
		zz.append(z)
		z += 10.0
	for zi in zz:
		var pr := pow(clampf(minf((zi - SCAFO_DA) / 70.0, (SCAFO_A - zi) / 50.0), 0.02, 1.0), 0.5)
		for q in sez:
			var p: Vector2 = q[0]
			var n: Vector2 = q[1]
			v.append(Vector3(p.x * pr, 8.0 + (p.y - 8.0) * (0.55 + 0.45 * pr), zi))
			nn.append(Vector3(n.x, n.y, 0.0))
	var w := sez.size()
	for i in zz.size() - 1:
		for k in w - 1:
			var a := i * w + k
			idx.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	_mesh("Scafo", v, nn, idx, "scafo")
	# la chiglia antirollio: una lama lunga sul ginocchio
	var st := _nuova()
	for l: float in [-1.0, 1.0]:
		var c := Vector2(SCAFO_X - GINOCCHIO + cos(PI * 0.25) * GINOCCHIO, CHIGLIA + GINOCCHIO - sin(PI * 0.25) * GINOCCHIO)
		var f := Vector2(c.x + 0.85, c.y - 0.85)
		for lato: float in [1.0, -1.0]:
			sala._quad(st, [Vector3(c.x * l, c.y, 8.0), Vector3(f.x * l, f.y, 11.0), Vector3(f.x * l, f.y, 95.0), Vector3(c.x * l, c.y, 98.0)],
					Vector3(l, 1, 0) * lato)
	_da_st(st, "Lama", "ferro", self)
	# la pinna stabilizzatrice: un'ala d'acciaio che sporge dal fianco sopra il tunnel, e gira piano con la nave
	_pinna = Node3D.new()
	_pinna.name = "Pinna"
	_pinna.position = Vector3(SCAFO_X - 1.0, -8.6, PINNA_Z)
	_pinna.rotation.z = deg_to_rad(-17.0)
	add_child(_pinna)
	st = _nuova()
	var prof: Array[Vector2] = []            # il profilo d'ala (lungo z, su)
	for k in 13:
		var a := TAU * float(k) / 12.0
		var xc := 0.5 - 0.5 * cos(a)
		prof.append(Vector2(xc, 0.16 * signf(sin(a)) * pow(absf(sin(a)), 0.8) * (1.25 - xc)))
	var corda := func(t: float) -> float: return lerpf(5.2, 3.0, t)
	for j in 6:
		var t0 := float(j) / 6.0
		var t1 := float(j + 1) / 6.0
		for k in 12:
			var a := prof[k]
			var b := prof[k + 1]
			var c0: float = corda.call(t0)
			var c1: float = corda.call(t1)
			var m := (a + b) * 0.5
			var fuori := Vector3(0.0, m.y, m.x - 0.45)
			sala._quad(st, [Vector3(t0 * 7.6, a.y * c0, (a.x - 0.4) * c0), Vector3(t0 * 7.6, b.y * c0, (b.x - 0.4) * c0),
					Vector3(t1 * 7.6, b.y * c1, (b.x - 0.4) * c1), Vector3(t1 * 7.6, a.y * c1, (a.x - 0.4) * c1)], Vector3(0, fuori.y * 6.0, fuori.z))
	for k in 12:
		var a := prof[k]
		var b := prof[k + 1]
		sala._tri(st, [Vector3(7.6, 0, 0), Vector3(7.6, a.y * 3.0, (a.x - 0.4) * 3.0), Vector3(7.6, b.y * 3.0, (b.x - 0.4) * 3.0)], Vector3.RIGHT)
	_da_st(st, "Ala", "ferro", _pinna)


## I tiranti che tengono il tunnel appeso sotto la nave: dalla chiave della volta alla chiglia, ogni 12 m.
func _tiranti() -> void:
	var st := _nuova()
	var s := 12.0
	while s < sala.lunghezza() - 10.0:
		var p := sala.punto(s)
		var su := clampf(p.x, -22.5, 22.5)
		if absf(p.x) < 34.5:
			var y := quota_scafo(su) + 0.3
			var d := sala.direzione(s)
			var r := sala.destra(s)
			for l: float in [-1.0, 1.0]:
				var a := Vector3(p.x, sala.chiave - 0.45, p.z) + r * l * 2.6
				var b := Vector3(su + l * 1.2, y, p.z + d.z * 1.0)
				# (la staffa parte fuori: dal dorso della volta dove è piena, appena sopra il vetro nelle vetrate. Prima entrava
				# dal soffitto, e da dentro si vedevano due scaglie azzurre)
				if SalaSottomarino.di_vetro(s):
					# (poggia sulla costola che c'è lì, ogni 3 m, con un piedino che finisce nella sua anima)
					_tubo(st, a + Vector3.UP * 0.10, a + Vector3.UP * 0.5, 0.06, 6)
					a += Vector3.UP * 0.42
				else:
					a += Vector3.UP * (sala.spessore + 0.10)
				_tubo(st, a, b, 0.13, 8)
				_tubo(st, a, a + (b - a).normalized() * 0.45, 0.24, 8)
				# (chiusa sotto: dal vetro si guarda proprio lì)
				var v := (b - a).normalized()
				var x := v.cross(Vector3.UP if absf(v.y) < 0.9 else Vector3.RIGHT).normalized() * 0.24
				for k in 8:
					sala._tri(st, [a, a + x.rotated(v, TAU * k / 8.0), a + x.rotated(v, TAU * (k + 1) / 8.0)], -v)
			_tubo(st, Vector3(p.x, sala.chiave + 0.4, p.z) - r * 2.7, Vector3(p.x, sala.chiave + 0.4, p.z) + r * 2.7, 0.11, 6)
		s += 12.0
	_da_st(st, "Tiranti", "ferro", self)


func _alghe() -> void:
	var st := _nuova()
	var n := 7
	for k in n:
		var a := float(k) / n
		var b := float(k + 1) / n
		var la := 0.15 * (1.0 - a * a * 0.8)
		var lb := 0.15 * (1.0 - b * b * 0.8)
		var ta := a * 5.0
		var tb := b * 5.0
		var q := [Vector3(-la, -a, 0).rotated(Vector3.UP, ta), Vector3(la, -a, 0).rotated(Vector3.UP, ta),
				Vector3(lb, -b, 0).rotated(Vector3.UP, tb), Vector3(-lb, -b, 0).rotated(Vector3.UP, tb)]
		for giro in [[0, 1, 2, 0, 2, 3], [0, 2, 1, 0, 3, 2]]:
			for i in giro:
				st.set_normal(Vector3(0, 0, 1).rotated(Vector3.UP, ta))
				st.set_uv(Vector2(0.0 if i in [0, 3] else 1.0, a if i < 2 else b))
				st.add_vertex(q[i])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	var caso := RandomNumberGenerator.new()
	caso.seed = 24
	var xf: Array[Transform3D] = []
	for ciuffo in 260:
		# ciuffi: sul bordo del ginocchio sopra il primo ramo, sulla lama, e a macchie sotto la chiglia
		var c: Vector2
		if ciuffo < 170:
			c = Vector2(caso.randf_range(15.0, 24.0), caso.randf_range(0.0, 112.0))
		else:
			c = Vector2(caso.randf_range(-24.0, 14.0), caso.randf_range(-10.0, 120.0))
		var lungo := caso.randf_range(1.0, 4.6)
		for i in caso.randi_range(3, 8):
			var x := clampf(c.x + caso.randfn(0.0, 0.35), -24.4, 24.4)
			var b := Basis(Vector3.UP, caso.randf() * TAU).scaled(Vector3(caso.randf_range(0.7, 1.8), lungo * caso.randf_range(0.5, 1.2), 1.0))
			xf.append(Transform3D(b, Vector3(x, quota_scafo(x) + 0.05, c.y + caso.randfn(0.0, 0.35))))
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Alghe"
	mi.multimesh = mm
	_metti(mi, "alghe")


func _neve_marina() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = 1800
	var caso := RandomNumberGenerator.new()
	caso.seed = 3
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(caso.randf(), caso.randf(), caso.randf(), caso.randf()))
	_neve = MultiMeshInstance3D.new()
	_neve.name = "Neve"
	_neve.multimesh = mm
	_neve.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	_metti(_neve, "neve")


## Il mare che si specchia nel canale e sulle banchine bagnate delle vetrate (riflesso_mare.gdshader): una striscia un
## dito sopra il pavimento, una per vetrata.
func _riflessi() -> void:
	for v in SalaSottomarino.vetrate:
		var st := _nuova()
		var s := float(v[0])
		while s < float(v[1]) - 0.01:
			var t := minf(s + 1.0, float(v[1]))
			var m := (s + t) * 0.5
			var c := sala.canale
			var wl := sala.muro if sala._lato(m, -1.0)["crollo"] else c
			var wr := sala.muro if sala._lato(m, 1.0)["crollo"] else c
			var strisce := [[-wl, wr, sala.acqua + 0.006, 0.0]]
			if wl == c:
				strisce.append([-sala.muro, -c + 0.04, sala.piano + 0.005, 1.0])
			if wr == c:
				strisce.append([c - 0.04, sala.muro, sala.piano + 0.005, 1.0])
			for q in strisce:
				var n := 3 if float(q[3]) < 0.5 else 1
				for k in n:
					var u0 := lerpf(q[0], q[1], float(k) / n)
					var u1 := lerpf(q[0], q[1], float(k + 1) / n)
					for x in [[s, u0], [t, u0], [t, u1], [s, u0], [t, u1], [s, u1]]:
						var d := sala.direzione(x[0])
						st.set_color(Color(d.x * 0.5 + 0.5, 0.5, d.z * 0.5 + 0.5))
						st.set_uv(Vector2(x[1], x[0]))
						st.set_uv2(Vector2(q[3], 0.0))
						st.set_normal(Vector3.UP)
						st.add_vertex(sala._al(sala.punto(x[0]), sala.destra(x[0]), Vector2(x[1], q[2])))
			s = t
		var mi := _da_st(st, "Riflesso_%d" % int(v[0]), "riflesso", self)
		mi.extra_cull_margin = 0.5


# --- le cose che affondano --------------------------------------------------------------------------------------------

## Una cosa per volta, ogni 20-40 s, oltre il vetro: scende piano, come se qualcuno si fosse appena alzato. Una volta
## sola, invece, la paperella sale.
const AFFONDANO := ["sdraio", "ciabatta", "ciambella", "sdraio", "pallone"]
const INTERVALLO := Vector2(20.0, 40.0)
const VELOCITA_AFFONDA := 0.62
var cose_affondano := true
## Solo per gli scatti: quella che affonda sta ferma dov'è.
var cosa_ferma := false
var _pezzi := {}
var _in_acqua: Node3D
var _cosa_t := 0.0
var _cosa_da := Vector3.ZERO
var _cosa_v := 0.0
var _cosa_giro := Vector3.ZERO
var _cosa_i := 0
var _attesa := 6.0
var _papera_salita := false


func _cose() -> void:
	_pezzi["sdraio"] = _sdraio()
	for nome: String in ["ciabatta", "ciambella", "pallone", "paperella"]:
		var via := SalaSottomarino.DIR_FIUME + nome + ".glb"
		if not ResourceLoader.exists(via):
			continue
		var n := (load(via) as PackedScene).instantiate() as Node3D
		n.scale = Vector3.ONE * float({"ciabatta": 1.0, "pallone": 1.0, "ciambella": 1.0, "paperella": 1.0}[nome])
		for x in n.find_children("*", "MeshInstance3D", true, false):
			var mi := x as MeshInstance3D
			var m := materiale("cosa_" + nome)
			m.set_shader_parameter(&"tipo", 4)
			m.set_shader_parameter(&"lampade", 0.5)
			m.set_shader_parameter(&"colore", Color(0.9, 0.9, 0.9))
			var suo := mi.get_active_material(0) as BaseMaterial3D
			if suo and suo.albedo_texture:
				m.set_shader_parameter(&"pelle", suo.albedo_texture)
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		_pezzi[nome] = n
	for k in _pezzi:
		var n: Node3D = _pezzi[k]
		n.visible = false
		n.set_meta(&"voluto", "affonda nel mare, oltre il vetro")
		add_child(n)


## Una sdraio da ponte: telaio di tubo, tre gambe a V e le cinghie di plastica.
func _sdraio() -> Node3D:
	var n := Node3D.new()
	n.name = "Sdraio"
	var st := _nuova()
	var profilo := [Vector3(0, 0.62, -0.95), Vector3(0, 0.30, -0.32), Vector3(0, 0.30, 0.95)]
	for l: float in [-0.29, 0.29]:
		var x := Vector3(l, 0, 0)
		_tubo(st, profilo[0] + x, profilo[1] + x, 0.024, 8)
		_tubo(st, profilo[1] + x, profilo[2] + x, 0.024, 8)
		for z: float in [-0.55, 0.15, 0.75]:
			_tubo(st, Vector3(l, 0.31, z), Vector3(l, 0.0, z - 0.09), 0.020, 6)
			_tubo(st, Vector3(l, 0.31, z), Vector3(l, 0.0, z + 0.09), 0.020, 6)
	for z: float in [-0.64, 0.06, 0.66, 0.84]:
		_tubo(st, Vector3(-0.29, 0.005, z), Vector3(0.29, 0.005, z), 0.020, 6)
	_tubo(st, profilo[0] - Vector3(0.29, 0, 0), profilo[0] + Vector3(0.29, 0, 0), 0.024, 8)
	_tubo(st, profilo[2] - Vector3(0.29, 0, 0), profilo[2] + Vector3(0.29, 0, 0), 0.024, 8)
	var telaio := _da_st(st, "telaio", "telaio", n)
	(telaio.material_override as ShaderMaterial).set_shader_parameter(&"tipo", 0)
	(telaio.material_override as ShaderMaterial).set_shader_parameter(&"colore", Color(0.80, 0.80, 0.76))
	st = _nuova()
	for k in 26:
		if k in [7, 18]:
			continue            # (due cinghie rotte)
		var a := float(k) / 26.0
		var p: Vector3 = (profilo[0] as Vector3).lerp(profilo[1], a / 0.38) if a < 0.38 else (profilo[1] as Vector3).lerp(profilo[2], (a - 0.38) / 0.62)
		var d: Vector3 = ((profilo[1] - profilo[0]) if a < 0.38 else (profilo[2] - profilo[1])).normalized() * 0.026
		for verso: Vector3 in [Vector3.UP, Vector3.DOWN]:
			sala._quad(st, [p + Vector3(-0.30, 0.017, 0) - d, p + Vector3(0.30, 0.017, 0) - d, p + Vector3(0.30, 0.017, 0) + d, p + Vector3(-0.30, 0.017, 0) + d], verso)
	(telaio.material_override as ShaderMaterial).set_shader_parameter(&"lampade", 1.0)
	var cinghie := _da_st(st, "cinghie", "cinghie", n)
	(cinghie.material_override as ShaderMaterial).set_shader_parameter(&"tipo", 0)
	(cinghie.material_override as ShaderMaterial).set_shader_parameter(&"colore", Color(0.92, 0.42, 0.13))
	(cinghie.material_override as ShaderMaterial).set_shader_parameter(&"lampade", 1.0)
	return n


## Fa affondare [param nome] a [param s] metri di strada, dal lato [param lato], [param fuori] m oltre il muro, partendo
## da [param su] m sopra le banchine. Per gli scatti: [param t] secondi dopo.
func affonda(nome: String, s: float, lato: float, fuori := 2.4, su := 14.0, t := 0.0) -> void:
	if not _pezzi.has(nome):
		return
	if _in_acqua:
		_in_acqua.visible = false
	_in_acqua = _pezzi[nome]
	var sale := nome == "paperella"
	_cosa_da = sala._al(sala.punto(s), sala.destra(s), Vector2(lato * (sala.muro + sala.spessore + maxf(fuori, 1.5)), sala.piano + (-4.0 if sale else su)))
	_cosa_v = 0.9 if sale else -VELOCITA_AFFONDA
	_cosa_giro = Vector3(PI * (0.0 if sale else 0.82), s * 1.7, 0.25)
	_cosa_t = t
	_in_acqua.visible = true
	_muovi_cosa()


func _muovi_cosa() -> void:
	var t := _cosa_t
	# (scende di traverso, come una foglia: un'altalena lenta che la porta un po' di qua e un po' di la')
	var alt := sin(t * 0.62)
	var p := _cosa_da + Vector3(alt * 0.35 + Nave.giu.x * 4.0, _cosa_v * t + absf(alt) * 0.12, cos(t * 0.41) * 0.30)
	var b := Basis(Vector3.UP, _cosa_giro.y + t * 0.09) * Basis(Vector3.RIGHT, _cosa_giro.x + alt * 0.28) * Basis(Vector3.BACK, _cosa_giro.z * cos(t * 0.62))
	_in_acqua.global_transform = Transform3D(b.scaled(_in_acqua.scale), p)


func _muovi_cose(d: float) -> void:
	if _in_acqua:
		if not cosa_ferma:
			_cosa_t += d
		_muovi_cosa()
		var y := _in_acqua.global_position.y
		if y < sala.piano - 14.0 or y > sala.chiave + 9.0:
			_in_acqua.visible = false
			_in_acqua = null
			_attesa = randf_range(INTERVALLO.x, INTERVALLO.y)
		return
	if not cose_affondano or _pezzi.is_empty():
		return
	_attesa -= d
	if _attesa > 0.0 or not SalaSottomarino.di_vetro(_s + 6.0):
		return
	var nome: String = AFFONDANO[_cosa_i % AFFONDANO.size()]
	if _cosa_i == 3 and not _papera_salita:
		_papera_salita = true
		nome = "paperella"
	_cosa_i += 1
	# (gia' a mezz'aria, all'altezza della volta: quando la vedi e' li' da un po')
	affonda(nome, _s + randf_range(5.0, 9.0), -1.0 if _cosa_i % 2 == 0 else 1.0, randf_range(1.8, 3.2), 8.5)


## La miccia: sotto il pelo del canale un punto rosa a [param s] metri di strada, con la sua scia ([param quanto] 0-1). Il
## materiale dell'acqua lo fa la squadra acqua (parametro "miccia"); finché non c'è, una striscia sopra il pelo.
var _striscia: MeshInstance3D


func accendi_miccia(s: float, quanto: float) -> void:
	if _striscia == null:
		_striscia = MeshInstance3D.new()
		_striscia.name = "Miccia"
		var m := ShaderMaterial.new()
		m.shader = load(DIR + "miccia.gdshader")
		_striscia.material_override = m
		_striscia.mesh = ArrayMesh.new()
		_striscia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_striscia.set_meta(&"voluto", "la luce di lei sotto il pelo del canale")
		sala.add_child(_striscia)
	_striscia.visible = quanto > 0.001
	if quanto <= 0.001:
		return
	var st := _nuova()
	var n := 16
	for k in n:
		var a := maxf(s - 9.0 + 11.0 * float(k) / n, 0.0)
		var b := maxf(s - 9.0 + 11.0 * float(k + 1) / n, 0.0)
		for x in [[a, -1.0, k], [b, 1.0, k + 1], [b, -1.0, k + 1], [a, -1.0, k], [a, 1.0, k], [b, 1.0, k + 1]]:
			st.set_uv(Vector2(float(x[1]) * 0.5 + 0.5, float(x[2]) / n))
			st.set_normal(Vector3.UP)
			st.add_vertex(sala._al(sala.punto(x[0]), sala.destra(x[0]), Vector2(float(x[1]) * (sala.canale - 0.02), sala.acqua + 0.008)))
	_striscia.mesh = st.commit()
	(_striscia.material_override as ShaderMaterial).set_shader_parameter(&"quanto", quanto)


func _ready() -> void:
	Grafica.applicate.connect(_qualita)
	_qualita()


## I passi della luce nell'acqua e la neve, secondo il preset.
func _qualita() -> void:
	var l := maxi(Grafica.PRESET_NOMI.find(String(Grafica.valore("preset"))), 0) if Grafica.valore("preset") in Grafica.PRESET_NOMI else 2
	materiale("cupola").set_shader_parameter(&"passi", [10, 18, 28, 34][l])
	for m in ["scafo", "guscio", "ferro", "alghe"]:
		materiale(m).set_shader_parameter(&"passi", [2, 4, 6, 8][l])
	materiale("riflesso").set_shader_parameter(&"passi", [2, 4, 5, 6][l])
	if _neve:
		_neve.multimesh.visible_instance_count = [500, 1000, 1800, 1800][l]


func _process(_d: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or sala == null:
		return
	var c := cam.global_position
	# (dopo un salto, come la ripartenza da un checkpoint, il ramo vicino a prima non è quello giusto: si cerca su tutta la
	# strada; senza, oltre il vetro si vedeva il cielo)
	var pr := sala.proietta_vicino(c, _s)
	if absf(float(pr[1])) > sala.muro + 2.5 or c.distance_to(sala.punto(float(pr[0]))) > 14.0:
		pr = sala.proietta(c)
	_s = float(pr[0])
	var qui := false
	if c.y < -21.0:
		for v in SalaSottomarino.vetrate:
			if _s > float(v[0]) - VICINO and _s < float(v[1]) + VICINO:
				qui = true
	if qui != _acceso:
		_acceso = qui
		visible = qui
		# (a mare spento il vetro si riempie da solo dello stesso mare: nei rettilinei si vede da ben più di VICINO metri, e dietro
		# c'era il cielo con le nuvole; collaudo, 25 dicembre)
		materiale("vetro").set_shader_parameter(&"mare_pieno", 0.0 if qui else 1.0)
	if not qui:
		return
	_muovi_cose(_d)
	if _pinna:
		_pinna.rotation.x = deg_to_rad(4.0 + Nave.u * 9.0)
	if _neve:
		var m := materiale("neve")
		var d := sala.direzione(_s)
		m.set_shader_parameter(&"asse_p", sala.punto(_s))
		m.set_shader_parameter(&"asse_d", d)
		m.set_shader_parameter(&"asse_k", (sala.direzione(_s + 6.0) - sala.direzione(_s - 6.0)) / 12.0)


# --- le costole delle vetrate -----------------------------------------------------------------------------------------

## Le costole d'acciaio delle vetrate nel pezzo da [param s0] a [param s1]: ogni 3 m (dove stanno le lampade), più i due
## telai in testa e i correnti lungo la strada. Dentro il tunnel, quindi illuminate come tutto il resto.
static func costole(sala: SalaSottomarino, nodo: Node3D, s0: float, s1: float) -> void:
	var st := _nuova()
	var fatte := 0
	for v in SalaSottomarino.vetrate:
		var a := float(v[0])
		var b := float(v[1])
		var dove: Array = [[a, 0.30, 0.095], [b, 0.30, 0.095]]
		var s := ceilf((a + 0.8) / 3.0) * 3.0
		while s < b - 0.8:
			dove.append([s, 0.16, 0.08])   # (sporge 8 cm dal vetro: non serve collisione, il corpo di chi cammina ne tiene 35 dal muro)
			s += 3.0
		for c in dove:
			if float(c[0]) >= s0 and float(c[0]) < s1:
				_costola(sala, st, c[0], c[1], c[2])
				fatte += 1
		_correnti(sala, st, maxf(a, s0), minf(b, s1))
	if fatte == 0:
		return
	var mi := _da_st(st, "struttura_costole", "", nodo)
	mi.material_override = _mat_costole()


static func _mat_costole() -> Material:
	if not _materiali.has("costole"):
		_materiali["costole"] = Superfici.materiale("vernice", "tunnel", {"tinta": Color(0.10, 0.17, 0.17), "lucido": -0.06, "usura": 0.0, "metri": 1.2})
	return _materiali["costole"]


## Il profilo interno del vetro, dal piano di sinistra al piano di destra: [punto, normale verso dentro].
static func _giro(sala: SalaSottomarino) -> Array:
	var out: Array = [[Vector2(-sala.muro, sala.piano), Vector2(1, 0)], [Vector2(-sala.muro, sala.imposta), Vector2(1, 0)]]
	for k in range(1, 12):
		var a := PI * float(k) / 12.0
		var h := sala.chiave - sala.imposta
		out.append([Vector2(-cos(a) * sala.muro, sala.imposta + sin(a) * h), Vector2(cos(a) / sala.muro, -sin(a) / h).normalized()])
	out.append([Vector2(sala.muro, sala.imposta), Vector2(-1, 0)])
	out.append([Vector2(sala.muro, sala.piano), Vector2(-1, 0)])
	return out


## Una costola a T a [param s]: l'anima verso il vetro e l'ala dentro, coi bulloni sull'ala.
static func _costola(sala: SalaSottomarino, st: SurfaceTool, s: float, largo: float, fondo: float) -> void:
	var p := sala.punto(s)
	var r := sala.destra(s)
	var d := sala.direzione(s)
	var giro := _giro(sala)
	# (sopra la bocca di una galleria la costola parte dall'architrave, non dal pavimento)
	for lato: float in [-1.0, 1.0]:
		var ap := float(sala._lato(s, lato)["apertura"])
		if ap > 0.0:
			giro[0 if lato < 0.0 else giro.size() - 1][0].y = sala.piano + ap + 0.02
	var pt := func(i: int, dentro: float, lungo: float) -> Vector3:
		var v: Vector2 = giro[i][0]
		var n: Vector2 = giro[i][1]
		return sala._al(p, r, v + n * dentro) + d * lungo
	var h := largo * 0.5
	# [dentro a, lungo a, dentro b, lungo b, verso (dentro, lungo)]
	var facce := [[fondo, -h, fondo, h, 1.0, 0.0], [fondo, -h, fondo - 0.035, -h, 0.0, -1.0], [fondo, h, fondo - 0.035, h, 0.0, 1.0],
			[fondo - 0.035, -h, fondo - 0.035, -0.025, -1.0, 0.0], [fondo - 0.035, h, fondo - 0.035, 0.025, -1.0, 0.0],
			[fondo - 0.035, -0.025, -0.06, -0.025, 0.0, -1.0], [fondo - 0.035, 0.025, -0.06, 0.025, 0.0, 1.0],
			[0.03, -h * 0.8, 0.03, h * 0.8, 1.0, 0.0], [0.03, -h * 0.8, -0.02, -h * 0.8, 0.0, -1.0], [0.03, h * 0.8, -0.02, h * 0.8, 0.0, 1.0]]
	for i in giro.size() - 1:
		var nm: Vector2 = ((giro[i][1] as Vector2) + (giro[i + 1][1] as Vector2)).normalized()
		var v3 := r * nm.x + Vector3.UP * nm.y
		for f in facce:
			sala._quad(st, [pt.call(i, f[0], f[1]), pt.call(i + 1, f[0], f[1]), pt.call(i + 1, f[2], f[3]), pt.call(i, f[2], f[3])],
					v3 * float(f[4]) + d * float(f[5]))
	# i bulloni
	for i in range(1, giro.size() - 1):
		for l: float in [-1.0, 1.0]:
			var c: Vector3 = pt.call(i, fondo, l * h * 0.62)
			var n2: Vector2 = giro[i][1]
			var su := r * n2.x + Vector3.UP * n2.y
			var u := su.cross(d).normalized()
			for k in 6:
				var a0 := TAU * k / 6.0
				var a1 := TAU * (k + 1) / 6.0
				var o0 := (u * cos(a0) + d * sin(a0)) * 0.02
				var o1 := (u * cos(a1) + d * sin(a1)) * 0.02
				sala._tri(st, [c + su * 0.016, c + o0 + su * 0.012, c + o1 + su * 0.012], su)
				sala._quad(st, [c + o0, c + o1, c + o1 + su * 0.012, c + o0 + su * 0.012], o0 + o1)


## I correnti lungo la strada: ai due lati all'imposta, due sulla volta e la chiave.
static func _correnti(sala: SalaSottomarino, st: SurfaceTool, a: float, b: float) -> void:
	if b <= a + 0.1:
		return
	var giro := _giro(sala)
	for i in [1, 4, 7, 10, 13]:
		var v: Vector2 = giro[i][0]
		var n: Vector2 = giro[i][1]
		var tg := Vector2(-n.y, n.x)
		var s := a
		while s < b - 0.01:
			var t := minf(floorf(s + 0.501) + 0.5, b)
			if t <= s + 0.01:
				t = minf(s + 1.0, b)
			var pa := sala.punto(s)
			var pb := sala.punto(t)
			var ra := sala.destra(s)
			var rb := sala.destra(t)
			for f in [[Vector2(0.06, -0.035), Vector2(0.06, 0.035), n], [Vector2(0.06, -0.035), Vector2(-0.02, -0.035), -tg],
					[Vector2(0.06, 0.035), Vector2(-0.02, 0.035), tg]]:
				var q0: Vector2 = v + n * (f[0] as Vector2).x + tg * (f[0] as Vector2).y
				var q1: Vector2 = v + n * (f[1] as Vector2).x + tg * (f[1] as Vector2).y
				var vv: Vector2 = f[2]
				sala._quad(st, [sala._al(pa, ra, q0), sala._al(pa, ra, q1), sala._al(pb, rb, q1), sala._al(pb, rb, q0)], ra * vv.x + Vector3.UP * vv.y)
			s = t


# --- mesh ---------------------------------------------------------------------------------------------------------------

static func _nuova() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _da_st(st: SurfaceTool, nome: String, mat: String, padre: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = st.commit()
	if mat != "":
		mi.material_override = materiale(mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.set_meta(&"voluto", "mare fuori dal vetro")
	padre.add_child(mi)
	return mi


func _mesh(nome: String, v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array, mat: String) -> void:
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = m
	_metti(mi, mat)


func _tubo(st: SurfaceTool, a: Vector3, b: Vector3, raggio: float, n := 6) -> void:
	var d := (b - a).normalized()
	var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := d.cross(x)
	for k in n:
		var a0 := TAU * float(k) / n
		var a1 := TAU * float(k + 1) / n
		var p0 := (x * cos(a0) + y * sin(a0)) * raggio
		var p1 := (x * cos(a1) + y * sin(a1)) * raggio
		sala._quad(st, [a + p0, a + p1, b + p1, b + p0], p0 + p1)
