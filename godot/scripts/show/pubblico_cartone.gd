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
	retro.albedo_color = Color(0.62, 0.60, 0.58)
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
		s["scala"] = rng.randf_range(0.88, 1.04)
		s["giro"] = 0.0
		posti.append(s)
	for t in 8:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _figura(dati[t], mat, retro)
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
func _figura(d: Dictionary, faccia: Material, retro: Material) -> ArrayMesh:
	var pts := PackedVector2Array()
	for q in d["contorno"]:
		pts.append(Vector2(q[0], q[1]))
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
				st.set_uv(Vector2(d["uv"][i][0], d["uv"][i][1]) if lato == 0 else pts[i] * 1.3)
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
	return am


func _posa(s: Dictionary) -> Transform3D:
	var p: Vector3 = s["pos"] + Vector3(0, 0.0, 0.10)
	if in_piedi and s["fila"] == 0 and si_alza(s):
		p = Vector3(s["pos"].x, 0.0, 13.75)
	var b := Basis(Vector3.UP, float(s["giro"]) + float(s["storto"])) * Basis(Vector3.RIGHT, float(s["pende"]) * 0.6)
	return Transform3D(b.scaled(Vector3.ONE * float(s["scala"])), p)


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
