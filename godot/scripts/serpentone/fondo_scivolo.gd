class_name FondoScivolo
extends Node3D
## In fondo allo scivolo, a braccia aperte (torre_inseguimento.md, intervento 3). Il tubo del buio finisce in una
## cisterna, e nella bocca c'è lei: china in avanti, le braccia spalancate, la testa piegata, che ti chiama con le dita.
## Sopra la bocca è appeso il sole di pastello: il getto ci arriva solo da vicino. Se lo colpisci la parete di fianco si
## apre e cadi di lato, e le sue mani si chiudono sul vuoto. Se no, ti prende davvero in braccio.
## Lo crea [Serpentone] nel tubo G4.

signal botola_aperta

## Metri (del tubo nuovo) dove comincia la botola, quanto va avanti dritto il tubo, dove sta lei.
const CODA := 3.4
const LEI_A := 3.7
const IMBUTO := 1.05
const LITRI := 3.0

var serp: Serpentone
var tubo: Dictionary
var s_botola := 0.0
var aperta := false
var apre := 0.0
## 0-1: le braccia si chiudono (sul vuoto, o su di te).
var stringe := 0.0
var colpito := 0.0
var bersaglio: WaterHitbox
var _dritto: PackedVector3Array
var _mat: ShaderMaterial
var _mat_botola: ShaderMaterial
var _pezzi_botola: Array[MeshInstance3D] = []
var _alone: MeshInstance3D
var _luce: OmniLight3D
var _sole: Node3D
var _dondola := 0.0
var _t := 0.0


func costruisci() -> void:
	name = "FondoScivolo"
	var tratti: Array = tubo["dati"]["tratti"]
	var tb: Dictionary = tratti[-1]
	s_botola = float(tb["s0"])
	var nuova: PackedVector3Array = tubo["nuova"]
	var i0 := int(s_botola / BinarioTubo.PASSO)
	var a := nuova[i0]
	var dir := (nuova[i0] - nuova[i0 - 1]).normalized()
	_dritto = PackedVector3Array()
	for k in int(CODA / BinarioTubo.PASSO) + 1:
		_dritto.append(a + dir * k * BinarioTubo.PASSO)
	# il tubo che va avanti dritto fino alla bocca
	_mat = serp.materiale(tratti[-2], tubo["dati"]["colori"])
	_mat.set_shader_parameter(&"rosa_avanti", 1.0)
	var b := BinarioTubo.new()
	b.aggiungi(_dritto)
	var mi := MeshInstance3D.new()
	mi.name = "Coda"
	mi.mesh = PezziSerpentone.tubo(_dritto, 0.0, b.lunghezza, BinarioTubo.RAGGIO, IMBUTO)
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(mi)
	# (la linea è già nelle coordinate del mondo)
	mi.global_transform = Transform3D.IDENTITY
	tubo["materiali"].append(_mat)
	# la botola: il tubo di lato c'è solo quando si apre
	_mat_botola = tubo["materiali"][tratti.size() - 1]
	for m: MeshInstance3D in tubo["mesh"]:
		if m.material_override == _mat_botola:
			_pezzi_botola.append(m)
	var asse := PackedVector3Array([a + dir * 0.3, a + dir * CODA])
	_mat_botola.set_shader_parameter(&"buco_n", 2)
	_mat_botola.set_shader_parameter(&"buco", asse)
	_mat_botola.set_shader_parameter(&"buco_apre", IMBUTO)
	_mat_botola.set_shader_parameter(&"buco_r", BinarioTubo.RAGGIO - 0.004)
	var pts := PackedVector3Array()
	for k in 12:
		pts.append(nuova[mini(i0 + k + 1, nuova.size() - 1)])
	_mat.set_shader_parameter(&"buco_n", 12)
	_mat.set_shader_parameter(&"buco", pts)
	_mat.set_shader_parameter(&"buco_r", 0.0)
	_cisterna(a, dir)
	_appendi_sole(a, dir)
	azzera()


## La cisterna dove finisce il tubo: si vede solo dalla bocca, al buio, col suo rosa dietro.
func _cisterna(a: Vector3, dir: Vector3) -> void:
	var f := Basis.looking_at(dir, Vector3.UP)
	var cil := CylinderMesh.new()
	cil.top_radius = 2.9
	cil.bottom_radius = 2.9
	cil.height = 9.0
	cil.radial_segments = 28
	cil.flip_faces = true
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.13, 0.10, 0.11)
	m.albedo_texture = load("res://assets/ambiente/inseguimento/inseguimento_struttura_metallo_grigio_col.jpg")
	m.uv1_scale = Vector3(8, 5, 1)
	m.roughness = 0.45
	m.metallic = 0.3
	cil.material = m
	var mi := MeshInstance3D.new()
	mi.name = "Cisterna"
	mi.mesh = cil
	add_child(mi)
	mi.global_position = a + dir * (CODA + 1.95) + Vector3.UP * -0.8
	# la flangia alla fine del tubo
	var to := TorusMesh.new()
	to.inner_radius = BinarioTubo.RAGGIO + IMBUTO - 0.01
	to.outer_radius = BinarioTubo.RAGGIO + IMBUTO + 0.13
	to.material = m
	var fl := MeshInstance3D.new()
	fl.name = "Flangia"
	fl.mesh = to
	add_child(fl)
	fl.global_transform = Transform3D(f * Basis(Vector3.RIGHT, PI * 0.5), a + dir * CODA)
	_alone = MeshInstance3D.new()
	_alone.name = "Alone"
	var q := QuadMesh.new()
	q.size = Vector2(5.4, 5.4)
	_alone.mesh = q
	var ma := ShaderMaterial.new()
	ma.shader = load("res://shaders/serpentone/alone_fondo.gdshader")
	ma.set_shader_parameter(&"rumore", load(Serpentone.DIR + "rumore.jpg"))
	_alone.material_override = ma
	_alone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_alone)
	_alone.global_transform = Transform3D(f, a + dir * (LEI_A + 1.5) + Vector3.UP * 0.1)
	_luce = OmniLight3D.new()
	_luce.name = "ControluceFondo"
	_luce.light_color = Serpentone.ROSA
	_luce.light_energy = 0.0
	_luce.omni_range = 16.0
	_luce.omni_attenuation = 0.8
	_luce.shadow_enabled = true
	_luce.light_volumetric_fog_energy = 2.0
	_luce.set_meta(&"risveglio_ignora", true)
	add_child(_luce)
	_luce.global_position = a + dir * (LEI_A + 1.1) + Vector3.UP * 0.55


## Il sole di pastello su un disco di legno, appeso con due catenelle sopra la bocca.
func _appendi_sole(a: Vector3, dir: Vector3) -> void:
	_sole = Node3D.new()
	_sole.name = "Sole"
	add_child(_sole)
	# (il perno è la volta del tubo: il disco dondola quando lo colpisci)
	_sole.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), a + dir * 0.35 + Vector3.UP * (BinarioTubo.RAGGIO - 0.01))
	var disco := CylinderMesh.new()
	disco.top_radius = 0.21
	disco.bottom_radius = 0.21
	disco.height = 0.025
	disco.radial_segments = 32
	var legno := StandardMaterial3D.new()
	legno.albedo_color = Color(0.30, 0.20, 0.12)
	legno.roughness = 0.8
	disco.material = legno
	var md := MeshInstance3D.new()
	md.mesh = disco
	md.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -0.29, 0))
	_sole.add_child(md)
	# (il disegno di sempre dei bersagli giusti, ritagliato tondo intorno al sole)
	var ms := StandardMaterial3D.new()
	ms.albedo_texture = load("res://assets/ambiente/inseguimento/inseguimento_mobili_bersaglio_giusto_col.png")
	ms.emission_enabled = true
	ms.emission_texture = ms.albedo_texture
	ms.emission_energy_multiplier = 0.9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 32:
		for g: float in [-1.0, k * TAU / 32.0, (k + 1) * TAU / 32.0]:
			var v := Vector2.ZERO if g < 0.0 else Vector2(sin(g), cos(g))
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(0.5, 0.31) + Vector2(v.x, -v.y) * 0.30)
			st.add_vertex(Vector3(v.x, v.y, 0.0) * 0.20)
	st.set_material(ms)
	var mq := MeshInstance3D.new()
	mq.mesh = st.commit()
	mq.position = Vector3(0, -0.29, 0.015)
	_sole.add_child(mq)
	for x in [-0.10, 0.10]:
		var c := CylinderMesh.new()
		c.top_radius = 0.004
		c.bottom_radius = 0.004
		c.height = 0.12
		c.radial_segments = 6
		c.material = legno
		var mc := MeshInstance3D.new()
		mc.mesh = c
		mc.position = Vector3(x, -0.06, 0)
		_sole.add_child(mc)
	bersaglio = WaterHitbox.new()
	bersaglio.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
	bersaglio.name = "BersaglioFondo"
	var cs := CollisionShape3D.new()
	var sf := SphereShape3D.new()
	sf.radius = 0.42
	cs.shape = sf
	bersaglio.add_child(cs)
	_sole.add_child(bersaglio)
	bersaglio.position = Vector3(0, -0.29, 0)
	bersaglio.water_hit.connect(func(litri: float, _p: Vector3, _d: Vector3):
		_dondola = minf(_dondola + litri * 0.5, 1.0)
		colpito += litri
		if colpito >= LITRI:
			apri())


func apri() -> void:
	if aperta:
		return
	aperta = true
	for m in _pezzi_botola:
		m.set_meta(&"nascosto", false)
	Audio.suona(&"cancello_fine", _sole.global_position, 2.0, 1.25)
	botola_aperta.emit()


## Come all'inizio (una ripartenza).
func azzera() -> void:
	aperta = false
	apre = 0.0
	stringe = 0.0
	colpito = 0.0
	_mat.set_shader_parameter(&"buco_r", 0.0)
	for m in _pezzi_botola:
		m.set_meta(&"nascosto", true)


## Dove sta lei, girata verso chi scende: col viso nella bocca del tubo.
func posto_lei() -> Transform3D:
	var dir := (_dritto[1] - _dritto[0]).normalized()
	var avanti := -dir
	avanti = Vector3(avanti.x, 0.0, avanti.z).normalized()
	return Transform3D(Basis(Vector3.UP.cross(avanti), Vector3.UP, avanti), _dritto[0] + dir * LEI_A + Vector3.UP * -3.88)


## A ogni fotogramma, mentre si è nel buio e oltre: [param s] = metri del tubo nuovo.
func aggiorna(delta: float, s: float) -> void:
	_t += delta
	apre = move_toward(apre, 1.0 if aperta else 0.0, delta / 0.35)
	_mat.set_shader_parameter(&"buco_r", (BinarioTubo.RAGGIO - 0.004) * smoothstep(0.0, 1.0, apre))
	_mat.set_shader_parameter(&"buco_led", 0.7 if aperta else 0.0)
	_dondola *= exp(-1.2 * delta)
	_sole.global_basis = Basis.looking_at((_dritto[1] - _dritto[0]).normalized(), Vector3.UP) * Basis(Vector3.RIGHT, 0.05 * sin(_t * 1.3) + 0.6 * _dondola * sin(_t * 9.0))
	# il puntino rosa si accende dopo il buio
	var k := smoothstep(s_botola - 38.0, s_botola - 30.0, s)
	(_alone.material_override as ShaderMaterial).set_shader_parameter(&"forza", 1.15 * k)
	_luce.light_energy = 5.0 * k
	for m: ShaderMaterial in tubo["materiali"]:
		m.set_shader_parameter(&"fine_s", s_botola + CODA)
		m.set_shader_parameter(&"fine_forza", 0.75 * k)
	_mat.set_shader_parameter(&"fine_s", CODA)
	if aperta and s > s_botola - 1.0:
		stringe = move_toward(stringe, 1.0, delta / 0.45)
