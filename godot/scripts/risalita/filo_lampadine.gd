class_name FiloLampadine
extends Node3D
## Il filo di lampadine da festa del fiume lento (docs/visione/reparti/risalita_fiume.md, 2): se ne accende una alla volta,
## un punto caldo che corre lungo la roccia e tira fuori dal nero quello che trova. Avanti = si va di qua; all'indietro
## = girati; si ferma a metà = lì c'è qualcosa.
## I fili si danno con [method aggiungi_filo], uno per tratto; una corsa ([method corri]) passa da un filo all'altro.

## La testa è arrivata in fondo (o si è fermata dove le è stato detto).
signal arrivata
## A ogni lampadina passata (per i tic).
signal tic(dove: Vector3)

const PASSO := 0.6
const PALO_ALTO := 2.55
const SHADER := preload("res://shaders/fiume/lucina.gdshader")

@export var energia := 2.6
@export var raggio := 6.5

class Filo:
	var mm: MultiMeshInstance3D
	var pos: PackedVector3Array      # le lampadine, nel sistema del nodo
	var s: PackedFloat32Array        # i loro metri
	func punto(m: float) -> Vector3:
		if pos.is_empty():
			return Vector3.ZERO
		if m <= s[0]:
			return pos[0]
		var i := s.bsearch(m)
		if i >= s.size():
			return pos[-1]
		return pos[i - 1].lerp(pos[i], (m - s[i - 1]) / maxf(s[i] - s[i - 1], 0.001))

var fili := {}
## La corsa in corso: [[nome, da, a], ...], dove sta (indice, metri fatti nel pezzo), velocità, forza.
var in_corsa := false
var _pezzi: Array = []
var _i := 0
var _fatti := 0.0
var _tot := 0.0
var _totale_fatti := 0.0
var _vel := 9.0
var _forza := 0.0
var _sfuma := 4.0
var _spenta_di_colpo := false
var _ultimo_tic := 0
var _luci: Array[OmniLight3D] = []
var _pali_xf: Array[Transform3D] = []
var _cavi := SurfaceTool.new()
var _mat_lampadina: ShaderMaterial
var _mesh_lampadina: Mesh


func _init() -> void:
	_cavi.begin(Mesh.PRIMITIVE_TRIANGLES)
	_mat_lampadina = ShaderMaterial.new()
	_mat_lampadina.shader = SHADER


func _ready() -> void:
	for i in 3:
		var l := OmniLight3D.new()
		# (il nome con «gialla» la tiene fuori dal 40% delle luci bianche, VarianteLuci: si tara com'è)
		l.name = "LucinaGialla%d" % i
		l.light_color = Color(1.0, 0.68, 0.36)
		l.omni_range = raggio * [1.0, 0.65, 0.5][i]
		l.omni_attenuation = 1.1
		l.light_energy = 0.0
		l.visible = false
		l.shadow_enabled = false
		l.shadow_bias = 0.05
		l.light_volumetric_fog_energy = 1.2
		l.set_meta(&"risveglio_ignora", true)
		add_child(l)
		_luci.append(l)
	_ombra_dal_preset()
	Grafica.impostazione_cambiata.connect(func(_a: Variant, _b: Variant) -> void: _ombra_dal_preset())


func _ombra_dal_preset() -> void:
	var o: Variant = Grafica.valore("ombre")
	_luci[0].shadow_enabled = o == null or int(o) > 1


static func _lampadina() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# il profilo di una lampadina da festa appesa in giù: attacco, collo, bulbo
	var prof := [Vector2(0.0, 0.0), Vector2(0.013, 0.0), Vector2(0.014, -0.028), Vector2(0.02, -0.036), Vector2(0.034, -0.062),
			Vector2(0.036, -0.08), Vector2(0.026, -0.102), Vector2(0.0, -0.112)]
	var n := 8
	st.set_smooth_group(0)
	for i in prof.size() - 1:
		for k in n:
			var q := []
			for u: Array in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var a: float = TAU * u[1] / n
				var pr: Vector2 = prof[u[0]]
				q.append(Vector3(cos(a) * pr.x, pr.y, sin(a) * pr.x))
			for t in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[t])
	st.index()
	st.generate_normals()
	return st.commit()


## Un filo: [param ancore] sono i punti dove è attaccato, [posizione (nel sistema del nodo), metri lungo il tratto], in
## ordine; fra uno e l'altro il cavo fa pancia di [param pancia] m ogni 5 m di campata. Un terzo valore, se c'è, dice quanto è
## grosso il sostegno (m dal centro): lì dentro niente lampadine. [param morte]: quante sono bruciate (0-1): restano appese, spente.
func aggiungi_filo(nome: StringName, ancore: Array, pancia := 0.2, morte := 0.0) -> void:
	if ancore.size() < 2:
		return
	if _mesh_lampadina == null:
		_mesh_lampadina = _lampadina()
	var f := Filo.new()
	var resto := PASSO * 0.5
	for i in ancore.size() - 1:
		var a: Vector3 = ancore[i][0]
		var b: Vector3 = ancore[i + 1][0]
		var lungo := a.distance_to(b)
		var giu := pancia * lungo / 5.0
		var curva := func(t: float) -> Vector3: return a.lerp(b, t) + Vector3.DOWN * giu * 4.0 * t * (1.0 - t)
		var n := maxi(4, int(lungo / 0.5))
		for k in n:
			_cavo(curva.call(float(k) / n), curva.call(float(k + 1) / n))
		while resto < lungo:
			var t := resto / lungo
			if resto < (ancore[i][2] if ancore[i].size() > 2 else 0.0) or lungo - resto < (ancore[i + 1][2] if ancore[i + 1].size() > 2 else 0.0):
				resto += PASSO
				continue
			f.pos.append((curva.call(t) as Vector3) + Vector3.DOWN * 0.004)
			f.s.append(lerpf(ancore[i][1], ancore[i + 1][1], t))
			resto += PASSO
		resto -= lungo
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _mesh_lampadina
	mm.instance_count = f.pos.size()
	var xf: Array[Transform3D] = []
	for i in f.pos.size():
		var storta := Basis(Vector3(sin(i * 12.9), 0.0, cos(i * 7.3)).normalized(), 0.12 * sin(i * 3.7))
		xf.append(Transform3D(storta, f.pos[i]))
		mm.set_instance_transform(i, xf[i])
		var bruciata := fposmod(sin((i + 1) * 12.9898 + f.s[i] * 4.1) * 43758.5453, 1.0) < morte
		mm.set_instance_custom_data(i, Color(f.s[i], 1.0 if bruciata else 0.0, 0.0, 0.0))
	f.mm = MultiMeshInstance3D.new()
	f.mm.name = "Lampadine" + String(nome)
	f.mm.multimesh = mm
	f.mm.set_meta(&"trasformazioni", xf)      # (per il controllo di posizionamento, senza schermo)
	f.mm.material_override = _mat_lampadina
	f.mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f.mm)
	fili[nome] = f


## Un pezzo di cavo: tre facce sottili (8 mm).
func _cavo(a: Vector3, b: Vector3) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP).normalized() * 0.004
	var w := d.cross(u).normalized() * 0.004
	var giro := [u + w * 0.6, -u + w * 0.6, -w]
	for k in 3:
		var p: Vector3 = giro[k]
		var q: Vector3 = giro[(k + 1) % 3]
		_cavi.set_normal(((p + q) * 0.5).normalized())
		for v: Vector3 in [a + p, b + q, a + q, a + p, b + p, b + q]:
			_cavi.add_vertex(v)


## Un palo di ferro dipinto col gancio in cima: ritorna dove si attacca il filo.
func palo(piede: Vector3) -> Vector3:
	_pali_xf.append(Transform3D(Basis(), piede))
	return piede + Vector3.UP * (PALO_ALTO - 0.03)


## Finiti i fili: un nodo per i pali e uno per i cavi.
func chiudi() -> void:
	var nero := StandardMaterial3D.new()
	nero.albedo_color = Color(0.03, 0.03, 0.032)
	nero.roughness = 0.7
	var c := MeshInstance3D.new()
	c.name = "Cavi"
	c.mesh = _cavi.commit()
	c.material_override = nero
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	if _pali_xf.is_empty():
		return
	var st := SurfaceTool.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.02
	cil.bottom_radius = 0.024
	cil.height = PALO_ALTO
	cil.radial_segments = 8
	cil.rings = 0
	st.append_from(cil, 0, Transform3D(Basis(), Vector3.UP * PALO_ALTO * 0.5))
	var piastra := CylinderMesh.new()
	piastra.top_radius = 0.07
	piastra.bottom_radius = 0.09
	piastra.height = 0.02
	piastra.radial_segments = 10
	piastra.rings = 0
	st.append_from(piastra, 0, Transform3D(Basis(), Vector3.UP * 0.01))
	var verde := StandardMaterial3D.new()
	verde.albedo_color = Color(0.22, 0.2, 0.17)
	verde.metallic = 0.4
	verde.roughness = 0.65
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = _pali_xf.size()
	for i in _pali_xf.size():
		mm.set_instance_transform(i, _pali_xf[i])
	var p := MultiMeshInstance3D.new()
	p.name = "PaliLampadine"
	p.multimesh = mm
	p.set_meta(&"trasformazioni", _pali_xf)
	p.material_override = verde
	add_child(p)


## Una corsa lungo [param pezzi] ([nome del filo, da (m), a (m)], anche all'indietro), a [param velocita] m/s. Alla fine
## sfuma negli ultimi [param sfuma] m; con 0 muore di colpo a metà strada.
func corri(pezzi: Array, velocita := 9.0, sfuma := 4.0) -> void:
	_spegni_strisce()
	_pezzi = pezzi.filter(func(p: Array) -> bool: return fili.has(p[0]) and absf(p[2] - p[1]) > 0.05)
	_i = 0
	_fatti = 0.0
	_totale_fatti = 0.0
	_tot = 0.0
	for p: Array in _pezzi:
		_tot += absf(p[2] - p[1])
	_vel = velocita
	_sfuma = sfuma
	_ultimo_tic = 0
	in_corsa = not _pezzi.is_empty()
	for l in _luci:
		l.visible = in_corsa
	if not in_corsa:
		arrivata.emit()


## Si spegne adesso.
func ferma() -> void:
	in_corsa = false
	_spegni_strisce()
	for l in _luci:
		l.visible = false


## Quanto resta acceso tutto il filo [param nome] (0-1).
func fisso(nome: StringName, forza: float) -> void:
	if fili.has(nome):
		(fili[nome] as Filo).mm.set_instance_shader_parameter(&"fisso", forza)


## Dove sta la testa adesso (globale).
func testa() -> Vector3:
	return to_global(_punto(0.0))


func _punto(indietro: float) -> Vector3:
	var i := _i
	var m := _fatti - indietro
	while m < 0.0 and i > 0:
		i -= 1
		m += absf(_pezzi[i][2] - _pezzi[i][1])
	if i >= _pezzi.size():
		return Vector3.ZERO
	var p: Array = _pezzi[i]
	return (fili[p[0]] as Filo).punto(p[1] + signf(p[2] - p[1]) * maxf(m, 0.0))


func _spegni_strisce() -> void:
	for f: Filo in fili.values():
		f.mm.set_instance_shader_parameter(&"corsa", Vector4(-1000.0, 1.0, 1.2, 0.0))


func _process(delta: float) -> void:
	if not in_corsa:
		return
	_fatti += _vel * delta
	_totale_fatti += _vel * delta
	while _i < _pezzi.size() and _fatti > absf(_pezzi[_i][2] - _pezzi[_i][1]):
		_fatti -= absf(_pezzi[_i][2] - _pezzi[_i][1])
		_i += 1
	if _i >= _pezzi.size():
		ferma()
		arrivata.emit()
		return
	_forza = smoothstep(0.0, 1.2, _totale_fatti)
	if _sfuma > 0.0:
		_forza *= smoothstep(0.0, _sfuma, _tot - _totale_fatti)
	_spegni_strisce()
	# la testa sul suo filo, e la coda che resta su quello di prima
	for j in [_i - 1, _i]:
		if j < 0:
			continue
		var p: Array = _pezzi[j]
		var verso := signf(p[2] - p[1])
		var m := _fatti if j == _i else absf(p[2] - p[1]) + _fatti
		(fili[p[0]] as Filo).mm.set_instance_shader_parameter(&"corsa", Vector4(p[1] + verso * m, verso, 1.2, _forza))
	# la luce salta da una lampadina all'altra: non un faretto che scivola, un tic alla volta
	var lamp := int(_totale_fatti / PASSO)
	var dentro := _totale_fatti / PASSO - lamp
	for i in 3:
		var l := _luci[i]
		l.position = _punto([dentro * PASSO, dentro * PASSO + 0.9, dentro * PASSO + 2.0][i]) + Vector3.DOWN * 0.1
		l.light_energy = energia * _forza * [1.0 - 0.25 * dentro, 0.35, 0.12][i]
	if lamp != _ultimo_tic:
		_ultimo_tic = lamp
		tic.emit(to_global(_luci[0].position))
