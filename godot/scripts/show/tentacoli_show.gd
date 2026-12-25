class_name TentacoliShow
extends Node3D
## I tentacoli con cui lei tiene i suoi due gommoni: due per gommone, partono da lei sotto il pelo, salgono sul tubolare e lo
## abbracciano. Si srotolano quando li posa e si riallungano quando se li riprende.

const LATI := 7
const PUNTI := 26
const PER_GOMMONE := 2

var zona: Node3D
var _mi: MeshInstance3D
var _k: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]


func _ready() -> void:
	_mi = MeshInstance3D.new()
	_mi.name = "Medusa_abbraccio"
	_mi.mesh = ImmediateMesh.new()
	_mi.material_override = load("res://assets/models/medusa/medusa_tentacoli_bagnata.tres")
	add_child(_mi)


func _process(delta: float) -> void:
	if zona == null or not zona.pronta:
		return
	var im := _mi.mesh as ImmediateMesh
	im.clear_surfaces()
	var su: bool = (zona.lei.modo == LeiShow.Modo.SU or zona.rete.fase == ReteShow.Fase.CULLA) and not zona.lei.corpo == null
	var tubi: Array[PackedVector3Array] = []
	for i in range(1, 5):
		var tiene: bool = su and zona.rete.canotti[i] == ReteShow.Canotto.CULLA and zona.rete.scivola[i] > 0.6 \
				and zona.lei._pos.distance_to(zona.rete.posto_canotto(i)) < 8.5
		_k[i] = move_toward(_k[i], 1.0 if tiene else 0.0, delta * (1.1 if tiene else 1.8))
		if _k[i] > 0.02 and zona.lei.corpo.visible:
			for n in PER_GOMMONE:
				tubi.append(_strada(i, n))
	_mi.visible = not tubi.is_empty()
	if tubi.is_empty():
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in tubi:
		_tubo(im, t)
	im.surface_end()


## Il percorso di un tentacolo: da lei, sott'acqua, fino al tubolare; lo scavalca e gli si chiude attorno.
func _strada(i: int, n: int) -> PackedVector3Array:
	var g: GommoneShow = zona.gommoni[i]
	var c := g.posizione()
	var da: Vector3 = zona.lei._pos
	var verso := Vector3(c.x - da.x, 0, c.z - da.z)
	var lato := verso.normalized()
	var perp := Vector3(-lato.z, 0, lato.x)
	var t := Time.get_ticks_msec() * 0.001
	# dove scavalca: due punti del tubolare, a 35 gradi dalla linea che va a lei
	var ang := deg_to_rad(38.0) * (1.0 if n == 0 else -1.0) + 0.04 * sin(t * 1.1 + i + n)
	var fuori := (-lato).rotated(Vector3.UP, ang)
	var anello := c + fuori * GommoneShow.R
	var pelo := ReteShow.PELO
	var qui := 1.0 if n == 0 else -1.0
	var chiave := PackedVector3Array([
		_largo(Vector3(da.x, pelo - 0.95, da.z) + perp * 0.35 * qui),
		_largo(Vector3(da.x, pelo - 0.85, da.z).lerp(anello, 0.45) + Vector3.DOWN * 0.75 + perp * 0.25 * sin(t * 0.9 + n * 2.0)),
		anello + fuori * 0.66 + Vector3.UP * -0.34,
	])
	# poi segue il tondo del tubolare, appoggiato: da fuori, sopra, fino a chiudersi dentro
	# (nelle coordinate del gommone: lui dondola e pende, il tentacolo gli resta addosso)
	var gt: Transform3D = g.corpo.transform
	var dir := gt.basis.inverse() * fuori
	dir = Vector3(dir.x, 0, dir.z).normalized()
	var cuore := gt * (dir * GommoneShow.R + Vector3.UP * GommoneShow.T)
	var alto := gt.basis.y
	dir = gt.basis * dir
	for k in 7:
		var a := deg_to_rad(lerpf(-28.0, 146.0, k / 6.0))
		chiave.append(cuore + (dir * cos(a) + alto * sin(a)) * (GommoneShow.T + lerpf(0.075, 0.05, k / 6.0)))
	var curva := Curve3D.new()
	for k in chiave.size():
		var prima := chiave[maxi(k - 1, 0)]
		var dopo := chiave[mini(k + 1, chiave.size() - 1)]
		var tan := (dopo - prima) * 0.22
		curva.add_point(chiave[k], -tan, tan)
	var lungo := curva.get_baked_length() * smoothstep(0.0, 1.0, _k[i])
	var out := PackedVector3Array()
	for k in PUNTI + 1:
		out.append(curva.sample_baked(lungo * k / PUNTI, true))
	return out


## Lontano dall'isola e dalla sua scaletta: mai a meno di 2,75 m dal centro.
static func _largo(q: Vector3) -> Vector3:
	var r := Vector2(q.x, q.z)
	if r.length() >= 2.75 or r.length() < 0.01:
		return q
	r = r.normalized() * 2.75
	return Vector3(r.x, q.y, r.y)


func _tubo(im: ImmediateMesh, p: PackedVector3Array) -> void:
	var su := Vector3.UP
	var cerchi: Array = []
	for k in p.size():
		var dir := (p[mini(k + 1, p.size() - 1)] - p[maxi(k - 1, 0)]).normalized()
		if dir.length() < 0.5:
			dir = Vector3.UP
		var u := dir.cross(su)
		u = u.normalized() if u.length() > 0.05 else dir.cross(Vector3.RIGHT).normalized()
		var v := u.cross(dir)
		su = v
		var r := lerpf(0.085, 0.022, float(k) / (p.size() - 1))
		var c := []
		for l in LATI + 1:
			var a := TAU * l / LATI
			var n := u * cos(a) + v * sin(a)
			c.append([p[k] + n * r, n, Vector2(float(l) / LATI, float(k) * 0.12)])
		cerchi.append(c)
	for k in p.size() - 1:
		for l in LATI:
			for q: Array in [cerchi[k][l], cerchi[k + 1][l], cerchi[k + 1][l + 1], cerchi[k][l], cerchi[k + 1][l + 1], cerchi[k][l + 1]]:
				im.surface_set_normal(q[1])
				im.surface_set_uv(q[2])
				im.surface_add_vertex(q[0])
