extends Node3D
## La flotta (racconto.md, 6): barchette di carta, tutte con la prua dalla stessa parte; una è arancione, e va dalla parte opposta.
## Innesto della sala: un foglio sì e uno no del kit di dettagli (det_foglio_1..4) diventa una barca. Chi entra trova i fogli, com'è
## sempre stato; superata la vasca quelli della piscina e dei bimbi sono barche, cambiati uno alla volta mentre nessuno li guarda
## (SalaDiPrima). Dopo il blackout qualcuno ha riordinato, e quando l'acqua torna nella piscina galleggiano tutte.
## Indietro: ACCESA = false, o --senza-innesti=30_racconto_flotta.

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

## In quanti secondi viene, e a quanto dall'acqua bisogna stare perché parta (m, in pianta).
const VIENE_IN := 40.0
const VICINO := 2.4
## Quanto pesca una barchetta, quanta acqua le serve sotto e quanto spazio attorno (m).
const PESCA := 0.015
const FONDALE := 0.07
const LARGA := 0.18
const FRA_LORO := 0.95
const FRA_BARCHE := 0.29
## La mappa dell'acqua libera: quanto è larga una cella (m), e quante se ne guardano per passo (mai uno scatto).
const CELLA := 0.30
const PER_PASSO := 60

## A TERRA fino al blackout (solo quelle che hanno preso il posto di un foglio). Poi hanno riordinato: NASCOSTE finché la piscina è vuota.
## Quando l'acqua è tornata e nessuno la guarda, A GALLA.
enum Stato { A_TERRA, NASCOSTE, A_GALLA }

var stato := Stato.A_TERRA
## L'acqua vera della piscina (il WaterBody della sala): il livello si legge sempre da qui.
var acqua: WaterBody
var _ordine: OrdineSala
var _terra: Array[Transform3D] = []
var _al_posto: Array[Transform3D] = []   # (quelle che un foglio è già diventato)
var _terra_arancione := Transform3D.IDENTITY
var _posti: Array[Transform3D] = []      # (dove galleggiano; la y la dà l'acqua)
var _fondi := PackedFloat32Array()
var _mappa := AStarGrid2D.new()          # (solide: dove l'acqua è bassa, c'è qualcosa, o c'è una barchetta)
var _libere := {}                        # cella -> quota del fondo
var _cella := 0
var _strada: Array[Vector2i] = []
var _arrivo := Vector2i(-1, -1)
var _caso := RandomNumberGenerator.new()
var _passo_s := 0.0
var _parte := false
var _dove := Vector3.ZERO
var _guarda_riva := 0.0
var _aspetta := false
var _verso := Vector3.BACK
var _t := 0.0


func _physics_process(delta: float) -> void:
	if arancione == null:
		return
	if acqua == null:
		acqua = get_parent().get_node_or_null(^"Piscina/AcquaPozza") as WaterBody
		_ordine = get_parent().get_node_or_null(^"Gioco/Ordine") as OrdineSala
		if acqua == null:
			set_physics_process(false)
			return
	# (la piscina a filo dell'orlo di OrdineSala, se la si riaccende, le mette a galla da sola)
	if _ordine and _ordine.acqua != null:
		return
	if GameState.luci != GameState.Luci.BLACKOUT:
		if stato != Stato.A_TERRA:
			_a_terra()
		return
	if acqua.is_empty():
		if stato != Stato.NASCOSTE:
			_nascondi()
		return
	if stato != Stato.A_GALLA:
		_vara()
		return
	_t += delta
	_galleggia()
	_torna(delta)


func _mostra(si: bool) -> void:
	barchette.visible = si
	arancione.visible = si


func _nascondi() -> void:
	stato = Stato.NASCOSTE
	_posti.clear()
	_fondi.clear()
	_libere.clear()
	_cella = 0
	_strada.clear()
	_caso.seed = 11
	_mostra(false)


func _a_terra() -> void:
	stato = Stato.A_TERRA
	barchette.custom_aabb = AABB()
	barchette.multimesh.visible_instance_count = _al_posto.size()
	for i in _al_posto.size():
		barchette.multimesh.set_instance_transform(i, _al_posto[i])
	barchette.set_meta(&"trasformazioni", _al_posto.duplicate())
	arancione.transform = _terra_arancione
	arancione.visible = false
	barchette.visible = not _al_posto.is_empty()


## Il foglio [param i] di [param fogli] diventa la barca [param t].
func _foglio_in_barca(fogli: MultiMeshInstance3D, i: int, foglio: Transform3D, t: Transform3D) -> void:
	SalaDiPrima.togli_copia(fogli, i, foglio)
	_al_posto.append(t)
	if stato == Stato.A_TERRA:
		var n := _al_posto.size()
		barchette.multimesh.set_instance_transform(n - 1, t)
		barchette.multimesh.visible_instance_count = n
		(barchette.get_meta(&"trasformazioni") as Array).append(t)
		barchette.visible = true


## L'acqua c'è: si cercano i posti dov'è fonda e libera, un po' per passo, e si mostrano tutte insieme quando nessuno guarda la piscina.
func _vara() -> void:
	if stato == Stato.A_TERRA:
		_nascondi()
	var r := acqua.get_rect()
	var n := Vector2i((r.size / CELLA).floor())
	if _cella == 0:
		_mappa = AStarGrid2D.new()
		_mappa.region = Rect2i(Vector2i.ZERO, n)
		_mappa.cell_size = Vector2.ONE * CELLA
		_mappa.offset = r.position + Vector2.ONE * CELLA * 0.5
		_mappa.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_mappa.update()
	if _cella < n.x * n.y:
		for k in PER_PASSO:
			if _cella >= n.x * n.y:
				break
			var c := Vector2i(_cella % n.x, _cella / n.x)
			_cella += 1
			var fondo := _fondo(_punto(c))
			if fondo == INF:
				_mappa.set_point_solid(c)
			else:
				_libere[c] = fondo
		return
	if _posti.is_empty():
		_semina()
	if _posti.is_empty():
		return
	var pelo := acqua.level
	if Vista.vede_scatola(AABB(Vector3(r.position.x, pelo - 0.1, r.position.y), Vector3(r.size.x, 0.4, r.size.y))):
		return
	_parte = false
	_aspetta = false
	_arrivo = Vector2i(-1, -1)
	stato = Stato.A_GALLA
	barchette.multimesh.visible_instance_count = _posti.size()
	barchette.custom_aabb = AABB(Vector3(r.position.x - 1.0, acqua.bottom - 0.5, r.position.y - 1.0), Vector3(r.size.x + 2.0, 6.0, r.size.y + 2.0))
	_galleggia()
	_metti_arancione()
	barchette.set_meta(&"trasformazioni", _posti.duplicate())
	_mostra(true)


func _punto(c: Vector2i) -> Vector3:
	var p := _mappa.get_point_position(c)
	return Vector3(p.x, 0.0, p.y)


## I posti, a caso fra le celle libere. L'arancione è la più lontana dalla spiaggia; attorno alle altre la strada è chiusa.
func _semina() -> void:
	var celle: Array = _libere.keys()
	if celle.is_empty():
		return
	for i in range(celle.size() - 1, 0, -1):
		var k := _caso.randi_range(0, i)
		var t: Vector2i = celle[i]
		celle[i] = celle[k]
		celle[k] = t
	for c: Vector2i in celle:
		var q := _punto(c)
		if _posti.size() > _terra.size():
			break
		if _posti.any(func(t: Transform3D) -> bool: return Vector2(t.origin.x - q.x, t.origin.z - q.z).length() < FRA_LORO):
			continue
		_posti.append(Transform3D(_terra[_posti.size() % _terra.size()].basis, q))
		_fondi.append(float(_libere[c]))
	var ultima := 0
	for i in _posti.size():
		if _posti[i].origin.z > _posti[ultima].origin.z:
			ultima = i
	_dove = _posti[ultima].origin
	_verso = -PRUA
	_posti.remove_at(ultima)
	_fondi.remove_at(ultima)
	for t in _posti:
		for c: Vector2i in _libere:
			var q := _punto(c)
			if Vector2(t.origin.x - q.x, t.origin.z - q.z).length() < FRA_BARCHE:
				_mappa.set_point_solid(c)


## La quota del fondo sotto [param q], o INF se lì l'acqua è bassa o c'è qualcosa in mezzo.
func _fondo(q: Vector3) -> float:
	var sp := get_world_3d().direct_space_state
	var su := Vector3(q.x, acqua.quota_in(q), q.z)
	var maschera := 0xFFFFFFFF & ~Layers.BARRIERS
	var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(su + Vector3.UP * 0.30, su + Vector3.DOWN * 4.0, maschera))
	if h.is_empty() or su.y - h.position.y < FONDALE:
		return INF
	var palla := SphereShape3D.new()
	palla.radius = LARGA
	var pq := PhysicsShapeQueryParameters3D.new()
	pq.shape = palla
	pq.collision_mask = maschera
	pq.transform.origin = su + Vector3.UP * (LARGA - PESCA)
	return INF if not sp.intersect_shape(pq, 1).is_empty() else float(h.position.y)


## Tutte sul pelo vero, anche se sale, scende o pende con la nave; se l'acqua cala, si posano sul fondo.
func _galleggia() -> void:
	var g := GameState.player
	if g and is_instance_valid(g) and g.global_position.distance_to(acqua.global_position) > 40.0:
		return
	for i in _posti.size():
		var p := _posti[i].origin
		p.y = maxf(acqua.get_surface_height(p) - PESCA + 0.004 * sin(_t * 1.4 + i * 1.3), _fondi[i])
		_posti[i].origin = p
		var b := Basis(Vector3.RIGHT, 0.05 * sin(_t * 1.1 + i)) * Basis(Vector3.BACK, 0.06 * sin(_t * 0.9 + i * 1.7)) * _posti[i].basis
		barchette.multimesh.set_instance_transform(i, Transform3D(b, p))


## Una torna: parte quando ci si ferma vicino all'acqua, ci mette quaranta secondi girando al largo delle altre, si ferma dove l'acqua finisce
## davanti agli stivali e resta lì. Le altre guardano tutte via.
func _torna(delta: float) -> void:
	var g := GameState.player
	if g and is_instance_valid(g) and not _aspetta:
		_guarda_riva -= delta
		if _guarda_riva <= 0.0:
			_guarda_riva = 0.5
			_cerca_strada(g.global_position)
		if not _strada.is_empty():
			var q := _punto(_strada[0])
			var via := Vector3(q.x - _dove.x, 0.0, q.z - _dove.z)
			if via.length() < (0.05 if _strada.size() == 1 else CELLA * 0.8):
				_strada.remove_at(0)
				if _strada.is_empty():
					_aspetta = true
					arrivata.emit()
			else:
				_dove += via.normalized() * minf(_passo_s * delta, via.length())
				_verso = _verso.slerp(via.normalized(), 1.0 - exp(-0.6 * delta)).normalized()
	_metti_arancione()


## La strada sull'acqua libera fino alla cella più vicina a chi gioca, se lui è vicino all'acqua. Se se ne va, la barchetta si ferma.
func _cerca_strada(p: Vector3) -> void:
	var meglio := Vector2i(-1, -1)
	var dist := VICINO
	if absf(p.y - acqua.level) < 3.0:
		for c: Vector2i in _libere:
			var q := _punto(c)
			var d := Vector2(p.x - q.x, p.z - q.z).length()
			if d < dist and not _mappa.is_point_solid(c):
				dist = d
				meglio = c
	if meglio == _arrivo and not (_strada.is_empty() and meglio.x >= 0):
		return
	_arrivo = meglio
	_strada.clear()
	if meglio.x < 0:
		return
	var da := Vector2i(((Vector2(_dove.x, _dove.z) - _mappa.offset) / CELLA).round())
	da = da.clamp(Vector2i.ZERO, _mappa.region.size - Vector2i.ONE)
	_mappa.set_point_solid(da, false)
	_strada = _mappa.get_id_path(da, meglio)
	if not _parte and not _strada.is_empty():
		_parte = true
		var lungo := 0.0
		for i in range(1, _strada.size()):
			lungo += Vector2(_strada[i] - _strada[i - 1]).length() * CELLA
		_passo_s = maxf(0.05, lungo / VIENE_IN)


func _metti_arancione() -> void:
	var b := Basis.looking_at(_verso) * Basis(Vector3.RIGHT, 0.05 * sin(_t * 1.1)) * Basis(Vector3.BACK, 0.06 * sin(_t * 0.9))
	var p := Vector3(_dove.x, acqua.get_surface_height(_dove) - PESCA + 0.004 * sin(_t * 1.4), _dove.z)
	arancione.global_transform = Transform3D(b.scaled(Vector3.ONE * _scala), p)


var _scala := 1.0


func _ready() -> void:
	if not ACCESA:
		return
	var posti: Array[Transform3D] = []
	var fogli := []                       # (di ogni posto: la MultiMesh dei fogli e quale copia)
	for i in range(1, 5):
		for n in get_parent().find_children("det_foglio_%d*" % i, "MultiMeshInstance3D", true, false):
			var tutti: Array = n.get_meta(&"trasformazioni", []).duplicate()
			for k in tutti.size():
				if k % 2 == 0:
					posti.append(tutti[k])
					fogli.append([n, k])
				elif SalaDiPrima.oltre(tutti[k].origin):
					SalaDiPrima.scambia(_ingombro(tutti[k]), SalaDiPrima.Tempo.PISCINA, SalaDiPrima.togli_copia.bind(n, k, tutti[k]))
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
	var cambi := []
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
			continue
		var ci_sta := not NIENTE_QUI.any(func(q: Vector3) -> bool: return q.distance_to(t.origin) < 0.25)
		if ci_sta:
			tr.append(t)
		if SalaDiPrima.oltre(t.origin):
			cambi.append([posti[i], _foglio_in_barca.bind(fogli[i][0], fogli[i][1], posti[i], t) if ci_sta
					else SalaDiPrima.togli_copia.bind(fogli[i][0], fogli[i][1], posti[i])])
	mm.instance_count = tr.size()
	mm.visible_instance_count = 0
	barchette = MultiMeshInstance3D.new()
	barchette.name = "Flotta"
	barchette.multimesh = mm
	barchette.material_override = _carta(Color(0.74, 0.73, 0.68))
	barchette.set_meta(&"trasformazioni", [] as Array[Transform3D])
	barchette.visibility_range_end = 32.0
	# (mai dinamica: larga quanto la sala, faceva ridisegnare al motore tutto il volume del rimbalzo da sei lati a ogni fotogramma,
	# il 96% del fotogramma nel Vulkan software. Così il rimbalzo lo riceve e basta)
	barchette.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	add_child(barchette)
	_terra = tr
	_terra_arancione = arancione.transform
	_mostra(false)
	for c: Array in cambi:
		SalaDiPrima.scambia(_ingombro(c[0]), SalaDiPrima.Tempo.PISCINA, c[1])


static func _ingombro(t: Transform3D) -> AABB:
	return AABB(t.origin - Vector3(0.2, 0.05, 0.2), Vector3(0.4, 0.25, 0.4))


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
