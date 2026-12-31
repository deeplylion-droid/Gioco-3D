class_name PubblicoCartone
extends Node3D
## Settantatré bambini di cartone col cappellino, seduti in sei file, e un posto vuoto in prima fila. Guardano il palco;
## quando non li vedi da almeno mezzo secondo si voltano verso di te. Otto figure (assets_src/show/genera_cartone.py) in
## otto MultiMesh. Non stanno nel gruppo «bambini»: sono cartone, lei viene lo stesso.

const PASSO := 0.70
const PER_LATO := 7
## Il posto vuoto: prima fila, a destra del corridoio, il primo.
const VUOTO := Vector2i(0, 7)
const QUANTI := 73
## I posti dei quattro veri (fila, colonna): sparsi, mai in prima fila.
const VERI: Array[Vector2i] = [Vector2i(1, 9), Vector2i(2, 4), Vector2i(3, 11), Vector2i(4, 2)]
## Quanto stanno in avanti, sul piano della seduta, le sagome: più indietro il guscio sale.
const AVANTI := 0.04
## Quanto stanno in su, in avanti e girati (gradi) sul loro sedile: ognuno ha una testa di un'altra forma, e non deve entrare nello
## schienale.
const SEDUTI: Array[Vector3] = [Vector3(0.06, 0.18, 0.0), Vector3(0.06, 0.18, 0.0), Vector3(0.06, 0.18, 0.0), Vector3(0.04, 0.13, 0.0)]
var posti_veri: Array[Vector3] = []

@export var si_girano := true

## Un posto: {pos (il piano del sedile, locale), fila, col, tipo, giro, voltato, attesa}
var posti: Array = []
var vuoto := Vector3.ZERO
var _mm: Array[MultiMesh] = []
var _mmi: Array[MultiMeshInstance3D] = []
var _fuori_vista := 0.0
var _voltati := false
var _verso := Vector3(0, 0, -30)
## In piedi sul bordo dell'acqua (la prima fila): dall'isola li hai visti voltati, ti rigiri un attimo, e sono lì. Restano
## seduti quelli che starebbero davanti alla scaletta e all'approdo dell'ultimo salto.
var in_piedi := false
var _visti := false


## I sedili (posizione del piano, fila, colonna), uguali per il pubblico e per l'arredo.
static func sedili() -> Array:
	var out := []
	for f in StrutturaShow.FILE:
		for c in PER_LATO * 2:
			var lato := -1.0 if c < PER_LATO else 1.0
			var k := (PER_LATO - 1 - c) if c < PER_LATO else (c - PER_LATO)
			# nell'ultima fila a destra c'è il castello del seguipersona
			if f == StrutturaShow.FILE - 1 and lato > 0.0 and k < 6:
				continue
			var y := StrutturaShow.FILA_H * (f + 1)
			out.append({"pos": Vector3(lato * (1.15 + k * PASSO), y + 0.44, StrutturaShow.TRIBUNA_Z + f * StrutturaShow.FILA_P + 0.72),
					"fila": f, "col": c})
	return out


func _ready() -> void:
	var f := FileAccess.open("res://assets/show/cartone.json", FileAccess.READ)
	var dati: Array = JSON.parse_string(f.get_as_text())
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/show/cartone.jpg")
	mat.roughness = 0.92
	mat.metallic_specular = 0.2
	var retro := StandardMaterial3D.new()
	retro.albedo_texture = load("res://assets/show/cartone_retro.jpg")
	retro.albedo_color = Color(0.86, 0.90, 0.92)
	retro.roughness = 0.95
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for s: Dictionary in sedili():
		if Vector2i(s["fila"], s["col"]) == VUOTO:
			vuoto = s["pos"]
			continue
		if Vector2i(s["fila"], s["col"]) in VERI:
			posti_veri.append(s["pos"])
			continue
		s["tipo"] = (int(s["fila"]) * 5 + int(s["col"]) * 3 + rng.randi_range(0, 2)) % 8
		s["storto"] = rng.randf_range(-0.09, 0.09)
		s["pende"] = rng.randf_range(-0.05, 0.05)
		s["scala"] = rng.randf_range(0.80, 1.04)
		if s["scala"] < 0.92:  # (i più piccoli nel sedile ballano: stanno più storti)
			s["storto"] *= 1.6
			s["pende"] *= 2.4
		s["giro"] = 0.0
		s["su"] = _sul_sedile(s)
		posti.append(s)
	for t in 8:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _montante(_figura(dati[t], mat, retro, t), t)
		var n := 0
		for s in posti:
			if s["tipo"] == t:
				s["i"] = n
				n += 1
		mm.instance_count = n
		var mi := MultiMeshInstance3D.new()
		mi.name = "Cartoni%d" % t
		mi.multimesh = mm
		add_child(mi)
		_mm.append(mm)
		_mmi.append(mi)
	_scrivi()


## La sagoma ritagliata, spessa 6 mm: la faccia guarda −Z (il palco), il retro è cartone nudo.
func _figura(d: Dictionary, faccia: Material, retro: Material, t := 0) -> ArrayMesh:
	var pts := PackedVector2Array()
	for q in d["contorno"]:
		pts.append(Vector2(q[0], q[1]))
	var uv := PackedVector2Array()
	for q in d["uv"]:
		uv.append(Vector2(q[0], q[1]))
	# la base segue la conca del sedile
	var stampa := _affine(pts, uv)
	for i in pts.size():
		pts[i] = Vector2(pts[i].x, maxf(pts[i].y, _conca(pts[i].x)))
		uv[i] = stampa * pts[i]
	# una su due ha un angolo piegato all'indietro: si vede la stampa
	var lembo := PackedVector2Array()
	var dir := Vector2(1.0 if t % 4 < 2 else -1.0, 0.35 + 0.1 * (t % 3)).normalized()
	var orlo := 0.0
	if t % 2 == 1:
		orlo = -INF
		for q in pts:
			orlo = maxf(orlo, q.dot(dir))
		orlo -= 0.075
		var su := dir.orthogonal() * 3.0
		var oltre := PackedVector2Array([dir * orlo - su, dir * orlo + su, dir * (orlo + 3.0) + su, dir * (orlo + 3.0) - su])
		var resto := Geometry2D.clip_polygons(pts, oltre)
		var via := Geometry2D.intersect_polygons(pts, oltre)
		if resto.size() == 1 and via.size() >= 1:
			var a := _affine(pts, uv)
			lembo = via[0]
			pts = resto[0]
			uv.clear()
			for q in pts:
				uv.append(a * q)
			d = d.duplicate()
			d["affine"] = a
	var tri := Geometry2D.triangulate_polygon(pts)
	var am := ArrayMesh.new()
	for lato in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var z := -0.003 if lato == 0 else 0.003
		for k in range(0, tri.size(), 3):
			var giro := [tri[k], tri[k + 1], tri[k + 2]]
			var orario := (pts[giro[1]] - pts[giro[0]]).cross(pts[giro[2]] - pts[giro[0]]) < 0.0
			# (Godot: faccia davanti in senso orario; la faccia si guarda da −Z, quindi x si specchia)
			if orario != (lato == 0):
				giro.reverse()
			for i: int in giro:
				st.set_normal(Vector3(0, 0, -1.0 if lato == 0 else 1.0))
				st.set_uv(uv[i] if lato == 0 else pts[i] * 1.3)
				st.add_vertex(Vector3(-pts[i].x, pts[i].y, z))
		if lato == 1:
			for i in pts.size():
				var a := pts[i]
				var b := pts[(i + 1) % pts.size()]
				var n := Vector3(-(b - a).orthogonal().x, (b - a).orthogonal().y, 0).normalized()
				for v: Array in [[a, -0.003], [b, -0.003], [b, 0.003], [a, -0.003], [b, 0.003], [a, 0.003]]:
					st.set_normal(n)
					st.set_uv(Vector2.ZERO)
					st.add_vertex(Vector3(-(v[0] as Vector2).x, (v[0] as Vector2).y, v[1]))
		st.set_material(faccia if lato == 0 else retro)
		st.commit(am)
	if lembo.size() >= 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var idx := Geometry2D.triangulate_polygon(lembo)
		for k in range(0, idx.size(), 3):
			var v := []
			for j in 3:
				var q := lembo[idx[k + j]]
				var fuori := q.dot(dir) - orlo
				var g := q - dir * fuori * 1.94
				v.append([Vector3(-g.x, g.y, 0.0035 + fuori * 0.24), d["affine"] * q])
			if ((v[2][0] - v[0][0]) as Vector3).cross(v[1][0] - v[0][0]).z < 0.0:
				v.reverse()
			for w: Array in v:
				st.set_normal(Vector3(0, 0, 1))
				st.set_uv(w[1])
				st.add_vertex(w[0])
		st.set_material(faccia)
		st.commit(am)
	return am


## Da punto della sagoma a punto della stampa: i tre vertici più larghi bastano.
func _affine(p: PackedVector2Array, u: PackedVector2Array) -> Transform2D:
	var b := 0
	var c := 0
	for i in p.size():
		if p[i].distance_to(p[0]) > p[b].distance_to(p[0]):
			b = i
	for i in p.size():
		if absf((p[i] - p[0]).cross(p[b] - p[0])) > absf((p[c] - p[0]).cross(p[b] - p[0])):
			c = i
	var da := Transform2D(p[b] - p[0], p[c] - p[0], p[0])
	return Transform2D(u[b] - u[0], u[c] - u[0], u[0]) * da.affine_inverse()


## La base della sagoma, ritagliata: dritta per quattordici centimetri in mezzo (così sta in piedi anche per terra), poi sale coi fianchi del
## sedile. (Tutta dritta, gli angoli entravano nel guscio.)
static func _conca(x: float) -> float:
	return 0.56 * maxf(minf(x * x, 0.068) - 0.0049, 0.0)


## Di quanto si alza, girata e grande com'è, per toccare il sedile senza entrarci.
static func _sul_sedile(s: Dictionary) -> float:
	var b := _basi(s)
	var su := -INF
	for k in 55:
		var x := lerpf(-0.27, 0.27, k / 54.0)
		var q := b * Vector3(x, _conca(x), 0.0)
		if absf(q.x) <= ArredoShow.GUSCIO_LARGO:
			su = maxf(su, ArredoShow.quota_sedile(q.x, q.z + AVANTI) - q.y)
	return su + 0.0005


static func _basi(s: Dictionary) -> Basis:
	var b := Basis(Vector3.UP, float(s["giro"]) + float(s["storto"])) * Basis(Vector3.RIGHT, float(s["pende"]) * 0.6)
	return b.scaled(Vector3.ONE * float(s["scala"]))


func _posa(s: Dictionary) -> Transform3D:
	if Vector2i(s["fila"], s["col"]) == CADUTO:
		return Transform3D((Basis(Vector3.UP, 0.35) * Basis(Vector3.FORWARD, Vector3.LEFT, Vector3.UP)).scaled(Vector3.ONE * 0.95),
				Vector3(s["pos"].x - 0.42, StrutturaShow.FILA_H * (CADUTO.x + 1) + 0.004, s["pos"].z - 0.08))
	var p: Vector3 = s["pos"] + Vector3(0, s["su"], AVANTI)
	if in_piedi and s["fila"] == 0 and si_alza(s):
		p = Vector3(s["pos"].x, 0.0, 13.75)
	return Transform3D(_basi(s), p)


## Dietro ogni sagoma: il montante di legno, una traversa, due pezzi di nastro da pacchi, ognuna a modo suo.
func _montante(am: ArrayMesh, t: int) -> ArrayMesh:
	var legno := StandardMaterial3D.new()
	legno.albedo_color = Color(0.50, 0.37, 0.23)
	legno.roughness = 0.85
	var nastro := StandardMaterial3D.new()
	nastro.albedo_color = Color(0.70, 0.58, 0.36)
	nastro.roughness = 0.35
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + t
	var x := rng.randf_range(-0.05, 0.05)
	var st := SurfaceTool.new()
	for q: Array in [[Vector3(0.034, 0.44, 0.018), Vector3(x, 0.53, 0.012), rng.randf_range(-0.05, 0.05)],
			[Vector3(0.24, 0.03, 0.014), Vector3(x, rng.randf_range(0.56, 0.61), 0.028), rng.randf_range(-0.12, 0.12)]]:
		var bm := BoxMesh.new()
		bm.size = q[0]
		st.append_from(bm, 0, Transform3D(Basis(Vector3.BACK, q[2]), q[1]))
	st.set_material(legno)
	st.commit(am)
	st = SurfaceTool.new()
	for k in (3 if t == 6 else 2):
		var bm := BoxMesh.new()
		bm.size = Vector3(rng.randf_range(0.13, 0.2), 0.048, 0.002)
		st.append_from(bm, 0, Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5)), Vector3(x, 0.49 + k * (0.19 if t != 6 else 0.13), 0.0222)))
	st.set_material(nastro)
	st.commit(am)
	return am


## Uno è caduto: bocconi per terra di fianco al suo sedile, in fondo alla fila.
const CADUTO := Vector2i(4, 0)


func si_alza(s: Dictionary) -> bool:
	var x: float = s["pos"].x
	return absf(x - ReteShow.SCALETTA_BORDO.x) > 0.75 and absf(x + 1.0) > 0.9 and x > -4.2


func _scrivi() -> void:
	var liste := []
	for t in 8:
		liste.append([])
	for s in posti:
		var tr := _posa(s)
		_mm[s["tipo"]].set_instance_transform(s["i"], tr)
		(liste[s["tipo"]] as Array).append(tr)
	for t in 8:
		_mmi[t].set_meta(&"trasformazioni", liste[t])


## Vero se dalla camera si vede anche solo uno di loro (il volume della tribuna, senza guardare i muri: nel dubbio si vede).
func in_vista() -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return true
	for s in posti:
		if cam.is_position_in_frustum(to_global(s["pos"] + Vector3.UP * 0.5)) or cam.is_position_in_frustum(to_global(s["pos"] + Vector3.UP)):
			return true
	return false


## Voltati verso [param p] (locale), ognuno per conto suo. Solo fuori vista: chi chiama lo controlla.
func volta(p: Vector3) -> void:
	for s in posti:
		var d: Vector3 = p - s["pos"]
		s["giro"] = atan2(-d.x, -d.z)
	_scrivi()


func _process(delta: float) -> void:
	if not si_girano:
		return
	if in_vista():
		_fuori_vista = 0.0
		_visti = _visti or _verso.z > -29.0
		return
	_fuori_vista += delta
	var p := GameState.player
	if _fuori_vista < 0.5 or p == null or not is_instance_valid(p):
		return
	var l := to_local(p.global_position)
	# finché sei fra loro guardano il palco; dall'isola in poi guardano te
	var piedi := in_piedi
	if l.z > 12.0:
		l = Vector3(0, 0, -30)
		_visti = false
		piedi = false
	elif _visti and l.z < 3.0:
		piedi = true
	if piedi != in_piedi:
		in_piedi = piedi
		_verso = l
		volta(l)
	if l.distance_to(_verso) > 0.8:
		_verso = l
		volta(l)
