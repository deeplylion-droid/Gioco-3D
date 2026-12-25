class_name TuboRapide
extends Node3D
## Il tubo di bambù della gola: corre lungo la parete di fuori, sopra la testa, e scende a ognuna delle quattro pozze. Quando lei va da
## una all'altra il gorgoglio passa di lì ([method corre]): si sente sopra di sé, si supera, e si sa a quale pozza sta arrivando.

const ALTO := 2.45
const RAGGIO := 0.055

var zona: RapideGioco
var linea := PackedVector3Array()      # i giunti, dalla bocca al fondo (R)
var discese := {}                      # pozza -> indice in linea
var _mesh: MeshInstance3D
var _trema := 0.0
var _dov_e := 0


func prepara(z: RapideGioco) -> void:
	zona = z
	var via := PiantaRapide.strada("GOLA")
	var c := Curve3D.new()
	for p in via:
		c.add_point(p)
	var o := z.global_position
	var sp := get_world_3d().direct_space_state
	var normali := PackedVector3Array()
	var lungo := c.get_baked_length()
	# (un punto ogni 25 cm sulla parete, poi si tengono i giunti che servono: dove la roccia fa la pancia il tubo la segue)
	var m := 0.8
	while m < lungo - 0.4:
		var p := c.sample_baked(m)
		var d := c.sample_baked(minf(m + 0.3, lungo)) - c.sample_baked(maxf(m - 0.3, 0.0))
		# fuori: dalla parte opposta al vulcano
		var n := Vector3(-d.z, 0, d.x).normalized()
		var cc := PiantaRapide.centro()
		if n.dot(p - Vector3(cc.x, p.y, cc.y)) < 0.0:
			n = -n
		var da := o + p + Vector3.UP * ALTO
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + n * 4.0, Layers.WORLD))
		if not h.is_empty():
			linea.append(h["position"] - o + (h["normal"] as Vector3) * (RAGGIO + 0.03))
			normali.append(h["normal"])
		m += 0.25
	if linea.size() < 3:
		return
	var giunti := PackedVector3Array([linea[0]])
	var nn := PackedVector3Array([normali[0]])
	var i0 := 0
	while i0 < linea.size() - 1:
		var j := mini(i0 + 4, linea.size() - 1)
		while j > i0 + 1 and not _libero(linea, normali, i0, j):
			j -= 1
		giunti.append(linea[j])
		nn.append(normali[j])
		i0 = j
	linea = giunti
	normali = nn
	var bambu := StandardMaterial3D.new()
	bambu.albedo_color = Color(0.33, 0.22, 0.085)
	bambu.roughness = 0.55
	var pezzi := []
	for i in linea.size():
		# la staffa, dentro la roccia: una ogni due giunti
		if i % 2 == 0:
			pezzi.append(_canna(linea[i], linea[i] - normali[i] * 0.22, 0.02))
		if i > 0:
			pezzi.append(_canna(linea[i - 1], linea[i], RAGGIO))
			var q := linea[i - 1].lerp(linea[i], 0.5)
			var v := (linea[i] - linea[i - 1]).normalized() * 0.012
			pezzi.append(_canna(q - v, q + v, RAGGIO + 0.009))
	# i due capi entrano nella parete
	pezzi.append(_canna(linea[0], linea[0] - normali[0] * 0.5, RAGGIO))
	pezzi.append(_canna(linea[-1], linea[-1] - normali[-1] * 0.5, RAGGIO))
	for k in GolaRapide.ORDINE:
		var c0: Vector3 = PiantaRapide.pozze()[k]["centro"]
		var meglio := 0
		for i in linea.size():
			if Vector2(linea[i].x - c0.x, linea[i].z - c0.z).length() < Vector2(linea[meglio].x - c0.x, linea[meglio].z - c0.z).length():
				meglio = i
		discese[k] = meglio
		# giù lungo la parete fino a terra: di sotto, dentro la roccia, arriva alla pozza
		var su := linea[meglio]
		var giu := su
		for i in 10:
			var da2 := o + Vector3(su.x, su.y - 0.24 * (i + 1), su.z) + normali[meglio] * 0.9
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(da2, da2 - normali[meglio] * 2.5, Layers.WORLD))
			if h.is_empty():
				break
			var q: Vector3 = h["position"] - o + (h["normal"] as Vector3) * (RAGGIO + 0.01)
			pezzi.append(_canna(giu, q, RAGGIO * 0.8))
			giu = q
			if q.y < z.guscio.a_terra(q.x + normali[meglio].x * 0.15, q.z + normali[meglio].z * 0.15, q.y + 0.6) + 0.12:
				break
		pezzi.append(_canna(giu, giu + Vector3.DOWN * 0.4 - normali[meglio] * 0.1, RAGGIO * 0.8))
	_mesh = z.guscio.unisci(pezzi, bambu, "Tubo_bambu", true, self)


## Vero se la canna dritta da un punto all'altro non entra nella parete nei punti di mezzo.
static func _libero(p: PackedVector3Array, n: PackedVector3Array, i: int, j: int) -> bool:
	for k in range(i + 1, j):
		var q := Geometry3D.get_closest_point_to_segment(p[k], p[i], p[j])
		if (q - p[k]).dot(n[k]) < -0.025:
			return false
	return true


static func _canna(a: Vector3, b: Vector3, r: float) -> Array:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = maxf(a.distance_to(b), 0.01)
	c.radial_segments = 8
	c.rings = 1
	var v := (b - a).normalized()
	var q := Quaternion(Vector3.UP, v) if v.dot(Vector3.UP) > -0.999 else Quaternion(Vector3.RIGHT, PI)
	return [c, Transform3D(Basis(q), (a + b) * 0.5)]


## Il gorgoglio corre fino alla pozza [param k], da dov'era l'ultima volta.
func corre(k: StringName, secondi := 1.6) -> void:
	if not discese.has(k):
		return
	var a := _dov_e
	var b: int = discese[k]
	_dov_e = b
	if a == b:
		a = clampi(b - 6 if b >= 6 else b + 6, 0, linea.size() - 1)
	var s := Audio.suona(&"gorgoglio_tubo", zona.to_global(linea[a]), 0.0) as Node3D
	_trema = secondi
	if s == null:
		return
	var tw := s.create_tween()
	var passo := 1 if b > a else -1
	var n := absi(b - a)
	for i in n:
		tw.tween_property(s, ^"global_position", zona.to_global(linea[a + passo * (i + 1)]), secondi * 0.8 / n)
	tw.tween_property(s, ^"global_position", zona.to_global(PiantaRapide.pozze()[k]["centro"]), secondi * 0.2)


func _process(delta: float) -> void:
	if _trema <= 0.0 or _mesh == null:
		return
	_trema -= delta
	_mesh.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.004 if _trema > 0.0 else Vector3.ZERO
