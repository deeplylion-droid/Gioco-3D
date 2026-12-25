class_name SeiSullaPanca
extends Colpo
## Lo spavento degli interni, ed è muto. Nello specchio appannato ce n'erano sei, di schiena sulla panca, con l'asciugamano in
## testa; ti sei voltato e la panca era vuota. Prendi il regalo, esci dallo stanzino con la pompa in spalla, e ci sono. Tutto il
## resto tace, e il neon è spento. Prova ad accendersi: un lampo, di schiena. Un altro: i sei cappucci si stanno girando insieme,
## più di quanto un collo possa. Il terzo: ti guardano, e dentro è nero. Poi gli asciugamani si afflosciano vuoti: sotto non c'era
## nessuno. Restano lì, bagnati.
## Compaiono e spariscono solo quando la panca non si vede; si gira solo il cappuccio, e solo quando li guardi.

signal si_girano
signal vuoti

enum Fase { VIA, SEDUTI, GIRATI, GIU }

const SEDILE := 0.461        # le doghe sono a 0,460
const FERMO := 0.9          # s di silenzio e di buio, guardandoli: si vedono solo le sagome
## Il neon prova ad accendersi: [da, a, livello]. Nel primo lampo sono di schiena, nel secondo si stanno girando, nel terzo ti
## fissano, e mentre muore i teli cadono.
const LAMPI := [[0.00, 0.13, 0.75], [0.17, 0.21, 0.35], [0.62, 0.70, 0.55], [0.75, 1.02, 0.95], [1.46, 1.52, 0.60], [1.58, 2.30, 1.0], [2.36, 2.44, 0.5],
	[2.52, 2.60, 0.7]]
const GIRANO := 0.66
const GIRO := 0.42
const CADONO := 2.02
const CROLLO := 0.55
const FINE := 3.0
const LEMBI := [0.0, 0.7, 0.0, 1.0, 0.0, 0.55]
const IN_PIEDI := 2

var fase := Fase.VIA
var _r: Node3D
var _figli: Array[MeshInstance3D] = []
var _mat: Array[ShaderMaterial] = []
var _t := 0.0
var _guardati := 0.0
var _ombra: AABB
var _chiama := 0.0
var _gocce := 0
var _neon: Neon
var _neon_mio := false
var _girati := false
var _caduti := false
var _fermo := -1             # solo per gli scatti


func monta(ambienti: Node3D, base: ShaderMaterial) -> void:
	id = &"sei_sulla_panca"
	_r = ambienti
	add_to_group(&"persist")
	var mesh := _telo()
	var g := RandomNumberGenerator.new()
	g.seed = 6
	for i in 6:
		var m := MeshInstance3D.new()
		m.name = "Telo%d" % (i + 1)
		m.mesh = mesh
		var s := ShaderMaterial.new()
		s.shader = load("res://addons/grafica/interni/telo_bambino.gdshader")
		for u in [&"rumore", &"colature", &"origine", &"linea_mare"]:
			var v: Variant = base.get_shader_parameter(u) if base else null
			if v != null:
				s.set_shader_parameter(u, v)
		s.set_shader_parameter(&"seme", i * 1.7)
		s.set_shader_parameter(&"lembo", LEMBI[i])
		s.set_shader_parameter(&"in_piedi", 1.0 if i == IN_PIEDI else 0.0)
		m.material_override = s
		m.custom_aabb = AABB(Vector3(-0.35, -0.25, -0.35), Vector3(0.7, 0.95, 0.7))
		add_child(m)
		var k := g.randf_range(0.88, 1.06)
		s.set_shader_parameter(&"bordo", 0.196 / k)
		# seduti verso ovest, la schiena alla porta dello stanzino: il davanti del telo è +z
		var b := Basis(Vector3.UP, deg_to_rad(-90.0) + g.randf_range(-0.10, 0.10)).scaled(Vector3(k, k, k))
		m.global_transform = _r.global_transform * Transform3D(b, Vector3(9.35, SEDILE, -4.45 - i * 0.50))
		m.visible = false
		_figli.append(m)
		_mat.append(s)
	_ombra = AABB(_r.to_global(Vector3(9.10, 0.45, -7.2)), Vector3(0.5, 0.65, 3.0)).abs()


## Il telo: dalla cima del cappuccio all'orlo sul sedile. Davanti, il buco del cappuccio rientra ed è nero.
static func _telo() -> ArrayMesh:
	const NA := 112
	const NT := 46
	# [quota, raggio x, raggio z, spostamento z]
	var prof := [[0.640, 0.000, 0.000, -0.010], [0.632, 0.050, 0.055, -0.008], [0.600, 0.092, 0.102, 0.0], [0.545, 0.112, 0.122, 0.004],
		[0.480, 0.108, 0.114, 0.006], [0.425, 0.098, 0.100, 0.004], [0.385, 0.108, 0.098, 0.0], [0.345, 0.150, 0.106, 0.0],
		[0.290, 0.176, 0.116, 0.004], [0.200, 0.190, 0.130, 0.016], [0.090, 0.204, 0.150, 0.028], [0.004, 0.214, 0.168, 0.030]]
	var ru := FastNoiseLite.new()
	ru.seed = 3
	ru.frequency = 1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in NT + 1:
		var u := float(j) / NT * (prof.size() - 1)
		var k := mini(int(u), prof.size() - 2)
		var f := u - k
		var p: Array = prof[k]
		var q: Array = prof[k + 1]
		for i in NA + 1:
			var a := TAU * float(i % NA) / NA        # 0 = davanti
			var y := lerpf(p[0], q[0], f)
			var giu := clampf((0.42 - y) / 0.42, 0.0, 1.0)
			var piega := sin(a * 11.0 + 1.6 * ru.get_noise_2d(cos(a) * 2.0, sin(a) * 2.0) * 3.0)
			var rr := 1.0 + giu * 0.085 * piega + 0.06 * ru.get_noise_3d(cos(a) * 1.6, y * 5.0, sin(a) * 1.6)
			var v := Vector3(sin(a) * lerpf(p[1], q[1], f) * rr, y, cos(a) * lerpf(p[2], q[2], f) * rr + lerpf(p[3], q[3], f))
			# il cappuccio: un ovale davanti, alto 17 cm e largo 13, che rientra
			var d := Vector2(v.x / 0.068, (y - 0.500) / 0.088).length() if cos(a) > 0.0 else 9.0
			var buco := 1.0 - smoothstep(0.80, 1.02, d)
			var orlo := exp(-pow((d - 1.12) / 0.16, 2.0))
			v.z += 0.014 * orlo - 0.085 * buco
			if y < 0.02:
				v.y += 0.010 * maxf(0.0, ru.get_noise_2d(a * 2.0, 5.0))
			st.set_color(Color(1.0 if y > 0.050 and y < 0.085 else 0.0, 0.62 * smoothstep(0.16, 0.0, y), giu * clampf(-piega, 0.0, 1.0) * 0.8 + 0.5 * buco))
			st.set_uv(Vector2(float(i) / NA * 0.95, float(j) / NT * 0.75))
			st.set_uv2(Vector2(buco, smoothstep(0.33, 0.44, y)))
			st.add_vertex(v)
	for j in NT:
		for i in NA:
			var a := j * (NA + 1) + i
			for w in [a, a + 1, a + NA + 2, a, a + NA + 2, a + NA + 1]:
				st.add_index(w)
	st.generate_normals()
	return st.commit()


func _mostra(si: bool) -> void:
	for m in _figli:
		m.visible = si


func _posa(gira: float, cade: float) -> void:
	for i in _mat.size():
		var m := _figli[i]
		var g := giocatore()
		var ang := 0.0
		if g and gira > 0.0:
			var q := m.global_transform.affine_inverse() * g.camera.global_position
			ang = clampf(atan2(q.x, q.z), -2.9, 2.9) * gira
		if cade <= 0.0:
			_mat[i].set_shader_parameter(&"gira", ang)
		# cedono insieme, ma non sullo stesso fotogramma
		_mat[i].set_shader_parameter(&"cade", clampf(cade * 1.3 - 0.05 * ((i * 5) % 6), 0.0, 1.0))


func _physics_process(delta: float) -> void:
	if _fermo >= 0:
		_posa(1.0 if _fermo > 0 else 0.0, 0.0)
		if _fermo == 2:
			_posa(1.0, 1.0)
		return
	if _r == null or not acceso or fase == Fase.GIU:
		return
	var g := giocatore()
	if g == null or GameState.is_dying:
		return
	var q := _r.to_local(g.global_position)
	_t += delta
	match fase:
		Fase.VIA:
			# con la pompa in spalla, dentro lo stanzino, e la panca fuori vista
			if g.water_pack and g.water_pack.equipped and q.x > 11.0 and q.x < 16.0 and q.z < -6.0 and q.z > -11.2 and not Vista.vede_scatola(_ombra):
				_mostra(true)
				_posa(0.0, 0.0)
				_prendi_neon()
				_vai(Fase.SEDUTI)
		Fase.SEDUTI:
			if q.x > 10.75:
				_guardati = 0.0
				return
			# la strada va dall'altra parte: dalla panca cade la goccia stonata delle docce, finché non ti volti
			_chiama -= delta
			if _guardati <= 0.0 and _chiama <= 0.0 and _gocce < 4:
				_chiama = 1.7
				_gocce += 1
				Audio.suona(&"goccia_stonata", _centro(), 1.0)
			if Vista.vede_scatola(_ombra.grow(-0.1), null, 0.0):
				_guardati += delta
				if _guardati >= FERMO:
					parte()
			elif q.z < -11.6 or q.x < 6.0:
				# passato oltre senza guardare: li trova già a terra chi torna
				_lascia_neon()
				_posa(0.0, 1.0)
				_vai(Fase.GIU)
		Fase.GIRATI:
			var l := 0.0
			for z in LAMPI:
				if _t >= float(z[0]) and _t < float(z[1]):
					l = float(z[2])
			if _neon_mio and _neon:
				if l > 0.0 and _neon.livello <= 0.05:
					_neon.scintilla.emit()
					Audio.suona(&"neon_scintilla", _neon.global_position, -8.0)
				_neon.call(&"_applica", l)
			if _t >= GIRANO and not _girati:
				_girati = true
				Audio.suona(&"stoffa_scivola", _centro(), -2.0, 0.7)
				si_girano.emit()
			if _t >= CADONO and not _caduti:
				_caduti = true
				Audio.suona(&"stoffa_flop", _centro(), 2.0, 0.8)
			_posa(smoothstep(0.0, 1.0, clampf((_t - GIRANO) / GIRO, 0.0, 1.0)), clampf((_t - CADONO) / CROLLO, 0.0, 1.0))
			if _t >= FINE:
				in_corso = false
				vuoti.emit()
				_lascia_neon()
				_vai(Fase.GIU)


## Il neon della stanza lo guidano loro: spento da quando si siedono, i lampi, poi torna com'era.
func _prendi_neon() -> void:
	if _neon_mio:
		return
	if _neon == null:
		_neon = get_parent().find_child("neon_spogliatoi_1_neon", true, false) as Neon
	if _neon == null or _neon.modalita == Neon.Modalita.SPENTO:
		return
	_neon_mio = true
	_neon.set_process(false)
	_neon.call(&"_applica", 0.0)


func _lascia_neon() -> void:
	if not _neon_mio or not is_instance_valid(_neon):
		return
	_neon_mio = false
	_neon.set_process(true)


func _centro() -> Vector3:
	return _ombra.get_center()


func _vai(f: Fase) -> void:
	fase = f
	_t = 0.0


func parte() -> void:
	if fase == Fase.GIRATI:
		return
	in_corso = true
	_mostra(true)
	Regista._segna(id, 3)       # il Regista lo sa, ma non lo conta come colpo suo: poco dopo ci sono «Le orme»
	_prendi_neon()
	_girati = false
	_caduti = false
	_vai(Fase.GIRATI)


func pulisci() -> void:
	_lascia_neon()
	if fase != Fase.VIA:
		_mostra(true)
		_posa(0.0, 1.0)
		_vai(Fase.GIU)


func scena_di_prova(g: Player) -> void:
	_mostra(true)
	_posa(0.0, 0.0)
	_guardati = 0.0
	_vai(Fase.SEDUTI)
	g.teleport(_r.to_global(Vector3(10.4, 0.0, -8.6)), 2.6)


func save_state() -> Dictionary:
	return {"fatto": fase != Fase.VIA}


func load_state(d: Dictionary) -> void:
	if bool(d.get("fatto", false)):
		_mostra(true)
		_posa(0.0, 1.0)
		_vai(Fase.GIU)


## Per gli scatti: 0 seduti, 1 girati, 2 vuoti.
func ferma_a(quale: int) -> void:
	_mostra(true)
	_fermo = quale
