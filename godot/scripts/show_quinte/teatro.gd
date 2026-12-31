class_name TeatroOmbre
extends Node3D
## La sala nera: platea di seggioline, fossa dell'orchestra allagata, passerella a ferro di cavallo con le lampadine, palco,
## telo, canale dietro il telo e scala verso la vasca dello show. Coordinate locali: origine al centro del bordo del palco,
## y 0 = palco e passerella, -Z verso il telo, +Z verso la platea, +X a destra di chi guarda. Qui c'è solo il posto; la
## regola la tiene OmbraEsca.

const X := 8.5                      ## metà larghezza interna
const Z0 := -8.2                    ## il muro dietro (la porta della parte 2)
const Z1 := 15.5                    ## il muro della cabina
const ALTA := 7.6
const PLATEA := -0.36
const PELO := -0.45
const FONDO := -3.2
const TELO_Z := -2.6
const RAGGIO := 5.2                 ## la mezzeria della passerella
const DRITTO := 2.6
const LARGA := 1.6
const LUNGA := DRITTO * 2.0 + PI * RAGGIO      ## 21,5 m
const ASSI := 86                    ## le assi della passerella, e quella che manca
const ASSE_CHE_MANCA := 61
const PLATEA_Z := 9.3               ## dove comincia la platea
const CORSIA_X := 6.9
const FARO := Vector3(0.9, 0.9, 15.2)
const CANALE_X := 6.0               ## mezza larghezza del canale dietro il telo
const CANALE_Z := -5.35
## La porta verso la vasca dello show, in cima alla scala: mondo (-48; 2,6; 21,5).
const USCITA := Vector3(5.5, 2.6, Z0)
## La porta della platea, nel muro della cabina.
const PORTA_PLATEA := Vector3(6.6, PLATEA, Z1)
## Il traliccio caduto chiude il palco a destra di qui.
const TRALICCIO_X := 1.9

var telo: TeloOmbre
var acqua: WaterBody
var vasca: WaterVolume
var lampadine: MultiMeshInstance3D
var _accese: PackedFloat32Array = []
var _volute: PackedFloat32Array = []
var seggioline: Array[Transform3D] = []
var grancassa: Node3D
var _gt := 0.0
var _colpo := 0.0


## Il punto a [param s] metri dall'inizio della passerella (dal braccio destro a quello sinistro), sul piano x-z.
static func passerella(s: float) -> Vector3:
	if s < DRITTO:
		return Vector3(RAGGIO, 0, s)
	if s < DRITTO + PI * RAGGIO:
		var a := (s - DRITTO) / RAGGIO
		return Vector3(RAGGIO * cos(a), 0, DRITTO + RAGGIO * sin(a))
	return Vector3(-RAGGIO, 0, DRITTO - (s - DRITTO - PI * RAGGIO))


## Verso di marcia nel punto [param s].
static func verso(s: float) -> Vector3:
	return (passerella(s + 0.05) - passerella(s - 0.05)).normalized()


## Il punto della passerella più vicino a [param p] (locale): [s, distanza].
static func dove(p: Vector3) -> Array:
	var meglio := 0.0
	var d := INF
	var s := 0.0
	while s <= LUNGA:
		var q := passerella(s)
		var dd := Vector2(q.x - p.x, q.z - p.z).length()
		if dd < d:
			d = dd
			meglio = s
		s += 0.2
	return [meglio, d]


func costruisci() -> void:
	_struttura()
	_passerella()
	_palco_e_retro()
	_platea()
	_orchestra()
	_acqua()
	telo = TeloOmbre.new()
	telo.name = "Telo"
	telo.position = Vector3(0, 0, TELO_Z)
	add_child(telo)
	_emergenza()


## Le due rosse d'emergenza che in un teatro restano sempre accese: una sulla corsia, dalla parte dove si deve andare, una nel muro di fondo,
## dietro le ultime seggioline: entrando se ne vedono le spalliere, e dalla passerella chi ci sta seduto è in controluce. I numeri sono quelli
## delle rosse della sala. Non toccano la stoffa: sul telo c'è un colore per volta, ed è quello della scena.
func _emergenza() -> void:
	for q: Array in [["RossaCorsia", Vector3(X, PLATEA + 2.35, 5.9), Vector3.LEFT], ["RossaUltimaFila", Vector3(-3.2, PLATEA + 2.35, Z1), Vector3.FORWARD]]:
		var l := PezziShow.rossa(self, q[0], q[1], q[2], 5.5, 7.0, 1.2)
		l.light_color = Color(1.0, 0.035, 0.02)
		Strati.maschera_luce(l, 0xFFFFF & ~TeloOmbre.STRATO_TELO)


func _struttura() -> void:
	var p := PezziShow.new()
	var muro := PezziShow.lamiera()
	var y0 := FONDO - 0.2
	var h := ALTA - y0
	var cy := (ALTA + y0) * 0.5
	var zc := (Z0 + Z1) * 0.5
	var zl := Z1 - Z0
	for l: float in [-1.0, 1.0]:
		p.box(Vector3(0.3, h, zl + 0.6), Vector3(l * (X + 0.15), cy, zc), muro, &"metallo")
	# dietro, col vano della porta verso la vasca dello show (larga 1,3, alta 2,2)
	_muro_con_vano(p, Z0 - 0.15, USCITA.x, 1.3, USCITA.y, 2.2, y0, muro)
	# la cabina: il vano della porta e la finestrella del faro
	_muro_con_vano(p, Z1 + 0.15, PORTA_PLATEA.x, 1.2, PLATEA, 2.55, y0, muro)
	p.box(Vector3(X * 2.0 + 0.6, 0.2, zl + 0.6), Vector3(0, ALTA + 0.1, zc), PezziShow.nero(), &"metallo")
	p.box(Vector3(X * 2.0, 0.2, zl), Vector3(0, FONDO - 0.1, zc), PezziShow.cemento(), &"cemento")
	# le centine: la sala è dentro lo scafo
	for z: float in [-7.4, -4.2, 0.9, 5.0, 9.0, 13.0]:
		for l: float in [-1.0, 1.0]:
			p.box(Vector3(0.22, ALTA - PLATEA, 0.14), Vector3(l * (X - 0.11), (ALTA + PLATEA) * 0.5, z), PezziShow.ferro(), &"metallo")
		p.box(Vector3(X * 2.0, 0.34, 0.14), Vector3(0, ALTA - 0.17, z), PezziShow.ferro(), &"")
	p.chiudi(self, "Sala")


func _muro_con_vano(p: PezziShow, z: float, vx: float, vl: float, vy: float, vh: float, y0: float, m: Material) -> void:
	var a := vx - vl * 0.5
	var b := vx + vl * 0.5
	p.box(Vector3(a + X, ALTA - y0, 0.3), Vector3((a - X) * 0.5, (ALTA + y0) * 0.5, z), m, &"metallo")
	p.box(Vector3(X - b, ALTA - y0, 0.3), Vector3((X + b) * 0.5, (ALTA + y0) * 0.5, z), m, &"metallo")
	p.box(Vector3(vl, vy - y0, 0.3), Vector3(vx, (vy + y0) * 0.5, z), m, &"metallo")
	p.box(Vector3(vl, ALTA - vy - vh, 0.3), Vector3(vx, (ALTA + vy + vh) * 0.5, z), m, &"metallo")


func _passerella() -> void:
	var p := PezziShow.new()
	var legno := PezziShow.assi()
	var n := ASSI
	var passo := LUNGA / n
	var caso := RandomNumberGenerator.new()
	caso.seed = 11
	for i in n:
		var s := passo * (i + 0.5)
		if i == ASSE_CHE_MANCA:
			continue            # (la collisione c'è: il piede la passa)
		var q := passerella(s)
		var v := verso(s)
		var b := Basis(v, Vector3.UP, v.cross(Vector3.UP)).orthonormalized()
		var storto := Basis(Vector3.UP, caso.randf_range(-0.012, 0.012)) * Basis(v, caso.randf_range(-0.006, 0.006))
		p.box(Vector3(passo * 1.13 - 0.008, 0.05, LARGA + caso.randf_range(-0.03, 0.04)),
				Transform3D(storto * b, q + Vector3(0, -0.025 - caso.randf() * 0.006, 0)), legno, &"")
	# il bordo di velluto e la trave sotto, le due curve
	var velluto := PezziShow.velluto()
	for lato: float in [-1.0, 1.0]:
		for i in 64:
			var s0 := LUNGA * i / 64.0
			var s1 := LUNGA * (i + 1) / 64.0
			var a := passerella(s0) + verso(maxf(s0, 0.06)).cross(Vector3.UP) * lato * (LARGA * 0.5)
			var c := passerella(s1) + verso(minf(s1, LUNGA - 0.06)).cross(Vector3.UP) * lato * (LARGA * 0.5)
			var d := (c - a)
			p.box(Vector3(d.length() + 0.02, 0.30, 0.03), Transform3D(Basis(d.normalized(), Vector3.UP, d.normalized().cross(Vector3.UP)),
					(a + c) * 0.5 + Vector3(0, -0.20, 0)), velluto, &"")
	# i pali
	for i in 12:
		var s := LUNGA * (i + 0.5) / 12.0
		for lato: float in [-0.6, 0.6]:
			var q := passerella(s) + verso(s).cross(Vector3.UP) * lato
			p.tubo(q + Vector3(0, FONDO, 0), q + Vector3(0, -0.05, 0), 0.05, PezziShow.assi_nere(), 8)
	# il piano dove si cammina, una striscia continua; e le due barriere invisibili ai bordi
	var piano := PackedVector3Array()
	var m := 72
	for i in m:
		var s0 := LUNGA * i / m
		var s1 := LUNGA * (i + 1.0) / m
		var f0 := verso(clampf(s0, 0.06, LUNGA - 0.06)).cross(Vector3.UP) * (LARGA * 0.5)
		var f1 := verso(clampf(s1, 0.06, LUNGA - 0.06)).cross(Vector3.UP) * (LARGA * 0.5)
		var a := passerella(s0)
		var c := passerella(s1)
		for z: Array in [[a - f0, a + f0, c + f1, c - f1]]:
			piano.append_array([z[0], z[1], z[2], z[0], z[2], z[3]])
			var g := Vector3(0, -0.3, 0)
			piano.append_array([z[0] + g, z[2] + g, z[1] + g, z[0] + g, z[3] + g, z[2] + g])
		for lato: float in [-1.0, 1.0]:
			# (a destra, dove si sale dalla corsia, il bordo di fuori è aperto)
			var fuori: bool = lato < 0.0
			if fuori and s0 < 1.75:
				continue
			var u: Vector3 = a + f0 * lato * 1.02
			var w: Vector3 = c + f1 * lato * 1.02
			var d := w - u
			if d.length() < 0.01:
				continue
			p.forma_box(Vector3(d.length() + 0.04, 2.4, 0.06), Transform3D(Basis(d.normalized(), Vector3.UP, d.normalized().cross(Vector3.UP)),
					(u + w) * 0.5 + Vector3(0, 1.2, 0)), &"barriera")
	p.forma_triangoli(piano, &"legno")
	p.chiudi(self, "Passerella")
	_fai_lampadine()


## Le lampadine sul bordo di fuori della passerella (un MultiMesh): spente, tiepide o accese una per una.
func _fai_lampadine() -> void:
	var n := 66
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var s := SphereMesh.new()
	s.radius = 0.034
	s.height = 0.078
	s.radial_segments = 12
	s.rings = 6
	mm.mesh = s
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, posto_lampadina(i, n) + Vector3(0, 0.045, 0)))
		mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	lampadine = MultiMeshInstance3D.new()
	lampadine.name = "Lampadine"
	lampadine.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/show_quinte/lampadine.gdshader")
	lampadine.material_override = m
	lampadine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lampadine)
	_accese.resize(n)
	_volute.resize(n)
	var p := PezziShow.new()
	for i in n:
		var q := posto_lampadina(i, n)
		p.tubo(q + Vector3(0, -0.02, 0), q + Vector3(0, 0.014, 0), 0.026, PezziShow.ottone(), 10)
	p.chiudi(self, "Portalampade", false)


static func posto_lampadina(i: int, n: int) -> Vector3:
	var s := LUNGA * (i / 2 + 0.5) / (n / 2)
	# (dove manca l'asse il portalampade restava per aria: sta avvitato su quella prima)
	var vuoto := LUNGA * (ASSE_CHE_MANCA + 0.5) / ASSI
	if absf(s - vuoto) < 0.16:
		s = vuoto - 0.21
	var lato := 1.0 if i % 2 == 0 else -1.0
	return passerella(s) + verso(s).cross(Vector3.UP) * lato * (LARGA * 0.5 - 0.07)


## Accende (0-1) le lampadine fra [param da] e [param a] metri; le altre vanno a [param resto].
func accendi_lampadine(da: float, a: float, quanto: float, resto := 0.0) -> void:
	var n := _volute.size()
	for i in n:
		var s := LUNGA * (i / 2 + 0.5) / (n / 2)
		_volute[i] = quanto if s >= da and s <= a else resto


var _specchio: Node


func _process(delta: float) -> void:
	# (lo specchio della fossa: le ombre sul telo sì, una seconda nebbia no)
	var s: Node = acqua.get(&"_planar") if acqua else null
	if s and s != _specchio:
		_specchio = s
		s.camera.environment.volumetric_fog_enabled = false
	if grancassa:
		_gt += delta
		_colpo -= delta
		var u := Nave.gradi
		var spinta := clampf(-u * 0.10, -0.03, 0.42)
		grancassa.position = Vector3(-X + 0.50 + maxf(spinta, 0.0), PELO + 0.09 + 0.02 * sin(_gt * 0.9), 6.4 + 0.12 * sin(_gt * 0.23))
		grancassa.rotation = Vector3(-PI * 0.5 + 0.10 + 0.05 * sin(_gt * 0.7), 0.6 + 0.2 * sin(_gt * 0.11), 0.04 * u)
		if spinta < 0.02 and _colpo <= 0.0 and u > 0.8:
			_colpo = 5.0
			SuoniShow.suona(self, "grancassa", grancassa.global_position, -5.0, randf_range(0.94, 1.04))
	for i in _volute.size():
		if not is_equal_approx(_accese[i], _volute[i]):
			_accese[i] = move_toward(_accese[i], _volute[i], delta * 2.2)
			lampadine.multimesh.set_instance_custom_data(i, Color(_accese[i], 0, 0, 0))


func _palco_e_retro() -> void:
	var p := PezziShow.new()
	# (un velo d'acqua sulle assi del palco: il telo acceso si vede due volte)
	var legno := PezziShow.bagnato("assi_palco", PezziShow.TI + "legno_panca", Color(1.0, 0.92, 0.82), 1.6, 0.74, 0.8)
	# il palco: assi lungo x, da muro a muro, dal telo al bordo
	var n := 9
	for i in n:
		var z := lerpf(-2.72, -0.02, (i + 0.5) / n)
		p.box(Vector3(X * 2.0, 0.05, 2.7 / n - 0.008), Vector3(0, -0.025 - 0.003 * (i % 3), z), legno, &"")
	p.forma_box(Vector3(X * 2.0, 0.2, 2.75), Vector3(0, -0.1, -1.375), &"legno")
	p.box(Vector3(X * 2.0, 0.34, 0.05), Vector3(0, -0.2, -0.02), PezziShow.velluto(), &"")
	# il ponticello dalla corsia al braccio destro, la corsia e i due gradini
	p.box(Vector3(X - 6.0, 0.05, 1.7), Vector3((X + 6.0) * 0.5, -0.025, 0.85), legno, &"")
	p.forma_box(Vector3(X - 5.9, 0.2, 1.72), Vector3((X + 5.9) * 0.5, -0.1, 0.86), &"legno")
	p.box(Vector3(X - CORSIA_X, 0.18, 0.32), Vector3((X + CORSIA_X) * 0.5, PLATEA + 0.09, 1.86), legno, &"legno")
	var lungo := PLATEA_Z - 1.7
	p.box(Vector3(X - CORSIA_X, 0.2, lungo), Vector3((X + CORSIA_X) * 0.5, PLATEA - 0.1, 1.7 + lungo * 0.5), PezziShow.moquette(), &"moquette")
	# il parapetto d'ottone della corsia, dalla parte dell'acqua
	_parapetto(p, Vector3(CORSIA_X + 0.05, PLATEA, 2.2), Vector3(CORSIA_X + 0.05, PLATEA, PLATEA_Z))
	p.forma_box(Vector3(0.06, 2.6, lungo + 0.1), Vector3(CORSIA_X, PLATEA + 1.3, 1.7 + lungo * 0.5), &"barriera")
	# il palco a destra è chiuso dal traliccio delle luci, caduto di traverso dal soffitto
	_traliccio(p, Vector3(1.95, 0.20, -0.95), Vector3(8.42, 0.62, -0.42))
	p.forma_box(Vector3(0.1, 3.0, 2.8), Vector3(TRALICCIO_X, 1.5, -1.3), &"barriera")
	p.forma_box(Vector3(X - TRALICCIO_X, 3.0, 0.1), Vector3((X + TRALICCIO_X) * 0.5, 1.5, -0.05), &"barriera")
	# il bordo del palco verso la fossa
	p.forma_box(Vector3(TRALICCIO_X + 4.36, 2.4, 0.06), Vector3((TRALICCIO_X - 4.36) * 0.5, 1.2, 0.03), &"barriera")
	p.forma_box(Vector3(X - 6.04, 2.4, 0.06), Vector3(-(X + 6.04) * 0.5, 1.2, 0.03), &"barriera")
	# l'arco del palco: due stipiti e la mantovana di velluto, e la corda del telo
	p.box(Vector3(X * 2.0, 1.25, 0.16), Vector3(0, ALTA - 0.62, -2.28), PezziShow.velluto(), &"")
	p.tubo(Vector3(-X, 6.27, TELO_Z), Vector3(X, 6.27, TELO_Z), 0.018, PezziShow.assi_nere(), 6)
	for i in 41:
		var x := lerpf(-8.2, 8.2, i / 40.0)
		p.box(Vector3(0.022, 0.11, 0.05), Vector3(x, 6.25, TELO_Z), PezziShow.assi(), &"")
	# dietro il telo: due strisce asciutte ai lati del canale e il fondo con la scala
	for l: float in [-1.0, 1.0]:
		p.box(Vector3(X - CANALE_X, 0.2, 2.6), Vector3(l * (X + CANALE_X) * 0.5, -0.1, CANALE_Z + 1.3), PezziShow.assi_nere(), &"legno")
		p.forma_box(Vector3(0.06, 2.4, 2.6), Vector3(l * (CANALE_X - 0.02), 1.2, CANALE_Z + 1.3), &"barriera")
	p.box(Vector3(X * 2.0, 0.2, CANALE_Z - Z0), Vector3(0, -0.1, (CANALE_Z + Z0) * 0.5), PezziShow.assi_nere(), &"legno")
	p.forma_box(Vector3(CANALE_X * 2.0, 2.4, 0.06), Vector3(0, 1.2, CANALE_Z - 0.02), &"barriera")
	# (dal palco non si cade nel canale: a sipario aperto si gira a sinistra, sulla striscia asciutta)
	p.forma_box(Vector3(CANALE_X * 2.0, 2.4, 0.06), Vector3(0, 1.2, -2.78), &"barriera")
	# la scala: 15 gradini da 17,3 cm lungo il muro di fondo, il pianerottolo davanti alla porta
	var x0 := 0.6
	for i in 15:
		var y := (i + 1) * USCITA.y / 15.0
		p.box(Vector3(0.29, 0.05, 1.2), Vector3(x0 + (i + 0.5) * 0.28, y - 0.025, Z0 + 0.6), PezziShow.assi(), &"legno")
		p.box(Vector3(0.02, USCITA.y / 15.0, 1.2), Vector3(x0 + i * 0.28 + 0.02, y - 0.1, Z0 + 0.6), PezziShow.assi_nere(), &"")
	var xp := x0 + 15 * 0.28
	p.box(Vector3(X - xp, 0.08, 1.4), Vector3((X + xp) * 0.5, USCITA.y - 0.04, Z0 + 0.7), PezziShow.assi(), &"legno")
	for x: float in [xp + 0.1, X - 0.2]:
		p.tubo(Vector3(x, 0, Z0 + 1.32), Vector3(x, USCITA.y - 0.08, Z0 + 1.32), 0.045, PezziShow.ferro())
	p.tubo(Vector3(x0, 0, Z0 + 1.17), Vector3(x0, 0.95, Z0 + 1.17), 0.022, PezziShow.ferro())
	p.tubo(Vector3(x0, 0.95, Z0 + 1.17), Vector3(xp, USCITA.y + 0.95, Z0 + 1.17), 0.022, PezziShow.ferro())
	p.tubo(Vector3(x0 + 0.02, 0.02, Z0 + 1.17), Vector3(xp, USCITA.y - 0.06, Z0 + 1.17), 0.04, PezziShow.ferro())
	p.tubo(Vector3(xp, USCITA.y - 0.06, Z0 + 1.17), Vector3(xp, USCITA.y + 0.95, Z0 + 1.17), 0.022, PezziShow.ferro())
	p.tubo(Vector3(xp, USCITA.y + 0.95, Z0 + 1.35), Vector3(X, USCITA.y + 0.95, Z0 + 1.35), 0.022, PezziShow.ferro())
	p.tubo(Vector3(xp, USCITA.y + 0.95, Z0 + 1.17), Vector3(xp, USCITA.y + 0.95, Z0 + 1.35), 0.022, PezziShow.ferro())
	p.forma_box(Vector3(X - xp, 2.4, 0.06), Vector3((X + xp) * 0.5, USCITA.y + 1.2, Z0 + 1.38), &"barriera")
	p.chiudi(self, "Palco")
	var quinta := QuintaCheSale.new()
	quinta.name = "QuintaCheSale"
	quinta.position = USCITA
	add_child(quinta)
	quinta.costruisci(ALTA - USCITA.y)
	# (il buio oltre la porta della vasca dello show lo mette e lo toglie ZonaVasca)


## Un parapetto d'ottone con la rete, da a a b (la rete dell'orchestra).
func _parapetto(p: PezziShow, a: Vector3, b: Vector3, alto := 0.95) -> void:
	var n := maxi(1, int(a.distance_to(b) / 1.2))
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		p.tubo(q, q + Vector3(0, alto, 0), 0.02, PezziShow.ottone(), 8)
		p.sfera(q + Vector3(0, alto + 0.02, 0), 0.035, PezziShow.ottone(), Vector3.ONE, 10)
	for y: float in [alto, 0.12]:
		p.tubo(a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.017, PezziShow.ottone(), 8)
	var d := (b - a).normalized()
	var lungo := a.distance_to(b)
	var k := int(lungo / 0.16)
	for i in k:
		var m := (i + 0.5) * lungo / k
		for pende: float in [-1.0, 1.0]:
			var da := m - 0.16 * pende
			var capi: Array[Vector3] = []
			for fine: float in [0.0, lungo]:
				# (il filo si ferma sul paletto di testa: la prima e l'ultima maglia sporgevano di otto centimetri, coi fili in aria)
				var t := clampf((fine - da) / (0.32 * pende), 0.0, 1.0)
				capi.append(a + d * (da + 0.32 * pende * t) + Vector3(0, lerpf(0.13, alto - 0.01, t), 0))
			p.tubo(capi[0], capi[1], 0.0045, PezziShow.ottone(), 4)


func _traliccio(p: PezziShow, a: Vector3, b: Vector3) -> void:
	var d := (b - a).normalized()
	var f := d.cross(Vector3.UP).normalized()
	var u := f.cross(d).normalized()
	var l := 0.16
	var angoli := [f * l + u * l, -f * l + u * l, -f * l - u * l, f * l - u * l]
	for o in angoli:
		p.tubo(a + o, b + o, 0.022, PezziShow.ferro(), 8)
	var n := 15
	var passo := a.distance_to(b) / n
	for i in n:
		for k in 4:
			var o0: Vector3 = angoli[k]
			var o1: Vector3 = angoli[(k + 1) % 4]
			var q0 := a + d * passo * i
			p.tubo(q0 + o0, q0 + d * passo + o1, 0.010, PezziShow.ferro(), 6)


func _platea() -> void:
	var p := PezziShow.new()
	p.box(Vector3(X * 2.0, 0.2, Z1 - PLATEA_Z), Vector3(0, PLATEA - 0.1, (Z1 + PLATEA_Z) * 0.5), PezziShow.moquette(), &"moquette")
	p.box(Vector3(X + CORSIA_X, 1.0, 0.1), Vector3((CORSIA_X - X) * 0.5, PLATEA - 0.55, PLATEA_Z - 0.05), PezziShow.velluto(), &"")
	_parapetto(p, Vector3(-X + 0.3, PLATEA, PLATEA_Z + 0.08), Vector3(CORSIA_X + 0.05, PLATEA, PLATEA_Z + 0.08), 0.72)
	p.forma_box(Vector3(X + CORSIA_X, 2.6, 0.08), Vector3((CORSIA_X - X) * 0.5, PLATEA + 1.3, PLATEA_Z), &"barriera")
	# sotto il faro non ci si infila
	p.forma_box(Vector3(0.7, 2.0, 0.55), Vector3(FARO.x, PLATEA + 1.0, Z1 - 0.22), &"barriera")
	p.chiudi(self, "Platea")
	# le seggioline dei bambini: tre file da undici; in mezzo non ce ne sono, è il passaggio: alla seconda fila c'è la sedia
	# da grandi, e ci si alza andando dritti
	var caso := RandomNumberGenerator.new()
	caso.seed = 5
	for r in 3:
		for i in 11:
			if i == 5:
				continue
			var c := Vector3((i - 5) * 0.74, PLATEA, 10.55 + r * 1.05)
			var giro := caso.randf_range(-0.09, 0.09)
			if caso.randf() < 0.1:
				giro += caso.randf_range(-0.5, 0.5)
			seggioline.append(Transform3D(Basis(Vector3.UP, giro), c + Vector3(caso.randf_range(-0.03, 0.03), 0, caso.randf_range(-0.05, 0.05))))
	var q := PezziShow.new()
	for t in seggioline:
		_seggiolina(q, t)
	q.chiudi(self, "Seggioline")
	# (la prima fila a destra e l'ultima a sinistra: sulle altre c'è chi ci sta seduto)
	_nylon(5, 5, "NylonDavanti")
	_nylon(20, 5, "NylonDietro")


## Un telo di nylon buttato sulle seggioline da [param prima] in poi, com'erano quando hanno chiuso: poggia sulle spalliere e sull'orlo dei
## sedili, fra una e l'altra cala, davanti e dietro pende a un palmo da terra.
func _nylon(prima: int, quante: int, nome: String) -> void:
	# il profilo su una seggiolina, dall'orlo davanti a quello dietro (z, y): poggia sull'orlo del sedile (0,311) e in cima ai due montanti
	# (0,58), a un millimetro e mezzo dal legno
	var prof: Array[Vector2] = [Vector2(-0.200, 0.07), Vector2(-0.166, 0.20), Vector2(-0.1515, 0.3125), Vector2(-0.03, 0.426), Vector2(0.07, 0.520), Vector2(0.135, 0.5815),
			Vector2(0.170, 0.5815), Vector2(0.1735, 0.44), Vector2(0.192, 0.27), Vector2(0.225, 0.12)]
	var colonne: Array[PackedVector3Array] = []
	var caso := RandomNumberGenerator.new()
	caso.seed = prima + 3
	for k in quante:
		var t := seggioline[prima + k]
		for a: float in ([-0.26, -0.165, 0.0, 0.165] if k == 0 else [-0.165, 0.0, 0.165] if k < quante - 1 else [-0.165, 0.0, 0.165, 0.26]):
			var c := PackedVector3Array()
			var fuori := absf(a) > 0.2
			for q: Vector2 in prof:
				c.append(t * Vector3(a, maxf(q.y - (0.10 + q.y * 0.35 if fuori else 0.0), 0.03), q.x))
			colonne.append(c)
		if k == quante - 1:
			break
		# fra una seggiolina e l'altra il telo cala, con una piega che va dove vuole
		var u := seggioline[prima + k + 1]
		var giu := caso.randf_range(0.07, 0.15)
		for f: float in [0.2, 0.5, 0.8]:
			var c := PackedVector3Array()
			for i in prof.size():
				var q := prof[i]
				var p := (t * Vector3(0.165, q.y, q.x)).lerp(u * Vector3(-0.165, q.y, q.x), f)
				p.y = maxf(p.y - giu * sin(PI * f) * (q.y / 0.6), PLATEA + 0.03)
				p.z += 0.025 * sin(f * 9.0 + i * 0.7 + prima)
				c.append(p)
			colonne.append(c)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in colonne.size():
		for y in prof.size():
			st.set_uv(Vector2(colonne[x][y].x, y * 0.12))
			st.add_vertex(colonne[x][y])
	for x in colonne.size() - 1:
		for y in prof.size() - 1:
			var i := x * prof.size() + y
			for j: int in [i, i + prof.size(), i + 1, i + 1, i + prof.size(), i + prof.size() + 1]:
				st.add_index(j)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = st.commit()
	mi.material_override = PezziShow.nylon()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Una seggiolina di legno da asilo: sedile a trenta centimetri, schienale tondo.
func _seggiolina(p: PezziShow, t: Transform3D) -> void:
	var rosso := PezziShow.materiale("seggiolina", PezziShow.TI + "legno_panca", Color(1.0, 0.36, 0.28), 0.9, 0.5)
	p.box(Vector3(0.32, 0.022, 0.30), t * Transform3D(Basis.IDENTITY, Vector3(0, 0.30, 0)), rosso, &"")
	for a: float in [-1.0, 1.0]:
		p.tubo(t * Vector3(a * 0.135, 0, -0.125), t * Vector3(a * 0.125, 0.30, -0.11), 0.013, rosso, 6)
		p.tubo(t * Vector3(a * 0.14, 0, 0.15), t * Vector3(a * 0.13, 0.58, 0.155), 0.013, rosso, 6)
	p.box(Vector3(0.29, 0.13, 0.016), t * Transform3D(Basis(Vector3.RIGHT, -0.08), Vector3(0, 0.50, 0.152)), rosso, &"")
	# (più stretta del legno: con la scatola intera, a file storte, chi si alzava dalla sedia da grandi restava chiuso fra le seggioline)
	p.forma_box(Vector3(0.24, 0.55, 0.16), t * Transform3D(Basis.IDENTITY, Vector3(0, 0.28, 0)), &"legno")


## Leggii e sedie nella fossa, mezzi affondati, girati verso il direttore che non c'è.
func _orchestra() -> void:
	var p := PezziShow.new()
	var nero := PezziShow.ferro()
	for i in 7:
		var a := -1.15 + i * 0.385
		var q := Vector3(sin(a) * 3.35, 0, 1.2 + cos(a) * 2.35)
		var b := Basis(Vector3.UP, a) * Basis(Vector3.FORWARD, 0.07 * sin(i * 2.1))
		# (l'asta arriva dietro il ripiano, a metà: fermandosi sotto gli restava quattro centimetri dietro)
		p.tubo(q + Vector3(0, FONDO, 0), q + Vector3(0, 0.498, 0), 0.014, nero, 6)
		p.box(Vector3(0.46, 0.33, 0.012), Transform3D(b * Basis(Vector3.RIGHT, -0.45), q + Vector3(0, 0.50, 0)), nero, &"")
		p.box(Vector3(0.46, 0.012, 0.06), Transform3D(b, q + Vector3(0, 0.35, 0) + b * Vector3(0, 0, 0.09)), nero, &"")
	p.chiudi(self, "Leggii")
	# la grancassa a galla, contro il muro di sinistra: batte a ogni rollio
	grancassa = preload("res://assets/show_quinte/grancassa.glb").instantiate() as Node3D
	grancassa.name = "Grancassa"
	grancassa.position = Vector3(-X + 0.62, PELO + 0.10, 6.4)
	add_child(grancassa)
	# in platea, sulla sedia di un bambino, la testa di gommapiuma di qualcuno che lavorava qui
	for q: Array in [[Vector3(-1.48, PLATEA + 0.31, 11.60), 0.62, 0.15], [Vector3(2.22, PLATEA + 0.31, 12.65), 0.66, -0.2]]:
		var t := preload("res://assets/show_quinte/pupazzo_polpo.glb").instantiate() as Node3D
		t.position = q[0]
		t.scale = Vector3.ONE * q[1]
		t.rotation.y = PI + q[2]
		add_child(t)


func _acqua() -> void:
	acqua = WaterBody.new()
	acqua.name = "AcquaFossa"
	acqua.size = Vector2(X * 2.0, PLATEA_Z - Z0)
	acqua.level = PELO + global_position.y
	acqua.max_level = acqua.level
	acqua.bottom = FONDO + global_position.y
	acqua.planar_reflection_on_high = true
	var st := WaterStyle.new()
	st.caustics_strength = 0.0
	# acqua d'orchestra: nera, ferma, uno specchio
	st.absorption = Vector3(2.4, 2.2, 1.9)
	st.turbidity = 0.25
	st.scatter_color = Color(0.03, 0.025, 0.045)
	st.scatter_ambient = 0.0
	st.roughness = 0.02
	st.wave_strength_a = 0.035
	st.wave_strength_b = 0.03
	st.reflection_stretch = 0.03
	st.foam_shore_amount = 0.05
	st.foam_ripple_amount = 0.25
	st.underwater_fog_color = Color(0.004, 0.003, 0.007)
	acqua.style = st
	acqua.position = Vector3(0, 0, (PLATEA_Z + Z0) * 0.5)
	acqua.env_box_min = Vector3(-X, -1, Z0)
	acqua.env_box_max = Vector3(X, ALTA, Z1)
	add_child(acqua)
	vasca = WaterVolume.new()
	vasca.name = "VolumeFossa"
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(X * 2.0, PELO - FONDO, PLATEA_Z - Z0)
	cs.shape = b
	vasca.add_child(cs)
	vasca.position = Vector3(0, (PELO + FONDO) * 0.5, (PLATEA_Z + Z0) * 0.5)
	add_child(vasca)
