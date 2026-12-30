class_name LabirintoCieli
extends Node3D
## Il labirinto dei cieli dipinti (docs/visione/reparti/risalita_fiume.md, 10): fra l'approdo e la porta del personale, nell'ala nord
## del capannone. Un palco di griglia a [constant PALCO] m, l'acqua sotto, quinte alte 2,7 m. Coordinate del nodo Fiume. Lo costruisce
## fiume_gioco.gd quando [member attivo] è vero. Falso: la porta torna accanto all'approdo, com'era fino alla 0.7.0.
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
## Bambino, dietro la grata. I fogli, il bambino e la logica li monta racconto: scripts/racconto/falsi/incroci_labirinto.gd.

## Per confrontare lo spengono le prove (scatti_fiume_stupore.gd, con LABIRINTO nell'ambiente). Qui niente operatori: il valore
## di una static var si calcola quando la classe si carica, anche nel thread (crash di Godot 4.7.2).
static var attivo := true

const X0 := -40.95
const Z0 := -5.5
const LX := 2.57
const LZ := 2.566
const PALCO := 1.05
const PELO := 0.70
const ALTO := 2.7
const SPESSO := 0.08
## Il passaggio fra due quinte, ai bordi degli incroci (gli altri sono aperti da muro a muro).
const VARCO := 1.3
const SOFFITTO := 7.6
## Quanto è larga la quinta che da J1 nasconde i fogli di J2 (ai lati restano 82 cm).
const NASCONDE := 0.92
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
## La verità la dicono i cieli: sulla giostra dopo l'alba viene mezzogiorno, poi il tramonto, poi la notte. Oltre il varco giusto l'ora va
## avanti o resta; nei quattro anelli sbagliati torna indietro.
## (al primo no: a J1 non si deve capire, il dubbio viene a J2; coordinatore e racconto, 25 dicembre)
const INDIETRO := [0, 0, 1, 0]
## Dove sta il sole dipinto (u, v della tela), per ora.
const SOLI := [Vector2(0.5, 0.80), Vector2(0.5, 0.20), Vector2(0.5, 0.72), Vector2(0.5, 0.27)]
const NOMI := ["alba", "mezzogiorno", "tramonto", "notte"]
const DIR := "res://assets/fiume_stupore/cieli/"
## Le luci delle quattro ore: dove (cella e scarto), colore, forza. Appese al soffitto del capannone, senza ombre: quelle le fa lei.
## Mezzogiorno e tramonto sono bianco-calde: si disegnano al 40%.
const LUCI := [[Vector3(-34.5, 3.6, -9.4), Color(1.0, 0.72, 0.62), 0.8], [Vector3(-34.5, 3.6, -16.4), Color(0.86, 0.95, 1.0), 1.4],
		[Vector3(-32.5, 3.4, -19.5), Color(1.0, 0.55, 0.26), 1.9], [Vector3(-34.6, 3.6, -26.4), Color(0.42, 0.52, 1.0), 1.8]]
## Il cappello di lamiera: sopra i teli il capannone resta nero.
const CONO := 78.0
## La nave pende: l'acqua si inclina di tanto (gradi) in tanto (s); in fondo sale quasi alla griglia.
const PENDE := 1.3
const PERIODO := 9.0

var casa: Node3D
var incroci: Array[Node3D] = []
var _corpo: StaticBody3D
var _aperti := {}
var _mat := {}
var _acqua: MeshInstance3D
var _t := 0.0
## Lei sotto la griglia: l'AcquaDiLei che racconto porta con gli incroci (innesti/fiume/31_racconto_falsi.tscn) e chiama sulle buche; quando
## non serve, qui la si fa girare sotto i piedi del giocatore.
var lei: AcquaDiLei
var _prossimo_giro := 0.0
var _tele: Array = []
var _dietro := -1
var _t_tela := 6.0
var _sotto: AudioLoop
var finale: LeiSottoIPiedi
## I fondali che chiudono il rientro dei quattro anelli finché non si è tornati all'incrocio (racconto, segnale quinta(n)).
var fondali: Array[AnimatableBody3D] = []
const FONDALI := [["D1", "C1"], ["B3", "C3"], ["C5", "D5"], ["C7", "D7"]]


static func centro(cella: String) -> Vector3:
	var c := "ABCD".find(cella[0])
	return Vector3(X0 + LX * (c + 0.5), PALCO, Z0 - LZ * (int(cella[1]) - 0.5))


## Dall'approdo alla porta del personale per la strada giusta (coordinate del fiume): per i giocatori finti dei test.
static func a_piedi() -> Array[Vector3]:
	var out: Array[Vector3] = [Vector3(-34.5, 0, -2.2)]
	for c: String in STRADA:
		out.append(centro(c))
		if c == "C3":      # (a destra della quinta che nasconde J2)
			var m := (centro("C3") + centro("C4")) * 0.5 + Vector3((NASCONDE + LX) * 0.25, 0, 0)
			out.append_array([m + Vector3(0, 0, 0.45), m - Vector3(0, 0, 0.45)])
	out.append_array([Vector3(-40.1, 0, -5.9), Vector3(-40.0, 0, -3.0), Vector3(-39.9, 0, 0.0)])
	return out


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
	_fondali()
	_luci()
	_rossa()
	_riflessi()
	finale = LeiSottoIPiedi.new()
	finale.name = "CorridoioFinale"
	finale.labirinto = self
	add_child(finale)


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
	add_child(n, true)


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
	var bordi: Array[Transform3D] = []
	# (anche B8, dove non si va: lì il bambino col cubo sta in piedi dietro la grata)
	for cella: String in _usate() + ["B8"]:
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
				bordi.append(_scatola(l[0], c + Vector3(buca.get_center().x, 0.02, buca.get_center().y) + (l[1] as Vector3) * BOCCA))
	_scatole("Griglia", barre, _griglia_bagnata())
	_materiale("ferro", Color(0.16, 0.17, 0.18), 0.45, 0.8)
	# i cordoli delle buche: vernice gialla da cantiere, consumata. È da lì che esce la mano: l'occhio li deve trovare
	_scatole("Cordoli", bordi, _materiale("giallo", Color(0.86, 0.62, 0.10), 0.7))
	(_mat["giallo"] as StandardMaterial3D).emission_enabled = true
	(_mat["giallo"] as StandardMaterial3D).emission = Color(0.86, 0.55, 0.08)
	(_mat["giallo"] as StandardMaterial3D).emission_energy_multiplier = 0.06
	# le travi sotto i bordi delle celle, fino a terra
	var pali: Array[Transform3D] = []
	for i in 5:
		for j in 10:
			pali.append(_scatola(Vector3(0.1, PALCO - 0.04, 0.1), Vector3(clampf(X0 + LX * i, X0 + 0.05, X0 + LX * 4 - 0.05), (PALCO - 0.04) * 0.5, clampf(Z0 - LZ * j, Z0 - LZ * 9 + 0.05, Z0 - 0.05))))
	_scatole("Pali", pali, _materiale("ferro", Color.WHITE))
	var piano := StaticBody3D.new()
	piano.name = "Pavimento"
	piano.set_meta(&"superficie", &"grata")
	var fp := CollisionShape3D.new()
	var bp := BoxShape3D.new()
	bp.size = Vector3(LX * 4.0, 0.1, LZ * 9.0)
	fp.shape = bp
	fp.position = Vector3(X0 + LX * 2.0, PALCO - 0.05, Z0 - LZ * 4.5)
	piano.add_child(fp)
	add_child(piano)
	# (lo stesso materiale del fiume: FiumeAcqua lo muove con le altre lastre)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx := LX * 2.0
	var hz := LZ * 4.5
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		st.set_normal(Vector3.UP)
		st.set_tangent(Plane(1, 0, 0, 1))
		st.set_uv(Vector2(q.x * hx, q.y * hz) / 5.0)
		st.add_vertex(Vector3(q.x * hx, 0, q.y * hz))
	_acqua = MeshInstance3D.new()
	_acqua.name = "AcquaSotto"
	_acqua.set_meta(&"si_muove", true)
	_acqua.mesh = st.commit()
	_acqua.position = Vector3(X0 + hx, PELO, Z0 - hz)
	add_child(_acqua)
	if casa and casa.get(&"acqua"):
		var m := FiumeAcqua.materiale(true)
		_acqua.material_override = m
		(casa.get(&"acqua") as FiumeAcqua).materiali.append(m)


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


## La griglia è bagnata a chiazze: lì la riga della lampada corre sulle barre.
func _griglia_bagnata() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/scena/bagnato.gdshader")
	m.set_shader_parameter(&"rumore", load(PezziShow.RUMORE))
	m.set_shader_parameter(&"tinta", Color(0.16, 0.17, 0.18))
	m.set_shader_parameter(&"ruvidezza", 0.62)
	m.set_shader_parameter(&"metallo", 0.8)
	m.set_shader_parameter(&"acqua", 0.7)
	m.set_shader_parameter(&"chiazze", 0.31)
	return m


# --- le quinte ------------------------------------------------------------------------------------------------------

## Una quinta su ogni bordo di una cella dove si passa, se di là non si va. Ai bordi degli incroci il passaggio si stringe: ai lati
## restano due pannelli, e lì si appendono i fogli.
func _quinte() -> void:
	var xf: Array = [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	_tele = xf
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
			# (le due facce, ognuna col cielo della sua cella)
			_dietro = cielo_di(altra) if dentro and altra in _usate() else -1
			var cielo := cielo_di(cella)
			if not _aperti.has(chi):
				if cella == "C8" and altra == "B8":
					_pannelli(xf[cielo], mezzo, lato, lungo)
					_sbarre(mezzo, lato, VARCO)
				else:
					_pannello(xf[cielo], mezzo, lato, lungo, 0.0)
			elif chi == "C3C4":
				pass
			elif cella in INCROCI or altra in INCROCI:
				_pannelli(xf[cielo], mezzo, lato, lungo)
	_dietro = -1
	# da J1 non si devono vedere i fogli di J2: fra C3 e C4 niente passaggio in mezzo, una quinta sola al centro e si passa ai lati
	var fra := (centro("C3") + centro("C4")) * 0.5
	_pannello(xf[CIELI[2]], fra, Vector3.FORWARD, NASCONDE, 0.0)
	for i in 4:
		_scatole(["CieloAlba", "CieloMezzogiorno", "CieloTramonto", "CieloNotte"][i], xf[i], _cielo(i))


## L'ora dipinta sulle quinte di una cella.
static func cielo_di(cella: String) -> int:
	if cella[0] == "A":
		return 3
	if not cella in STRADA:
		for i in 4:
			if cella in ANELLI[i]:
				return INDIETRO[i]
	return CIELI[int(cella[1]) - 1]


func _pannello(xf: Array[Transform3D], mezzo: Vector3, lato: Vector3, lungo: float, sposta: float) -> void:
	var b := Basis.looking_at(lato, Vector3.UP)
	var t := Transform3D(b, mezzo + b.x * sposta + Vector3.UP * ALTO * 0.5)
	# (looking_at: il -Z guarda verso [param lato], cioè verso l'altra cella)
	if _dietro < 0 or _tele.is_empty() or _tele[_dietro] == xf:
		xf.append(t * Transform3D(Basis.from_scale(Vector3(lungo, ALTO, SPESSO)), Vector3.ZERO))
	else:
		for z: float in [0.25, -0.25]:
			var dove: Array[Transform3D] = xf if z > 0.0 else _tele[_dietro]
			dove.append(t * Transform3D(Basis.from_scale(Vector3(lungo, ALTO, SPESSO * 0.5)), Vector3(0, 0, SPESSO * z)))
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
	_scatole("Fianchi", notte, _legno_del_retro())


## La grata con la catena: dall'approdo la porta si vede, a due metri, e non ci si arriva.
func _grata() -> void:
	var fine := 2.36
	_sbarre(Vector3(GRATA_X, 0.0, (Z0 + fine) * 0.5), Vector3.RIGHT, fine - Z0, 2.9)


## Un fondale intero sul bordo fra le due celle, appeso: sale fra le capriate come a teatro (di lato coprirebbe i varchi).
func _fondali() -> void:
	# (le funi stanno ferme, dal soffitto: salendo il fondale le copre)
	var funi: Array[Transform3D] = []
	for i in 4:
		var a := centro(FONDALI[i][0])
		var b := centro(FONDALI[i][1])
		var n := AnimatableBody3D.new()
		n.name = "Fondale%d" % (i + 1)
		n.sync_to_physics = false
		n.transform = Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP), (a + b) * 0.5)
		var size := Vector3(LZ - SPESSO * 3.0, ALTO - 0.02, SPESSO * 0.6)
		var f := CollisionShape3D.new()
		var sb := BoxShape3D.new()
		sb.size = size
		f.shape = sb
		f.position.y = ALTO * 0.5
		n.add_child(f)
		var m := MeshInstance3D.new()
		m.name = "Tela"
		m.mesh = BoxMesh.new()
		m.transform = Transform3D(Basis.from_scale(size), Vector3(0, ALTO * 0.5, 0))
		m.material_override = _cielo(cielo_di(FONDALI[i][0]))
		n.add_child(m)
		add_child(n)
		fondali.append(n)
		for s: float in [-1.0, 1.0]:
			var q := n.transform * Vector3(s * size.x * 0.4, 0, 0)
			var da := PALCO + ALTO - 0.03
			funi.append(_scatola(Vector3(0.018, SOFFITTO - da, 0.018), Vector3(q.x, (SOFFITTO + da) * 0.5, q.z)))
	_scatole("Funi", funi, _materiale("corda", Color(0.45, 0.37, 0.26)))


## Il fondale [param n] (1-4) sale e il rientro si apre; con [param subito] è già su (partita ricaricata). Lo chiama racconto
## (IncrociLabirinto) quando nessuno guarda.
func apri_rientro(n: int, subito := false) -> void:
	var f := fondali[n - 1]
	if f.has_meta(&"su"):
		return
	f.set_meta(&"su", true)
	var y := PALCO + ALTO - 0.05
	if subito:
		f.position.y = y
		return
	Audio.suona(&"catena_tirata", f.global_position + Vector3.UP * 3.0, -4.0, 0.8)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(f, "position:y", y, 2.4)


# --- luci, acqua, lei -------------------------------------------------------------------------------------------------

func _cielo(i: int) -> ShaderMaterial:
	var nome := "quinta%d" % i
	if not _mat.has(nome):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/fiume/quinta.gdshader")
		m.set_shader_parameter(&"cielo", load(DIR + NOMI[i] + ".jpg"))
		m.set_shader_parameter(&"rilievo", load(DIR + NOMI[i] + "_n.jpg"))
		m.set_shader_parameter(&"rumore", load(PezziShow.RUMORE))
		m.set_shader_parameter(&"alta", ALTO)
		var o := to_global(Vector3(X0, PALCO, Z0))
		m.set_shader_parameter(&"piede", o.y)
		m.set_shader_parameter(&"inizio", Vector2(o.x, o.z))
		_mat[nome] = m
	return _mat[nome]


## Le quinte viste da fuori, dall'approdo: assi, telaio e tela grezza. Da qui si vede che è un teatro.
func _legno_del_retro() -> ShaderMaterial:
	var m := _cielo(3).duplicate() as ShaderMaterial
	m.set_shader_parameter(&"retro", 1.0)
	return m


## IL RIFLESSO DICE LA VERITÀ: nell'acqua sotto i tre anelli sbagliati dopo il primo, dove sulla quinta c'è dipinto il sole, si riflette un
## occhio. Il riflesso è vero (si muove con chi guarda), calcolato sulla quinta di fronte a chi entra.
const BUGIARDI := [["B4", Vector3.LEFT], ["C6", Vector3.LEFT], ["C7", Vector3.BACK]]


func _riflessi() -> void:
	for d: Array in BUGIARDI:
		var c := centro(d[0])
		var lato: Vector3 = d[1]
		var muro := c + lato * ((LX if lato.x != 0.0 else LZ) * 0.5 - SPESSO)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/fiume/riflesso_bugiardo.gdshader")
		var i := cielo_di(d[0])
		m.set_shader_parameter(&"cielo", load(DIR + NOMI[i] + ".jpg"))
		m.set_shader_parameter(&"sole", SOLI[i])
		m.set_shader_parameter(&"muro", to_global(muro))
		m.set_shader_parameter(&"verso", (global_basis * -lato).normalized())
		m.set_shader_parameter(&"lungo", (global_basis * Basis.looking_at(lato, Vector3.UP).x).normalized())
		var o := to_global(Vector3(X0, PALCO, Z0))
		m.set_shader_parameter(&"piede", o.y)
		m.set_shader_parameter(&"inizio", Vector2(o.x, o.z))
		m.set_shader_parameter(&"alta", ALTO)
		var n := MeshInstance3D.new()
		n.name = "Riflesso" + d[0]
		var p := PlaneMesh.new()
		p.size = Vector2(LX - 0.1, LZ - 0.1)
		n.mesh = p
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.position = c + Vector3(0, PELO - PALCO, 0) - _acqua.position + Vector3.UP * 0.006
		_acqua.add_child(n)      # (si inclina con l'acqua)


func _luci() -> void:
	for i in LUCI.size():
		var d: Array = LUCI[i]
		var l := SpotLight3D.new()
		l.name = "LuceCielo%d" % i
		l.position = d[0] + Vector3.UP * PALCO
		l.rotation.x = -PI * 0.5
		l.light_color = d[1]
		l.light_energy = d[2]
		l.spot_range = 9.0 if i == 3 else 7.5      # (la notte copre due file, da A9 a D8)
		l.spot_attenuation = 1.2
		l.spot_angle = CONO
		l.spot_angle_attenuation = 0.35
		l.distance_fade_enabled = true
		l.distance_fade_begin = 22.0
		l.distance_fade_length = 5.0
		l.set_meta(&"risveglio_ignora", true)      # (si tara com'è, comunque si carichi la stanza)
		add_child(l)
		var lamp := (load("res://assets/fiume_lento/lampada_capannone.glb") as PackedScene).instantiate() as Node3D
		lamp.name = "LampadaCielo%d" % i
		lamp.position = l.position + Vector3.UP * 0.3
		add_child(lamp)
		_scatole("Filo%d" % i, [_scatola(Vector3(0.012, SOFFITTO + 0.013 - lamp.position.y, 0.012), Vector3(lamp.position.x, (SOFFITTO + 0.003 + lamp.position.y) * 0.5, lamp.position.z))] as Array[Transform3D], _materiale("ferro", Color.WHITE))


## In fondo alla colonna D una rossa d'emergenza avvitata al telaio: da J3 è il punto da raggiungere, e lì davanti si gira per J4.
func _rossa() -> void:
	# (di fianco alla luna dipinta, dalla parte dove si gira: la luna diventa rossa e resta intera)
	PezziShow.rossa(self, "RossaCieli", centro("D8") + Vector3(-0.44, 2.36, -LZ * 0.5 + SPESSO * 0.5), Vector3.BACK)


## I locali tecnici danno il loro ambiente alla camera finché sta nella loro scatola, e nella scatola cade mezzo corridoio finale (da A5 ad
## A9): qui resta quello del capannone.
var _fuori := AABB()


func _resta_fuori() -> void:
	_fuori = global_transform * AABB(Vector3(X0 - 0.5, -0.3, Z0 - LZ * 9.0 - 0.5), Vector3(LX * 4.0 + 1.0, 7.5, LZ * 9.0 + 3.0))
	LookTecnici.esclusi.append(_fuori)


func _exit_tree() -> void:
	LookTecnici.esclusi.erase(_fuori)
	_fuori = AABB()


## Lo sciacquio sotto la griglia, e ogni tanto una quinta che respira, vicino ma mai davanti a te.
func _ascolta(p: Player, delta: float) -> void:
	var qui := sul_palco(p)
	if _sotto == null and qui:
		_sotto = Audio.crea_loop(&"acqua_griglia_loop", _acqua)
	if _sotto:
		_sotto.position = _acqua.to_local(Vector3(p.global_position.x, _acqua.global_position.y, p.global_position.z))
		_sotto.volume = move_toward(_sotto.volume, 1.0 if qui else 0.0, delta * 0.6)
	if not qui or (finale and finale._in_scena):
		return
	_t_tela -= delta
	if _t_tela <= 0.0:
		_t_tela = randf_range(6.0, 13.0)
		var dietro := p.global_basis.z.rotated(Vector3.UP, randf_range(-1.1, 1.1))
		Audio.suona(&"tela_quinta", p.global_position + dietro * randf_range(2.0, 4.5) + Vector3.UP * 1.8, 0.0, randf_range(0.9, 1.08))


## Il giocatore è sul palco?
func sul_palco(p: Player) -> bool:
	var q := to_local(p.global_position)
	return q.y > PALCO - 0.2 and q.x > X0 and q.x < X0 + LX * 4.0 and q.z < Z0 and q.z > Z0 - LZ * 9.0


func _process(delta: float) -> void:
	if _acqua == null:
		return
	if not _fuori.has_volume():
		_resta_fuori()
	_t += delta
	_acqua.rotation.x = deg_to_rad(PENDE) * 0.5 * sin(TAU * _t / PERIODO)
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		return
	_ascolta(p, delta)
	if lei == null:
		for a in get_tree().get_nodes_in_group(AcquaDiLei.GRUPPO):
			if a is AcquaDiLei and (a as AcquaDiLei).chiave_zona == &"labirinto_cieli":
				lei = a
				# (niente lei.acque: vuole vasche vere, WaterTank; vuoto vuol dire «sempre in acqua». Con la mesh la luce restava spenta)
		return
	# gira sotto di te: un'ellisse larga attorno a dove sei, sempre sotto la griglia; ogni giro è un po' più stretto
	_prossimo_giro -= delta
	if _prossimo_giro > 0.0 or not lei.abilitata or not sul_palco(p) or lei.fase != AcquaDiLei.Fase.LONTANA or lei.in_giro():
		return
	_prossimo_giro = 9.0
	var qui := to_local(p.global_position)
	var punti := PackedVector3Array()
	var da := randf() * TAU
	for i in 9:
		var a := da + TAU * i / 8.0
		var largo := lerpf(3.6, 1.0, i / 8.0)
		punti.append(to_global(Vector3(clampf(qui.x + cos(a) * largo, X0 + 0.5, X0 + LX * 4.0 - 0.5), PELO - 0.28,
				clampf(qui.z + sin(a) * largo * 1.3, Z0 - LZ * 9.0 + 0.5, Z0 - 0.5))))
	lei.percorri(punti, 1.3)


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
