extends Node3D
## La flotta (racconto.md, 6): i fogli bianchi per terra nella sala non sono spazzatura, sono barchette di carta. Tutte con la prua
## dalla stessa parte; una è arancione, e va dalla parte opposta. Innesto della sala: prende i posti dei fogli del kit di
## dettagli (det_foglio_1..4) e li spegne. Indietro: ACCESA = false, o --senza-innesti=30_racconto_flotta.

static var ACCESA := true
## Dove guardano tutte (la prua verso il mare, oltre il muro nord).
const PRUA := Vector3(0, 0, -1)
## Quanto sbandano, a mano di bambino (gradi).
const STORTE := 11.0
## Posti dove il foglio ci stava e la barchetta no (entrava nell'anello della luce, nella panca, in uno scatolone: controllo di
## posizionamento): lì non si mette.
const NIENTE_QUI := [Vector3(0.67, -2.17, 2.87), Vector3(19.39, 0.04, 14.87), Vector3(-19.12, 0.04, 17.52),
	Vector3(14.12, 0.04, 19.27), Vector3(5.43, 0.04, 17.25)]

var barchette: MultiMeshInstance3D
var arancione: MeshInstance3D


func _ready() -> void:
	if not ACCESA:
		return
	var posti: Array[Transform3D] = []
	for i in range(1, 5):
		for n in get_parent().find_children("det_foglio_%d*" % i, "MultiMeshInstance3D", true, false):
			for t: Transform3D in n.get_meta(&"trasformazioni", []):
				posti.append(t)
			(n as Node3D).visible = false
	if posti.is_empty():
		return
	var caso := RandomNumberGenerator.new()
	caso.seed = 1997
	# quella arancione: la più vicina all'ingresso, così è la prima che si incontra
	var prima := 0
	var ingresso := Vector3(0, 0, 30)
	for i in posti.size():
		if posti[i].origin.distance_squared_to(ingresso) < posti[prima].origin.distance_squared_to(ingresso):
			prima = i
	var mesh := barchetta(0.27)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var tr: Array[Transform3D] = []
	for i in posti.size():
		var verso := PRUA.rotated(Vector3.UP, deg_to_rad(caso.randf_range(-STORTE, STORTE)))
		if i == prima:
			verso = -PRUA
		var t := Transform3D(Basis.looking_at(verso, posti[i].basis.y.normalized()).scaled(Vector3.ONE * caso.randf_range(0.85, 1.12)), posti[i].origin)
		if i == prima:
			arancione = MeshInstance3D.new()
			arancione.name = "BarchettaArancione"
			arancione.mesh = mesh
			arancione.material_override = _carta(Color(0.80, 0.27, 0.04))
			arancione.transform = t
			add_child(arancione)
		elif not NIENTE_QUI.any(func(q: Vector3) -> bool: return q.distance_to(t.origin) < 0.25):
			tr.append(t)
	mm.instance_count = tr.size()
	for i in tr.size():
		mm.set_instance_transform(i, tr[i])
	barchette = MultiMeshInstance3D.new()
	barchette.name = "Flotta"
	barchette.multimesh = mm
	barchette.material_override = _carta(Color(0.74, 0.73, 0.68))
	barchette.set_meta(&"trasformazioni", tr)
	barchette.visibility_range_end = 32.0
	# (mai dinamica: larga quanto la sala, faceva ridisegnare al motore tutto il volume del rimbalzo da sei lati a ogni fotogramma,
	# il 96% del fotogramma nel Vulkan software. Così il rimbalzo lo riceve e basta)
	barchette.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	add_child(barchette)


static func _carta(tinta: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tinta
	# (carta passata nella cera, perché galleggi: lucida)
	m.roughness = 0.42
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = tinta * 0.25
	return m


## La barchetta di carta di sempre, lunga [param l], prua verso -Z, che poggia sulla chiglia piatta: due fianchi doppi, le punte alte, la
## vela a triangolo in mezzo. Le pieghe sono spigoli veri.
static func barchetta(l: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := l * 0.5
	var b := l * 0.17                   # mezza larghezza in alto
	var h := l * 0.20                   # il bordo a metà
	var p := l * 0.33                   # le punte
	var prua := Vector3(0, p, -z)
	var poppa := Vector3(0, p, z)
	var c0 := Vector3(0, 0, -z * 0.52)
	var c1 := Vector3(0, 0, z * 0.52)
	for s: float in [-1.0, 1.0]:
		var bordo := Vector3(s * b, h, 0)
		var pancia0 := Vector3(s * b * 0.62, 0.0, -z * 0.30)
		var pancia1 := Vector3(s * b * 0.62, 0.0, z * 0.30)
		var facce := [[prua, bordo, pancia0], [bordo, pancia1, pancia0], [bordo, poppa, pancia1], [prua, pancia0, c0], [poppa, c1, pancia1], [pancia0, pancia1, c1], [pancia0, c1, c0]]
		# il risvolto dentro, un poco più basso
		var dentro := Vector3(s * b * 0.80, h * 0.92, 0)
		facce.append([prua, Vector3(0, 0.002, 0), dentro])
		facce.append([dentro, Vector3(0, 0.002, 0), poppa])
		for f: Array in facce:
			var g: Array = f if s > 0.0 else [f[0], f[2], f[1]]
			for v: Vector3 in g:
				st.set_smooth_group(-1)
				st.add_vertex(v)
	# la vela: il triangolo che resta su in mezzo, doppio
	var cima := Vector3(0, l * 0.40, 0)
	for s: float in [-1.0, 1.0]:
		for v: Vector3 in [cima, Vector3(s * 0.004, 0.004, z * 0.40), Vector3(s * 0.004, 0.004, -z * 0.40)]:
			st.set_smooth_group(-1)
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()
