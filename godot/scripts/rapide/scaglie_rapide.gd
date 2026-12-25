class_name ScaglieRapide
extends MultiMeshInstance3D
## Pezzi di cielo per terra: la tela è vecchia e si sfoglia. Scaglie grandi come piatti, dipinte da un lato e grezze dall'altro, più
## fitte sotto lo strappo del sole e lungo la tela. Scrocchiano sotto i piedi. Una MultiMesh sola; il colore è quello della fascia di
## cielo da cui sono cadute. Seme fisso: stanno sempre negli stessi posti.

const QUANTE := 340
## Colori del cielo dipinto dal basso in alto (la stessa scala del tramonto in cielo_rapide.gdshaderinc, a vernice spenta).
const TINTE := [Color(0.62, 0.24, 0.035), Color(0.44, 0.12, 0.018), Color(0.20, 0.055, 0.020), Color(0.030, 0.042, 0.048)]

var _punti := PackedVector3Array()
var _ultimo := Vector3.INF


func prepara(z: RapideGioco) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _forma()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/rapide/shader/scaglia.gdshader")
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rng := RandomNumberGenerator.new()
	rng.seed = 34
	var posti: Array[Transform3D] = []
	var tinte: PackedColorArray = []
	var prove := 0
	while posti.size() < QUANTE and prove < QUANTE * 9:
		prove += 1
		if prove % 220 == 0:
			await z.respiro()
		# due su tre sotto il sole e lo strappo, le altre dove porta la strada
		var g := rng.randfn(-6.0, 26.0) if rng.randf() < 0.66 else rng.randf_range(-150.0, 95.0)
		var r := 20.9 - absf(rng.randfn(0.0, 3.4))
		var q := PiantaRapide.pol(g, r, 0.0)
		var p := _poggia(z, q.x, q.z)
		if p.is_empty():
			continue
		var n: Vector3 = p[1]
		var b := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, rng.randf() * TAU)
		if rng.randf() < 0.38:
			b = b * Basis(Vector3.RIGHT, PI)
		var k := rng.randf_range(0.35, 1.0)
		k *= k
		k = lerpf(0.07, 0.24, k)
		posti.append(Transform3D(b.scaled_local(Vector3(k, k, k * rng.randf_range(0.6, 1.0))), (p[0] as Vector3) + n * 0.006))
		var v := rng.randf() * 2.2
		tinte.append((TINTE[int(v)] as Color).lerp(TINTE[int(v) + 1], fmod(v, 1.0)) * rng.randf_range(0.75, 1.15))
	multimesh.instance_count = posti.size()
	for i in posti.size():
		multimesh.set_instance_transform(i, posti[i])
		multimesh.set_instance_color(i, tinte[i])
		_punti.append(posti[i].origin)
	var pl := GameState.player
	if pl and pl.has_signal(&"footstep"):
		pl.footstep.connect(_passo)


## Dove si posa una scaglia, e la pendenza: solo sulla roccia asciutta e quasi piana (un vuoto se lì non può stare).
func _poggia(z: RapideGioco, x: float, zz: float) -> Array:
	var o := z.global_position
	var sp := get_world_3d().direct_space_state
	var ps: Array[Vector3] = []
	for d: Vector2 in [Vector2(0, 0), Vector2(0.14, 0.0), Vector2(-0.07, 0.12), Vector2(-0.07, -0.12)]:
		var da := o + Vector3(x + d.x, 3.2, zz + d.y)
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + Vector3.DOWN * 8.0, Layers.WORLD))
		if h.is_empty() or h["collider"] != z.guscio.corpo:
			return []
		ps.append(h["position"] - o)
	var n := (ps[2] - ps[1]).cross(ps[3] - ps[1])
	n = n.normalized() * signf(n.y)
	var centro := (ps[1] + ps[2] + ps[3]) / 3.0
	if n.y < 0.88 or absf(centro.y - ps[0].y) > 0.02 or ps[0].y > 1.6:
		return []
	var pelo := PiantaRapide.pelo_laguna(Vector3(x, 0, zz))
	if not is_nan(pelo) and ps[0].y < pelo + 0.1 or PiantaRapide.bagnato(ps[0]):
		return []
	return [Vector3(x, maxf(ps[0].y, centro.y), zz), n]


## Un pezzo di tela strappato: sette lati storti, appena imbarcato.
func _forma() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := [1.0, 0.72, 0.93, 0.60, 0.98, 0.78, 0.85]
	for i in 7:
		for q: int in [-1, i, i + 1]:
			var a := TAU * float(q % 7) / 7.0
			var p := Vector3.ZERO if q < 0 else Vector3(cos(a) * float(r[q % 7]), 0.035 + 0.03 * cos(a * 2.0), sin(a) * float(r[q % 7]))
			st.set_uv(Vector2(p.x, p.z))
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	return st.commit()


## Scrocchiano.
func _passo(_s: StringName, _b: bool, forza: float) -> void:
	var z := get_parent() as Node3D
	var p := GameState.player.global_position - z.global_position
	for q in _punti:
		if absf(q.x - p.x) < 0.3 and absf(q.z - p.z) < 0.3 and absf(q.y - p.y) < 0.5:
			if q != _ultimo:
				_ultimo = q
				Audio.suona(&"film_scricchiola", z.global_position + q, -10.0 + 4.0 * forza, randf_range(0.8, 1.25))
			return
