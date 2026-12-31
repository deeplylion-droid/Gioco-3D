class_name TempestaTorre
extends Node3D
## La tempesta entra nella torre (torre_inseguimento.md, intervento 6). Al posto del soffitto c'è una lanterna di vetro e
## ferro grande come la stanza, col temporale dietro: il lampo della sala entra e le ombre dei tralicci spazzano i muri.
## Dai vetri rotti la pioggia cade nel vuoto in mezzo, trentaquattro metri, bianca in alto e rosa in fondo. Scendendo, tre
## vetri cedono e ti passano accanto girando; dopo ognuno più pioggia e più vento. Una paperella ferma sull'orlo scivola giù:
## conti, uno, due, ciac, e sai quanto è profondo.
## Figlia di SalaTorre ([member SalaTorre.lanterna]).

signal vetro_cede(n: int)

const Y0 := 14.0
const ALTA := 3.6
## La stanza (x, z) di torre_A e il colmo della lanterna lungo z.
const X := Vector2(20.2, 40.0)
const Z := Vector2(-26.0, -4.0)
const NX := 8
const NZ := 9
const POZZO := Vector2(31.0, -15.0)
const ALTO_PIOGGIA := 16.5
const BASSO_PIOGGIA := -20.0
## A che quota del giocatore cedono i vetri.
const CEDONO := [-5.4, -11.4, -17.2]
const STRISCE := 2600
## La paperella: ferma sul grigliato d'ingresso (che sta a -0,01), accanto alla ringhiera dell'orlo sud, a metà fra due sbarre (una ogni
## 41 cm, lei è larga 22), col becco verso chi arriva. Poi scivola all'indietro oltre l'orlo e cade nella vasca di raccolta qui sotto.
const PAPERA := Vector3(26.38, -0.01, -18.02)
const ORLO := -17.76
const PAPERA_ACQUA := -13.12
## I vetri già rotti (colonna, fila sulla falda): da lì entra l'acqua, sopra il vuoto.
const ROTTI := [[3, 4], [4, 4], [4, 5], [3, 3], [1, 6], [6, 2]]
## Il ferro, i vetri, la pioggia e il rumore: SalaTorre.risorse() li chiede al thread prima dei passi.
const RISORSE := ["res://assets/ambiente/inseguimento/inseguimento_struttura_metallo_grigio_col.jpg",
	"res://shaders/serpentone/vetro_lanterna.gdshader", "res://shaders/serpentone/pioggia_vuoto.gdshader",
	"res://assets/ambiente/serpentone/rumore.jpg", "res://shaders/serpentone/scarico.gdshader"]

var torre: Node3D
var pioggia: MeshInstance3D
var ceduti := 0
## 0-1: quanta pioggia e quanto vento.
var forza := 0.45
var _vuole := 0.45
var _m_pioggia: ShaderMaterial
var _m_vetro: ShaderMaterial
var _tempesta: Tempesta
var _cadono: Array[Dictionary] = []
var paperella: Node3D
var _papera := false
## Falso finché il giocatore non si è visto nella torre la prima volta (entrando, o ripartendo da metà discesa).
var _visto := false
var _loop: Node
var _spruzzi: GPUParticles3D


func passi() -> Array:
	return [_togli_soffitto, _ferri, _vetri, _pioggia_crea, _spruzzi_crea, _spegni_fari, _metti_paperella]


## Il soffitto di torre_A è una superficie sola: non si disegna e non fa ombra (la collisione resta).
func _togli_soffitto() -> void:
	name = "TempestaTorre"
	# (uno shader che la torre ha già, il ritaglio della gabbia delle lampade: con l'alfa a zero si scarta tutto, ombra compresa)
	var niente := SalaTorre._materiale_gabbia().duplicate() as StandardMaterial3D
	niente.albedo_color.a = 0.0
	# (lo tiene la torre, che muore dopo i suoi muri: su di loro c'è anche il velo dei muri che piangono, e liberando un nodo col velo
	# il motore ripassa i suoi materiali quando questo, solo loro, è già morto: «Parameter "material" is null»)
	torre.set_meta(&"soffitto_niente", niente)
	var a := torre.find_child("torre_A", true, false) as MeshInstance3D
	if a == null:
		push_warning("TempestaTorre: torre_A non c'è")
		return
	for m: MeshInstance3D in [a] + a.find_children("torre_A_toppe", "MeshInstance3D", false, false):
		for s in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(s)
			if mat and mat.resource_name == "M_amb_stanza_soffitto":
				m.set_surface_override_material(s, niente)


static var _spento: StandardMaterial3D
static func _vetro_spento() -> StandardMaterial3D:
	if _spento == null:
		_spento = StandardMaterial3D.new()
		_spento.albedo_color = Color(0.05, 0.05, 0.055)
		_spento.roughness = 0.15
		_spento.metallic_specular = 0.7
	return _spento


## Un punto della lanterna: tetto a due falde col colmo lungo z, testate inclinate. [param u], [param w] 0-1.
func _p(u: float, w: float) -> Vector3:
	var x := lerpf(X.x, X.y, u)
	var z := lerpf(Z.x, Z.y, w)
	var k := minf(minf(u, 1.0 - u) * 2.0, minf(w, 1.0 - w) * 2.6)
	return Vector3(x, Y0 + ALTA * minf(k, 1.0), z)


## Il ferro della lanterna. È un tipo di materiale suo: il campione ([param foto] falso, senza la texture) lo tiene la sala dall'ingresso
## (Serpentone.materiali_campione), se no lo shader nasceva in [method _ferri] mentre si gioca, 100 ms sulla CPU della CI.
static func ferro(foto := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.085, 0.08, 0.075)
	if foto:
		m.albedo_texture = load(RISORSE[0])
	m.metallic = 0.5
	m.roughness = 0.6
	m.uv1_triplanar = true
	return m


func _ferri() -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = ferro()
	var tr: Array[Transform3D] = []
	var trave := func(a: Vector3, b: Vector3, l: float, h: float) -> void:
		var d := b - a
		var su := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
		tr.append(Transform3D(Basis.looking_at(d, su) * Basis.from_scale(Vector3(l, h, d.length() + l * 0.6)), (a + b) * 0.5))
	for i in NX + 1:
		for j in NZ:
			var grossa := i == 0 or i == NX or i == NX / 2
			trave.call(_p(float(i) / NX, float(j) / NZ), _p(float(i) / NX, float(j + 1) / NZ), 0.16 if grossa else 0.07, 0.24 if grossa else 0.11)
	for j in NZ + 1:
		for i in NX:
			var grossa := j == 0 or j == NZ or j % 3 == 0
			trave.call(_p(float(i) / NX, float(j) / NZ), _p(float(i + 1) / NX, float(j) / NZ), 0.13 if grossa else 0.07, 0.22 if grossa else 0.11)
	# le catene (i tiranti) da muro a muro, sotto il vetro
	for j in [3, 6]:
		trave.call(Vector3(X.x, Y0 + 0.05, _p(0, float(j) / NZ).z), Vector3(X.y, Y0 + 0.05, _p(0, float(j) / NZ).z), 0.10, 0.14)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box
	mm.instance_count = tr.size()
	for i in tr.size():
		mm.set_instance_transform(i, tr[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "FerriLanterna"
	mi.multimesh = mm
	mi.set_meta(&"trasformazioni", tr)
	add_child(mi)


func _vetri() -> void:
	_m_vetro = ShaderMaterial.new()
	_m_vetro.shader = load(RISORSE[1])
	_m_vetro.set_shader_parameter(&"rumore", load(RISORSE[3]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	var n := 0
	for i in NX:
		for j in NZ:
			n += 1
			if ROTTI.has([i, j]):
				_scheggia(st, i, j, n, rng)
				continue
			var q := [_p(float(i) / NX, float(j) / NZ), _p(float(i + 1) / NX, float(j) / NZ), _p(float(i + 1) / NX, float(j + 1) / NZ), _p(float(i) / NX, float(j + 1) / NZ)]
			# (ogni vetro un filo storto: i riflessi del lampo si spezzano)
			var st_ := Vector3(0, rng.randf_range(0.01, 0.05), 0)
			_quad(st, q[0] + st_, q[1], q[2] - st_ * 0.2, q[3], n)
	st.generate_normals()
	st.generate_tangents()
	st.set_material(_m_vetro)
	var mi := MeshInstance3D.new()
	mi.name = "VetriLanterna"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: int) -> void:
	for t: Array in [[a, b, c], [a, c, d]]:
		for v: Vector3 in t:
			st.set_uv(Vector2(v.z + v.x * 0.13, absf(v.x - 30.1)))
			st.set_uv2(Vector2(n, 0))
			st.add_vertex(v)


## Di un vetro rotto restano i denti lungo il telaio.
func _scheggia(st: SurfaceTool, i: int, j: int, n: int, rng: RandomNumberGenerator) -> void:
	var q := [_p(float(i) / NX, float(j) / NZ), _p(float(i + 1) / NX, float(j) / NZ), _p(float(i + 1) / NX, float(j + 1) / NZ), _p(float(i) / NX, float(j + 1) / NZ)]
	var c: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
	for l in 4:
		var a: Vector3 = q[l]
		var b: Vector3 = q[(l + 1) % 4]
		var x := 0.0
		while x < 1.0:
			var x1 := minf(x + rng.randf_range(0.12, 0.34), 1.0)
			var punta := a.lerp(b, lerpf(x, x1, rng.randf())).lerp(c, rng.randf_range(0.12, 0.55))
			for v: Vector3 in [a.lerp(b, x), a.lerp(b, x1), punta]:
				st.set_uv(Vector2(v.z, absf(v.x - 30.1)))
				st.set_uv2(Vector2(n, 0))
				st.add_vertex(v)
			x = x1


## Una mesh sola di strisce, mossa dal vertex shader: niente particelle. Quasi tutte nel vuoto in mezzo, sotto i vetri rotti.
func _pioggia_crea() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in STRISCE:
		var c := POZZO
		var r := 3.1
		var k := rng.randf()
		if k > 0.86:
			var g: Array = ROTTI[4 + rng.randi() % 2]
			var pp := _p((float(g[0]) + 0.5) / NX, (float(g[1]) + 0.5) / NZ)
			c = Vector2(pp.x, pp.z)
			r = 0.9
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r
		var f := rng.randf()
		var g2 := rng.randf()
		var b := v.size()
		for q: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(Vector3(c.x + cos(a) * d, 0, c.y + sin(a) * d))
			uv.append(q)
			uv2.append(Vector2(f, g2))
		idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_m_pioggia = ShaderMaterial.new()
	_m_pioggia.shader = load(RISORSE[2])
	_m_pioggia.set_shader_parameter(&"alto", ALTO_PIOGGIA)
	_m_pioggia.set_shader_parameter(&"basso", BASSO_PIOGGIA)
	am.custom_aabb = AABB(Vector3(X.x, BASSO_PIOGGIA, Z.x), Vector3(X.y - X.x, ALTO_PIOGGIA - BASSO_PIOGGIA, Z.y - Z.x))
	pioggia = MeshInstance3D.new()
	pioggia.name = "PioggiaVuoto"
	pioggia.mesh = am
	pioggia.material_override = _m_pioggia
	pioggia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pioggia)


## Dove l'acqua arriva, in fondo, il pozzo ribolle.
func _spruzzi_crea() -> void:
	_spruzzi = WaterParticles.make_droplets(70, 0.45, Vector2(0.015, 0.05))
	_spruzzi.name = "SpruzziPozzo"
	var pm: ParticleProcessMaterial = _spruzzi.process_material
	pm.direction = Vector3.UP
	pm.spread = 35.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.4
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 2.8
	pm.emission_ring_inner_radius = 1.9
	pm.emission_ring_height = 0.02
	add_child(_spruzzi)
	_spruzzi.global_position = torre.global_transform * Vector3(POZZO.x, -19.95, POZZO.y)


## Sembrava un cantiere: dei dieci fari ne restano quattro (e la luce la fanno il temporale, i segnali verdi e il pozzo).
func _spegni_fari() -> void:
	var fari: Array = torre.get_meta(&"fari", [])
	for i in fari.size():
		if i in [1, 3, 4, 6, 7, 9]:
			for n: Node in fari[i]:
				if n is Light3D:
					(n as Light3D).visible = false
				elif n is MeshInstance3D:
					# la lente spenta resta al suo posto
					(n as MeshInstance3D).material_override = _vetro_spento()


func _process(delta: float) -> void:
	if pioggia == null or _spruzzi == null:
		return
	if _tempesta == null or not is_instance_valid(_tempesta):
		var sc := get_tree().current_scene
		_tempesta = sc.find_child("Tempesta", true, false) as Tempesta if sc and Engine.get_process_frames() % 30 == 0 else null
	forza = move_toward(forza, _vuole, delta * 0.4)
	mostra(_tempesta.intensita if _tempesta else 0.0)
	var p := GameState.player
	if p and is_instance_valid(p):
		_guarda_il_giocatore(p)
	_muovi(delta)


func mostra(lampo: float) -> void:
	_m_pioggia.set_shader_parameter(&"lampo", minf(lampo, 1.2))
	_m_pioggia.set_shader_parameter(&"quanta", forza)
	_m_pioggia.set_shader_parameter(&"vento", Vector2(0.6, 0.2) * (0.6 + 1.6 * forza))
	_m_vetro.set_shader_parameter(&"lampo", minf(lampo, 1.2))
	_spruzzi.amount_ratio = forza


func _guarda_il_giocatore(p: Player) -> void:
	var q := torre.global_transform.affine_inverse() * p.global_position
	if q.x < X.x or q.x > X.y or q.z < Z.x or q.z > Z.y or q.y > 6.0 or q.y < -24.0:
		return
	if not _visto:
		_visto = true
		_riparte_da(q.y)
	if not _papera and q.x > 24.0 and q.y > -2.5:
		_papera = true
		_cade_paperella()
	if ceduti < CEDONO.size() and q.y < CEDONO[ceduti]:
		ceduti += 1
		cedi(q)


## Chi riparte da metà discesa trova già successo quello che sta sopra: prima i vetri cadevano tutti insieme, a due metri da lui.
func _riparte_da(quota: float) -> void:
	while ceduti < CEDONO.size() and quota < CEDONO[ceduti]:
		ceduti += 1
	_vuole = 0.45 + 0.18 * ceduti
	forza = _vuole
	if quota < -2.5 and is_instance_valid(paperella):
		_papera = true
		_a_galla(paperella)


## Un vetro si stacca: lo schiocco lassù, poi ti passa accanto girando nel vuoto, a due metri e mezzo, e si rompe in fondo.
func cedi(q: Vector3) -> void:
	_vuole = 0.45 + 0.18 * ceduti
	var verso := Vector2(POZZO.x - q.x, POZZO.y - q.z)
	var dove := Vector2(q.x, q.z) + verso.normalized() * minf(2.5, verso.length())
	var m := BoxMesh.new()
	m.size = Vector3(1.5, 0.012, 2.4)
	m.subdivide_width = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.55, 0.60, 0.34)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.metallic_specular = 0.9
	mat.rim_enabled = true
	mat.rim = 0.7
	mat.emission_enabled = true
	mat.emission = Color(0.55, 0.68, 0.85)
	mat.emission_energy_multiplier = 0.10
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "VetroCheCade"
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = Vector3(dove.x, Y0 - 0.2, dove.y)
	_cadono.append({"nodo": mi, "v": Vector3.ZERO, "giro": Vector3(1.7, 0.6, 2.3), "fino": -19.6, "suono": &"vetro_cede", "tono": 1.0, "db": 2.0})
	Audio.suona(&"vetro_crepa", torre.global_transform * mi.position, 4.0)
	if _tempesta:
		# il lampo lo accende mentre passa
		var t := sqrt(2.0 * maxf(Y0 - q.y - 2.0, 0.5) / 9.8)
		get_tree().create_timer(maxf(t - 0.15, 0.05), false).timeout.connect(func():
			if is_instance_valid(_tempesta):
				_tempesta.lampo_ora(0.9, 0.5))
	vetro_cede.emit(ceduti)


func _metti_paperella() -> void:
	var src := torre.find_child("prop_paperella_gigante_2", true, false) as Node3D
	if src == null:
		return
	paperella = src.duplicate(0) as Node3D
	for c in paperella.find_children("*", "CollisionObject3D", true, false):
		c.free()
	paperella.name = "PaperellaCheCade"
	add_child(paperella)
	paperella.transform = Transform3D(Basis(Vector3.UP, PI).scaled(src.global_basis.get_scale() * 0.45), PAPERA)


## Non nasce più dal nulla davanti agli occhi (collaudo del 31 dicembre): è quella che si vedeva già entrando.
func _cade_paperella() -> void:
	if is_instance_valid(paperella):
		_cadono.append({"nodo": paperella, "v": Vector3(0.0, 0.0, 0.12), "giro": Vector3(-2.4, 0.5, 0.3), "orlo": ORLO, "fino": PAPERA_ACQUA,
				"suono": &"tuffo", "tono": 1.25, "db": -3.0})


func _a_galla(n: Node3D) -> void:
	n.position = Vector3(n.position.x, PAPERA_ACQUA - 0.05, maxf(n.position.z, ORLO + 1.2))
	n.rotation = Vector3(0.0, n.rotation.y, 0.12)


func _muovi(delta: float) -> void:
	for d in _cadono.duplicate():
		var n: Node3D = d["nodo"]
		if not is_instance_valid(n):
			_cadono.erase(d)
			continue
		if d.has("orlo"):
			# scivola sul grigliato sempre più svelta, finché metà è fuori: da lì si rovescia
			d["v"].z += 0.9 * delta
			n.position.z += d["v"].z * delta
			if n.position.z < float(d["orlo"]):
				continue
			d.erase("orlo")
		d["v"] += Vector3.DOWN * 9.8 * delta
		if d["suono"] == &"tuffo":
			d["v"] *= exp(-0.12 * delta)
		n.position += d["v"] * delta
		n.rotation += d["giro"] * delta
		if n.position.y < float(d["fino"]):
			Audio.suona(d["suono"], n.global_position, d["db"], d["tono"])
			_cadono.erase(d)
			if n == paperella:
				_a_galla(n)
			else:
				n.queue_free()
