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
	Vector3(14.12, 0.04, 19.27), Vector3(5.43, 0.04, 17.25),
	Vector3(-8.95, 0.0, 18.45)]     # (l'ultima: lì c'è il tavolino della torta)

var barchette: MultiMeshInstance3D
var arancione: MeshInstance3D
## L'arancione è arrivata davanti a chi gioca e aspetta.
signal arrivata

## In quanti secondi viene, e da quanto vicino all'orlo della piscina bisogna stare perché parta (m).
const VIENE_IN := 40.0
const ORLO := 1.8
## Quanto resta staccata dall'orlo (m), a misura della barchetta.
const TOCCA := 0.15

var _ordine: OrdineSala
var _passo_s := 0.0
var _dove := Vector3.INF
var _aspetta := false
var _verso := Vector3.BACK
var _t := 0.0


## Al buio, con la piscina piena (OrdineSala le ha messe a galla), una torna: parte quando ci si ferma sull'orlo, ci mette quaranta
## secondi, tocca il bordo davanti agli stivali e resta lì. Le altre guardano tutte via.
func _physics_process(delta: float) -> void:
	if arancione == null or GameState.luci != GameState.Luci.BLACKOUT:
		_dove = Vector3.INF
		_aspetta = false
		return
	if _ordine == null:
		_ordine = get_parent().get_node_or_null(^"Gioco/Ordine") as OrdineSala
		if _ordine == null:
			set_physics_process(false)
			return
	var g := GameState.player
	if not _ordine.fatto or _ordine.acqua == null or g == null or not is_instance_valid(g):
		_dove = Vector3.INF
		_aspetta = false
		return
	_t += delta
	var vasca := OrdineSala.PISCINA
	var p := g.global_position
	var riva := Vector3(clampf(p.x, vasca.position.x + TOCCA, vasca.end.x - TOCCA), 0.0, clampf(p.z, OrdineSala.RIVA_MURO + TOCCA + 0.05, vasca.end.y - TOCCA))
	var lontano := Vector2(p.x - riva.x, p.z - riva.z).length()
	if _dove == Vector3.INF:
		if lontano > ORLO or absf(p.y) > 1.0:
			return
		_dove = arancione.global_position
		_verso = -arancione.global_basis.z.normalized()
		_passo_s = maxf(0.05, Vector2(_dove.x - riva.x, _dove.z - riva.z).length() / VIENE_IN)
	var via := Vector3(riva.x - _dove.x, 0.0, riva.z - _dove.z)
	if not _aspetta and lontano < ORLO * 2.0:
		if via.length() < 0.03:
			_aspetta = true
			arrivata.emit()
		else:
			# gira al largo delle altre, senza toccarle
			var vai := via.normalized()
			for t: Transform3D in barchette.get_meta(&"trasformazioni", []):
				var d := Vector3(_dove.x - t.origin.x, 0.0, _dove.z - t.origin.z)
				var l := d.length()
				if l < 0.55 and l > 0.01:
					var fianco := vai.cross(Vector3.UP) * signf(vai.cross(Vector3.UP).dot(d) + 0.001)
					vai += (d / l * 0.6 + fianco) * (0.55 - l) * 3.0
			_dove += vai.normalized() * minf(_passo_s * delta, via.length())
			_verso = _verso.slerp(vai.normalized(), 1.0 - exp(-0.6 * delta)).normalized()
	var b := Basis.looking_at(_verso) * Basis(Vector3.RIGHT, 0.05 * sin(_t * 1.1)) * Basis(Vector3.BACK, 0.06 * sin(_t * 0.9))
	arancione.global_transform = Transform3D(b.scaled(Vector3.ONE * _scala), Vector3(_dove.x, _dove.y + 0.006 * sin(_t * 1.4), _dove.z))


var _scala := 1.0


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
			_scala = t.basis.get_scale().x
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
	barchette.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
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
	var h := l * 0.15                   # il bordo a metà
	var p := l * 0.27                   # le punte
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
	var cima := Vector3(0, l * 0.54, 0)     # (alta: da lontano si riconosce dalla vela)
	for s: float in [-1.0, 1.0]:
		for v: Vector3 in [cima, Vector3(s * 0.004, 0.004, z * 0.50), Vector3(s * 0.004, 0.004, -z * 0.50)]:
			st.set_smooth_group(-1)
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()
