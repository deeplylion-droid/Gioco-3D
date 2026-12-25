class_name AnelloMare
extends Node3D
## L'anello sul mare (torre_inseguimento.md, intervento 4): il tubo buca la fiancata ed è di vetro, quarantasei metri
## sopra l'oceano. Il rumore si spegne. Un lampo e capisci quanto sei in alto; un altro, e sotto di te per mezzo secondo
## il mare apre un occhio. Buio. Poi un flash bianco in faccia.
## Nessuno lo spiega, mai; l'occhio si apre una volta sola per partita.
## Lo crea [Serpentone] nel tubo G2, sui tratti con "vetro".

signal occhio_aperto

const ALTEZZA := 46.0
## Quando arrivano i lampi (s dall'inizio dell'anello) e quando si apre l'occhio.
const LAMPO_1 := 3.0
const LAMPO_2 := 6.6
const OCCHIO_DURA := 0.55
const RAGGIO_OCCHIO := 30.0
## L'occhio di tutto il gioco (OcchioMare, DECISIONI 30). Falso: quello disegnato nell'acqua di mare_notte.gdshader.
const OCCHIO_COMUNE := true

## Già visto in questa partita (static: resta alle ripartenze).
static var visto := false

var serp: Serpentone
var tubo: Dictionary
var s0 := 0.0
var s1 := 0.0
var _mare: MeshInstance3D
var _m_mare: ShaderMaterial
var _m_vetro: ShaderMaterial
var _m_pioggia: ShaderMaterial
var _occhio: OcchioMare
var _luce: DirectionalLight3D
var _pioggia: Node
var _cielo: ShaderMaterial
var _t := -1.0
var _lampo := 0.0
var _apre := 0.0
var _apre_a := -1.0
var _fatti := 0
var _lampi_k := 1.0
var _energia_prima := {}


func costruisci() -> void:
	name = "AnelloMare"
	var i0 := -1
	var i1 := -1
	var tratti: Array = tubo["dati"]["tratti"]
	for i in tratti.size():
		if tratti[i].get("vetro", false):
			if i0 < 0:
				i0 = i
			i1 = i
	s0 = float(tratti[i0]["s0"])
	s1 = float(tratti[i1]["s1"])
	_m_vetro = ShaderMaterial.new()
	_m_vetro.shader = load("res://shaders/serpentone/acrilico.gdshader")
	_m_vetro.set_shader_parameter(&"rumore", load(Serpentone.DIR + "rumore.jpg"))
	for mi: MeshInstance3D in tubo["mesh"]:
		var q: Vector2 = mi.get_meta(&"s")
		if q.x > s0 - 0.1 and q.y < s1 + 0.1:
			mi.material_override = _m_vetro
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var nuova: PackedVector3Array = tubo["nuova"]
	var esce := nuova[int(s0 / BinarioTubo.PASSO)]
	var dir := nuova[int(s0 / BinarioTubo.PASSO) + 1] - nuova[int(s0 / BinarioTubo.PASSO) - 1]
	dir = Vector3(dir.x, 0, dir.z).normalized()
	var alto := nuova[int((s0 + s1) * 0.5 / BinarioTubo.PASSO)].y
	_mare = MeshInstance3D.new()
	_mare.name = "Mare"
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	pm.subdivide_width = 230
	pm.subdivide_depth = 230
	_mare.mesh = pm
	_m_mare = ShaderMaterial.new()
	_m_mare.shader = load("res://shaders/serpentone/mare_notte.gdshader")
	_m_mare.set_shader_parameter(&"rumore", load(Serpentone.DIR + "rumore.jpg"))
	_m_mare.set_shader_parameter(&"raggio", RAGGIO_OCCHIO)
	_mare.material_override = _m_mare
	_mare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mare.extra_cull_margin = 10.0
	add_child(_mare)
	_mare.global_position = Vector3(esce.x, alto - ALTEZZA, esce.z) + dir * 60.0
	if OCCHIO_COMUNE:
		_occhio = OcchioMare.nuovo(46.0, 23.0)
		_occhio._mat.shader = load("res://shaders/mare/occhio_sul_mare.gdshader")
		add_child(_occhio)
	_fiancata(esce, dir, alto)
	# il muro di pioggia intorno
	var cil := CylinderMesh.new()
	cil.top_radius = 415.0
	cil.bottom_radius = 415.0
	cil.height = 170.0
	cil.cap_top = false
	cil.cap_bottom = false
	cil.radial_segments = 48
	_m_pioggia = ShaderMaterial.new()
	_m_pioggia.shader = load("res://shaders/serpentone/muro_pioggia.gdshader")
	_m_pioggia.set_shader_parameter(&"rumore", load(Serpentone.DIR + "rumore.jpg"))
	cil.material = _m_pioggia
	var muro := MeshInstance3D.new()
	muro.name = "MuroPioggia"
	muro.mesh = cil
	muro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(muro)
	muro.global_position = Vector3(_mare.global_position.x, alto - ALTEZZA + 75.0, _mare.global_position.z)
	_luce = DirectionalLight3D.new()
	_luce.name = "LampoMare"
	_luce.light_color = Color(0.74, 0.82, 1.0)
	_luce.light_energy = 0.0
	_luce.visible = false
	_luce.set_meta(&"risveglio_ignora", true)
	add_child(_luce)
	# il lampo arriva dal largo, di fianco: la fiancata e le creste si accendono di taglio
	_luce.look_at_from_position(Vector3.ZERO, (-dir * 0.45 + dir.cross(Vector3.UP) * 0.5 + Vector3.DOWN * 0.75), Vector3.UP)


## La fiancata della nave: lamiere nere rivettate e file di oblò, due accesi. Curva appena verso il basso.
func _fiancata(esce: Vector3, dir: Vector3, alto: float) -> void:
	var lat := dir.cross(Vector3.UP).normalized()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/serpentone/fiancata.gdshader")
	m.set_shader_parameter(&"rumore", load(Serpentone.DIR + "rumore.jpg"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 40
	const NY := 16
	for j in NY + 1:
		for i in NX + 1:
			var x := lerpf(-210.0, 210.0, float(i) / NX)
			var y := lerpf(-52.0, 34.0, float(j) / NY)
			# (rientra verso la chiglia e verso prua e poppa)
			var dentro := 0.0035 * pow(maxf(-y, 0.0), 1.75) + 0.0007 * x * x
			st.set_uv(Vector2(x, y))
			st.set_normal(dir)
			st.add_vertex(lat * x + Vector3.UP * y - dir * (dentro + 0.25))
	for j in NY:
		for i in NX:
			var q := j * (NX + 1) + i
			for w in [q, q + 1, q + NX + 1, q + 1, q + NX + 2, q + NX + 1]:
				st.add_index(w)
	st.generate_normals()
	st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.name = "Fiancata"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_transform = Transform3D(Basis.IDENTITY, Vector3(esce.x, alto, esce.z))


## Il mare è acceso (si disegna solo con l'anello vicino).
func dentro(s: float) -> bool:
	return s > s0 - 14.0 and s < s1 + 16.0


## A ogni fotogramma: [param s] = metri del tubo nuovo.
func aggiorna(delta: float, s: float) -> void:
	var c_e := dentro(s)
	if visible != c_e:
		visible = c_e
		_ambiente(c_e)
		_suono_pioggia(c_e)
	if not c_e:
		_t = -1.0
		return
	if s > s0 and s < s1:
		if _t < 0.0:
			_t = 0.0
			_fatti = 0
			_apre_a = -1.0
			_lampi_k = 0.35 if bool(Corsa.opzione("riduci_lampi", false)) else 1.0
		_t += delta
		if _fatti == 0 and _t > LAMPO_1:
			_fatti = 1
			lampo(1.0)
		# il secondo: con l'occhio, se si guarda da quella parte; se no aspetta che ci si giri (entro la fine dell'anello)
		if _fatti == 1 and _t > LAMPO_2 and (guarda_il_mare() or visto or s > s1 - 22.0):
			_fatti = 2
			lampo(0.5 if not visto else 0.9)
			if not visto and guarda_il_mare():
				visto = true
				_apre_a = _t
				_metti_occhio(s)
				occhio_aperto.emit()
	_lampo = maxf(_lampo - delta * (1.6 if _lampo > 0.35 else 0.8), 0.0)
	var tr := 0.0
	if _lampo > 0.0 and _lampi_k >= 1.0:
		tr = 0.22 * _lampo * sin(_t * 61.0) * sin(_t * 23.0)
	mostra(maxf(_lampo + tr, 0.0) * _lampi_k, _apertura())


func _apertura() -> float:
	if _apre_a < 0.0:
		return 0.0
	var k := _t - _apre_a
	return smoothstep(0.0, 0.10, k) * (1.0 - smoothstep(OCCHIO_DURA, OCCHIO_DURA + 0.09, k))


func lampo(forza: float) -> void:
	_lampo = forza
	if _cielo:
		_cielo.set_shader_parameter(&"fulmine_seme", randf() * 9.0)
	Audio.suona(&"tuono_vicino", null, -4.0 if forza > 0.8 else -9.0, 0.9)


## Vero se la camera guarda entro 60 gradi dal centro del mare aperto.
func guarda_il_mare() -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var d := (_mare.global_position - cam.global_position).normalized()
	return (-cam.global_basis.z).angle_to(d) < deg_to_rad(60.0)


## L'occhio sta dove si guarda, sotto e di lato, e guarda te.
func _metti_occhio(_s: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var da := cam.global_position
	var v := -cam.global_basis.z
	v = Vector3(v.x, 0, v.z).normalized()
	var fuori := _mare.global_position - da
	fuori = Vector3(fuori.x, 0, fuori.z).normalized()
	v = v.slerp(fuori, 0.35).normalized()
	if _occhio:
		# sul pelo del mare lungo lo sguardo, poi tirato verso di te quanto basta perché le onde non lo taglino
		var sul_mare := Vector3(da.x, _mare.global_position.y, da.z) + v * 105.0
		var c := da.lerp(sul_mare, 0.63)
		_occhio.metti(c, da - c)
		_occhio.guarda(da, 0.0)
		_occhio.pupilla = 0.40
		return
	punta_occhio(da + v * 116.0, da)


func punta_occhio(c: Vector3, verso: Vector3) -> void:
	_m_mare.set_shader_parameter(&"occhio", Vector2(c.x, c.z))
	_m_mare.set_shader_parameter(&"guarda", Vector2(verso.x - c.x, verso.z - c.z).limit_length(9.0))


func mostra(l: float, apre: float) -> void:
	_m_mare.set_shader_parameter(&"lampo", l)
	if _occhio:
		_occhio.aperto = apre * 0.9
		_occhio.pupilla = lerpf(0.40, 0.20, smoothstep(0.75, 1.0, apre))
	else:
		_m_mare.set_shader_parameter(&"apre", apre)
	_m_vetro.set_shader_parameter(&"lampo", l)
	_m_pioggia.set_shader_parameter(&"lampo", l)
	_luce.visible = l > 0.01
	_luce.light_energy = 1.6 * l
	if _cielo:
		_cielo.set_shader_parameter(&"lampo", l)
		_cielo.set_shader_parameter(&"lampo_dir", _luce.global_basis.z)
		_cielo.set_shader_parameter(&"fulmine", 1.0 if l > 0.72 else 0.0)


## Fuori dalla nave: la nebbia della sala si spegne e il cielo lo muove l'anello; rientrando torna tutto com'era.
func _ambiente(fuori: bool) -> void:
	# (la tempesta della sala intanto aspetta: un cielo solo, un lampo solo)
	var t := get_tree().current_scene.find_child("Tempesta", true, false) if get_tree().current_scene else null
	if t is Tempesta:
		t.set_process(not fuori)
		if (t as Tempesta).luce:
			(t as Tempesta).luce.visible = false
	var env := get_viewport().find_world_3d().environment
	if env == null:
		return
	if fuori:
		_energia_prima = {"nebbia": env.volumetric_fog_enabled}
		env.volumetric_fog_enabled = false
		_cielo = env.sky.sky_material as ShaderMaterial if env.sky else null
	elif not _energia_prima.is_empty():
		env.volumetric_fog_enabled = _energia_prima["nebbia"]
		_energia_prima = {}
		mostra(0.0, 0.0)
		_cielo = null


## Là fuori resta solo la pioggia sul vetro, sentita da dentro.
func _suono_pioggia(c_e: bool) -> void:
	if _pioggia == null:
		if not c_e:
			return
		_pioggia = Audio.crea_loop_2d(&"pioggia_vetro_loop", self, 0.0)
		if _pioggia == null:
			return
	_pioggia.volume = 1.0 if c_e else 0.0


func spegni() -> void:
	if visible:
		visible = false
		_ambiente(false)
		_suono_pioggia(false)
	_t = -1.0
