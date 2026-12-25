class_name LabirintoCieli
extends Node3D
## Il labirinto dei cieli dipinti (docs/visione/reparti/risalita_fiume.md, 10): fra l'approdo e la porta del personale, nell'ala nord
## del capannone. Un palco di griglia a [constant PALCO] m, l'acqua sotto, quinte alte 2,7 m. Coordinate del nodo Fiume. Lo costruisce
## fiume_gioco.gd quando [member attivo] è vero (spento finché non è finito: vedi docs/visione/consegne/fiume.md).
##
##      A    B    C    D       nord in alto (-Z); cella 2,58 x 2,57 m
##  9  [v]<-[<]<-[<]   .       si entra da C1, si esce in fondo ad A
##  8  [v]  lui  J4 <-[<]      # boccaporto aperto
##  7  [v]   .   [#]->[^]
##  6  [v]   .   [ ]<- J3
##  5  [v]   .   [#]->[^]
##  4  [v]  [ ]<- J2 ->[^]
##  3  [v]  [#]->[^]   .
##  2  [v]   .    J1 ->[ ]
##  1  [v]   .   [^]<-[#]
##
## Gli incroci sono i nodi Incrocio1..4: FoglioVero e FoglioFalso (al 3 solo Foglio), Cella, VarcoSbagliato, Boccaporto; al 4 anche
## Bambino, dietro la grata. I fogli e la logica sono della squadra racconto (scripts/racconto/falsi/).

static var attivo := false

const X0 := -40.95
const Z0 := -5.5
const LX := 2.58
const LZ := 2.566
const PALCO := 1.05
const PELO := 0.70
const ALTO := 2.7
const SPESSO := 0.08
## Il passaggio fra due quinte, ai bordi degli incroci (gli altri sono aperti da muro a muro).
const VARCO := 1.3
## Dove cominciano le scale verso l'approdo e verso la porta (z), e la grata che separa l'approdo dalla porta (x).
const PIEDE := -3.4
const GRATA_X := -39.25
const FOGLIO := 1.17
const BOCCA := 1.1

## Le strade fra le celle.
const STRADA := ["C1", "C2", "C3", "C4", "D4", "D5", "D6", "D7", "D8", "C8", "C9", "B9", "A9", "A8", "A7", "A6", "A5", "A4", "A3", "A2", "A1"]
const ANELLI := [["C2", "D2", "D1", "C1"], ["C4", "B4", "B3", "C3"], ["D6", "C6", "C5", "D5"], ["C8", "C7", "D7", "D8"]]
const INCROCI := ["C2", "C4", "D6", "C8"]
const BOCCAPORTI := {"D1": Vector2(0.62, 0.62), "B3": Vector2(-0.62, 0.62), "C5": Vector2(-0.62, 0.62), "C7": Vector2(-0.62, 0.62)}
## Il cielo di ogni riga, dal basso: alba, mezzogiorno, tramonto, notte (la colonna A è tutta notte).
const CIELI := [0, 0, 0, 1, 1, 2, 2, 3, 3]
const TINTE := [Color(0.86, 0.58, 0.56), Color(0.52, 0.70, 0.86), Color(0.86, 0.48, 0.24), Color(0.12, 0.14, 0.32)]

var casa: Node3D
var incroci: Array[Node3D] = []
var _corpo: StaticBody3D
var _aperti := {}
var _mat := {}


static func centro(cella: String) -> Vector3:
	var c := "ABCD".find(cella[0])
	return Vector3(X0 + LX * (c + 0.5), PALCO, Z0 - LZ * (int(cella[1]) - 0.5))


static func _bordo(a: String, b: String) -> String:
	return a + b if a < b else b + a


func costruisci(pausa := Callable()) -> void:
	_corpo = StaticBody3D.new()
	_corpo.name = "Collisioni"
	add_child(_corpo)
	for i in STRADA.size() - 1:
		_aperti[_bordo(STRADA[i], STRADA[i + 1])] = true
	for a: Array in ANELLI:
		for i in a.size():
			_aperti[_bordo(a[i], a[(i + 1) % a.size()])] = true
	_palco()
	if pausa.is_valid():
		await pausa.call()
	_quinte()
	if pausa.is_valid():
		await pausa.call()
	_scale()
	_grata()
	_fai_incroci()


func _materiale(nome: String, colore: Color, ruvido := 0.85, metallo := 0.0) -> StandardMaterial3D:
	if not _mat.has(nome):
		var m := StandardMaterial3D.new()
		m.albedo_color = colore
		m.roughness = ruvido
		m.metallic = metallo
		_mat[nome] = m
	return _mat[nome]


func _collisione(size: Vector3, xf: Transform3D) -> void:
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	f.shape = b
	f.transform = xf
	_corpo.add_child(f)


## Un MultiMesh di scatole: una matrice per scatola, colle misure nella scala.
func _scatole(nome: String, xf: Array[Transform3D], m: Material) -> void:
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BoxMesh.new()
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var n := MultiMeshInstance3D.new()
	n.name = nome
	n.multimesh = mm
	n.material_override = m
	n.set_meta(&"trasformazioni", xf)      # (per il controllo di posizionamento)
	add_child(n)


static func _scatola(size: Vector3, pos: Vector3) -> Transform3D:
	return Transform3D(Basis.from_scale(size), pos)


# --- il palco -------------------------------------------------------------------------------------------------------

func _usate() -> Array[String]:
	var out: Array[String] = []
	for c in STRADA:
		out.append(c)
	for a: Array in ANELLI:
		for c: String in a:
			if not c in out:
				out.append(c)
	return out


## Le barre vere della griglia, cella per cella (il boccaporto resta aperto), il pavimento che ti tiene e l'acqua sotto.
func _palco() -> void:
	var barre: Array[Transform3D] = []
	for cella in _usate():
		var c := centro(cella)
		var buca := Rect2()
		if BOCCAPORTI.has(cella):
			var b: Vector2 = BOCCAPORTI[cella]
			buca = Rect2(b - Vector2.ONE * BOCCA * 0.5, Vector2.ONE * BOCCA)
			# il cordolo della buca: si vede, e non ci si cade dentro
			_collisione(Vector3(BOCCA, 1.2, BOCCA), Transform3D(Basis.IDENTITY, c + Vector3(b.x, 0.6, b.y)))
		for i in 30:
			var x := -LX * 0.5 + LX * (i + 0.5) / 30.0
			for tratto: Vector2 in _tagliati(Vector2(-LZ * 0.5, LZ * 0.5), Vector2(buca.position.y, buca.end.y) if buca.has_area() and x > buca.position.x and x < buca.end.x else Vector2.ZERO):
				barre.append(_scatola(Vector3(0.008, 0.04, tratto.y - tratto.x), c + Vector3(x, -0.02, (tratto.x + tratto.y) * 0.5)))
		for i in 8:
			var z := -LZ * 0.5 + LZ * (i + 0.5) / 8.0
			for tratto: Vector2 in _tagliati(Vector2(-LX * 0.5, LX * 0.5), Vector2(buca.position.x, buca.end.x) if buca.has_area() and z > buca.position.y and z < buca.end.y else Vector2.ZERO):
				barre.append(_scatola(Vector3(tratto.y - tratto.x, 0.03, 0.012), c + Vector3((tratto.x + tratto.y) * 0.5, -0.02, z)))
		if buca.has_area():
			for l: Array in [[Vector3(BOCCA, 0.06, 0.05), Vector3(0, 0, -0.5)], [Vector3(BOCCA, 0.06, 0.05), Vector3(0, 0, 0.5)],
					[Vector3(0.05, 0.06, BOCCA), Vector3(-0.5, 0, 0)], [Vector3(0.05, 0.06, BOCCA), Vector3(0.5, 0, 0)]]:
				barre.append(_scatola(l[0], c + Vector3(buca.get_center().x, -0.01, buca.get_center().y) + (l[1] as Vector3) * BOCCA))
	_scatole("Griglia", barre, _materiale("ferro", Color(0.16, 0.17, 0.18), 0.45, 0.8))
	# le travi sotto i bordi delle celle, fino a terra
	var pali: Array[Transform3D] = []
	for i in 5:
		for j in 10:
			pali.append(_scatola(Vector3(0.1, PALCO - 0.04, 0.1), Vector3(clampf(X0 + LX * i, X0 + 0.05, X0 + LX * 4 - 0.05), (PALCO - 0.04) * 0.5, clampf(Z0 - LZ * j, Z0 - LZ * 9 + 0.05, Z0 - 0.05))))
	_scatole("Pali", pali, _materiale("ferro", Color.WHITE))
	_collisione(Vector3(LX * 4.0, 0.1, LZ * 9.0), Transform3D(Basis.IDENTITY, Vector3(X0 + LX * 2.0, PALCO - 0.05, Z0 - LZ * 4.5)))
	var a := MeshInstance3D.new()
	a.name = "AcquaSotto"
	var p := PlaneMesh.new()
	p.size = Vector2(LX * 4.0, LZ * 9.0)
	a.mesh = p
	a.material_override = _materiale("acqua", Color(0.02, 0.05, 0.06), 0.06)
	a.position = Vector3(X0 + LX * 2.0, PELO, Z0 - LZ * 4.5)
	add_child(a)


## [param tutto] senza il pezzo [param via].
static func _tagliati(tutto: Vector2, via: Vector2) -> Array[Vector2]:
	if via == Vector2.ZERO:
		return [tutto]
	var out: Array[Vector2] = []
	if via.x - tutto.x > 0.01:
		out.append(Vector2(tutto.x, via.x))
	if tutto.y - via.y > 0.01:
		out.append(Vector2(via.y, tutto.y))
	return out


# --- le quinte ------------------------------------------------------------------------------------------------------

## Una quinta su ogni bordo di una cella dove si passa, se di là non si va. Ai bordi degli incroci il passaggio si stringe: ai lati
## restano due pannelli, e lì si appendono i fogli.
func _quinte() -> void:
	var xf: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var fatti := {}
	for cella in _usate():
		var c := "ABCD".find(cella[0])
		var r := int(cella[1])
		for d: Array in [[0, 1], [1, 0], [0, -1], [-1, 0]]:
			var c2: int = c + d[0]
			var r2: int = r + d[1]
			var dentro := c2 >= 0 and c2 < 4 and r2 >= 1 and r2 <= 9
			var altra := ("ABCD"[c2] + str(r2)) if dentro else "%d,%d" % [c2, r2]
			var chi := _bordo(cella, altra)
			if fatti.has(chi):
				continue
			fatti[chi] = true
			if cella in ["C1", "A1"] and d == [0, -1]:
				continue      # (le due scale)
			var lato := Vector3(d[0], 0, -d[1])
			var mezzo := centro(cella) + lato * (LX if d[0] != 0 else LZ) * 0.5
			# contro i muri del capannone la quinta sta tutta di qua
			if not dentro:
				mezzo -= lato * (SPESSO * 0.5 + 0.01)
			var lungo := LZ if d[0] != 0 else LX
			var cielo: int = 3 if cella[0] == "A" else CIELI[r - 1]
			if not _aperti.has(chi):
				if cella == "C8" and altra == "B8":
					_pannelli(xf[cielo], mezzo, lato, lungo)
					_sbarre(mezzo, lato, VARCO)
				else:
					_pannello(xf[cielo], mezzo, lato, lungo, 0.0)
			elif cella in INCROCI or altra in INCROCI:
				_pannelli(xf[cielo], mezzo, lato, lungo)
	for i in 4:
		_scatole(["CieloAlba", "CieloMezzogiorno", "CieloTramonto", "CieloNotte"][i], xf[i], _materiale("cielo%d" % i, TINTE[i], 0.95))


func _pannello(xf: Array[Transform3D], mezzo: Vector3, lato: Vector3, lungo: float, sposta: float) -> void:
	var b := Basis.looking_at(lato, Vector3.UP)
	var t := Transform3D(b, mezzo + b.x * sposta + Vector3.UP * ALTO * 0.5)
	xf.append(t * Transform3D(Basis.from_scale(Vector3(lungo, ALTO, SPESSO)), Vector3.ZERO))
	_collisione(Vector3(lungo, ALTO, SPESSO), t)


func _pannelli(xf: Array[Transform3D], mezzo: Vector3, lato: Vector3, lungo: float) -> void:
	var l := (lungo - VARCO) * 0.5
	for s: float in [-1.0, 1.0]:
		_pannello(xf, mezzo, lato, l, s * (VARCO + l) * 0.5)


## Una grata verticale larga [param largo] m, dal palco (o da terra) in su.
func _sbarre(mezzo: Vector3, lato: Vector3, largo: float, alto := ALTO) -> void:
	var b := Basis.looking_at(lato, Vector3.UP)
	var xf: Array[Transform3D] = []
	var n := roundi(largo / 0.11)
	for i in n + 1:
		xf.append(Transform3D(b, mezzo) * _scatola(Vector3(0.018, alto, 0.018), Vector3(-largo * 0.5 + largo * i / n, alto * 0.5, 0)))
	for y: float in [0.05, alto * 0.5, alto - 0.03]:
		xf.append(Transform3D(b, mezzo) * _scatola(Vector3(largo, 0.04, 0.03), Vector3(0, y, 0)))
	_scatole("Sbarre", xf, _materiale("ferro", Color.WHITE))
	_collisione(Vector3(largo, alto, 0.06), Transform3D(b, mezzo + Vector3.UP * alto * 0.5))


# --- fra il palco e l'approdo -----------------------------------------------------------------------------------------

## Due scale di sei gradini: quella che sale al labirinto (C1) e quella che scende davanti alla porta (A1). In mezzo e a destra il
## fianco del palco, con le quinte.
func _scale() -> void:
	var legno := _materiale("legno", Color(0.33, 0.26, 0.19), 0.8)
	var xf: Array[Transform3D] = []
	for q: Array in [[X0 + LX * 2.0, X0 + LX * 3.0], [X0, GRATA_X]]:
		var cx: float = (q[0] + q[1]) * 0.5
		var largo: float = q[1] - q[0] - 0.04
		var lungo := PIEDE - Z0
		for i in 6:
			var h := PALCO * (i + 1) / 6.0
			xf.append(_scatola(Vector3(largo, h, lungo / 6.0), Vector3(cx, h * 0.5, PIEDE - lungo * (i + 0.5) / 6.0)))
		var piano := Vector3(0, PALCO, -lungo)
		var b := Basis(Vector3.RIGHT, atan2(PALCO, lungo))
		_collisione(Vector3(largo, 0.1, piano.length()), Transform3D(b, Vector3(cx, PALCO * 0.5, (PIEDE + Z0) * 0.5) - b.y * 0.05))
	_scatole("Scale", xf, legno)
	# i fianchi delle scale, dal piede al palco: niente strade di lato
	var notte: Array[Transform3D] = []
	for x: float in [X0 + LX * 2.0, X0 + LX * 3.0]:
		var t := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, (PALCO + ALTO) * 0.5, (PIEDE + Z0) * 0.5))
		notte.append(t * Transform3D(Basis.from_scale(Vector3(PIEDE - Z0, PALCO + ALTO, SPESSO)), Vector3.ZERO))
		_collisione(Vector3(PIEDE - Z0, PALCO + ALTO, SPESSO), t)
	# le quinte sul bordo del palco (B1, D1 le ha già) scendono fino a terra
	for q: Array in [[X0 + LX, X0 + LX * 2.0, PALCO + ALTO], [X0 + LX * 3.0, X0 + LX * 4.0, PALCO], [GRATA_X, X0 + LX, PALCO + ALTO]]:
		var size := Vector3(q[1] - q[0], q[2], SPESSO)
		var pos := Vector3((q[0] + q[1]) * 0.5, (q[2] as float) * 0.5, Z0 + SPESSO * 0.5)
		notte.append(_scatola(size, pos))
		_collisione(size, Transform3D(Basis.IDENTITY, pos))
	_scatole("Fianchi", notte, _materiale("cielo0", TINTE[0]))


## La grata con la catena: dall'approdo la porta si vede, a due metri, e non ci si arriva.
func _grata() -> void:
	var fine := 2.36
	_sbarre(Vector3(GRATA_X, 0.0, (Z0 + fine) * 0.5), Vector3.RIGHT, fine - Z0, 2.9)


# --- gli incroci ------------------------------------------------------------------------------------------------------

func _fai_incroci() -> void:
	# [cella, da dove si arriva (verso di marcia), prima cella sbagliata, boccaporto]
	var dati := [["C2", Vector3.FORWARD, "D2", "D1"], ["C4", Vector3.FORWARD, "B4", "B3"], ["D6", Vector3.FORWARD, "C6", "C5"], ["C8", Vector3.LEFT, "C7", "C7"]]
	for i in 4:
		var d: Array = dati[i]
		var n := Node3D.new()
		n.name = "Incrocio%d" % (i + 1)
		n.position = centro(d[0])
		add_child(n)
		incroci.append(n)
		var avanti: Vector3 = d[1]
		var destra := avanti.cross(Vector3.UP)
		var lontano := (LX if avanti.x != 0.0 else LZ) * 0.5 - SPESSO * 0.5 - 0.004
		var lungo := LZ if avanti.x != 0.0 else LX
		# i fogli sui pannelli di fronte a chi arriva, ai lati del passaggio (al 2 il muro di fronte è intero)
		var fianco := (VARCO + (lungo - VARCO) * 0.5) * 0.5 if i != 1 else 0.55
		# da che parte sta il vero: al 2 e al 4 a destra; all'1 il vero (avanti) a sinistra, il falso (destra) a destra
		var vero := 1.0 if i in [1, 3] else -1.0
		if i == 2:
			_marker(n, "Foglio", avanti * lontano - destra * fianco + Vector3.UP * FOGLIO, -avanti)
		else:
			_marker(n, "FoglioVero", avanti * lontano + destra * fianco * vero + Vector3.UP * FOGLIO, -avanti)
			_marker(n, "FoglioFalso", avanti * lontano - destra * fianco * vero + Vector3.UP * FOGLIO, -avanti)
		_area(n, "Cella", Vector3.ZERO)
		_area(n, "VarcoSbagliato", centro(d[2]) - n.position)
		var b: Vector2 = BOCCAPORTI[d[3]]
		_marker(n, "Boccaporto", centro(d[3]) + Vector3(b.x, 0, b.y) - n.position, -avanti)
		if i == 3:
			_marker(n, "Bambino", centro("B8") + Vector3(0.45, 0, 0) - n.position, -avanti)


## Un segnaposto con +Z verso [param guarda].
func _marker(n: Node3D, nome: String, pos: Vector3, guarda: Vector3) -> void:
	var m := Marker3D.new()
	m.name = nome
	m.transform = Transform3D(Basis.looking_at(guarda, Vector3.UP, true), pos)
	n.add_child(m)


func _area(n: Node3D, nome: String, pos: Vector3) -> void:
	var a := Area3D.new()
	a.name = nome
	a.position = pos + Vector3.UP * 1.0
	a.collision_layer = 0
	a.collision_mask = 1 | 2
	a.monitorable = false
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(LX - 0.5, 2.0, LZ - 0.5)
	f.shape = b
	a.add_child(f)
	n.add_child(a)
