extends Node3D
## Il fiume lento nel gioco (aspetto A, "giungla finta", scelta dell'utente del 19 ottobre), lungo la
## strada di risalita della tappa 7 (GDD, "Allungare il capitolo"; logica approvata il 18 ottobre in
## docs/proposte/fiume_infermeria/nota_logica.md). Costruisce da solo, all'avvio, il capannone con il
## canale, le banchine, la giungla finta, le luci e la logica di enigma-logica (FiumeLento, TrattoFiume,
## ParatiaFiume, CartelloUscita).
##
## La pianta (coordinate locali, banchine a quota 0, la corrente gira in senso orario visto da sopra):
## - al centro la vasca dell'imbarco, con la ciambella ormeggiata nell'angolo nord-ovest;
## - dall'imbarco il canale va a nord e diventa un anello di raggio [constant R] che gira per tre quarti:
##   bivio 1 a est, bivio 2 a sud, bivio 3 a ovest;
## - a ogni bivio il ramo sbagliato è un raggio che torna dritto alla vasca dell'imbarco (corto e più
##   veloce, finisce con uno scivolo); il ramo giusto continua sull'anello;
## - dopo il bivio 3 il ramo giusto esce a ovest fino all'approdo, con la scaletta e la porta di servizio
##   verso la zona del personale;
## - si entra dalla porta nel muro nord, nel quarto nord-ovest dove non passa il canale, e si arriva a
##   piedi alla vasca dell'imbarco.
## I tre bivi seguono la nota: al 1 la paratia manda nel ramo sbagliato (il disco a strisce si vede
## dritto davanti), al 2 è già giusta, al 3 il disco è dietro una colonna e si vede solo dopo esserci
## passati. I cartelli verdi d'uscita sono accesi solo sopra i rami giusti.
## I nomi dei nodi che usano i test e il livello: FiumeLento (con i tratti Imbarco, Giusto1, Giusto2,
## Uscita, Sbagliato1..3 e le paratie Paratia1..3), Marker/Ingresso, Marker/Imbarco, Marker/Approdo,
## Marker/PortaPersonale.

const DIR := "res://assets/fiume_lento/"
## Raggio dell'anello (asse del canale), larghezza dell'acqua, fondo e pelo.
const R := 24.0
const W := 3.2
const FONDO := -0.9
const ACQUA := -0.22
## La ciambella galleggia poco sotto il pelo.
const GALLA := ACQUA - 0.12
## Banchine lungo l'anello (dal bordo dell'acqua), la vasca dell'imbarco (mezzo lato), le conche dei bivi
## (mezzo lato).
const BANCA := 1.4
const VASCA := 3.6
const CONCA := 3.0
## Il capannone: da X0 a X1, da Z0 a Z1, alto TETTO.
const X0 := MisureStanze.FIUME_X0
const X1 := 28.6
const Z0 := -28.6
const Z1 := 28.6
const TETTO := 7.6
## La Galleria della nanna (GalleriaNanna, risalita_fiume.md, 8): dopo il bivio 3 il ramo d'uscita non arriva più dritto,
## scende a sud in un tunnel basso, gira e torna su: 53 m invece di 10. Falso: l'uscita della 0.6.1.
const NANNA := true
## L'approdo in fondo al ramo d'uscita (dove finisce l'acqua; senza la Galleria, il centro della conca) e la porta di servizio
## nel muro ovest (z).
const APPRODO := Vector2(-38.2, 3.4) if NANNA else Vector2(-34.0, 0.0)
const PORTA_Z := 0.0
## La porta d'ingresso nel muro nord (x).
const INGRESSO_X := -26.0
## Dove è ormeggiata la ciambella, nell'angolo nord-ovest della vasca: ci arrivano anche i rami sbagliati.
const ORMEGGIO := Vector3(-2.9, 0, -2.9)
## I muri che chiudono la parte dove si cammina: a ovest l'approdo, a est la fascia lungo il muro nord
## (oltre il raggio d'imbarco); Z_PIAZZA_NORD è il bordo nord del canale dove passa quel muro.
const MURO_APPRODO := -30.5
const MURO_PIAZZA := 3.6
const Z_PIAZZA_NORD := -22.2
## Dove finisce la fila delle transenne, davanti alla cabina dell'imbarco.
const PILA_CIAMBELLE := Vector3(-VASCA - 1.64, 0, -VASCA - 5.6)
const FINE_FILA := Vector3(-VASCA - 3.2, 0, -VASCA - 3.4)
## Le lampade calde del corridoio delle pile, dall'ingresso all'imbarco: le tre appese alle pile e le due del muro nord.
## Al 20% di com'erano nella 0.3.16, luce e globo, come le lampade tonde del tunnel (riscontro dell'utente sulla 0.3.19:
## "ERANO AL 20 QUELLE"; prima, dalla 0.3.17, al 60% e col globo pieno).
const LUCE_CORRIDOIO := 0.2
## Tutte le altre lampade a gabbia del fiume (16 sulla roccia lungo l'anello, quella dell'approdo e quella sul muro
## della piazza) al 20% di com'erano, luce e globo, come il corridoio e il tunnel (riscontro dell'utente sulla 0.3.19:
## "A 20 anche quelle"). Le calde scendono ancora al 40% con le luci bianche (VarianteLuci), come prima.
const LAMPADE_TONDE := 0.2
## Velocità dei rami sbagliati (m/s).
const VELOCITA_RITORNO := 3.0
## Lo scivolo in fondo ai rami sbagliati (scelta B dell'utente, 22 ottobre): negli ultimi SCIVOLO_L metri
## prima della vasca dell'imbarco un canale stretto (largo 2 x SCIVOLO_A) di vetroresina colorata, con
## l'acqua veloce che scende di SCIVOLO_DISCESA e sbocca nella vasca. Il fiume resta alla stessa altezza:
## lungo il raggio, prima dello scivolo, il pelo sale piano (1,4%, non si nota) di quanto poi scende.
const SCIVOLO_L := 4.0
const SCIVOLO_A := 0.7
const SCIVOLO_DISCESA := 0.2

## La giostra (build di stupore, docs/visione/reparti/risalita_fiume.md): seduti sulla ciambella, la lucina che corre sul
## filo e i fari sotto il pelo al posto delle lampade a gabbia dell'anello (i modelli restano, spenti), l'acqua che si
## legge, la fila «alto così» (FiumeGiostra, FiloLampadine, FiumeAcqua). Falso: il fiume della 0.6.1.
const LUCI_GIOSTRA := true
const ACQUA_NUOVA := true
## I teatrini dei sette posti lungo l'anello (ScenaGiostra). Falso: al loro posto torna la roccia.
const SCENE := true
## I pannelli di roccia da 5 mila triangoli (con le normali di quelli da 40 mila) al posto di quelli interi: ce ne sono 282.
const ROCCIA_LEGGERA := true
## I fari sommersi con LUCI_GIOSTRA: colore, energia, portata.
const FARO_COLORE := Color(0.84, 0.93, 0.82)
const FARO_ENERGIA := 1.0
const FARO_RAGGIO := 4.2

var acqua: FiumeAcqua
var giostra: FiumeGiostra
var galleria: GalleriaNanna
var labirinto: LabirintoCieli
var ninna: NinnaNanna
## I teatrini della giostra (ScenaGiostra), per nome.
var scene := {}
var mat_vasca: Material
var mat_banca: Material
var mat_acqua: Material
var mat_roccia: Material

## L'order del checkpoint dell'ingresso; quello dell'approdo è il successivo (prima dell'infermeria, 120).
@export var ordine_checkpoint := 100

var fiume: FiumeLento
var tratti := {}
## L'acqua: le strisce dei canali ([punti 2D, larghezza]) e le conche (poligoni 2D).
var _strisce: Array = []
var _conche: Array = []
var _collisioni: StaticBody3D
var _barriere: StaticBody3D
var _poligoni_acqua_cache: Array = []
## Le toppe d'acqua delle conche come le vede il pavimento: cominciano qualche cm dentro la striscia (#130, le pinne).
var _toppe_pavimento: Array = []
## Le pareti dei canali e le barriere lungo l'acqua (per [method lati_storti]).
var _pareti_mesh: MeshInstance3D
var _barriere_forma: ConcavePolygonShape3D
## I pezzi di pavimento 2D con il loro rettangolo (per [method lati_storti]).
var _pezzi_pavimento: Array = []
var _mat_globo: StandardMaterial3D
var _mat_faro: StandardMaterial3D
var _mat_faro_giostra: ShaderMaterial
## Vero: _ready non costruisce niente, lo fa [method costruisci_a_pezzi] un po' per fotogramma.
var costruzione_a_pezzi := false
var costruita := false
## Quanto lavora al massimo un pezzo della costruzione (microsecondi); con [method accelera] i pezzi più grandi.
const PEZZO_US := 12000
const PEZZO_SVELTO_US := 25000
## Le estrazioni dal generatore comune fatte finora (vero: randf_range, falso: randf), per rimetterlo com'era a
## ogni ripresa ([method _pausa]).
var _tiri: Array[bool] = []
var _t_pezzo := 0
var _pezzo_us := PEZZO_US


func _ready() -> void:
	if not costruzione_a_pezzi:
		_costruisci()


## Costruisce il capannone a pezzi, qualche millisecondo per fotogramma (la Risalita caricata a gioco avviato):
## il nodo va messo nella scena con [member costruzione_a_pezzi] vero, poi si aspetta questa.
func costruisci_a_pezzi() -> void:
	if not costruita:
		await _costruisci()


## I pezzi rimasti più grandi (il giocatore è arrivato prima che finisse): sempre a pezzi, mai tutto in un fotogramma
## (collaudo del 23 ottobre: 503 ms di fermo nella sala pompe).
func accelera() -> void:
	_pezzo_us = PEZZO_SVELTO_US


func _costruisci() -> void:
	_t_pezzo = Time.get_ticks_usec()
	seed(1021)
	_tiri.clear()
	mat_vasca = load(DIR + "mat_mosaico_blu.tres")
	mat_banca = load(DIR + "mat_cemento.tres")
	if ACQUA_NUOVA or LUCI_GIOSTRA:
		acqua = FiumeAcqua.new()
		acqua.name = "Acqua"
		add_child(acqua)
	mat_acqua = load(DIR + "acqua_fiume.tres")
	if ACQUA_NUOVA:
		mat_acqua = FiumeAcqua.materiale()
		acqua.materiali.append(mat_acqua)
	mat_roccia = load(DIR + "mat_roccia_ocra.tres")
	_mat_globo = StandardMaterial3D.new()
	_mat_globo.albedo_color = Color(1.0, 0.85, 0.55)
	_mat_globo.emission_enabled = true
	_mat_globo.emission = Color(1.0, 0.7, 0.35)
	# (al 20%, come la luce: LAMPADE_TONDE, e LUCE_CORRIDOIO nel corridoio, che vale lo stesso)
	_mat_globo.emission_energy_multiplier = 3.0 * LAMPADE_TONDE
	_mat_faro = StandardMaterial3D.new()
	_mat_faro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_faro.albedo_color = Color(0.75, 0.95, 1.0) * 0.45
	_collisioni = StaticBody3D.new()
	_collisioni.name = "Collisioni"
	add_child(_collisioni)
	_barriere = StaticBody3D.new()
	_barriere.name = "Barriere"
	_barriere.collision_layer = Layers.BARRIERS
	_barriere.collision_mask = 0
	add_child(_barriere)
	_tracciato()
	await _pausa()
	await _acqua_e_banchine()
	await _pausa()
	await _capannone()
	await _pausa()
	await _logica()
	await _pausa()
	_bivi()
	await _pausa()
	await _giungla()
	await _pausa()
	await _imbarco()
	await _pausa()
	_approdo()
	await _rocce_imbarco()
	await _pile()
	await _ciambelle_a_riva()
	_marker()
	_checkpoint()
	if NANNA:
		galleria = GalleriaNanna.new()
		galleria.name = "Galleria"
		galleria.casa = self
		add_child(galleria)
		await galleria.costruisci(_pausa)
		if LabirintoCieli.attivo:
			labirinto = LabirintoCieli.new()
			labirinto.name = "Labirinto"
			labirinto.casa = self
			add_child(labirinto)
			await labirinto.costruisci(_pausa)
		ninna = NinnaNanna.new()
		ninna.name = "NinnaNanna"
		ninna.casa = self
		ninna.fiume = fiume
		ninna.acqua = acqua
		ninna.galleria = galleria
		add_child(ninna)
		ninna.prepara()
	if SCENE:
		for sc: ScenaGiostra in [ColazioneGiostra.new(), BagnettoGiostra.new(), FestaGiostra.new()]:
			sc.casa = self
			sc.fiume = fiume
			add_child(sc)
			scene[sc.name] = sc
			sc.costruisci()
			await _pausa()
	if LUCI_GIOSTRA:
		giostra = FiumeGiostra.new()
		giostra.name = "Giostra"
		giostra.casa = self
		add_child(giostra)
		await giostra.costruisci(_pausa)
	# le cose delle altre squadre (innesti/LEGGIMI.md)
	for passo: Callable in Innesti.passi(self, &"fiume"):
		await _pausa()
		passo.call()
	costruita = true


## Nella costruzione a pezzi, passato il tempo di un pezzo, il resto al fotogramma dopo. Altrimenti niente (e la
## costruzione resta tutta nello stesso fotogramma, come prima).
func _pausa() -> void:
	if costruzione_a_pezzi and Time.get_ticks_usec() - _t_pezzo > _pezzo_us:
		# (tolto dalla scena a metà, per esempio cambiando partenza F9: aspetta di rientrarci; se intanto viene liberato,
		# la costruzione finisce lì, senza errori)
		if not is_inside_tree():
			await tree_entered
		await get_tree().process_frame
		# (anche dopo: la partenza può cambiare proprio in quel fotogramma, e il pezzo che segue chiede i posti nel mondo)
		if not is_inside_tree():
			await tree_entered
		_t_pezzo = Time.get_ticks_usec()
		# fra un fotogramma e l'altro il generatore comune l'hanno usato altri (luci che sfarfallano, suoni): lo si
		# rimette dov'era, così rocce, palme e transenne vengono come costruite tutte insieme
		seed(1021)
		for r in _tiri:
			if r:
				randf_range(0.0, 1.0)
			else:
				randf()


func _randf() -> float:
	_tiri.append(false)
	return randf()


func _randf_range(da: float, a: float) -> float:
	_tiri.append(true)
	return randf_range(da, a)


# --- il tracciato -----------------------------------------------------------------------------------

## Un punto dell'anello all'angolo [param gradi] (da nord, in senso orario visto da sopra).
static func anello(gradi: float, raggio := R) -> Vector3:
	var a := deg_to_rad(gradi)
	return Vector3(raggio * sin(a), 0.0, -raggio * cos(a))


static func _arco(da: float, a: float, passo := 7.5) -> Array:
	var out := []
	var n := maxi(int(ceil(absf(a - da) / passo)), 1)
	for i in n + 1:
		out.append(anello(lerpf(da, a, float(i) / n)))
	return out


## Le curve dei tratti (a quota 0: la ciambella è più giù di GALLA).
func percorsi() -> Dictionary:
	var imb := [ORMEGGIO, Vector3(-0.9, 0, -3.8), Vector3(0, 0, -6.5), Vector3(0, 0, -14.0), Vector3(2.8, 0, -20.6)]
	imb.append_array(_arco(25.0, 90.0))
	return {
		"Imbarco": imb,
		"Giusto1": _arco(90.0, 180.0),
		"Giusto2": _arco(180.0, 270.0),
		"Uscita": _percorso_galleria() if NANNA else [anello(270.0), Vector3(-29.0, 0, 0.0), Vector3(APPRODO.x + 0.6, 0, APPRODO.y)],
		"Sbagliato1": [anello(90.0), Vector3(12.0, 0, 0), Vector3(VASCA + 0.2, 0, 0), Vector3(0.6, 0, -1.2), ORMEGGIO],
		"Sbagliato2": [anello(180.0), Vector3(0, 0, 12.0), Vector3(0, 0, VASCA + 0.2), Vector3(-1.4, 0, 0.2), ORMEGGIO],
		"Sbagliato3": [anello(270.0), Vector3(-12.0, 0, 0), Vector3(-VASCA - 0.2, 0, 0), Vector3(-3.0, 0, -1.2), ORMEGGIO],
	}


## Il ramo d'uscita con la Galleria: dritto a ovest fino al muro, un quarto di giro verso sud, la corsia dell'andata, mezzo
## giro in fondo, la corsia del ritorno fino all'approdo. [param fine]: la z dove si ferma.
static func _percorso_galleria(fine := 3.4) -> Array:
	var out := [anello(270.0), Vector3(-27.0, 0, 0.0)]
	for i in 7:
		var a := PI * 0.5 * i / 6.0
		out.append(Vector3(-30.5 - 2.6 * sin(a), 0, 2.6 - 2.6 * cos(a)))
	for z: float in [6.0, 9.5, 13.0, 16.5, 19.0]:
		out.append(Vector3(-33.1, 0, z))
	for i in 9:
		var a := PI * i / 8.0
		out.append(Vector3(-35.65 + 2.55 * cos(a), 0, 20.6 + 2.55 * sin(a)))
	for z: float in [18.5, 15.0, 11.5, 8.0, 5.0]:
		out.append(Vector3(-38.2, 0, z))
	out.append(Vector3(-38.2, 0, fine))
	return out


func _tracciato() -> void:
	# l'acqua: i canali tra una conca e l'altra (l'anello si interrompe nelle conche dei bivi)
	var bivi := [90.0, 180.0, 270.0]
	_striscia(_punti2([Vector3(0, 0, -VASCA + 0.2), Vector3(0, 0, -14.0), Vector3(2.8, 0, -20.6)] + _arco(25.0, 90.0 - 7.0)))
	_striscia(_punti2(_arco(90.0 + 7.0, 180.0 - 7.0)))
	_striscia(_punti2(_arco(180.0 + 7.0, 270.0 - 7.0)))
	if NANNA:
		var g := _percorso_galleria(2.55)
		g[0] = anello(270.0) + Vector3(-CONCA + 0.2, 0, 0)
		g.remove_at(1)
		_striscia(_punti2(g))
	else:
		_striscia(_punti2([anello(270.0) + Vector3(-CONCA + 0.2, 0, 0), Vector3(APPRODO.x + 2.0, 0, APPRODO.y)]))
	for g in bivi:
		var c := anello(g)
		var verso := -Vector2(c.x, c.z).normalized()
		var dentro := Vector2(c.x, c.z) + verso * (CONCA - 0.2)
		var fine := verso * (VASCA - 0.2) * -1.0
		_striscia(_punti2([Vector3(dentro.x, 0, dentro.y), Vector3(fine.x, 0, fine.y)]))
		# la conca del bivio: un quadrato allineato al raggio
		_conche.append(_quadrato(Vector2(c.x, c.z), CONCA, atan2(verso.y, verso.x)))
	_toppe_conche()
	_conche.append(_quadrato(Vector2.ZERO, VASCA, 0.0))
	# l'approdo (con la Galleria la corsia del ritorno finisce contro la banchina: niente conca)
	if not NANNA:
		_conche.append(PackedVector2Array([APPRODO + Vector2(-2.2, -2.4), APPRODO + Vector2(2.2, -2.4), APPRODO + Vector2(2.2, 2.4), APPRODO + Vector2(-2.2, 2.4)]))


## Le punte squadrate dei canali dell'anello escono di qualche centimetro dal lato della conca del bivio dove entrano:
## fra la punta e la conca restava una lama di pavimento larga 5-15 cm con l'acqua dai due lati (#130). La toppa è il
## canale prolungato dritto di 1 m dentro la conca, meno la conca: proprio la lama, che diventa acqua. Non tocca le
## strisce, quindi i bordi dell'anello restano dov'erano.
func _toppe_conche() -> void:
	for i in 3:
		var pts: PackedVector2Array = _strisce[i]
		for fine in ([pts.size() - 1] if i == 0 else [0, pts.size() - 1]):
			var p: Vector2 = pts[fine]
			var d: Vector2 = (p - pts[fine - 1 if fine > 0 else 1]).normalized()
			var o := d.orthogonal() * W * 0.5
			var ext := PackedVector2Array([p - o, p + o, p + o + d, p - o + d])
			# Il pavimento si taglia con la toppa allungata di 3 cm dentro la striscia: la fine della striscia di
			# offset_polyline e l'inizio della toppa non coincidono al decimo di mm, e fra le due restava una lama di
			# pavimento larga meno di 1 cm con due pareti schiena contro schiena dentro l'acqua (#130, le pinne).
			var dentro := d * 0.03
			var ext_pav := PackedVector2Array([p - o - dentro, p + o - dentro, p + o + d, p - o + d])
			var tocca := false
			for c: PackedVector2Array in _conche.duplicate():
				if Geometry2D.intersect_polygons(ext, c).is_empty():
					continue
				tocca = true
				for t: PackedVector2Array in Geometry2D.clip_polygons(ext, c):
					if Geometry2D.is_polygon_clockwise(t) != Geometry2D.is_polygon_clockwise(c):
						t.reverse()
					_conche.append(t)
			if tocca:
				_toppe_pavimento.append(ext_pav)


func _punti2(punti: Array) -> PackedVector2Array:
	var pts := _campiona(punti)
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(p.x, p.z))
	return out


func _striscia(pts2: PackedVector2Array) -> void:
	_strisce.append(pts2)


static func _quadrato(c: Vector2, mezzo: float, ang: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 4:
		var a := ang + PI * 0.25 + PI * 0.5 * k
		out.append(c + Vector2(cos(a), sin(a)) * mezzo * sqrt(2.0))
	return out


## Curva liscia per i punti (maniglie di Catmull-Rom), campionata ogni 0,5 m.
static func _campiona(punti: Array) -> PackedVector3Array:
	var c := Curve3D.new()
	c.up_vector_enabled = false
	for i in punti.size():
		var p: Vector3 = punti[i]
		var a: Vector3 = punti[maxi(i - 1, 0)]
		var b: Vector3 = punti[mini(i + 1, punti.size() - 1)]
		var t := (b - a) * 0.22
		c.add_point(p, -t, t)
	c.bake_interval = 0.5
	return c.get_baked_points()


# --- acqua, canali e banchine -------------------------------------------------------------------------

## Il poligono di una striscia: la polilinea allargata di W/2 (a punte quadre).
func _poligoni_acqua() -> Array:
	var polys: Array = []
	for s in _strisce:
		for p in Geometry2D.offset_polyline(s, W * 0.5, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT):
			polys.append(p)
	polys.append_array(_conche)
	polys.append_array(_toppe_pavimento)
	return polys


func _acqua_e_banchine() -> void:
	var polys := _poligoni_acqua()
	_poligoni_acqua_cache = polys
	# Il pavimento del capannone a quadrotti da 2 m meno l'acqua: un quadrotto non può contenere tutto
	# un canale largo 3,2 m o una conca, quindi niente buchi da triangolare. I lati dei pezzi che non
	# stanno sulla griglia dei quadrotti sono il bordo dell'acqua: lì scendono le pareti del canale.
	var pav := SurfaceTool.new()
	pav.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pareti := SurfaceTool.new()
	pareti.begin(Mesh.PRIMITIVE_TRIANGLES)
	var barriere := PackedVector3Array()
	var x := X0
	while x < X1 - 0.001:
		await _pausa()
		var z := Z0
		while z < Z1 - 0.001:
			var xa := minf(x + 2.0, X1)
			var za := minf(z + 2.0, Z1)
			var pezzi: Array = [PackedVector2Array([Vector2(x, z), Vector2(xa, z), Vector2(xa, za), Vector2(x, za)])]
			for w in polys:
				var dopo: Array = []
				for pz in pezzi:
					dopo.append_array(Geometry2D.clip_polygons(pz, w))
				pezzi = dopo
			for pz in pezzi:
				_pezzi_pavimento.append([Rect2(Vector2(x, z), Vector2(xa - x, za - z)), pz])
				var tri := Geometry2D.triangulate_polygon(pz)
				for k in range(0, tri.size(), 3):
					var t := [pz[tri[k]], pz[tri[k + 1]], pz[tri[k + 2]]]
					# il triangolo con la faccia in su (in Godot la faccia davanti gira in senso orario)
					if (t[1] - t[0]).cross(t[2] - t[0]) < 0.0:
						t = [t[0], t[2], t[1]]
					for v in t:
						pav.set_normal(Vector3.UP)
						pav.set_uv(v * 0.5)
						pav.add_vertex(Vector3(v.x, 0, v.y))
				for i in pz.size():
					var a: Vector2 = pz[i]
					var b: Vector2 = pz[(i + 1) % pz.size()]
					if a.distance_to(b) < 0.001:
						continue
					# la normale verso l'acqua (fuori dal pezzo di pavimento)
					var m := (a + b) * 0.5
					var n := (b - a).orthogonal().normalized()
					if Geometry2D.is_point_in_polygon(m + n * 0.01, pz):
						n = -n
					var tratti_lato: Array = [[a, b]]
					# un lato sul bordo del quadrotto è bordo d'acqua solo dove di là c'è l'acqua: i lati delle conche dei
					# bivi a x ±3 e a x 21, 27, -21, -27 stanno proprio sulla griglia (#130, la riga e il buco all'est)
					if _sulla_griglia(a, b, x, xa, z, za):
						tratti_lato = _tratti_in_acqua(a, b, n * 0.01, polys)
					for ab: Array in tratti_lato:
						var a2: Vector2 = ab[0]
						var b2: Vector2 = ab[1]
						_parete(pareti, a2, b2, Vector3(n.x, 0, n.y))
						for q in [Vector3(a2.x, 0, a2.y), Vector3(b2.x, 0, b2.y), Vector3(b2.x, 2.0, b2.y),
								Vector3(a2.x, 0, a2.y), Vector3(b2.x, 2.0, b2.y), Vector3(a2.x, 2.0, a2.y)]:
							barriere.append(q)
			z += 2.0
		x += 2.0
	_mesh(pav, mat_banca, true, true)
	# Le pareti si vedono dalla parte dell'acqua, ma la loro collisione resta quella di prima (#130): una faccia sola,
	# verso la banchina, così i raggi dall'acqua (il getto, chi cerca il fondo o il pelo) passano fino al fondo.
	var mp := _mesh(pareti, mat_vasca, true, false)
	_pareti_mesh = mp
	var facce := mp.mesh.get_faces()
	for k in range(0, facce.size(), 3):
		var t := facce[k + 1]
		facce[k + 1] = facce[k + 2]
		facce[k + 2] = t
	var fp := CollisionShape3D.new()
	var sp := ConcavePolygonShape3D.new()
	sp.set_faces(facce)
	fp.shape = sp
	_collisioni.add_child(fp)
	# Muro invisibile lungo il bordo dell'acqua (livello "barriere": ferma il giocatore, non il getto né
	# il raggio del tasto E): nel canale non si cade, e sulla ciambella si sale dalla banchina.
	var fb := CollisionShape3D.new()
	var cs := ConcavePolygonShape3D.new()
	cs.set_faces(barriere)
	cs.backface_collision = true
	_barriere_forma = cs
	fb.shape = cs
	_barriere.add_child(fb)
	# il fondo: un piano sotto tutto il capannone
	var fondo := SurfaceTool.new()
	fondo.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(fondo, [Vector3(X0, FONDO, Z1), Vector3(X1, FONDO, Z1), Vector3(X1, FONDO, Z0), Vector3(X0, FONDO, Z0)])
	_mesh(fondo, mat_vasca, false, true, false)
	# il pelo dell'acqua: nastri lungo le strisce (scorrono), lastre ferme nelle conche
	for i in _strisce.size():
		_nastro(_strisce[i], i >= _strisce.size() - 3)   # le ultime tre sono i raggi dei rami sbagliati
	for c in _conche:
		_lastra(c)
	_scivoli()


## Gli scivoli dei rami sbagliati: in ogni raggio, dall'inizio dello scivolo al bordo della vasca, la vasca
## a U di vetroresina (blu dentro, con l'acqua che scende), il bordo e due falde gialle che la raccordano alle
## banchine, chiuse in testa e in fondo.
func _scivoli() -> void:
	var giallo := _vetroresina(Color(0.89, 0.66, 0.06))
	var blu := _vetroresina(Color(0.12, 0.31, 0.63))
	var st_g := SurfaceTool.new()
	st_g.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_b := SurfaceTool.new()
	st_b.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_a := SurfaceTool.new()
	st_a.begin(Mesh.PRIMITIVE_TRIANGLES)
	const T := 0.06          # spessore del bordo
	const SOPRA := 0.3       # il bordo sopra il pelo
	const SOTTO := 0.14      # il fondo sotto il pelo
	var a := SCIVOLO_A
	var b := W * 0.5
	var d0 := VASCA
	var d1 := VASCA + SCIVOLO_L
	for g in [90.0, 180.0, 270.0]:
		var u := anello(g).normalized()
		var r := u.cross(Vector3.UP).normalized()
		var pt := func(d: float, s: float, y: float) -> Vector3: return u * d + r * s + Vector3.UP * y
		var n := 16
		for i in n:
			var da := lerpf(d0, d1, float(i) / n)
			var db := lerpf(d0, d1, float(i + 1) / n)
			var ya := ACQUA + quota_raggio(da)
			var yb := ACQUA + quota_raggio(db)
			# dentro: il profilo a U, da sinistra a destra
			var prof := [Vector2(-a, SOPRA), Vector2(-a, -SOTTO + 0.08), Vector2(-a + 0.08, -SOTTO), Vector2(a - 0.08, -SOTTO),
					Vector2(a, -SOTTO + 0.08), Vector2(a, SOPRA)]
			for k in prof.size() - 1:
				var p0: Vector2 = prof[k]
				var p1: Vector2 = prof[k + 1]
				var verso := Vector3.UP * (1.0 if p0.y < 0.0 and p1.y < 0.0 else 0.3) - r * signf(p0.x + p1.x)
				_faccia(st_b, [pt.call(da, p0.x, ya + p0.y), pt.call(da, p1.x, ya + p1.y), pt.call(db, p1.x, yb + p1.y), pt.call(db, p0.x, yb + p0.y)], verso)
			for lato in [-1.0, 1.0]:
				# il bordo e la falda fino alla banchina (quota 0)
				_faccia(st_g, [pt.call(da, lato * a, ya + SOPRA), pt.call(da, lato * (a + T), ya + SOPRA), pt.call(db, lato * (a + T), yb + SOPRA), pt.call(db, lato * a, yb + SOPRA)], Vector3.UP)
				_faccia(st_g, [pt.call(da, lato * (a + T), ya + SOPRA), pt.call(da, lato * b, 0.0), pt.call(db, lato * b, 0.0), pt.call(db, lato * (a + T), yb + SOPRA)], Vector3.UP + r * lato)
			# l'acqua dello scivolo
			_faccia(st_a, [pt.call(da, -a + 0.02, ya), pt.call(da, a - 0.02, ya), pt.call(db, a - 0.02, yb), pt.call(db, -a + 0.02, yb)], Vector3.UP)
		# il bordo arrotondato della vasca a U, come i bordi degli scivoli del parco
		for lato in [-1.0, 1.0]:
			var ra: Vector3 = pt.call(d0, lato * (a + T * 0.5), ACQUA + SOPRA + 0.02)
			var rb: Vector3 = pt.call(d1, lato * (a + T * 0.5), ACQUA + quota_raggio(d1) + SOPRA + 0.02)
			var bordo := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.045
			cm.bottom_radius = 0.045
			cm.height = ra.distance_to(rb)
			cm.radial_segments = 12
			bordo.mesh = cm
			bordo.material_override = giallo
			var asse := (rb - ra).normalized()
			var x := asse.cross(Vector3.UP).normalized()
			bordo.transform = Transform3D(Basis(x, asse, x.cross(asse)), (ra + rb) * 0.5)
			add_child(bordo)
		# le teste delle falde: in cima verso il canale, in fondo verso la vasca, fin sotto il pelo
		for lato in [-1.0, 1.0]:
			var y1 := ACQUA + quota_raggio(d1)
			_faccia(st_g, [pt.call(d1, lato * a, y1 + SOPRA), pt.call(d1, lato * b, 0.0), pt.call(d1, lato * b, y1 - 0.1), pt.call(d1, lato * a, y1 - 0.1)], u)
			_faccia(st_g, [pt.call(d0, lato * a, ACQUA + SOPRA), pt.call(d0, lato * b, 0.0), pt.call(d0, lato * b, ACQUA - 0.15), pt.call(d0, lato * a, ACQUA - 0.15)], -u)
	_mesh(st_g, giallo, true, false, false).name = "ScivoliFalde"
	_mesh(st_b, blu, true, false, false).name = "ScivoliVasca"
	_mesh(st_a, mat_acqua, false, false, false).name = "AcquaScivoli"   # "acqua...": il controllo di posizionamento lo riconosce


func _vetroresina(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.35
	m.normal_enabled = true
	m.normal_texture = load("res://assets/ambiente/torre/torre_scivoli_vetroresina_nrm.jpg")
	m.normal_scale = 0.5
	# la vetroresina vecchia: lucida a chiazze (la rugosità della torre degli scivoli)
	m.roughness = 1.0
	m.roughness_texture = load("res://assets/ambiente/torre/torre_scivoli_vetroresina_orm.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.5
	return m


## Un quadrilatero con la faccia verso [param verso] (in Godot la faccia davanti gira in senso orario).
func _faccia(st: SurfaceTool, q: Array, verso: Vector3) -> void:
	var g: Vector3 = (q[1] - q[0]).cross(q[2] - q[0])
	if g.length() < 0.000001:
		g = (q[2] - q[0]).cross(q[3] - q[0])
	var idx := [0, 1, 2, 0, 2, 3]
	if g.dot(verso) > 0.0:
		idx = [0, 2, 1, 0, 3, 2]
	var nn := g.normalized() * (-1.0 if g.dot(verso) > 0.0 else 1.0) * -1.0
	for k in idx:
		st.set_normal(nn)
		st.add_vertex(q[k])


## I pezzi del lato a-b che hanno l'acqua dalla parte di [param fuori] (i poligoni dell'acqua si sovrappongono: i pezzi
## si uniscono lungo il lato).
static func _tratti_in_acqua(a: Vector2, b: Vector2, fuori: Vector2, polys: Array) -> Array:
	var lung := a.distance_to(b)
	var dir := (b - a) / lung
	var pezzi: Array = []
	for w in polys:
		for pl in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a + fuori, b + fuori]), w):
			var t0 := clampf((pl[0] - fuori - a).dot(dir), 0.0, lung)
			var t1 := clampf((pl[pl.size() - 1] - fuori - a).dot(dir), 0.0, lung)
			pezzi.append(Vector2(minf(t0, t1), maxf(t0, t1)))
	pezzi.sort_custom(func(p, q): return p.x < q.x)
	var uniti: Array = []
	for p: Vector2 in pezzi:
		if not uniti.is_empty() and p.x <= (uniti[-1] as Vector2).y + 0.001:
			uniti[-1] = Vector2((uniti[-1] as Vector2).x, maxf((uniti[-1] as Vector2).y, p.y))
		else:
			uniti.append(p)
	var out: Array = []
	for p: Vector2 in uniti:
		if p.y - p.x > 0.001:
			out.append([a + dir * p.x, a + dir * p.y])
	return out


## Vero se il lato a-b sta su un bordo del quadrotto (non è bordo d'acqua).
static func _sulla_griglia(a: Vector2, b: Vector2, x0: float, x1: float, z0: float, z1: float) -> bool:
	for gx in [x0, x1]:
		if absf(a.x - gx) < 0.001 and absf(b.x - gx) < 0.001:
			return true
	for gz in [z0, z1]:
		if absf(a.y - gz) < 0.001 and absf(b.y - gz) < 0.001:
			return true
	return false


## Una parete del canale dal bordo a-b giù fino al fondo, con la faccia verso [param n] (l'acqua).
func _parete(st: SurfaceTool, a: Vector2, b: Vector2, n: Vector3) -> void:
	var q := [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, FONDO, b.y), Vector3(a.x, FONDO, a.y)]
	# i triangoli (0, 2, 1) e (0, 3, 2) hanno la faccia davanti (in Godot gira in senso orario) dalla parte di nq: deve
	# guardare l'acqua. (Prima guardava dalla parte opposta: dall'acqua le pareti dei canali non si vedevano, e dietro
	# si vedeva il fondo, dello stesso mosaico; in fondo alla conca del bivio di Giusto1, dove dietro non c'è il fondo,
	# restava una riga di cielo a pelo d'acqua, #130)
	var nq: Vector3 = (q[1] - q[0]).cross(q[3] - q[0])
	if nq.dot(n) < 0.0:
		q = [q[1], q[0], q[3], q[2]]
	var d := (b - a).normalized()
	for idx in [0, 2, 1, 0, 3, 2]:
		var v: Vector3 = q[idx]
		st.set_normal(n)
		st.set_uv(Vector2(v.x * d.x + v.z * d.y, -v.y) * 0.5)
		st.add_vertex(q[idx])


## Quanto sta più su il pelo lungo un raggio sbagliato, a distanza [param d] dal centro: sale piano dalla
## conca del bivio fino all'inizio dello scivolo, poi scende di SCIVOLO_DISCESA fino alla vasca.
static func quota_raggio(d: float) -> float:
	var cima := VASCA + SCIVOLO_L
	if d >= R - CONCA or d <= VASCA:
		return 0.0
	if d >= cima:
		return SCIVOLO_DISCESA * (R - CONCA - d) / (R - CONCA - cima)
	return SCIVOLO_DISCESA * (d - VASCA) / SCIVOLO_L


func _nastro(pts: PackedVector2Array, raggio := false) -> void:
	if raggio:
		# il pelo del canale finisce dove comincia lo scivolo (l'acqua dello scivolo la fa _scivoli)
		var corti := PackedVector2Array()
		var cima := VASCA + SCIVOLO_L
		for i in pts.size():
			if pts[i].length() >= cima:
				corti.append(pts[i])
			elif i > 0 and pts[i - 1].length() > cima:
				corti.append(pts[i].normalized() * cima)
		pts = corti
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dist := 0.0
	var w := W * 0.5 - 0.01
	# (l'acqua nuova si gonfia: il nastro è fatto di quadretti, 8 di traverso e uno ogni 25 cm)
	var trav := 8 if ACQUA_NUOVA else 1
	var lungo := 2 if ACQUA_NUOVA else 1
	for i in pts.size() - 1:
		var y0 := ACQUA + (quota_raggio(pts[i].length()) if raggio else 0.0)
		var y1 := ACQUA + (quota_raggio(pts[i + 1].length()) if raggio else 0.0)
		var p0 := Vector3(pts[i].x, y0, pts[i].y)
		var p1 := Vector3(pts[i + 1].x, y1, pts[i + 1].y)
		var t0 := _tangente2(pts, i)
		var t1 := _tangente2(pts, i + 1)
		var r0 := t0.cross(Vector3.UP).normalized()
		var r1 := t1.cross(Vector3.UP).normalized()
		var d1 := dist + p0.distance_to(p1)
		for u in lungo:
			for k in trav:
				var aq := []
				var uv := []
				for c: Vector2 in [Vector2(u, k), Vector2(u, k + 1), Vector2(u + 1, k + 1), Vector2(u + 1, k)]:
					var a := c.x / lungo
					var b := c.y / trav
					aq.append((p0 - r0 * w).lerp(p0 + r0 * w, b).lerp((p1 - r1 * w).lerp(p1 + r1 * w, b), a))
					uv.append(Vector2(lerpf(dist, d1, a) / 5.0, b))
				for idx in [0, 2, 1, 0, 3, 2]:
					st.set_normal(Vector3.UP)
					st.set_uv(uv[idx])
					st.add_vertex(aq[idx])
		dist = d1
	_mesh(st, mat_acqua, false, false).name = "acqua_nastro"   # il pelo dell'acqua (il controllo di posizionamento lo riconosce dal nome)


func _lastra(c: PackedVector2Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pezzi: Array = [c]
	if ACQUA_NUOVA:
		# a quadretti da 45 cm, perché si gonfi anche nelle conche
		pezzi = []
		var r := Rect2(c[0], Vector2.ZERO)
		for v in c:
			r = r.expand(v)
		var q := 0.45
		for i in int(ceilf(r.size.x / q)):
			for j in int(ceilf(r.size.y / q)):
				var o := r.position + Vector2(i, j) * q
				var cella := PackedVector2Array([o, o + Vector2(q, 0), o + Vector2(q, q), o + Vector2(0, q)])
				for pz: PackedVector2Array in Geometry2D.intersect_polygons(cella, c):
					pezzi.append(pz)
	for pz: PackedVector2Array in pezzi:
		var tri := Geometry2D.triangulate_polygon(pz)
		for k in range(0, tri.size(), 3):
			var t: Array[Vector2] = [pz[tri[k]], pz[tri[k + 1]], pz[tri[k + 2]]]
			# (la faccia in su qualunque sia il verso del pezzo)
			if ACQUA_NUOVA and (t[1] - t[0]).cross(t[2] - t[0]) < 0.0:
				t = [t[0], t[2], t[1]]
			for j in ([0, 1, 2] if ACQUA_NUOVA else [0, 2, 1]):
				st.set_normal(Vector3.UP)
				st.set_uv(t[j] * 0.2)
				st.add_vertex(Vector3(t[j].x, ACQUA + 0.002, t[j].y))
	var m: ShaderMaterial
	if ACQUA_NUOVA:
		m = _acqua_conche()
	else:
		m = (mat_acqua as ShaderMaterial).duplicate() as ShaderMaterial
		m.set_shader_parameter(&"flow_speed", 0.25)
	_mesh(st, m, false, false).name = "acqua_lastra"


## Il materiale dell'acqua delle conche, uno per tutte.
var _mat_conche: ShaderMaterial


func _acqua_conche() -> ShaderMaterial:
	if _mat_conche == null:
		_mat_conche = FiumeAcqua.materiale(true)
		acqua.materiali.append(_mat_conche)
	return _mat_conche


static func _tangente2(pts: PackedVector2Array, i: int) -> Vector3:
	var a := pts[maxi(i - 1, 0)]
	var b := pts[mini(i + 1, pts.size() - 1)]
	var t := b - a
	return Vector3(t.x, 0, t.y).normalized()


func _quad(st: SurfaceTool, q: Array) -> void:
	var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
	if n.length() < 0.5:
		n = Vector3.UP
	for idx in [0, 2, 1, 0, 3, 2]:
		st.set_normal(-n)
		st.add_vertex(q[idx])


func _mesh(st: SurfaceTool, m: Material, ombre: bool, collisione: bool, con_uv := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	st.index()
	if con_uv:
		st.generate_tangents()
	mi.mesh = st.commit()
	mi.material_override = m
	if not ombre:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if collisione:
		var f := CollisionShape3D.new()
		f.shape = mi.mesh.create_trimesh_shape()
		_collisioni.add_child(f)
	return mi


# --- il capannone --------------------------------------------------------------------------------------

func _cemento() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.29, 0.27)
	m.roughness = 0.9
	return m


## I muri di cemento del capannone (con i vani della porta d'ingresso a nord e della porta di servizio
## a ovest) e il tetto di lamiera con le capriate, come nella proposta approvata.
func _capannone() -> void:
	var muro := mat_banca
	var h := TETTO
	var sp := 0.3
	# nord, col vano della porta (1,2 x 2,3)
	var vano := 0.7
	_muro_box(Vector3(INGRESSO_X - vano - X0, h, sp), Vector3((X0 + INGRESSO_X - vano) * 0.5, h * 0.5, Z0 - sp * 0.5), muro)
	_muro_box(Vector3(X1 - INGRESSO_X - vano, h, sp), Vector3((X1 + INGRESSO_X + vano) * 0.5, h * 0.5, Z0 - sp * 0.5), muro)
	_muro_box(Vector3(vano * 2.0, h - 2.3, sp), Vector3(INGRESSO_X, 2.3 + (h - 2.3) * 0.5, Z0 - sp * 0.5), muro)
	# sud ed est pieni
	_muro_box(Vector3(X1 - X0 + sp * 2.0, h, sp), Vector3((X0 + X1) * 0.5, h * 0.5, Z1 + sp * 0.5), muro)
	_muro_box(Vector3(sp, h, Z1 - Z0), Vector3(X1 + sp * 0.5, h * 0.5, (Z0 + Z1) * 0.5), muro)
	# ovest, col vano della porta di servizio dell'approdo
	var zp := PORTA_Z
	_muro_box(Vector3(sp, h, zp - vano - Z0), Vector3(X0 - sp * 0.5, h * 0.5, (Z0 + zp - vano) * 0.5), muro)
	_muro_box(Vector3(sp, h, Z1 - zp - vano), Vector3(X0 - sp * 0.5, h * 0.5, (Z1 + zp + vano) * 0.5), muro)
	_muro_box(Vector3(sp, h - 2.3, vano * 2.0), Vector3(X0 - sp * 0.5, 2.3 + (h - 2.3) * 0.5, zp), muro)
	# il muro che chiude la piazza a est, lungo il muro nord, fino al canale del raggio d'imbarco; la testa, davanti alla
	# fila della roccia fino all'acqua, è solo collisione: lì c'è la roccia (_testa_muro_piazza)
	var z_testa := Z_PIAZZA_NORD - TESTA_MURO
	_muro_box(Vector3(0.3, TETTO, z_testa - Z0), Vector3(MURO_PIAZZA, TETTO * 0.5, (Z0 + z_testa) * 0.5), muro)
	_muro_box(Vector3(0.3, TETTO, TESTA_MURO), Vector3(MURO_PIAZZA, TETTO * 0.5, z_testa + TESTA_MURO * 0.5), null)
	# le due porte: il telaio d'acciaio e l'anta spalancata verso dentro
	await _pausa()
	_porta_aperta(Vector3(INGRESSO_X, 0, Z0), 0.0)
	await _pausa()
	_porta_aperta(Vector3(X0, 0, PORTA_Z), 90.0)
	await _pausa()
	_tetto()


## Il telaio di una porta di servizio nel vano del muro (largo 1,4 m, alto 2,3) e l'anta spalancata
## contro il muro, dalla parte del capannone: la porta guarda verso +Z girata di [param rot] gradi.
func _porta_aperta(pos: Vector3, rot: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot
	add_child(n)
	var telaio := StandardMaterial3D.new()
	telaio.albedo_color = Color(0.3, 0.33, 0.31)
	telaio.metallic = 0.6
	telaio.roughness = 0.5
	var anta := StandardMaterial3D.new()
	anta.albedo_color = Color(0.42, 0.45, 0.43)
	anta.metallic = 0.5
	anta.roughness = 0.6
	for lato in [-1.0, 1.0]:
		_scatola_in(n, Vector3(0.08, 2.3, 0.36), Vector3(lato * 0.66, 1.15, 0.0), telaio)
		# gli stipiti hanno la loro collisione: senza, chi passa la porta ci entrava con la spalla e la testa
		var fs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.08, 2.3, 0.36)
		fs.shape = bs
		fs.transform = n.transform * Transform3D(Basis(), Vector3(lato * 0.66, 1.15, 0.0))
		_collisioni.add_child(fs)
	_scatola_in(n, Vector3(1.4, 0.1, 0.36), Vector3(0, 2.28, 0.0), telaio)
	# l'anta spalancata fin contro il muro (175 gradi: lo stipite non la lascia andare oltre; a 95 gradi quella
	# dell'ingresso entrava nella prima transenna), con la sua collisione
	var cardine := Node3D.new()
	cardine.position = Vector3(0.62, 0, 0.2)
	cardine.rotation_degrees.y = 175.0
	n.add_child(cardine)
	_scatola_in(cardine, Vector3(1.22, 2.2, 0.05), Vector3(-0.61, 1.1, -0.03), anta)
	_scatola_in(cardine, Vector3(0.16, 0.04, 0.06), Vector3(-1.08, 1.05, -0.085), telaio)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.22, 2.2, 0.05)
	f.shape = b
	f.transform = n.transform * cardine.transform * Transform3D(Basis(), Vector3(-0.61, 1.1, -0.03))
	_collisioni.add_child(f)


func _scatola_in(padre: Node3D, size: Vector3, pos: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	padre.add_child(mi)


func _muro_box(size: Vector3, pos: Vector3, m: Material) -> void:
	if m:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = size
		mi.mesh = b
		mi.material_override = m
		mi.position = pos
		add_child(mi)
	var f := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	f.shape = bs
	f.position = pos
	_collisioni.add_child(f)


## Un parallelepipedo aggiunto a [param st] (per fondere in una mesh sola capriate e travi).
func _box_in(st: SurfaceTool, size: Vector3, xf: Transform3D) -> void:
	var h := size * 0.5
	var facce := [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
			[Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT],
			[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]
	for f in facce:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var c := n * h
		var du := u * h
		var dv := v * h
		var q := [c - du - dv, c - du + dv, c + du + dv, c + du - dv]
		var nn := (xf.basis * n).normalized()
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(nn)
			st.add_vertex(xf * q[idx])


func _tetto() -> void:
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color(0.2, 0.21, 0.2)
	ferro.metallic = 0.7
	ferro.roughness = 0.65
	var lamiera := StandardMaterial3D.new()
	lamiera.albedo_color = Color(0.17, 0.18, 0.18)
	lamiera.metallic = 0.5
	lamiera.roughness = 0.7
	var tetto := Node3D.new()
	tetto.name = "Tetto"
	add_child(tetto)
	var sl := SurfaceTool.new()
	sl.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box_in(sl, Vector3(X1 - X0, 0.06, Z1 - Z0), Transform3D(Basis.IDENTITY, Vector3((X0 + X1) * 0.5, TETTO + 0.03, (Z0 + Z1) * 0.5)))
	var ml := MeshInstance3D.new()
	ml.mesh = sl.commit()
	ml.material_override = lamiera
	tetto.add_child(ml)
	# capriate lungo X ogni 5 m: correnti, montanti e diagonali; arcarecci lungo Z ogni 3 m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lx := X1 - X0
	var cx := (X0 + X1) * 0.5
	var z := Z0 + 2.0
	while z < Z1:
		_box_in(st, Vector3(lx, 0.18, 0.14), Transform3D(Basis.IDENTITY, Vector3(cx, TETTO - 0.12, z)))
		_box_in(st, Vector3(lx, 0.14, 0.12), Transform3D(Basis.IDENTITY, Vector3(cx, TETTO - 1.1, z)))
		var x := X0
		var k := 0
		while x < X1:
			_box_in(st, Vector3(0.08, 0.9, 0.08), Transform3D(Basis.IDENTITY, Vector3(x, TETTO - 0.6, z)))
			_box_in(st, Vector3(0.06, 1.35, 0.06), Transform3D(Basis(Vector3.BACK, deg_to_rad(48.0 if k % 2 == 0 else -48.0)), Vector3(x + 1.0, TETTO - 0.6, z)))
			x += 2.0
			k += 1
		z += 5.0
	var xa := X0 + 1.0
	while xa < X1:
		_box_in(st, Vector3(0.1, 0.16, Z1 - Z0), Transform3D(Basis.IDENTITY, Vector3(xa, TETTO - 0.3, (Z0 + Z1) * 0.5)))
		xa += 3.0
	var mf := MeshInstance3D.new()
	mf.mesh = st.commit()
	mf.material_override = ferro
	tetto.add_child(mf)
	# le lampade a campana appese alle capriate: poche accese e deboli, le altre spente o storte
	var punti := [[Vector3(-4.0, 0, -7.0), true], [Vector3(14.0, 0, -18.0), false], [Vector3(22.0, 0, 8.0), true],
			[Vector3(8.0, 0, 22.0), false], [Vector3(-16.0, 0, 17.0), true], [Vector3(-27.0, 0, -3.0), true],
			[Vector3(-10.0, 0, -18.0), false], [Vector3(4.0, 0, 9.0), false]]
	for pt in punti:
		var p: Vector3 = pt[0]
		var zc: float = Z0 + 2.0 + roundf((p.z - Z0 - 2.0) / 5.0) * 5.0
		# la catena dalla lampada all'attacco, una piastrina sotto il corrente basso della capriata (fondo a TETTO - 1,17):
		# prima la catena entrava 7 cm nel corrente, senza attacco (collaudo del 22 ottobre)
		var attacco := MeshInstance3D.new()
		var ab := BoxMesh.new()
		ab.size = Vector3(0.08, 0.02, 0.08)
		attacco.mesh = ab
		attacco.material_override = ferro
		attacco.position = Vector3(p.x, TETTO - 1.18, zc)
		tetto.add_child(attacco)
		var catena := MeshInstance3D.new()
		var cb := BoxMesh.new()
		# (il capo di sotto entra 4 mm nell'occhiello in cima alla lampada, pieno da -1,2 a -7,5 mm: prima finiva a filo
		# della cima, accanto all'occhiello, e il controllo dei capi lo dava nel vuoto)
		cb.size = Vector3(0.02, 1.814, 0.02)
		catena.mesh = cb
		catena.material_override = ferro
		catena.position = Vector3(p.x, TETTO - 3.004 + 0.907, zc)
		catena.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tetto.add_child(catena)
		var l := _metti("lampada_capannone", Vector3(p.x, TETTO - 3.0, zc))
		if pt[1]:
			_luce(Vector3(p.x, TETTO - 3.3, zc), Color(1.0, 0.8, 0.55), 2.2, 10.0)
		else:
			l.rotation_degrees.z = _randf_range(-6.0, 6.0)


# --- modelli e luci --------------------------------------------------------------------------------------

func _glb(nome: String) -> Node3D:
	var p := DIR + nome + ".glb"
	if ROCCIA_LEGGERA and nome == "roccia_parete":
		p = "res://assets/fiume_stupore/roccia_leggera.glb"
	if not ResourceLoader.exists(p):
		push_warning("manca " + p)
		return Node3D.new()
	return (load(p) as PackedScene).instantiate()


func _metti(nome: String, pos: Vector3, rot_y := 0.0, scala := 1.0) -> Node3D:
	var n := _glb(nome)
	n.name = nome
	n.position = pos
	# a terra 1 mm sopra il pavimento, come _a_terra: i modelli hanno il fondo a quota 0 e i materiali a doppia faccia,
	# e il fondo sul pavimento sfarfallava nel cemento dell'ingresso (riscontro dell'utente, collaudo del 24 ottobre)
	if is_zero_approx(pos.y):
		n.position.y = 0.001
	n.rotation_degrees.y = rot_y
	n.scale = Vector3.ONE * scala
	add_child(n, true)   # nomi leggibili (palma_finta2...) anche nei rapporti del controllo di posizionamento
	return n


## Porta [param n] (figlio della scena) a terra: il suo punto più basso 1 mm sopra la quota [param y].
func _a_terra(n: Node3D, y := 0.0) -> void:
	var basso := INF
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		# (rispetto al fiume dai nodi in mezzo: vale anche mentre il fiume si costruisce fuori dal mondo)
		var xf := _xf_nel_fiume(mi as MeshInstance3D)
		for v in (mi as MeshInstance3D).mesh.get_faces():
			basso = minf(basso, (xf * v).y)
	n.position.y += y + 0.001 - basso


## La quota del punto più alto di [param n] (figlio della scena), coi vertici veri.
func _cima(n: Node3D) -> float:
	var alto := -INF
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var xf := _xf_nel_fiume(mi as MeshInstance3D)
		for v in (mi as MeshInstance3D).mesh.get_faces():
			alto = maxf(alto, (xf * v).y)
	return alto


## Una forma di collisione (cilindro) per un oggetto grande sulle banchine.
func _ostacolo(pos: Vector3, raggio: float, alto: float) -> void:
	var f := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = raggio
	c.height = alto
	f.shape = c
	f.position = pos + Vector3(0, alto * 0.5, 0)
	_collisioni.add_child(f)


func _luce(pos: Vector3, colore: Color, energia: float, raggio: float, ombre := false) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = colore
	o.light_energy = energia
	o.omni_range = raggio
	o.omni_attenuation = 1.3
	o.shadow_enabled = ombre
	o.light_volumetric_fog_energy = 1.5
	o.set_meta(&"risveglio_ignora", true)
	if LUCI_GIOSTRA:
		o.distance_fade_enabled = true
		o.distance_fade_begin = 26.0
		o.distance_fade_length = 6.0
	# (senza ombre passerebbero il muro del capannone fino al cartello delle pozze nel corridoio del personale, a 2-3 m:
	# la lampada rossa e quella calda della porta del personale facevano il viola del cartello quasi rosa)
	Strati.maschera_luce(o, 0xFFFFF & ~CartelloPozze.STRATO)
	add_child(o)
	return o


## Lampada di servizio a gabbia (la stessa del portone della torre) con la lampadina calda accesa,
## sul muro o sulla roccia: dà la luce neutra che serve a leggere l'ambiente senza torcia.
func _lampada_calda(pos: Vector3, rot_y: float, energia := 3.0, roccia: Node3D = null) -> void:
	var l := (load("res://assets/enigma_acquari/lampada_gabbia.glb") as PackedScene).instantiate() as Node3D
	l.position = pos
	l.rotation_degrees.y = rot_y
	add_child(l)
	var g := l.find_child("globo", true, false) as MeshInstance3D
	if energia <= 0.0:
		# rotta: il vetro spento e sporco, la gabbia storta
		l.rotation_degrees.z = 9.0
	if roccia:
		await _appoggia_su_roccia(l, roccia, Basis(Vector3.UP, deg_to_rad(rot_y)) * Vector3(0, 0, 1))
	pos = l.position
	# (con la giostra le lampade dell'anello restano sulla roccia, spente: la luce è la lucina)
	if energia <= 0.0 or (LUCI_GIOSTRA and roccia):
		if g:
			var mr := StandardMaterial3D.new()
			mr.albedo_color = Color(0.25, 0.24, 0.2)
			mr.roughness = 0.3
			g.material_override = mr
		return
	if g:
		g.material_override = _mat_globo
	# le lampade del corridoio delle pile arrivano già abbassate (al più 3 × LUCE_CORRIDOIO); le altre al 20% qui
	if energia > 3.0 * LUCE_CORRIDOIO + 0.001:
		energia *= LAMPADE_TONDE
	var dir := Basis(Vector3.UP, deg_to_rad(rot_y)) * Vector3(0, 0, 1)
	_luce(pos + dir * 0.35, Color(1.0, 0.76, 0.5), energia, 11.0)


## Lampada d'emergenza rossa (modello Meshy + luce), che guarda verso [param verso]: [param pos] è sulla faccia
## del muro (o della roccia), dove la staffa si appoggia con la sua piastra.
func _lampada_rossa(pos: Vector3, verso: Vector3, roccia: Node3D = null, ombra := false) -> void:
	var l := LampadaMuro.monta(self, pos, verso)
	if roccia:
		# sulla roccia la piastra non sta dove [param pos] (il centro della staffa è più su o più giù): si misura la
		# sporgenza della roccia proprio sotto la sua impronta, e la lampada va avanti o indietro finché la piastra la
		# tocca (prima a volte restava a più di 5 mm dal rilievo)
		var n := Vector3(verso.x, 0.0, verso.z).normalized()
		var pi := l.get_node("Piastra") as Node3D
		var dietro := to_local(pi.global_position) - n * LampadaMuro.PIASTRA.z * 0.5
		var punto: Vector3 = await _su_roccia(roccia, dietro, n, LampadaMuro.PIASTRA.x * 0.5 - 0.01, LampadaMuro.PIASTRA.y * 0.5 - 0.01)
		# (la roccia leggera ha facce grandi: fra un punto e l'altro della griglia la piastra restava a più di 5 mm, qui entra di 6)
		l.position += n * ((punto - dietro).dot(n) + (-0.006 if ROCCIA_LEGGERA else 0.001))
	_luce(l.position + verso.normalized() * 0.3, Color(1.0, 0.18, 0.12), 2.6, 9.0, ombra)
	if ombra:      # (la lampada non fa ombra alla sua luce: sul muro resterebbe una macchia nera)
		for g in l.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Porta [param l] contro la faccia vera di [param roccia], guardando lungo [param davanti]: dai vertici veri del suo retro
## (fino a 3 cm dal punto più indietro) raggi verso la roccia; la lampada va avanti o indietro finché il vertice più vicino
## sta a 1 mm dalla roccia (con la sporgenza presa su una griglia di 9 punti a volte nessun vertice del retro le stava a
## meno di 5 mm: controllo con la distanza vera, 22 ottobre notte).
func _appoggia_su_roccia(l: Node3D, roccia: Node3D, davanti: Vector3) -> void:
	var d := Vector3(davanti.x, 0.0, davanti.z).normalized()
	var retro := PackedVector3Array()
	var minimo := INF
	for mi in l.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D()
		var k: Node = mi
		while k != self and k != null:
			xf = (k as Node3D).transform * xf
			k = k.get_parent()
		for v in (mi as MeshInstance3D).mesh.get_faces():
			var w := xf * v
			retro.append(w)
			minimo = minf(minimo, w.dot(d))
	var tri: PackedVector3Array = await _triangoli_roccia(roccia, l.position, d, 0.35)
	var dietro := PackedVector3Array()
	var visti := {}
	for w in retro:
		if w.dot(d) <= minimo + 0.03 and not visti.has(w):
			visti[w] = true
			dietro.append(w)
	# (al più 80 vertici del retro, sparsi: i raggi sono in GDScript, e il fiume si costruisce mentre ci si arriva)
	var passo := maxi(1, dietro.size() / 80)
	var meglio := INF
	for j in range(0, dietro.size(), passo):
		await _pausa()
		var w := dietro[j]
		var da := w + d * 1.0
		for i in range(0, tri.size(), 3):
			var h = Geometry3D.ray_intersects_triangle(da, -d, tri[i], tri[i + 1], tri[i + 2])
			if h != null:
				meglio = minf(meglio, da.distance_to(h) - 1.0)
	if meglio < INF:
		l.position -= d * (meglio - 0.001)


## I triangoli di [param roccia] (nel sistema del fiume) vicini a [param dove], di lato e in altezza entro [param raggio].
func _triangoli_roccia(roccia: Node3D, dove: Vector3, davanti: Vector3, raggio: float) -> PackedVector3Array:
	var lato := davanti.cross(Vector3.UP).normalized()
	var tri := PackedVector3Array()
	for mi in roccia.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D()
		var k: Node = mi
		while k != self and k != null:
			xf = (k as Node3D).transform * xf
			k = k.get_parent()
		var f := (mi as MeshInstance3D).mesh.get_faces()
		for i in range(0, f.size(), 3):
			if i % 6000 == 0:
				await _pausa()
			var a := xf * f[i]
			var w := a - dove
			if absf(w.dot(lato)) < raggio and absf(w.y) < raggio:
				tri.append_array([a, xf * f[i + 1], xf * f[i + 2]])
	return tri


## Faro subacqueo nella parete del canale: oblò sotto il pelo e luce nell'acqua. Senza ombreggiatura e
## scuro (la sua luce lo bruciava in una macchia bianca), la luce senza riflessi.
func _faro_subacqueo(pos: Vector3, rot_y: float) -> void:
	var dir := Basis(Vector3.UP, deg_to_rad(rot_y)) * Vector3(0, 0, 1)
	var f := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.1
	cm.bottom_radius = 0.1
	cm.height = 0.03
	f.mesh = cm
	f.material_override = _mat_faro
	if LUCI_GIOSTRA:
		if _mat_faro_giostra == null:
			_mat_faro_giostra = ShaderMaterial.new()
			_mat_faro_giostra.shader = load("res://shaders/fiume/faro_sommerso.gdshader")
		f.material_override = _mat_faro_giostra
	f.position = pos + dir * 0.01
	f.rotation_degrees = Vector3(90, rot_y, 0)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)
	var o := _luce(pos + dir * 0.4, FARO_COLORE if LUCI_GIOSTRA else Color(0.75, 0.95, 1.0),
			FARO_ENERGIA if LUCI_GIOSTRA else 1.6, FARO_RAGGIO if LUCI_GIOSTRA else 4.5)
	o.light_specular = 0.0
	if LUCI_GIOSTRA:
		o.name = "FaroSommerso"
		acqua.aggiungi_faro(o, f)


## Un pannello di roccia finta (4,2 x 3,2 m, alzato fino a 4,9) col retro verso [param rot] + 180: girato
## e specchiato a caso perché non si veda che è sempre lo stesso. Ha la sua collisione.
func _roccia(pos: Vector3, rot: float, specchio = null, largo := 1.0) -> Node3D:
	var r := _metti("roccia_parete", pos, rot)
	for mi in r.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat_roccia
	# (quelli doppi, dietro, e quelli che riempiono i buchi: specchiati o no come dice [param specchio], senza toccare
	# la sequenza casuale degli altri; [param largo] stringe il pannello)
	var sx := (-1.0 if specchio else 1.0) if specchio != null else (1.0 if _randf() < 0.5 else -1.0)
	var sy := 1.5 if specchio != null else _randf_range(1.4, 1.6)
	r.scale = Vector3(sx * largo * (1.0 if specchio != null else _randf_range(0.95, 1.1)), sy, 1.0)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(4.2 * largo, 3.24 * sy, 0.5)
	f.shape = b
	f.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(rot)), pos + Basis(Vector3.UP, deg_to_rad(rot)) * Vector3(0, 3.24 * sy * 0.5, 0.25))
	_collisioni.add_child(f)
	return r


## La roccia lungo le banchine dev'essere continua (riscontro dell'utente; collaudo del 24 ottobre: dalla ciambella,
## a sinistra, fra un pannello e l'altro e nelle zone tenute libere si vedeva il muro grigio liscio). Ogni metro di
## banchina senza un pannello a meno di [constant COPRE] dal suo centro ne riceve uno più stretto (3 m), 5 cm più
## indietro della fila (dove non ci sta, fino a 1,5 m più indietro, verso il muro), così non sta sullo stesso piano dei vicini. Vale anche davanti ai dischi delle paratie (il disco
## sta 85 cm più avanti della faccia della roccia: la roccia gli fa da sfondo) e nelle conche dei bivi; restano libere
## solo le zone dove si cammina (vasca, ingresso, approdo) e la colonna del bivio 3. Si aggiunge a [param rocce].
const COPRE := 1.5
const LARGO_BUCO := 3.0


func _rocce_buchi(rocce: Array) -> void:
	var zone := _zone_libere
	_zone_libere = [zone[0], zone[1], zone[2], zone[zone.size() - 1]]
	var messe := 0
	for s in _strisce:
		for v in _lungo(s, W * 0.5 + BANCA, 1.0, 0.5):
			await _pausa()
			var p: Vector3 = v[0]
			var rot: float = v[1]
			var davanti := Basis(Vector3.UP, deg_to_rad(rot)) * Vector3.BACK
			var coperto := false
			for r in rocce:
				var w: Vector3 = r[0] - p
				# un pannello della stessa sponda (guarda dalla stessa parte) col centro abbastanza vicino
				if w.length() < COPRE and (Basis(Vector3.UP, deg_to_rad(r[1])) * Vector3.BACK).dot(davanti) > 0.7:
					coperto = true
					break
			if coperto:
				continue
			# dove la banchina è diversa (le conche dei bivi) il pannello va più indietro, verso il muro
			for indietro in [0.0, 0.5, 1.0, 1.5]:
				var q: Vector3 = p - davanti * (indietro + 0.05)
				if not _ci_sta(q, rot, LARGO_BUCO, 0.6):
					continue
				# con la piazza dietro ci vuole il posto per il pannello doppio (il retro piatto non si deve vedere)
				if in_piazza(q - davanti * 1.0) and not _ci_sta(q - davanti * 0.002, rot + 180.0, 4.0, 0.6):
					continue
				_roccia(q, rot, messe % 2 == 0, LARGO_BUCO / 4.2)
				rocce.append([q, rot])
				messe += 1
				break
	# dietro le conche dei bivi 1 e 2 la banchina finisce contro il muro del capannone: lì tre pannelli contro il muro,
	# girati verso la conca (al bivio 3 dietro la conca c'è l'uscita)
	# (passo 2,4 m con pannelli da 3: si sovrappongono, se no fra i bordi irregolari restavano liste di muro grigio di
	# 30-50 cm, ricontrollo del 24 ottobre; uno sì e uno no 3 cm più avanti, così non stanno sullo stesso piano)
	for c in [[Vector3(X1 - 0.35, 0, 0), -90.0, Vector3(0, 0, 1)], [Vector3(0, 0, Z1 - 0.35), 180.0, Vector3(1, 0, 0)]]:
		var avanti := Basis(Vector3.UP, deg_to_rad(c[1])) * Vector3.BACK
		for i in 4:
			await _pausa()
			var q: Vector3 = c[0] + (c[2] as Vector3) * (-3.6 + i * 2.4) + avanti * (0.03 * (i % 2))
			if rocce.any(func(r: Array) -> bool: return (r[0] as Vector3).distance_to(q) < COPRE):
				continue
			_roccia(q, c[1], messe % 2 == 0, LARGO_BUCO / 4.2)
			rocce.append([q, c[1]])
			messe += 1
	_testa_muro_piazza(rocce)
	_roccia_prima_colonna(rocce)
	_zone_libere = zone
	print("rocce nei buchi: %d" % messe)


## Sulla sponda interna, appena prima della colonna del bivio 3, la zona tenuta libera per la colonna lasciava un
## buco nella roccia fra 222,5 e 226 gradi (dalla ciambella si vedeva attraverso, fino alle rocce dall'altra parte):
## riscontro dell'utente sulla v0.3.14, "va chiuso". Un pannello stretto sulla fila della roccia, da 220,9 a 228 gradi:
## la parte dopo i 226 sta dietro la colonna. Il buco dopo la colonna, al disco, resta com'è (all'utente va bene).
const PRIMA_COLONNA := 224.4
const LARGO_PRIMA_COLONNA := 2.6


func _roccia_prima_colonna(rocce: Array) -> void:
	var q := anello(PRIMA_COLONNA, R - W * 0.5 - BANCA - 0.05)
	var rot := 180.0 - PRIMA_COLONNA
	_roccia(q, rot, true, LARGO_PRIMA_COLONNA / 4.2)
	rocce.append([q, rot])


## La testa del muro della piazza (x [constant MURO_PIAZZA]) sporgeva di [constant TESTA_MURO] davanti alla fila della
## roccia, fino al bordo dell'acqua: dalla ciambella, all'inizio della curva, era una lista grigia (riscontro del
## coordinatore, 24 ottobre). Lì il muro resta solo collisione (chiude ancora la banchina a chi cammina) e al suo
## posto ci sono due pannelli stretti schiena contro schiena, dalla fila della roccia fin dove c'è banchina.
const TESTA_MURO := 2.4


func _testa_muro_piazza(rocce: Array) -> void:
	for lato: float in [-1.0, 1.0]:
		var x := MURO_PIAZZA + lato * 0.002
		var fine := Z_PIAZZA_NORD
		while fine > Z_PIAZZA_NORD - TESTA_MURO + 0.5 and not _sulla_banchina(Vector3(x + lato * 0.5, 0, fine), 0.05):
			fine -= 0.05
		var inizio := Z_PIAZZA_NORD - TESTA_MURO
		var c := Vector3(x, 0, (inizio + fine) * 0.5)
		var rot := 90.0 if lato > 0.0 else -90.0
		_roccia(c, rot, lato > 0.0, (fine - inizio) / 4.2)
		rocce.append([c, rot])


## Il retro piatto dei pannelli si vedeva dalle banchine e dai canali degli altri rami: dietro ogni pannello
## [param rocce] ([posizione, rotazione]) un secondo pannello girato, schiena contro schiena, così da tutte e due le
## parti c'è roccia. Non serve dove dietro c'è già il retro di un altro pannello; non va dove non ci sta.
func _rocce_doppie(rocce: Array) -> void:
	var fatte := 0
	var coperte := 0
	var senza := []
	for i in rocce.size():
		await _pausa()
		var p: Vector3 = rocce[i][0]
		var rot: float = rocce[i][1]
		var b := Basis(Vector3.UP, deg_to_rad(rot))
		var dietro := -(b * Vector3.BACK)
		var lato := b * Vector3.RIGHT
		var coperta := false
		for j in rocce.size():
			var w: Vector3 = rocce[j][0] - p
			if j != i and w.dot(dietro) > -0.1 and w.dot(dietro) < 1.5 and absf(w.dot(lato)) < 2.5 \
					and (Basis(Vector3.UP, deg_to_rad(rocce[j][1])) * Vector3.BACK).dot(dietro) > 0.7:
				coperta = true
				break
		if coperta:
			coperte += 1
			continue
		if not _ci_sta(p + dietro * 0.002, rot + 180.0, 4.0, 0.6):
			senza.append(p)
			continue
		_roccia(p + dietro * 0.002, rot + 180.0, i % 2 == 0)
		fatte += 1
	print("rocce: %d, doppie %d, già coperte %d, senza posto %d %s" % [rocce.size(), fatte, coperte, senza.size(), senza])


## Il punto della faccia di [param roccia] davanti a [param dove] (a quota, sull'asse della roccia), guardando da
## [param davanti] verso la roccia: raggi contro i triangoli del modello su tutta l'impronta della piastra (28 x 20
## cm); vale la sporgenza più avanti, così la piastra poggia sul rilievo e non entra nella roccia.
func _su_roccia(roccia: Node3D, dove: Vector3, davanti: Vector3, mezzo_largo := 0.14, mezzo_alto := 0.1) -> Vector3:
	var lato := davanti.cross(Vector3.UP).normalized()
	var tri := PackedVector3Array()
	for mi in roccia.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D()
		var k: Node = mi
		while k != self and k != null:
			xf = (k as Node3D).transform * xf
			k = k.get_parent()
		var f := (mi as MeshInstance3D).mesh.get_faces()
		for i in range(0, f.size(), 3):
			if i % 6000 == 0:
				await _pausa()
			# solo i triangoli davanti all'impronta della piastra (la roccia ne ha 40 mila)
			var a := xf * f[i]
			var w := a - dove
			if absf(w.dot(lato)) < 0.45 and absf(w.y) < 0.4:
				tri.append_array([a, xf * f[i + 1], xf * f[i + 2]])
	var meglio := INF
	for du in [-mezzo_largo, 0.0, mezzo_largo]:
		for dv in [-mezzo_alto, 0.0, mezzo_alto]:
			await _pausa()
			var da: Vector3 = dove + lato * du + Vector3(0, dv, 0) + davanti * 2.0
			for i in range(0, tri.size(), 3):
				var h = Geometry3D.ray_intersects_triangle(da, -davanti, tri[i], tri[i + 1], tri[i + 2])
				if h != null:
					meglio = minf(meglio, da.distance_to(h))
	if meglio == INF:
		return dove + davanti * 0.62
	return dove + davanti * (2.0 - meglio)


## Punti a passo [param passo] lungo i punti, dal metro [param inizio], a distanza [param d] dall'asse sui
## due lati: [posizione a quota 0, rotazione Y (gradi) che guarda l'asse, lato (+1 destra, -1 sinistra)].
func _lungo(pts: PackedVector2Array, d: float, passo: float, inizio: float, fine_margine := 0.0) -> Array:
	var out := []
	var tot := 0.0
	for i in pts.size() - 1:
		tot += pts[i].distance_to(pts[i + 1])
	var dist := 0.0
	var prossimo := inizio
	for i in pts.size() - 1:
		dist += pts[i].distance_to(pts[i + 1])
		if dist < prossimo or dist > tot - fine_margine:
			continue
		prossimo += passo
		var t := _tangente2(pts, i)
		var dx := t.cross(Vector3.UP).normalized()
		var p := Vector3(pts[i].x, 0, pts[i].y)
		for lato in [1.0, -1.0]:
			var verso: Vector3 = -dx * lato
			out.append([p + dx * lato * d, rad_to_deg(atan2(verso.x, verso.z)), lato])
	return out


## Vero se il punto sta nella parte del capannone dove si cammina: la piazza davanti all'imbarco, tra
## il muro nord, il raggio d'imbarco, il ramo ovest e il muro dell'approdo.
static func in_piazza(p: Vector3) -> bool:
	if p.x < MURO_APPRODO or p.z > -W * 0.5:
		return false
	return p.x < -W * 0.5 or (p.z < Z_PIAZZA_NORD and p.x < MURO_PIAZZA)


## I triangoli delle pareti dei canali e delle barriere che non stanno sul bordo del pavimento: a 5 cm dai due lati
## manca il pavimento (una pinna dentro il canale) o c'è da tutti e due (un muro in mezzo alla banchina). Devono essere
## 0 (#130). Si guardano i pezzi di pavimento veri, non i poligoni dell'acqua: quelli si sovrappongono fra loro.
## Ritorna {"pareti": n, "barriere": n, "dove": [punti, al massimo 20]}.
func lati_storti() -> Dictionary:
	var out := {"pareti": 0, "barriere": 0, "dove": []}
	var gruppi := {"pareti": _pareti_mesh.mesh.get_faces() if _pareti_mesh else PackedVector3Array(),
			"barriere": _barriere_forma.get_faces() if _barriere_forma else PackedVector3Array()}
	for chi: String in gruppi:
		var fc: PackedVector3Array = gruppi[chi]
		for k in range(0, fc.size(), 3):
			var g := (fc[k + 1] - fc[k]).cross(fc[k + 2] - fc[k])
			var n := Vector2(g.x, g.z)
			if n.length() < 1e-6:
				continue
			n = n.normalized()
			var m := (fc[k] + fc[k + 1] + fc[k + 2]) / 3.0
			var c := Vector2(m.x, m.z)
			if _sul_pavimento(c + n * 0.05) == _sul_pavimento(c - n * 0.05):
				out[chi] += 1
				if (out["dove"] as Array).size() < 20:
					(out["dove"] as Array).append(m.snappedf(0.01))
	return out


func _sul_pavimento(v: Vector2) -> bool:
	for pr: Array in _pezzi_pavimento:
		if (pr[0] as Rect2).grow(0.001).has_point(v) and Geometry2D.is_point_in_polygon(v, pr[1]):
			return true
	return false


## Vero se il punto (a quota 0) è sulla banchina libera: non nell'acqua, né troppo vicino al bordo.
func _sulla_banchina(p: Vector3, margine := 0.6) -> bool:
	if p.x < X0 + 0.3 or p.x > X1 - 0.3 or p.z < Z0 + 0.3 or p.z > Z1 - 0.3:
		return false
	var v := Vector2(p.x, p.z)
	for w in _poligoni_acqua_cache:
		if Geometry2D.is_point_in_polygon(v, w):
			return false
		for i in w.size():
			var a: Vector2 = w[i]
			var b: Vector2 = w[(i + 1) % w.size()]
			if Geometry2D.get_closest_point_to_segment(v, a, b).distance_to(v) < margine:
				return false
	return true


# --- la logica -----------------------------------------------------------------------------------------

func _logica() -> void:
	fiume = FiumeLento.new()
	fiume.name = "FiumeLento"
	var p := percorsi()
	for nome in p:
		var t := TrattoFiume.new()
		t.name = nome
		t.curve = Curve3D.new()
		for v in _campiona(p[nome]):
			var q := quota_raggio(Vector2(v.x, v.z).length()) if nome.begins_with("Sbagliato") else 0.0
			t.curve.add_point(Vector3(v.x, GALLA + q, v.z))
		if nome.begins_with("Sbagliato"):
			t.ramo_sbagliato = true
			t.velocita = VELOCITA_RITORNO
		fiume.add_child(t)
		tratti[nome] = t
	tratti["Uscita"].uscita = true
	for nome in ["Sbagliato1", "Sbagliato2", "Sbagliato3"]:
		tratti[nome].prossimo = tratti["Imbarco"]
	fiume.imbarco = tratti["Imbarco"]
	# all'approdo si scende sulla banchina, oltre la conca
	# (con la Galleria la corsia arriva a z 3,4 verso nord: due metri e mezzo più in là, oltre il portale)
	fiume.discesa = global_basis * (Vector3(0.0, 0.0, -1.4) if NANNA else Vector3(-2.6, 0.0, 0.0)) + Vector3(0.0, -GALLA + 0.05, 0.0)
	fiume.modello_ciambella = load(DIR + "ciambella.glb")
	fiume.seduto = LUCI_GIOSTRA
	# (il fiume entra coi suoi tratti, poi le paratie una per pezzo, al loro posto fra i figli: dopo i tratti, prima
	# della ciambella. Tutto insieme era il pezzo più lungo della costruzione a pezzi, 70 ms)
	add_child(fiume)
	_ciambella_fosforescente(fiume.get_node_or_null(^"Ciambella"))
	if acqua:
		acqua.fiume = fiume
	# lo squalo (SqualoFiume di mascotte, build 0.5.0): dopo il primo bivio segue la ciambella; FiumeLento gli fa da guida
	fiume.pelo_sopra_la_ciambella = ACQUA - GALLA
	var sq := SqualoFiume.new()
	sq.name = "Squalo"
	fiume.add_child(sq)
	fiume.squalo = sq
	# A ogni bivio la destra è il raggio verso l'imbarco (il ramo sbagliato), la sinistra continua.
	var bivi := [["Imbarco", "Paratia1", 90.0, "Giusto1", "Sbagliato1", true, 55.0, false],
		["Giusto1", "Paratia2", 180.0, "Giusto2", "Sbagliato2", false, 145.0, false],
		["Giusto2", "Paratia3", 270.0, "Uscita", "Sbagliato3", true, 232.0, true]]
	for i in bivi.size():
		await _pausa()
		var b: Array = bivi[i]
		tratti[b[0]].paratia = _paratia(b[1], b[2], tratti[b[3]], tratti[b[4]], b[5], b[6], b[7])
		fiume.move_child(tratti[b[0]].paratia, tratti.size() + i)


func _paratia(nome: String, gradi: float, sx: TrattoFiume, dx: TrattoFiume, a_destra: bool, gradi_bersaglio: float, interno: bool) -> ParatiaFiume:
	var par := ParatiaFiume.new()
	par.name = nome
	par.position = anello(gradi)
	par.sinistra = sx
	par.destra = dx
	par.a_destra = a_destra
	var rb := R - W * 0.5 - 0.55 if interno else R + W * 0.5 + 0.55
	par.posizione_bersaglio = global_transform * (anello(gradi_bersaglio, rb) + Vector3(0, 2.0, 0))
	par.raggio_bersaglio = 0.4
	par.mostra_segnaposto = false
	par.materiale_disco = _mat_disco()
	par.modello_lampada = load(DIR + "lampada_emergenza.glb")
	# il disco guarda chi arriva: un punto del canale 8 m a monte (al bivio 3, a valle: ci si gira)
	var da := gradi_bersaglio + (14.0 if interno else -22.0)
	par.guarda_da = global_transform * (anello(da) + Vector3(0, 1.0, 0))
	fiume.add_child(par)
	return par


func _marker() -> void:
	var m := Node3D.new()
	m.name = "Marker"
	add_child(m)
	for d in [["Ingresso", Vector3(INGRESSO_X, 0, Z0 + 1.2), 0.0], ["FineFila", FINE_FILA, 0.0], ["Imbarco", Vector3(-VASCA - 0.45, 0, -VASCA - 0.45), -135.0],
			["Approdo", Vector3(APPRODO.x, 0, 0.6) if NANNA else Vector3(APPRODO.x - 3.2, 0, APPRODO.y), -90.0], ["PortaPersonale", Vector3(X0, 0, PORTA_Z), -90.0]]:
		var k := Marker3D.new()
		k.name = d[0]
		k.position = d[1]
		k.rotation_degrees.y = d[2]
		m.add_child(k)


## I checkpoint della strada nuova: appena entrati dall'ingresso e all'approdo (si riparte lì, girati
## verso dentro). Senza, morendo nel capannone si ripartiva dal pianerottolo del raccordo.
func _checkpoint() -> void:
	var n := Node3D.new()
	n.name = "Checkpoint"
	add_child(n)
	for i in 2:
		var dove := get_node("Marker/" + ["Ingresso", "Approdo"][i]) as Node3D
		var cp := Checkpoint.new()
		cp.name = ["CheckpointIngresso", "CheckpointApprodo"][i]
		cp.order = ordine_checkpoint + i * Checkpoint.PASSO
		cp.position = dove.position + Vector3(0, 1.5, 0)
		n.add_child(cp)
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(3.0, 3.0, 3.0)
		f.shape = b
		cp.add_child(f)
		var spawn := Marker3D.new()
		spawn.name = "Ripartenza"
		spawn.position = Vector3(0, -1.5, 0)
		spawn.rotation_degrees.y = [180.0, 90.0][i]   # verso il capannone; all'approdo verso la porta del personale
		cp.add_child(spawn)
		cp.spawn_point = spawn


# --- i bivi: chiuse, pilastri, travi e cartelli d'uscita --------------------------------------------------

var _chiuse := []   # [paratia, nodo della chiusa a sinistra, a destra, luce a sinistra, a destra]
## Il suono delle chiuse (scelta A dell'utente del 4 novembre, proposta enigmi-3): mentre una chiusa sale o scende, il
## motore e le catene delle paratie della camera delle onde (paratia_scende_loop), e quando arriva il loro colpo sordo.
## Per chiusa: il loop e se si stava muovendo.
var _suoni_chiuse := {}
## Sotto questa distanza (m) dalla quota voluta la chiusa è arrivata.
const CHIUSA_ARRIVATA := 0.03


func _bivi() -> void:
	var faccia: Texture2D = load(DIR + "texture/uscita_faccia.jpg")
	var mferro := StandardMaterial3D.new()
	mferro.albedo_color = Color(0.2, 0.2, 0.21)
	mferro.metallic = 0.7
	mferro.roughness = 0.6
	for i in 3:
		var g: float = [90.0, 180.0, 270.0][i]
		var par := fiume.get_node("Paratia%d" % (i + 1)) as ParatiaFiume
		var c := anello(g)
		var t := Vector3(cos(deg_to_rad(g)), 0, sin(deg_to_rad(g)))
		var dentro := -c.normalized()
		# le due bocche: a destra il raggio verso l'imbarco; a sinistra l'anello che continua (al bivio 3
		# il ramo d'uscita, verso fuori)
		var sx: Vector3 = t if i < 2 else -dentro
		var dx: Vector3 = dentro
		var nodi := [par]
		var luci := []
		for k in 2:
			var d: Vector3 = sx if k == 0 else dx
			var e := d.cross(Vector3.UP).normalized()
			var bocca := c + d * CONCA
			# la chiusa a saracinesca nel suo telaio, di traverso alla bocca
			var ch := _metti("paratia", bocca + d * 0.25 + Vector3(0, FONDO, 0))
			ch.basis = Basis(e, Vector3.UP, -d)
			ch.set_meta(&"y_chiusa", FONDO)
			nodi.append(ch)
			# i due pali ai lati della bocca, la trave in alto e il cartello d'uscita sotto la trave
			for lato in [-1.0, 1.0]:
				_palo_trave(bocca + e * lato * (W * 0.5 + 0.4) - d * 0.3, mferro)
			# le guide della chiusa: ai due lati, nel suo piano, dal fondo del canale fin sopra la chiusa alzata (che
			# prima restava sospesa fra i pali, senza toccare niente), con la traversa in cima
			for lato in [-1.0, 1.0]:
				_guida_chiusa(Vector3(0.1, 4.05 - FONDO, 0.62), bocca + d * 0.25 + e * lato * 1.75 + Vector3(0, (FONDO + 4.05) * 0.5, 0), e, d, mferro, true)
			_guida_chiusa(Vector3(3.6, 0.14, 0.62), bocca + d * 0.25 + Vector3(0, 4.05 + 0.07, 0), e, d, mferro, false)
			var trave := MeshInstance3D.new()
			var tb := BoxMesh.new()
			tb.size = Vector3(W + 0.8 + 0.3, 0.22, 0.18)
			trave.mesh = tb
			trave.material_override = mferro
			add_child(trave)
			trave.transform = Transform3D(Basis(e, Vector3.UP, e.cross(Vector3.UP)), bocca - d * 0.3 + Vector3(0, 3.6, 0))
			var cart := CartelloUscita.new()
			cart.name = "Cartello%d%s" % [i + 1, "Sx" if k == 0 else "Dx"]
			cart.tratto = par.sinistra if k == 0 else par.destra
			cart.mostra_segnaposto = false
			cart.faccia = faccia
			add_child(cart)
			# la faccia guarda dentro la conca, verso chi arriva
			# appeso sotto la trave, a contatto (prima stava 3 cm più giù e 12 cm più avanti, nel vuoto)
			cart.transform = Transform3D(Basis.looking_at(d, Vector3.UP), bocca - d * 0.3 + Vector3(0, 3.6 - 0.11 - 0.21, 0))
			# la luce sul lato aperto (dove va la corrente)
			var sp := SpotLight3D.new()
			add_child(sp)
			sp.position = bocca - d * 1.0 + Vector3(0, 3.3, 0)
			sp.look_at(global_transform * (bocca + d * 1.5 + Vector3(0, ACQUA, 0)), Vector3.UP)
			sp.light_color = Color(1.0, 0.85, 0.55)
			sp.light_energy = 2.5
			sp.spot_range = 7.0
			sp.spot_angle = 35.0
			sp.set_meta(&"risveglio_ignora", true)
			luci.append(sp)
		_chiuse.append(nodi + luci)
		if LUCI_GIOSTRA and i == 2:
			(nodi[2] as Node3D).set_meta(&"cade", 0.0)
	_aggiorna_chiuse(1.0)
	# Bivio 3: la colonna che nasconde il disco a chi arriva (ci si gira dopo averla passata)
	var p3 := fiume.get_node("Paratia3") as ParatiaFiume
	var b3: Vector3 = to_local(p3.posizione_bersaglio)
	var verso_monte := Vector3(cos(deg_to_rad(232.0 - 90.0)), 0, sin(deg_to_rad(232.0 - 90.0)))
	var col := anello(229.0, R - W * 0.5 - 0.75)
	var colonna := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.0, 4.6, 1.0)
	colonna.mesh = cm
	colonna.material_override = mat_banca
	colonna.position = col + Vector3(0, 2.3, 0)
	add_child(colonna)
	var fc := CollisionShape3D.new()
	var bc := BoxShape3D.new()
	bc.size = cm.size
	fc.shape = bc
	fc.position = colonna.position
	_collisioni.add_child(fc)
	# rivestita di roccia, un pannello stretto per faccia: era un prisma di cemento liscio in mezzo alla roccia
	# (ricontrollo del 24 ottobre)
	for k in 4:
		var verso := Basis(Vector3.UP, deg_to_rad(90.0 * k)) * Vector3.BACK
		_roccia(col + verso * 0.5, 90.0 * k, k % 2 == 0, 1.25 / 4.2)
	if b3 == Vector3.ZERO or verso_monte == Vector3.ZERO:
		push_warning("bivio 3 senza disco")


## Un pezzo del telaio della chiusa (size: lungo e, alto, lungo d), con la collisione se [param solido].
func _guida_chiusa(size: Vector3, centro: Vector3, e: Vector3, d: Vector3, m: Material, solido: bool) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	add_child(mi)
	mi.transform = Transform3D(Basis(e, Vector3.UP, d), centro)
	if solido:
		var f := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		f.shape = bs
		f.transform = mi.transform
		_collisioni.add_child(f)


func _palo_trave(p: Vector3, m: Material) -> void:
	# dal fondo del canale (la bocca della conca è acqua: prima i pali finivano a quota 0, 22 cm sopra il pelo, e il
	# portale non toccava niente) fino a 3,8 m
	var pil := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.3, 3.8 - FONDO, 0.3)
	pil.mesh = cm
	pil.material_override = m
	pil.position = p + Vector3(0, (3.8 + FONDO) * 0.5, 0)
	add_child(pil)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = cm.size
	f.shape = b
	f.position = pil.position
	_collisioni.add_child(f)


## Le chiuse seguono le paratie: quella del lato dove va la corrente è alzata (2,3 m) e illuminata. Mentre si muovono
## suonano motore e catene; arrivate, il colpo sordo (più piano quella che sale: in fondo c'è solo quella che scende).
func _aggiorna_chiuse(k: float) -> void:
	for c in _chiuse:
		var par := c[0] as ParatiaFiume
		for lato in 2:
			var ch := c[1 + lato] as Node3D
			var luce := c[3 + lato] as SpotLight3D
			var aperta := par.a_destra == (lato == 1)
			var y := float(ch.get_meta(&"y_chiusa")) + (2.3 if aperta else 0.0)
			if ch.has_meta(&"cade") and y < ch.position.y and giostra and giostra.arrivi.attivi:
				# la chiusa di destra del bivio 3 si sgancia e cade: 2,3 m in 0,7 s, in faccia a lui
				var vc := float(ch.get_meta(&"cade")) + 9.8 * get_process_delta_time()
				ch.position.y = maxf(y, ch.position.y - vc * get_process_delta_time())
				ch.set_meta(&"cade", vc if ch.position.y > y else 0.0)
				luce.light_energy = lerpf(luce.light_energy, 0.0, k)
				if ch.position.y <= y:
					giostra.arrivi.schianto(ch.global_position)
				continue
			ch.position.y = lerpf(ch.position.y, y, k)
			luce.light_energy = lerpf(luce.light_energy, 2.5 if aperta else 0.0, k)
			_suono_chiusa(ch, absf(ch.position.y - y) > CHIUSA_ARRIVATA, aperta)


func _suono_chiusa(ch: Node3D, in_moto: bool, sale: bool) -> void:
	var s: Array = _suoni_chiuse.get(ch, [])
	if s.is_empty():
		if not in_moto:
			return
		s = [Audio.crea_loop(&"paratia_scende_loop", ch), false]
		_suoni_chiuse[ch] = s
	var l := s[0] as AudioLoop
	if l:
		l.volume = 1.0 if in_moto else 0.0
	if bool(s[1]) and not in_moto and ch.is_inside_tree():
		Audio.suona(&"porta_chiusa", ch.global_position, 0.0 if sale else 6.0, 0.7)
	s[1] = in_moto


func _process(delta: float) -> void:
	if not _chiuse.is_empty():
		_aggiorna_chiuse(clampf(delta * 2.5, 0.0, 1.0))


# --- la giungla finta -------------------------------------------------------------------------------------

## Vero se un oggetto largo [param largo] in [param p], girato di [param rot] (gradi), sta sulle banchine
## senza toccare l'acqua, i muri, le zone da lasciare libere.
func _ci_sta(p: Vector3, rot: float, largo: float, profondo: float) -> bool:
	# (oltre il muro dell'approdo la giungla non c'è: è la Galleria)
	if NANNA and p.x < MURO_APPRODO + 0.4:
		return false
	var e := Basis(Vector3.UP, deg_to_rad(rot)) * Vector3.RIGHT
	var f := Basis(Vector3.UP, deg_to_rad(rot)) * Vector3.BACK
	for q in [p, p + e * largo * 0.5, p - e * largo * 0.5, p + f * profondo, p + f * profondo + e * largo * 0.5, p + f * profondo - e * largo * 0.5]:
		if not _sulla_banchina(q, 0.25):
			return false
		for libera in _zone_libere:
			if Vector2(q.x, q.z).distance_to(libera[0]) < libera[1]:
				return false
	return true


## Le zone dove non va niente: il passaggio dall'ingresso all'imbarco, i dischi dei bersagli, la
## colonna del bivio 3, le bocche dei bivi, l'approdo. [centro 2D, raggio]
var _zone_libere: Array = []


func _giungla() -> void:
	_zone_libere = [[Vector2(-VASCA, -VASCA), 5.0], [Vector2(INGRESSO_X, Z0), 3.0], [Vector2(-37.0, PORTA_Z), 4.0]]
	for i in 3:
		var par := fiume.get_node("Paratia%d" % (i + 1)) as ParatiaFiume
		var b := to_local(par.posizione_bersaglio)
		_zone_libere.append([Vector2(b.x, b.z), 2.6])
		var c := anello([90.0, 180.0, 270.0][i])
		_zone_libere.append([Vector2(c.x, c.z), CONCA + 2.4])
	var col := anello(229.0, R - W * 0.5 - 0.75)
	_zone_libere.append([Vector2(col.x, col.z), 2.4])
	# pareti di roccia finta lungo i canali, dietro le banchine, con le lampade calde e le rosse
	var n := 0
	var rocce := []
	for s in _strisce:
		if NANNA and s == _strisce[3]:
			continue
		for v in _lungo(s, W * 0.5 + BANCA, 3.9, 1.0):
			await _pausa()
			var p: Vector3 = v[0]
			var rot: float = v[1]
			if not _ci_sta(p, rot, 4.0, 0.6):
				continue
			# dalla piazza dell'imbarco (dove si cammina) si vedrebbe il retro piatto del pannello
			var dietro := p - Basis(Vector3.UP, deg_to_rad(rot)) * Vector3.BACK * 1.0
			if in_piazza(dietro):
				continue
			var roccia := _roccia(p, rot)
			rocce.append([p, rot])
			n += 1
			var davanti := Basis(Vector3.UP, deg_to_rad(rot)) * Vector3.BACK
			# le lampade sulla faccia vera della roccia (prima a 62 cm dal suo centro: a volte staccate, a volte dentro)
			if n % 3 == 0:
				await _lampada_calda(await _su_roccia(roccia, p + Vector3(0, 3.0, 0), davanti), rot, 3.0, roccia)
			elif n % 11 == 5:
				await _lampada_rossa(await _su_roccia(roccia, p + Vector3(0, 3.2, 0), davanti), davanti + Vector3(0, -0.5, 0), roccia)
			elif n % 13 == 7:
				await _lampada_calda(await _su_roccia(roccia, p + Vector3(0, 3.0, 0), davanti), rot, 0.0, roccia)
			elif n % 4 == 1 and _randf() < 0.6:
				_metti("liane", p + davanti * 0.45 + Vector3(0, 4.5, 0), rot)
	await _pausa()
	await _rocce_buchi(rocce)
	await _pausa()
	await _rocce_doppie(rocce)
	await _pausa()
	# i fari subacquei nelle pareti dei canali, alternati
	for s in _strisce:
		var k := 0
		for v in _lungo(s, W * 0.5, 4.5, 2.0, 1.5):
			# (due voci per passo, una per lato: con k pari o dispari secondo il lato non ne passava nessuna, e fino alla 0.6.1
			# i fari non ci sono mai stati)
			if LUCI_GIOSTRA and not (NANNA and (v[0] as Vector3).x < MURO_APPRODO) and (k / 2) % 2 == (0 if v[2] > 0 else 1):
				_faro_subacqueo(v[0] + Vector3(0, FONDO + 0.25, 0), v[1])
			k += 1
	# palme di plastica nelle fioriere, fiori, maschere tiki, il pappagallo e la scimmia di vetroresina
	var cose := [["palma_finta", 1.0, 0.9], ["fiori", 0.6, 0.5], ["palma_finta", 1.0, 0.9], ["pappagallo", 0.5, 0.4],
			["fiori", 0.6, 0.5], ["scimmia", 0.8, 0.5], ["palma_finta", 1.0, 0.9], ["totem_tiki", 0.8, 0.6]]
	var j := 0
	for s in _strisce:
		if NANNA and s == _strisce[3]:
			# (i due tiri del vecchio ramo d'uscita: così transenne, palme e rocce restano dov'erano)
			_randf()
			_randf()
			continue
		for v in _lungo(s, W * 0.5 + 0.85, 7.3, 4.0):
			await _pausa()
			if _randf() < 0.45:
				continue
			var p: Vector3 = v[0]
			var cosa: Array = cose[j % cose.size()]
			if not _sulla_banchina(p, cosa[2]) or not _ci_sta(p, v[1], cosa[1], 0.1):
				continue
			j += 1
			var m := _metti(cosa[0], p, v[1] + (_randf_range(-30.0, 30.0) if cosa[0] != "palma_finta" else _randf() * 360.0))
			if cosa[0] == "palma_finta":
				_ostacolo(p, 0.35, 1.2)
			elif cosa[0] == "totem_tiki":
				_ostacolo(p, 0.4, 2.5)
	# le maschere tiki sui pali, qualche salvagente, scalette d'emergenza nel canale
	var k2 := 0
	for s in _strisce:
		if NANNA and s == _strisce[3]:
			continue
		for v in _lungo(s, W * 0.5 - 0.05, 13.0, 6.5, 3.0):
			k2 += 1
			if k2 % 3 == 0 and not (NANNA and (v[0] as Vector3).x < MURO_APPRODO):
				_metti("scaletta_banchina", v[0] + Vector3(0, FONDO + 0.05, 0), v[1])


## La ciambella su cui si sale, fosforescente verde chiaro (riscontro dell'utente sulla v0.3.11: "il salvagente è troppo
## poco visibile. Va reso glow in the dark"; scelta A del 23 ottobre): i suoi materiali con l'emissione verde chiara (la
## texture resta: si riconosce come le altre ciambelle) e un alone tenue, come gli adesivi fosforescenti. Solo questa:
## quelle alla deriva e la pila di ricambio restano come sono.
func _ciambella_fosforescente(c: Node3D) -> void:
	if c == null:
		return
	for mi in c.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for s in m.mesh.get_surface_count():
			var orig := m.get_active_material(s) as BaseMaterial3D
			var nuovo: StandardMaterial3D = orig.duplicate() if orig is StandardMaterial3D else StandardMaterial3D.new()
			nuovo.albedo_color = Color(0.82, 1.0, 0.84)
			nuovo.emission_enabled = true
			nuovo.emission = Color(0.5, 1.0, 0.58)
			nuovo.emission_energy_multiplier = 1.4
			if orig is BaseMaterial3D and orig.albedo_texture:
				# la fosforescenza dove la vernice è chiara (le strisce gialle e azzurre del modello)
				nuovo.emission_texture = orig.albedo_texture
				nuovo.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				nuovo.emission_energy_multiplier = 2.2
			m.set_surface_override_material(s, nuovo)
	var alone := OmniLight3D.new()
	alone.name = "AloneFosforescente"
	alone.light_color = Color(0.5, 1.0, 0.58)
	alone.light_energy = 0.35
	alone.omni_range = 2.0
	alone.position = Vector3(0, 0.25, 0)
	alone.set_meta(&"risveglio_ignora", true)
	c.add_child(alone)


# --- le pile di scatoloni ----------------------------------------------------------------------------------

## Le pile di scatoloni su bancali che chiudono la piazza e l'approdo (riscontro dell'utente sulla v0.3.11, punti 4 e 7:
## "a destra e a sinistra del percorso delimitato dalle transennine è tutto vuoto ed enorme, bisogna chiudere la stanza
## magari con delle pile di scatoloni altissime, che non lascino spazi aperti, conducendoti fino al salvagente"; "finito
## il percorso, nuovamente ci vogliono le scatole che non lasciano vedere oltre il percorso giusto, verso la porta
## seguente"; scelta A del 23 ottobre). Ogni unità è un bancale con un blocco di 12 scatoloni avvolto nel film, alta
## 1,35 m; le colonne sono di 3 o 4 unità (4-5,4 m, cime sfalsate), su due file di profondità; sotto le casse di
## plastica (le più pesanti), sopra il cartone. MultiMesh (pochi nodi), con una collisione per colonna.
const PILA_LUNGO := 1.2
const PILA_PROFONDO := 1.0
const PILA_BANCALE := 0.15
const PILA_BLOCCO := 1.2
const PILA_STACCO := 0.02


## I muri di pile: [inizio, fine (la faccia verso la strada), verso dentro la pila, (la fila verso la strada, se non è
## la prima)]. Quelli con x oltre il muro dell'approdo (MURO_APPRODO) stanno nell'approdo, gli altri nella piazza.
func _muri_pile() -> Array:
	var da := Vector2(INGRESSO_X, Z0 + 1.0)
	var dir := (Vector2(FINE_FILA.x, FINE_FILA.z) - da).normalized()
	var lato := Vector2(-dir.y, dir.x)      # a sinistra di chi va verso la vasca (sud-ovest)
	# la strada larga 6 m (le transenne a 0,85 dall'asse; le transenne cadute, stese a terra, arrivano a 2,9 m)
	var largo := 3.0
	# (fino a 25 m: prima a 18 m la pila girava verso est e dalla strada si vedeva la piazza vuota, riscontro dell'utente
	# sulla 0.3.19; il totem e la palma della piazza restano fuori, a sud e dietro)
	var fine_destra := da + dir * 25.0 - lato * largo
	# la pila di sinistra arriva fino a x -9,4, davanti alla tettoia della cabina, poi scende al ramo ovest
	var fine_sinistra := (-9.4 - da.x + lato.x * -largo) / dir.x
	var angolo := da + dir * fine_sinistra + lato * largo
	return [
		# lungo il muro nord, a chiudere l'angolo fra il muro e la pila di destra
		[Vector2(INGRESSO_X + 2.4, Z0 + 0.32), Vector2(INGRESSO_X + 7.4, Z0 + 0.32), Vector2(0, 1), 1],
		# a destra della fila, fino a 25 m, poi verso est fino alla roccia della riva
		[da + dir * -3.0 - lato * largo, fine_destra, -lato],
		# (fino alla roccia: quello che non sta sulla banchina lo tiene fuori il controllo, il resto lo riempie una pila sciolta)
		[Vector2(fine_destra.x - 1.6, fine_destra.y), Vector2(-3.0, fine_destra.y), Vector2(0, -1)],
		# a sinistra della fila fino alla cabina dell'imbarco, poi verso sud fino al ramo ovest
		[da + dir * -7.0 + lato * largo, angolo, lato],
		# (dalla riva verso nord: la prima unità arriva al bordo dell'acqua, quello che avanza resta nell'angolo)
		[Vector2(-9.4, -W * 0.5 - 0.2), Vector2(-9.4, angolo.y), Vector2(-1, 0)],
		# l'approdo: a nord e a sud della conca, dal muro ovest al muro dell'approdo
		[Vector2(X0 + 0.32, PORTA_Z - 3.55), Vector2(MURO_APPRODO - 0.25, PORTA_Z - 3.55), Vector2(0, -1)],
		[Vector2(X0 + 0.32, PORTA_Z + 3.55), Vector2(MURO_APPRODO - 0.25, PORTA_Z + 3.55), Vector2(0, 1)],
	]


## Gli ingombri già a terra, in pianta: le forme di collisione (transenne, rocce, pali, cabina, tettoia, pile).
func _ingombri() -> Array[PackedVector2Array]:
	var ingombri: Array[PackedVector2Array] = []
	for corpo in [_collisioni, _barriere] + get_children().filter(func(c): return c is StaticBody3D and c != _collisioni and c != _barriere):
		for cs in (corpo as Node).get_children():
			var f := cs as CollisionShape3D
			if f == null or f.shape == null:
				continue
			if f.shape is BoxShape3D:
				var h := (f.shape as BoxShape3D).size * 0.5
				var pts := PackedVector2Array()
				for sx in [-1.0, 1.0]:
					for sy in [-1.0, 1.0]:
						for sz in [-1.0, 1.0]:
							var w: Vector3 = f.transform * Vector3(h.x * sx, h.y * sy, h.z * sz)
							pts.append(Vector2(w.x, w.z))
				ingombri.append(Geometry2D.convex_hull(pts))
			elif f.shape is CylinderShape3D:
				var r := (f.shape as CylinderShape3D).radius
				var cerchio := PackedVector2Array()
				for k in 12:
					cerchio.append(Vector2(f.transform.origin.x, f.transform.origin.z) + Vector2.from_angle(TAU * k / 12.0) * r)
				ingombri.append(cerchio)
	return ingombri


## Le ciambelle che erano alla deriva lungo la strada giusta stanno sulla riva (riscontro dell'utente sulla v0.3.12:
## "ci sono due salvagenti lungo il percorso nel fiume che danno un po' fastidio, spostali a bordo del fiume"). Stese
## non ci stanno (1,2 m, e fra l'acqua e la roccia la banchina ne ha 0,9): in piedi, appoggiate alla roccia della
## banchina più vicina, inclinate quanto serve perché la cima tocchi la faccia vera della roccia (misurata coi raggi
## sulle mesh, come fa Posa), col fondo a terra coi vertici veri. Lontano dai dischi, dalla colonna, dalle conche, da
## scalette e cartelli, e da quello che c'è già sulla banchina.
const CIAMBELLE_A_RIVA := [Vector3(23.6, 0, 1.8), Vector3(-11.73, 0, 21.51), Vector3(-30.0, 0, 0.6)]


func _ciambelle_a_riva() -> void:
	var ingombri := _ingombri()
	var vietati: Array[Vector3] = []
	for c in get_children():
		var nome := String(c.name).to_lower()
		if c is Node3D and (nome.begins_with("scaletta") or nome.begins_with("cartello") or nome.begins_with("palo") \
				or nome.begins_with("lampada") or nome.begins_with("liane")):
			vietati.append((c as Node3D).position)
	var posti := []
	for st in _strisce:
		posti.append_array(_lungo(st, W * 0.5 + BANCA, 0.5, 0.5))
	for da: Vector3 in CIAMBELLE_A_RIVA:
		await _pausa()
		var candidati := posti.filter(func(v: Array) -> bool: return (v[0] as Vector3).distance_to(da) < 9.0)
		candidati.sort_custom(func(x: Array, y: Array) -> bool: return (x[0] as Vector3).distance_to(da) < (y[0] as Vector3).distance_to(da))
		var messa := false
		for v in candidati:
			var p: Vector3 = v[0]
			var rot: float = v[1]
			if NANNA and p.x < MURO_APPRODO + 2.0:      # (contro il muro della Galleria non c'è roccia a cui appoggiarla)
				continue
			if _zone_libere.any(func(z: Array) -> bool: return Vector2(p.x, p.z).distance_to(z[0]) < float(z[1])):
				continue
			if vietati.any(func(w: Vector3) -> bool: return Vector2(w.x, w.z).distance_to(Vector2(p.x, p.z)) < 1.6):
				continue
			if await _ciambella_appoggiata(p, rot, ingombri):
				messa = true
				break
		if not messa:
			push_warning("ciambella a riva: nessun posto vicino a %s" % da)


## Una ciambella in piedi davanti alla roccia della banchina in [param p] (sulla linea della fila della roccia, che
## guarda verso [param rot]). Vero se ci sta: fondo sulla banchina a 15 cm dall'acqua, cima sulla roccia.
func _ciambella_appoggiata(p: Vector3, rot: float, ingombri: Array[PackedVector2Array]) -> bool:
	var davanti := Basis(Vector3.UP, deg_to_rad(rot)) * Vector3.BACK
	var lato := Vector3.UP.cross(davanti).normalized()
	var f_alto := _faccia_roccia(p, davanti, 1.1)
	var f_basso := _faccia_roccia(p, davanti, 0.12)
	if f_alto < 0.0 or f_basso < 0.0:
		return false
	# il retro della ciambella al piede, dalla linea della roccia; l'inclinazione fa toccare la cima a 1,1 m
	var piede := maxf(f_basso + 0.04, f_alto + 1.1 * tan(deg_to_rad(6.0)))
	var teta := atan((piede - f_alto) / 1.1)
	if teta > deg_to_rad(22.0) or piede + 0.33 * cos(teta) > BANCA - 0.15:
		return false
	# l'impronta a terra libera da quello che c'è già sulla banchina (non la roccia, che sta dietro)
	var c2 := Vector2(p.x, p.z) + Vector2(davanti.x, davanti.z) * (piede + 0.17)
	var l2 := Vector2(lato.x, lato.z) * 0.62
	var d2 := Vector2(davanti.x, davanti.z) * 0.2
	var impronta := PackedVector2Array([c2 - l2 - d2, c2 + l2 - d2, c2 + l2 + d2, c2 - l2 + d2])
	for g in ingombri:
		if g.is_empty() or g[0].distance_to(c2) > 6.0:
			continue
		if not Geometry2D.intersect_polygons(impronta, g).is_empty():
			# la scatola di collisione della roccia sta dietro la faccia: conta solo se arriva oltre il piede
			if Geometry2D.intersect_polygons(PackedVector2Array([c2 - l2, c2 + l2, c2 + l2 + d2 * 2.0, c2 - l2 + d2 * 2.0]), g).is_empty():
				continue
			return false
	var ci := _metti("ciambella", p, 0.0)
	ci.name = "CiambellaRiva"
	for prova in 4:
		var n := (davanti * cos(teta) + Vector3.UP * sin(teta)).normalized()
		var z := lato.cross(n).normalized()
		ci.basis = Basis(lato, n, z)
		var su := Vector3.UP - n * Vector3.UP.dot(n)
		su = su.normalized()
		ci.position = p + davanti * (piede - 0.6 * sin(teta)) + Vector3.UP * 0.6
		_a_terra(ci)
		# quanto manca fra la cima del retro e la roccia
		var cima := ci.position + su * 0.57
		var h := _raggio_roccia(cima + n * 0.06, cima - n * 0.5)
		if h.is_empty():
			teta += deg_to_rad(3.0)
			continue
		var gap: float = (cima + n * 0.06).distance_to(h["position"]) - 0.06
		if absf(gap) <= 0.008:
			break
		teta += atan(gap / 1.15)
	print("ciambella a riva: %s, inclinata %.1f gradi" % [ci.position.snappedf(0.01), rad_to_deg(teta)])
	return true


## Dove sta la faccia vera della roccia davanti a [param p], a quota [param h]: la distanza dalla linea della roccia
## lungo [param davanti] (-1 se non c'è roccia). Tutto nelle coordinate del fiume.
func _faccia_roccia(p: Vector3, davanti: Vector3, h: float) -> float:
	var hit := _raggio_roccia(p + davanti * 1.6 + Vector3.UP * h, p - davanti * 0.3 + Vector3.UP * h)
	if hit.is_empty():
		return -1.0
	return ((hit["position"] as Vector3) - p).dot(davanti)


## Il primo punto della faccia vera di un pannello di roccia sul segmento [param da]-[param a], nelle coordinate del
## fiume, coi triangoli dei modelli e le trasformazioni dei nodi rispetto al fiume: vale anche mentre il fiume si
## costruisce a pezzi fuori dal mondo, o è spostato nella risalita (prima i raggi andavano nel mondo con le coordinate
## del fiume: nella scena di prova, col fiume nell'origine, tornava; nel gioco no, collaudo della v0.3.13). {} se niente.
func _raggio_roccia(da: Vector3, a: Vector3) -> Dictionary:
	var meglio := {}
	var d_min := INF
	for r in get_children():
		if not (r is Node3D and String(r.name).begins_with("roccia")):
			continue
		if (r as Node3D).position.distance_to(da) > 6.0:
			continue
		for n in (r as Node).find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			var xf := _xf_nel_fiume(mi)
			var tm: TriangleMesh = _triangoli_roccia_cache.get(mi.mesh)
			if tm == null:
				tm = mi.mesh.generate_triangle_mesh()
				_triangoli_roccia_cache[mi.mesh] = tm
			var inv := xf.affine_inverse()
			var hit := tm.intersect_segment(inv * da, inv * a)
			if hit.is_empty():
				continue
			var q: Vector3 = xf * (hit.position as Vector3)
			if q.distance_to(da) < d_min:
				d_min = q.distance_to(da)
				meglio = {"position": q}
	return meglio


var _triangoli_roccia_cache := {}


## La trasformazione di [param n] rispetto al fiume, dai nodi in mezzo (senza passare dal mondo).
func _xf_nel_fiume(n: Node3D) -> Transform3D:
	var t := n.transform
	var q := n.get_parent()
	while q and q != self:
		if q is Node3D:
			t = (q as Node3D).transform * t
		q = q.get_parent()
	return t


func _in_roccia(n: Node) -> bool:
	while n and n != self:
		if String(n.name).begins_with("roccia"):
			return true
		n = n.get_parent()
	return false


## Le scatole colorate (richiesta dell'utente del 24 ottobre: "cambiare colore ad alcune scatole nei muri di scatole che
## abbiamo fatto, dalle multicolore, dobbiamo riprendere il tema giocoso ogni tanto, per fare contrasto con l'horror"; il
## coordinatore: scatola per scatola, come giocattoli impilati, coi colori vivi dell'arcobaleno dei poster di Jilly):
## rosso, arancio, giallo, verde, azzurro, blu e viola, appena consumati.
const COLORI_SCATOLE := [Color(0.86, 0.14, 0.12), Color(0.96, 0.46, 0.08), Color(0.98, 0.8, 0.1), Color(0.18, 0.68, 0.22),
		Color(0.18, 0.64, 0.95), Color(0.12, 0.26, 0.82), Color(0.56, 0.2, 0.76)]
## Quante scatole sono colorate (una su quattro o cinque) e quante nei punti più allegri (l'ingresso e la piazza, entro
## PUNTI_ALLEGRI_RAGGIO m da quei punti).
const SCATOLE_COLORATE := 0.18
const SCATOLE_COLORATE_FITTE := 0.34
const PUNTI_ALLEGRI := [Vector2(-25.0, -26.0), Vector2(-7.5, -9.5)]
const PUNTI_ALLEGRI_RAGGIO := 7.0


## Le pile sfalsate (riscontri dell'utente sulla 0.3.19: "le scatole di quella parte sono dei muri troppo regolari, puoi
## renderle più sfalsate tra di loro e anche aderenti ai vari muri, in modo che non rimangano spazi aperti nel percorso
## che fa il giocatore lì prima del salvagente?", e sul primo giro: "Molto di più crea un pattern interessante,
## disordinato, ma chiudendo bene tutto"): un magazzino riempito di fretta. Le colonne della fila verso la strada
## sporgono fino a 30 cm o rientrano fino a 20 (la fila di dietro sta PILA_RIENTRO più in là, così chiude sempre),
## qualcuna è girata storta o di traverso; le unità sopra la prima (quella delle casse, la più pesante, sempre a terra
## sotto le altre) sono spostate e girate, i bancali storti; le colonne verso la strada sono alte da 1 a 4 unità, a
## gradini, ma più basse di 4 solo dove dietro c'è la fila di dietro, così sopra non si vede il vuoto; tante cime sono
## aperte, senza film, con scatoloni tolti, girati o caduti di lato, e sulle cime chiuse qualche scatolone caduto. Ogni
## colonna si prova intera, con l'impronta vera di tutte le sue unità: se tocca qualcosa se ne prova un'altra più
## tranquilla, spostata lungo il muro, e alla fine una pila di scatoloni sciolti, più stretta: niente buchi.
const PILA_PASSO := 1.26
const PILA_FRA_FILE := 0.06
## Quanto la fila di dietro sta più in là del solito: il rientro massimo delle colonne davanti.
const PILA_RIENTRO := 0.2
## Le colonne verso la strada: quanto sporgono (fino a) e quanto girano, storte (radianti).
const PILA_SPORGE := 0.3
const PILA_STORTA := 0.16
## Le unità sopra la prima: quanto si spostano (lungo il muro e in profondità) e quanto girano.
const PILA_SPOSTA := 0.06
const PILA_GIRA := 0.07
## Lo stacco minimo fra le impronte di due colonne e fra una colonna e gli altri ingombri.
const PILA_MARGINE := 0.015
## Uno scatolone: 0,6 lungo il muro, 0,4 d'altezza, 0,5 in profondità (come nelle unità).
const SCATOLONE := Vector3(0.598, 0.398, 0.498)
## Le altezze delle colonne verso la strada (unità: 1, 2, 3, 4) e le loro probabilità, a gradini.
const PILA_ALTEZZE := [0.1, 0.24, 0.3, 0.36]


func _pile() -> void:
	var t0 := Time.get_ticks_usec()
	# le pile salvate già pronte (scelta A dell'utente del 4 novembre, "pile nel file"): identiche a quelle costruite qui
	# sotto, senza rifarle a ogni caricamento. Si rifanno con tools/salva_pile_fiume.gd (che mette costruisci_pile)
	if not costruisci_pile and not Engine.has_meta(&"costruisci_pile") and ResourceLoader.exists(PILE_FILE):
		var salvate := load(PILE_FILE) as Resource
		if salvate and salvate.has_meta(&"dati"):
			pile_salvate = salvate
			dati_pile = salvate.get_meta(&"dati")
			await _pile_metti(dati_pile)
			print("pile di scatoloni: dal file in %.0f ms (%d unità, %d scatole)" % [(Time.get_ticks_usec() - t0) / 1000.0,
					(dati_pile["casse"] as Array).size() + (dati_pile["cartone"] as Array).size() + (dati_pile["aperte"] as Array).size(),
					(dati_pile["scatole"] as Array).size() + (dati_pile["colorate"] as Array).size() + (dati_pile["casse_sciolte"] as Array).size()])
			return
		push_warning("pile: %s senza dati, le costruisco" % PILE_FILE)
	# un generatore suo: quello comune (rocce, palme, transenne) non cambia
	var rng := RandomNumberGenerator.new()
	rng.seed = 1023
	# gli ingombri già a terra: le forme di collisione (transenne, rocce, pali, cabina, tettoia) in pianta
	var ingombri := _ingombri()
	# la strada di fuga del bambino col cubo, libera come quella del giocatore (vedi sotto, dopo il punto 1)
	var fuga: Array[PackedVector2Array] = []
	for k in FUGA_BAMBINO.size() - 1:
		var p0: Vector2 = FUGA_BAMBINO[k]
		var p1: Vector2 = FUGA_BAMBINO[k + 1]
		var dd := (p1 - p0).normalized()
		if k == FUGA_BAMBINO.size() - 2:
			p1 += dd * 0.3
		fuga.append(_rettangolo((p0 + p1) * 0.5, dd, dd.orthogonal(), p0.distance_to(p1), 2.0 * FUGA_LARGO, 0.0))
	# le lampade sui muri (e quello che sta in alto): le pile ci passano sotto
	var lampade: Array[Vector3] = []
	for c in get_children():
		if c is Node3D and (c as Node3D).position.y > 1.0 and not c is Light3D:
			lampade.append((c as Node3D).position)
	# 1. dove vanno le colonne: per ogni muro le due file a mattoni. Per ogni posto qualche colonna disordinata, poi
	# tranquilla e spostata lungo il muro, poi una pila sciolta (1 x 2 scatoloni per piano, poi 1 x 1)
	var messe: Array[PackedVector2Array] = []
	var colonne_messe: Array[Dictionary] = []
	var muri := _muri_pile()
	for i_muro in muri.size():
		var m: Array = muri[i_muro]
		var a: Vector2 = m[0]
		var b: Vector2 = m[1]
		var n: Vector2 = m[2]
		# la fila verso la strada: di solito la prima (quella sulla linea); lungo il muro nord la seconda
		var fronte: int = m[3] if m.size() > 3 else 0
		var verso := -n if fronte == 0 else n
		var nell_approdo := (a.x + b.x) * 0.5 < MURO_APPRODO
		var d := (b - a).normalized()
		var lungo := a.distance_to(b)
		# le colonne che portano le lampade calde restano dritte (la lampada sta sulla faccia della terza unità)
		var ferme: Array[int] = []
		for l in LAMPADE_PILE:
			if l[0] == i_muro:
				ferme.append(roundi((l[1] - PILA_LUNGO * 0.5) / PILA_PASSO))
		var u := 0.0
		var k_posto := 0
		while u + PILA_LUNGO <= lungo + PILA_LUNGO * 0.5 + 0.001:
			await _pausa()
			for fila in 2:
				# la fila di dietro sfalsata di mezza unità (a mattoni): le fessure fra le unità non si allineano
				var uu := u + fila * PILA_PASSO * 0.5
				if uu + PILA_LUNGO > lungo + 0.001:
					continue
				var davanti := fila == fronte
				var dentro := PILA_STACCO + fila * (PILA_PROFONDO + PILA_FRA_FILE + PILA_RIENTRO)
				var ferma := davanti and k_posto in ferme
				var col := {}
				# le colonne intere: prima disordinate (davanti di più), poi tranquille e spostate lungo il muro
				var prove := []
				if not ferma:
					for i in 5:
						prove.append([rng.randf_range(-0.12, 0.12), 1.0 if davanti else 0.5])
				for s in [0.0, -0.15, 0.15, -0.3, 0.3]:
					prove.append([s, 0.0])
				for pr in prove:
					var cc: Vector2 = a + d * (uu + pr[0] + PILA_LUNGO * 0.5) + n * (dentro + PILA_PROFONDO * 0.5)
					var prova := _posa_colonna(rng, cc, d, n, verso, pr[1], davanti)
					if _colonna_ci_sta(prova["poli"], prova["c"], nell_approdo, ingombri, messe):
						col = prova
						break
				# la pila sciolta: 0,6 x 1,0 (o 0,6 x 0,5, davanti o dietro) dove nel posto c'è spazio
				if col.is_empty():
					for misura in [[PILA_PROFONDO, 0.0], [0.5, 0.0], [0.5, 0.5]]:
						for s in [0.0, 0.6, 0.3, -0.15, 0.75, 0.15, 0.45]:
							var cc: Vector2 = a + d * (uu + s + 0.3) + n * (dentro + misura[1] + misura[0] * 0.5)
							var prova := _posa_sciolta(rng, cc, d, n, misura[0])
							if _colonna_ci_sta(prova["poli"], prova["c"], nell_approdo, ingombri, messe):
								col = prova
								break
						if not col.is_empty():
							break
				if col.is_empty():
					continue
				# (qualche colonna davanti al posto di una intera: due pile sciolte una accanto all'altra)
				col["muro"] = i_muro
				col["fila"] = fila
				col["davanti"] = davanti
				col["ferma"] = ferma and not col["sciolta"]
				col["u"] = (col["c"] - a).dot(d)
				col["d"] = d
				col["n"] = n
				col["posto"] = [a, d, n, uu, dentro, verso, nell_approdo]
				messe.append(col["poli"])
				colonne_messe.append(col)
			u += PILA_PASSO
			k_posto += 1
	# le correzioni dopo il ricontrollo (2 novembre), con un generatore loro: le colonne di prima restano tutte uguali.
	# Quelle sulla strada di fuga del bambino si tolgono (consumano lo stesso il generatore, vedi i punti 3 e 4) e al
	# loro posto si prova una colonna più tranquilla o una pila sciolta, fuori dalla strada
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 211
	var con_fuga: Array[PackedVector2Array] = ingombri + fuga
	for i in colonne_messe.size():
		var col := colonne_messe[i]
		var sulla_fuga := false
		for g in fuga:
			if not Geometry2D.intersect_polygons(_allarga_poli(col["poli"], PILA_MARGINE), g).is_empty():
				sulla_fuga = true
		if not sulla_fuga:
			continue
		col["togli"] = true
		messe[i] = PackedVector2Array()
	for i in colonne_messe.size():
		var vecchia := colonne_messe[i]
		if not vecchia.get("togli", false):
			continue
		var posto: Array = vecchia["posto"]
		var a: Vector2 = posto[0]
		var d: Vector2 = posto[1]
		var n: Vector2 = posto[2]
		var col := {}
		for s in [0.0, -0.15, 0.15, -0.3, 0.3, -0.45, 0.45]:
			var cc: Vector2 = a + d * (posto[3] + s + PILA_LUNGO * 0.5) + n * (posto[4] + PILA_PROFONDO * 0.5)
			var prova := _posa_colonna(rng2, cc, d, n, posto[5], 0.0, vecchia["davanti"])
			if _colonna_ci_sta(prova["poli"], prova["c"], posto[6], con_fuga, messe):
				col = prova
				break
		if col.is_empty():
			for misura in [[PILA_PROFONDO, 0.0], [0.5, 0.0], [0.5, 0.5]]:
				for s in [0.0, 0.6, 0.3, -0.15, 0.75, 0.15, 0.45, -0.3, 0.9]:
					var cc: Vector2 = a + d * (posto[3] + s + 0.3) + n * (posto[4] + misura[1] + misura[0] * 0.5)
					var prova := _posa_sciolta(rng2, cc, d, n, misura[0])
					if _colonna_ci_sta(prova["poli"], prova["c"], posto[6], con_fuga, messe):
						col = prova
						break
				if not col.is_empty():
					break
		if col.is_empty():
			continue
		for k in ["muro", "fila", "davanti", "d", "n", "posto"]:
			col[k] = vecchia[k]
		col["ferma"] = false
		col["u"] = (col["c"] - a).dot(d)
		col["nuova"] = true
		messe.append(col["poli"])
		colonne_messe.append(col)
	# i tappi: dove fra due colonne resta una fessura che dalla strada lascia vedere il buio, una pila sciolta dietro,
	# di traverso sulla linea di vista, il più vicino possibile alla fessura
	for tappo in TAPPI_PILE:
		var punto: Vector2 = tappo[0]
		var vista: Vector2 = (punto - (tappo[1] as Vector2)).normalized()
		var messo := false
		# il più vicino possibile dietro la fessura: largo 1 m di traverso, poi 0,5; un po' di lato se non ci sta
		for prof in [PILA_PROFONDO, 0.5]:
			var t := 0.3
			while t < 3.0 and not messo:
				for lato in [0.0, 0.15, -0.15, 0.3, -0.3]:
					var cc: Vector2 = punto + vista * t + vista.orthogonal() * lato
					var prova := _posa_sciolta(rng2, cc, vista, vista.orthogonal(), prof)
					if _colonna_ci_sta(prova["poli"], cc, false, con_fuga, messe):
						prova["muro"] = -1
						prova["fila"] = 1
						prova["davanti"] = false
						prova["ferma"] = false
						prova["u"] = 0.0
						prova["d"] = vista
						prova["n"] = vista.orthogonal()
						prova["nuova"] = true
						messe.append(prova["poli"])
						colonne_messe.append(prova)
						print("pile: tappo in %s, %.2f m dietro la fessura, %.1f m di traverso" % [str(cc), t, prof])
						messo = true
						break
				t += 0.1
			if messo:
				break
		if not messo:
			push_warning("pile: niente posto per il tappo in %s" % str(punto))
	# la pila dell'angolo a sinistra dell'ingresso (scelta B dell'utente del 4 novembre, "angolo"): una colonna come quelle
	# di dietro, contro il muro nord, fra la porta e il muro dell'approdo; dietro, nella nicchia contro il muro
	# dell'approdo, sparisce il bambino col cubo (l'ultimo punto di FUGA_BAMBINO). Dalla strada di fuga sta a
	# ANGOLO_STACCO dall'asse: il bambino (22 cm) le passa accanto
	var fuga_stretta: Array[PackedVector2Array] = []
	for k in FUGA_BAMBINO.size() - 1:
		var p0: Vector2 = FUGA_BAMBINO[k]
		var p1: Vector2 = FUGA_BAMBINO[k + 1]
		var dd := (p1 - p0).normalized()
		fuga_stretta.append(_rettangolo((p0 + p1) * 0.5, dd, dd.orthogonal(), p0.distance_to(p1) + 0.44, 2.0 * ANGOLO_STACCO, 0.0))
	# (di traverso: 1,2 m lungo il muro dell'approdo, contro il muro nord, dritta; il controllo della banchina no, perché
	# sta a 2 mm dal muro: solo che non tocchi gli ingombri, la strada di fuga e le altre pile)
	var angolo := _posa_colonna(rng2, ANGOLO_PILA, Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0), 0.0, false)
	if _non_tocca(angolo["poli"], ingombri + fuga_stretta + messe):
		angolo["muro"] = -2
		angolo["fila"] = 1
		angolo["davanti"] = false
		angolo["ferma"] = false
		angolo["u"] = 0.0
		angolo["d"] = Vector2(0, 1)
		angolo["n"] = Vector2(-1, 0)
		angolo["nuova"] = true
		messe.append(angolo["poli"])
		colonne_messe.append(angolo)
	else:
		push_warning("pile: la pila dell'angolo in %s non ci sta" % str(ANGOLO_PILA))
	# 2. le lampade calde sulla fila davanti dei muri 3 e 1: sulle colonne ferme (o le più vicine fra quelle intere)
	for k_l in LAMPADE_PILE.size():
		var l: Array = LAMPADE_PILE[k_l]
		var meglio := {}
		for col in colonne_messe:
			if col["muro"] != l[0] or not col["davanti"] or col["sciolta"] or col.get("togli", false):
				continue
			if meglio.is_empty() or (col["ferma"] and not meglio["ferma"]) or (col["ferma"] == meglio["ferma"] and absf(col["u"] - l[1]) < absf(meglio["u"] - l[1])):
				meglio = col
		if meglio.is_empty():
			push_warning("pile: niente unità per la lampada %s" % str(l))
			continue
		meglio["lampada"] = l[2]
		meglio["lampada_k"] = k_l
	# 3. le altezze: dietro 4 unità; davanti a gradini da 1 a 4, ma più basse di 4 solo se la fila di dietro le copre
	for col in colonne_messe:
		var r: RandomNumberGenerator = rng2 if col.get("nuova", false) else rng
		var piani := 4
		var strati := 0
		if col["sciolta"]:
			# gli scatoloni sciolti: dietro 8 piani (3,2 m), davanti da 4 a 8; a 1 x 1 al massimo 6
			strati = 8 if not col["davanti"] else r.randi_range(4, 8)
			if col["prof"] < PILA_PROFONDO - 0.01:
				strati = mini(strati, 6)
			if strati < 8 and col["davanti"] and not _coperta_dietro(col, colonne_messe):
				strati = 8 if col["prof"] > PILA_PROFONDO - 0.01 else 6
			strati = mini(strati, col["max_strati"])
		elif col["davanti"] and not col.has("lampada"):
			var caso := r.randf()
			piani = 4
			var somma := 0.0
			for i in PILA_ALTEZZE.size():
				somma += PILA_ALTEZZE[i]
				if caso < somma:
					piani = i + 1
					break
			if piani < 4 and not _coperta_dietro(col, colonne_messe):
				piani = 4
		# sotto una lampada la pila si ferma 15 cm sotto (le capriate e le lampade appese del capannone, quelle sui muri)
		var impronta: PackedVector2Array = col["poli"]
		for l in lampade:
			if Geometry2D.is_point_in_polygon(Vector2(l.x, l.z), _allarga_poli(impronta, 0.6)):
				piani = mini(piani, int((l.y - 0.3) / (PILA_BANCALE + PILA_BLOCCO)))
				strati = mini(strati, int((l.y - 0.3) / SCATOLONE.y))
		col["piani"] = piani
		col["strati"] = strati
	# 4. le unità e gli scatoloni
	var cartone: Array[Transform3D] = []
	var aperte: Array[Transform3D] = []
	# gli scatoloni uno per uno (le unità di cartone hanno solo bancale e film): quelli di cartone, quelli colorati e le
	# casse sciolte, con un generatore loro per i colori
	var scatole: Array[Transform3D] = []
	var tinte_scatole: Array[Color] = []
	var colorate: Array[Transform3D] = []
	var tinte_colorate: Array[Color] = []
	var casse_sciolte: Array[Transform3D] = []
	var rng_colori := RandomNumberGenerator.new()
	rng_colori.seed = 2410
	var rng_colori2 := RandomNumberGenerator.new()
	rng_colori2.seed = 212
	var casse: Array[Transform3D] = []
	var collisioni_pile := []   # [trasformazione, misura] per colonna
	var lampade_pile := []      # [posizione, gradi, indice in LAMPADE_PILE]
	var colonne := 0
	for col in colonne_messe:
		var r: RandomNumberGenerator = rng2 if col.get("nuova", false) else rng
		var rc: RandomNumberGenerator = rng_colori2 if col.get("nuova", false) else rng_colori
		# (quelle tolte si fanno lo stesso, per il generatore, poi si buttano)
		var prima := [casse.size(), cartone.size(), aperte.size(), scatole.size(), tinte_scatole.size(), colorate.size(),
				tinte_colorate.size(), casse_sciolte.size()]
		var c: Vector2 = col["c"]
		var n: Vector2 = col["n"]
		var base: Basis = col["base"]
		var fitte := false
		for q in PUNTI_ALLEGRI:
			if (q as Vector2).distance_to(c) < PUNTI_ALLEGRI_RAGGIO:
				fitte = true
		var quota := SCATOLE_COLORATE_FITTE if fitte else SCATOLE_COLORATE
		var marrone := Color(0.8, 0.62, 0.42).lerp(Color(0.62, 0.45, 0.3), r.randf())
		var alto := 0.0
		if col["sciolta"]:
			var strati: int = col["strati"]
			if strati < 1:
				continue
			for k in strati:
				for ts: Transform3D in col["strati_scatole"][k]:
					if k < 2:
						casse_sciolte.append(ts)   # sotto le casse di plastica, le più pesanti
					elif rc.randf() < quota:
						colorate.append(ts)
						tinte_colorate.append(_tinta_colorata(rc))
					else:
						scatole.append(ts)
						tinte_scatole.append(marrone)
			alto = strati * SCATOLONE.y
		else:
			var piani: int = col["piani"]
			if piani < 1:
				continue
			# le cime aperte (senza film, scatoloni tolti, girati e caduti): più spesso davanti, mai sotto la lampada
			var aperta: bool = not col.has("lampada") and r.randf() < (0.55 if col["davanti"] else 0.35)
			for p in piani:
				var t: Transform3D = col["unita"][p]
				if p == 0:
					casse.append(t)
				var cima := p == piani - 1
				var strato_cima := []
				if p > 0:
					if cima and aperta:
						aperte.append(t)
						strato_cima = _scatole_cima(r)
					else:
						cartone.append(t)
				# gli scatoloni (nelle casse sono nella mesh dell'unità)
				var posti := []
				if p > 0:
					for kk in 3:
						for ps in (strato_cima if kk == 2 and cima and aperta else _scatole_strato()):
							posti.append([ps, kk])
				# sulle cime chiuse, qualche scatolone caduto lì sopra, di lato
				if cima and not aperta and p > 0 and r.randf() < 0.35:
					for ps in _scatole_cadute(r):
						posti.append([ps, 3])
				for pk in posti:
					var ps: Array = pk[0]
					var kk: int = pk[1]
					var ts: Transform3D
					if ps.size() > 3 and ps[3]:
						# di lato (0,6 x 0,5 d'altezza x 0,4): sullo strato sotto (k 1) o sopra il film (k 3)
						# (lo strato sotto finisce 1 mm sotto gli 80 cm: gli scatoloni sono 2 mm più piccoli)
						var y0 := PILA_BANCALE + 0.799 if kk == 2 else PILA_BANCALE + PILA_BLOCCO + 0.004
						ts = t * Transform3D(Basis(Vector3.UP, ps[2]) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(ps[0], y0 + SCATOLONE.z * 0.5, ps[1]))
					else:
						ts = t * Transform3D(Basis(Vector3.UP, ps[2]), Vector3(ps[0], _centro_scatola(0, 0, kk).y, ps[1]))
					if rc.randf() < quota:
						colorate.append(ts)
						tinte_colorate.append(_tinta_colorata(rc))
					else:
						scatole.append(ts)
						tinte_scatole.append(marrone)
			alto = piani * (PILA_BANCALE + PILA_BLOCCO)
			if col.has("lampada") and not col.get("togli", false):
				# la lampada calda appesa alla faccia della colonna verso la strada, sul blocco della terza unità
				var faccia := c - n * (PILA_PROFONDO * 0.5 + 0.005)
				lampade_pile.append([Vector3(faccia.x, 2.0 * (PILA_BANCALE + PILA_BLOCCO) + PILA_BANCALE + 0.45, faccia.y), rad_to_deg(atan2(-n.x, -n.y)), col["lampada_k"]])
		if col.get("togli", false):
			for arr in [[casse, 0], [cartone, 1], [aperte, 2], [scatole, 3], [tinte_scatole, 4], [colorate, 5], [tinte_colorate, 6], [casse_sciolte, 7]]:
				(arr[0] as Array).resize(prima[arr[1]])
			continue
		colonne += 1
		# (nella base della colonna: x lungo l'unità, anche quando è di traverso)
		var misura: Vector3 = Vector3(0.6, alto, col["prof"]) if col["sciolta"] else Vector3(PILA_LUNGO, alto, PILA_PROFONDO)
		collisioni_pile.append([Transform3D(base, Vector3(c.x, alto * 0.5, c.y)), misura])
	dati_pile = {"casse": casse, "cartone": cartone, "aperte": aperte, "scatole": scatole, "tinte_scatole": tinte_scatole,
			"colorate": colorate, "tinte_colorate": tinte_colorate, "casse_sciolte": casse_sciolte,
			"collisioni": collisioni_pile, "lampade": lampade_pile}
	await _pile_metti(dati_pile)
	print("pile di scatoloni: costruite in %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	print("pile di scatoloni: %d colonne (%d sciolte), %d unità (%d aperte), %d scatole di cartone, %d colorate e %d casse sciolte" % [
			colonne, colonne_messe.filter(func(x): return x["sciolta"]).size(), casse.size() + cartone.size() + aperte.size(),
			aperte.size(), scatole.size(), colorate.size(), casse_sciolte.size()])


## La strada di fuga del bambino col cubo (BambinoCorridoioFiume in risalita_gioco.gd, i punti "via", qui nelle
## coordinate del fiume): dalla porta del capannone gira a sinistra e sparisce nella rientranza fra la porta e il muro
## dell'approdo. Le pile ne stanno fuori (test_bambini_sfuggita), a FUGA_LARGO dall'asse: il raggio del bambino (22 cm) e
## 20 cm di margine. Se cambiano i punti lì, vanno cambiati anche qui.
const FUGA_BAMBINO := [Vector2(-26.0, -28.2), Vector2(-27.4, -26.9), Vector2(-30.0, -26.9), Vector2(-29.97, -28.32)]
const FUGA_LARGO := 0.42
## La pila dell'angolo (vedi sopra): il centro della base, contro il muro nord come il muro di pile 0, e lo stacco minimo
## dall'asse della fuga (il raggio del bambino e 2 cm). La pila, di traverso, va da x -29,7 a -28,7 e da z -28,598 (2 mm dal
## muro nord, ricontrollo di grafica-2 del 6 novembre: prima c'erano 35 cm e si vedeva la nicchia lungo il muro) a -27,39;
## la nicchia fra la pila e il muro dell'approdo (faccia a x -30,35) è larga 65 cm e profonda 1,2 m, e il bambino sparisce
## in fondo, a 28 cm dal muro nord: dalla strada la copre la pila, anche di sbieco da 3,6 m (mascotte, 6 novembre).
const ANGOLO_PILA := Vector2(-29.2, Z0 + PILA_LUNGO * 0.5 + 0.006)
const ANGOLO_STACCO := 0.24
## I tappi delle fessure fra le pile: [la fessura, da dove la si vede dalla strada]. All'angolo fra i muri 3 e 4, vista
## dalla fine della fila vicino alla tettoia della cabina (ricontrollo di enigmi, 2 novembre: si vedeva il buio fino
## alla roccia).
const TAPPI_PILE := [[Vector2(-9.4, -5.4), Vector2(-6.5, -6.7)]]


## Il file delle pile già pronte (vedi [method _pile]) e, per chi lo rifà, la richiesta di costruirle comunque.
const PILE_FILE := "res://assets/fiume_lento/pile_fiume.res"
var costruisci_pile := false
## Le pile come sono state messe (dal file o costruite): MultiMesh, collisioni e lampade.
var dati_pile := {}
## Il file delle pile, tenuto qui anche perché aggiorna_risorse_risalita.gd lo metta fra quelli che il thread carica
## prima di costruire le stanze.
var pile_salvate: Resource


## La fila dell'imbarco a piedi, dall'ingresso alla cabina (coordinate del fiume), per i giocatori finti dei test: dritti in fondo. Il
## bagnino in coda (BagninoInFila) sta di lato, a destra, e si passa senza girargli intorno.
static func fila_a_piedi() -> Array[Vector3]:
	return [FINE_FILA]


## Le pile a sud dell'approdo stanno dove adesso c'è la Galleria: nel file restano, qui si saltano.
static func _senza_galleria(d: Dictionary) -> Dictionary:
	var out := d.duplicate()
	# (e col labirinto anche quelle a nord: lì cominciano le scale)
	var fuori := func(xf: Transform3D) -> bool: return not (xf.origin.x < MURO_APPRODO and (xf.origin.z > PORTA_Z + 2.3
			or (LabirintoCieli.attivo and xf.origin.z < PORTA_Z - 2.5)))
	for q: Array in [["casse", ""], ["cartone", ""], ["aperte", ""], ["casse_sciolte", ""], ["scatole", "tinte_scatole"],
			["colorate", "tinte_colorate"]]:
		var xf := []
		var tinte := []
		var tutte: Array = d[q[0]]
		var le_tinte: Array = d[q[1]] if q[1] != "" else []
		for i in tutte.size():
			if fuori.call(tutte[i]):
				xf.append(tutte[i])
				if i < le_tinte.size():
					tinte.append(le_tinte[i])
		out[q[0]] = xf
		if q[1] != "":
			out[q[1]] = tinte
	out["collisioni"] = (d["collisioni"] as Array).filter(func(c: Array) -> bool: return fuori.call(c[0]))
	return out


## Mette le pile dai loro dati: i sei MultiMesh, una collisione per colonna e le lampade calde sulle pile (l'energia
## viene da LAMPADE_PILE, così segue LUCE_CORRIDOIO anche col file).
func _pile_metti(d: Dictionary) -> void:
	if NANNA:
		d = _senza_galleria(d)
	for cp in d["collisioni"]:
		var fc := CollisionShape3D.new()
		var bc := BoxShape3D.new()
		bc.size = cp[1]
		fc.shape = bc
		fc.transform = cp[0]
		_collisioni.add_child(fc)
	for lp in d["lampade"]:
		_lampada_calda(lp[0], lp[1], LAMPADE_PILE[lp[2]][2])
	await _pausa()
	_multimesh_pile("PileCasse", _unita_pila(true), d["casse"], [])
	await _pausa()
	_multimesh_pile("PileCartone", _unita_pila(false, false, false), d["cartone"], [])
	await _pausa()
	_multimesh_pile("PileCartoneAperte", _unita_pila(false, false, false, false), d["aperte"], [])
	await _pausa()
	_multimesh_pile("PileScatole", _scatola_pila(false), d["scatole"], d["tinte_scatole"])
	await _pausa()
	_multimesh_pile("PileScatoleColorate", _scatola_pila(true), d["colorate"], d["tinte_colorate"])
	await _pausa()
	_multimesh_pile("PileCasseSciolte", _scatola_pila(false, true), d["casse_sciolte"], [])


## Le tre lampade calde spostate dai muri dietro le pile: [muro, posizione lungo il muro, energia]. Appese alla faccia
## della pila verso la strada, sul blocco di scatoloni della terza unità (a 3,3 m: sopra i 2 m della strada, sul cartone
## e non sul bancale), ogni 8 m lungo la fila: a sinistra a 6 e 22 m, a destra a 14 m (i muri 3 e 1 cominciano a -7 e
## -3 m).
const LAMPADE_PILE := [[3, 13.0, 3.0 * LUCE_CORRIDOIO], [1, 17.0, 3.0 * LUCE_CORRIDOIO], [3, 29.0, 2.5 * LUCE_CORRIDOIO]]


## La base dritta di una colonna sul muro (x lungo il muro, z verso dentro la pila). Dev'essere una rotazione: con
## "dentro la pila" a destra del verso del muro veniva specchiata (determinante -1) e le scatole si vedevano rovesciate,
## vuote, da una parte sì e dall'altra no (riscontro dell'utente sulla v0.3.12); l'unità è simmetrica lungo il muro,
## quindi si gira l'asse x.
static func _base_muro(d: Vector2, n: Vector2) -> Basis:
	var asse_x := Vector3(d.x, 0, d.y)
	var asse_z := Vector3(n.x, 0, n.y)
	if Basis(asse_x, Vector3.UP, asse_z).determinant() < 0.0:
		asse_x = -asse_x
	return Basis(asse_x, Vector3.UP, asse_z)


## Una colonna intera di 4 unità (quante ne restano lo decide dopo [method _pile]) col centro della base in [param c],
## [param disordine] da 0 (dritta) a 1 (davanti: sporge o rientra, storta o di traverso, unità spostate e girate).
## Torna {c, base, largo, prof, unita (le 4 trasformazioni), poli (l'impronta in pianta di tutte le unità), sciolta}.
func _posa_colonna(rng: RandomNumberGenerator, c: Vector2, d: Vector2, n: Vector2, verso: Vector2, disordine: float, davanti: bool) -> Dictionary:
	var base := _base_muro(d, n)
	var largo := PILA_LUNGO
	var prof := PILA_PROFONDO
	if disordine > 0.0:
		if davanti:
			# sporge verso la strada o rientra verso la fila di dietro
			c += verso * rng.randf_range(-PILA_RIENTRO, PILA_SPORGE)
			var r := rng.randf()
			if r < 0.15:
				# di traverso: 1,0 lungo il muro e 1,2 in profondità, i 20 cm in più verso la strada
				base = base * Basis(Vector3.UP, PI * 0.5 + rng.randf_range(-0.05, 0.05))
				largo = PILA_PROFONDO
				prof = PILA_LUNGO
				c += verso * 0.1
			elif r < 0.5:
				base = base * Basis(Vector3.UP, rng.randf_range(-PILA_STORTA, PILA_STORTA))
		else:
			base = base * Basis(Vector3.UP, rng.randf_range(-0.05, 0.05))
	var unita: Array[Transform3D] = []
	var punti := PackedVector2Array()
	for p in 4:
		var b := base
		var sp := Vector3.ZERO
		if p > 0 and disordine > 0.0:
			b = base * Basis(Vector3.UP, rng.randf_range(-PILA_GIRA, PILA_GIRA) * disordine)
			sp = Vector3(rng.randf_range(-PILA_SPOSTA, PILA_SPOSTA), 0, rng.randf_range(-PILA_SPOSTA, PILA_SPOSTA)) * disordine
		var t := Transform3D(b, Vector3(c.x, p * (PILA_BANCALE + PILA_BLOCCO), c.y) + base * sp)
		unita.append(t)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var v: Vector3 = t * Vector3(sx * (PILA_LUNGO * 0.5 + 0.004), 0, sz * (PILA_PROFONDO * 0.5 + 0.004))
				punti.append(Vector2(v.x, v.z))
	return {"c": c, "base": base, "largo": largo, "prof": prof, "unita": unita, "poli": Geometry2D.convex_hull(punti), "sciolta": false}


## Una pila di scatoloni sciolti, 0,6 lungo il muro e [param prof] in profondità (1,0: due scatoloni per piano; 0,5:
## uno), di 8 piani (quanti ne restano lo decide dopo [method _pile]), un po' girata, gli scatoloni spostati; in cima a
## volte ne manca uno e l'altro è girato. Torna come [method _posa_colonna], con strati_scatole (le trasformazioni,
## piano per piano).
func _posa_sciolta(rng: RandomNumberGenerator, c: Vector2, d: Vector2, n: Vector2, prof: float) -> Dictionary:
	var base := _base_muro(d, n) * Basis(Vector3.UP, rng.randf_range(-0.08, 0.08))
	var due := prof > 0.75
	var strati := []
	var punti := PackedVector2Array()
	for k in 8:
		var y := SCATOLONE.y * (0.5 + k)   # uno sull'altro, a contatto
		var piano: Array[Transform3D] = []
		var quali := [0, 1] if due else [0]
		# in cima (dal quarto piano in su, a volte) nelle pile da due ne resta uno solo, girato
		var solo := due and k >= 3 and rng.randf() < 0.15
		if solo:
			quali = [rng.randi() % 2]
		for j in quali:
			var z: float = (-0.25 + j * 0.5) if due else 0.0
			var giro := 0.0
			var x := 0.0
			if k >= 2:
				x = rng.randf_range(-0.04, 0.04)
				if not due:
					# (appena: due scatoloni uguali girati fra loro hanno tutti gli spigoli fuori da quello dell'altro, e il
					# controllo non vede l'appoggio; il giro lo dà tutta la pila)
					giro = rng.randf_range(-0.12, 0.12) * 0.1
				elif solo:
					# (tutto sopra quello sotto: messo a metà fra i due sotto e girato, il controllo lo dava staccato)
					giro = rng.randf_range(-0.25, 0.25) * 0.4
			var ts := Transform3D(base * Basis(Vector3.UP, giro), Vector3(c.x, y, c.y) + base * Vector3(x, 0, z))
			piano.append(ts)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var v: Vector3 = ts * Vector3(sx * SCATOLONE.x * 0.5, 0, sz * SCATOLONE.z * 0.5)
					punti.append(Vector2(v.x, v.z))
		strati.append(piano)
		if solo:
			break   # sopra quello girato non si mette altro
	return {"c": c, "base": base, "largo": 0.6, "prof": prof, "strati_scatole": strati, "poli": Geometry2D.convex_hull(punti),
			"sciolta": true, "max_strati": strati.size()}


## Vero se l'impronta [param poli] della colonna sta sulla banchina, dalla parte giusta del muro dell'approdo, e non
## tocca gli ingombri né le altre colonne (con PILA_MARGINE di stacco).
func _colonna_ci_sta(poli: PackedVector2Array, c: Vector2, nell_approdo: bool, ingombri: Array[PackedVector2Array],
		messe: Array[PackedVector2Array]) -> bool:
	if (c.x < MURO_APPRODO) != nell_approdo:
		return false
	return _pila_ci_sta(_allarga_poli(poli, PILA_MARGINE), ingombri, messe)


## Il rettangolo in pianta col centro [param c], i versi [param d] e [param n], le misure, allargato di [param m].
static func _rettangolo(c: Vector2, d: Vector2, n: Vector2, largo: float, prof: float, m: float) -> PackedVector2Array:
	var e := d * (largo * 0.5 + m)
	var f := n * (prof * 0.5 + m)
	return PackedVector2Array([c - e - f, c + e - f, c + e + f, c - e + f])


## Vero se il poligono [param poli] non tocca nessuno di [param altri] (senza margine: vedi la pila dell'angolo).
static func _non_tocca(poli: PackedVector2Array, altri: Array) -> bool:
	for g in altri:
		var gg: PackedVector2Array = g
		if not gg.is_empty() and not Geometry2D.intersect_polygons(poli, gg).is_empty():
			return false
	return true


## Il poligono convesso [param poli] allargato di [param m] da ogni parte.
static func _allarga_poli(poli: PackedVector2Array, m: float) -> PackedVector2Array:
	var out := Geometry2D.offset_polygon(poli, m)
	return out[0] if not out.is_empty() else poli


## Vero se le colonne della fila di dietro dello stesso muro coprono tutta la colonna davanti [param col].
static func _coperta_dietro(col: Dictionary, colonne_messe: Array[Dictionary]) -> bool:
	var u0: float = col["u"] - col["largo"] * 0.5
	var u1: float = col["u"] + col["largo"] * 0.5
	var coperto := 0.0
	for o in colonne_messe:
		if o["muro"] != col["muro"] or o["davanti"] or o["sciolta"] or o.get("togli", false):
			continue
		coperto += maxf(0.0, minf(u1, o["u"] + o["largo"] * 0.5 + 0.1) - maxf(u0, o["u"] - o["largo"] * 0.5 - 0.1))
	return coperto >= (u1 - u0) - 0.01


## I quattro scatoloni di uno strato dell'unità: [x, z, giro].
func _scatole_strato() -> Array:
	var out := []
	for i in 2:
		for j in 2:
			var cs := _centro_scatola(i, j, 0)
			out.append([cs.x, cs.z, 0.0])
	return out


## Lo strato in cima di un'unità aperta: qualche scatolone tolto, quelli rimasti spostati e girati (qualcuno di traverso),
## e dove ne manca uno a volte uno caduto di lato sullo strato sotto: [x, z, giro, di lato]. Senza toccarsi e senza uscire
## dal bancale.
func _scatole_cima(rng: RandomNumberGenerator) -> Array:
	var posti := []
	var tolti := []
	for ps in _scatole_strato():
		if rng.randf() >= 0.4:
			posti.append(ps)
		else:
			tolti.append(ps)
	if posti.is_empty():
		posti.append(tolti.pop_back())
	var bordo := Rect2(-PILA_LUNGO * 0.5, -PILA_PROFONDO * 0.5, PILA_LUNGO, PILA_PROFONDO)
	for i in posti.size():
		for prova in 6:
			var giro := rng.randf_range(-0.4, 0.4) if rng.randf() < 0.7 else PI * 0.5 + rng.randf_range(-0.15, 0.15)
			var q := [posti[i][0] + rng.randf_range(-0.12, 0.12), posti[i][1] + rng.randf_range(-0.1, 0.1), giro]
			if _scatolone_ci_sta(q, i, posti, bordo):
				posti[i] = q
				break
	# i caduti di lato, nel posto di uno tolto (alti 0,5: sporgono 10 cm sopra lo strato)
	for ps in tolti:
		if rng.randf() < 0.5:
			var q := [ps[0] + rng.randf_range(-0.05, 0.05), ps[1] + rng.randf_range(-0.04, 0.04), rng.randf_range(-0.3, 0.3), true]
			if _scatolone_ci_sta(q, -1, posti, bordo):
				posti.append(q)
	return posti


## Uno o due scatoloni caduti di lato sopra il film di un'unità chiusa: [x, z, giro, true].
func _scatole_cadute(rng: RandomNumberGenerator) -> Array:
	var posti := []
	var bordo := Rect2(-PILA_LUNGO * 0.5, -PILA_PROFONDO * 0.5, PILA_LUNGO, PILA_PROFONDO)
	for i in (1 if rng.randf() < 0.6 else 2):
		for prova in 8:
			var q := [rng.randf_range(-0.3, 0.3), rng.randf_range(-0.25, 0.25), rng.randf_range(-PI, PI), true]
			if _scatolone_ci_sta(q, -1, posti, bordo):
				posti.append(q)
				break
	return posti


## Vero se lo scatolone [param q] sta dentro [param bordo] e non tocca gli altri di [param posti] (tranne l'i-esimo).
static func _scatolone_ci_sta(q: Array, i: int, posti: Array, bordo: Rect2) -> bool:
	var r := _impronta_scatolone(q, 0.002)
	for v in r:
		if not bordo.has_point(v):
			return false
	for j in posti.size():
		if j != i and not Geometry2D.intersect_polygons(r, _impronta_scatolone(posti[j], 0.002)).is_empty():
			return false
	return true


## L'impronta in pianta di uno scatolone [x, z, giro, di lato] (di lato: 0,6 x 0,4 invece di 0,6 x 0,5).
static func _impronta_scatolone(ps: Array, m: float) -> PackedVector2Array:
	var prof := SCATOLONE.y if ps.size() > 3 and ps[3] else SCATOLONE.z
	var e := Vector2(SCATOLONE.x * 0.5 + m, 0).rotated(-ps[2])
	var f := Vector2(0, prof * 0.5 + m).rotated(-ps[2])
	var c := Vector2(ps[0], ps[1])
	return PackedVector2Array([c - e - f, c + e - f, c + e + f, c - e + f])


func _tinta_colorata(rng_colori: RandomNumberGenerator) -> Color:
	var col: Color = COLORI_SCATOLE[rng_colori.randi() % COLORI_SCATOLE.size()]
	return col.lerp(Color(0.6, 0.56, 0.5), rng_colori.randf_range(0.0, 0.12))


## Vero se l'impronta (un poligono in pianta) sta tutta sulla banchina, lontana dai muri e dall'acqua, e non tocca le
## collisioni già messe né le altre colonne.
func _pila_ci_sta(impronta: PackedVector2Array, ingombri: Array[PackedVector2Array], messe: Array[PackedVector2Array]) -> bool:
	var centro := Vector2.ZERO
	for q in impronta:
		centro += q / impronta.size()
	for q in impronta:
		if not _sulla_banchina(Vector3(q.x, 0, q.y), 0.15):
			return false
		# i due muri dell'approdo (spessi 30 cm): la pila sta da una parte o dall'altra
		if absf(q.x - MURO_APPRODO) < 0.25 or (q.x < MURO_APPRODO) != (centro.x < MURO_APPRODO):
			return false
	for g in ingombri + messe:
		if g.is_empty() or (g[0] as Vector2).distance_to(centro) > 6.0:
			continue
		if not Geometry2D.intersect_polygons(impronta, g).is_empty():
			return false
	return true


func _multimesh_pile(nome: String, mesh: Mesh, trasformazioni: Array, tinte: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not tinte.is_empty()
	mm.mesh = mesh
	mm.instance_count = trasformazioni.size()
	for i in trasformazioni.size():
		mm.set_instance_transform(i, trasformazioni[i])
		if mm.use_colors:
			mm.set_instance_color(i, tinte[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nome
	mmi.multimesh = mm
	# per il controllo di posizionamento: le trasformazioni delle istanze (vedi _espandi_multimesh)
	mmi.set_meta(&"trasformazioni", trasformazioni)
	add_child(mmi)


## Un'unità della pila (origine sotto il bancale, al centro; x lungo il muro, z in profondità): il bancale di legno, il
## blocco di 2 x 2 x 3 scatoloni (o casse di plastica) e il film trasparente intorno al blocco.
func _unita_pila(di_casse: bool, colorata := false, con_scatole := true, con_film := true) -> ArrayMesh:
	var am := ArrayMesh.new()
	# il bancale: tre longheroni, sette assi sopra e tre sotto
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-0.45, 0.0, 0.45]:
		_scatola_uv(st, Vector3(PILA_LUNGO, 0.1, 0.1), Vector3(0, 0.075, z), false)
		_scatola_uv(st, Vector3(PILA_LUNGO, 0.024, 0.1), Vector3(0, 0.012, z), false)
	for k in 7:
		_scatola_uv(st, Vector3(0.12, 0.025, PILA_PROFONDO), Vector3(-0.54 + k * 0.18, 0.1375, 0), false)
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	var legno := StandardMaterial3D.new()
	legno.albedo_color = Color(0.55, 0.43, 0.3)
	legno.roughness = 0.9
	am.surface_set_material(0, legno)
	# gli scatoloni: 0,6 x 0,4 x 0,5 m (2 mm più piccoli, così le facce non coincidono); nelle unità di cartone stanno
	# a parte, uno per uno (vedi [method _scatola_pila])
	if con_scatole:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 2:
			for j in 2:
				for k in 3:
					_scatola_uv(st, Vector3(0.598, 0.398, 0.498), _centro_scatola(i, j, k), true)
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
		am.surface_set_material(am.get_surface_count() - 1, _mat_scatole(di_casse, colorata))
	# il film: appena più grande del blocco, lucido e quasi trasparente (non sulle unità aperte in cima alle pile)
	if not con_film:
		return am
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_scatola_uv(st, Vector3(PILA_LUNGO + 0.008, PILA_BLOCCO + 0.004, PILA_PROFONDO + 0.008), Vector3(0, PILA_BANCALE + PILA_BLOCCO * 0.5 + 0.002, 0), false)
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	var film := StandardMaterial3D.new()
	film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	film.albedo_color = Color(0.85, 0.9, 0.95, 0.12)
	film.roughness = 0.12
	film.metallic_specular = 0.8
	am.surface_set_material(am.get_surface_count() - 1, film)
	return am


## Il centro dello scatolone (i, j, k) nell'unità della pila (2 lungo il muro, 2 in profondità, 3 in altezza).
func _centro_scatola(i: int, j: int, k: int) -> Vector3:
	return Vector3(-0.3 + i * 0.6, PILA_BANCALE + 0.2 + k * 0.4, -0.25 + j * 0.5)


## Uno scatolone da solo (centrato nell'origine), di cartone o colorato (il colore lo dà il MultiMesh), o una cassa di
## plastica.
func _scatola_pila(colorata: bool, di_casse := false) -> ArrayMesh:
	var am := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_scatola_uv(st, Vector3(0.598, 0.398, 0.498), Vector3.ZERO, true)
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	am.surface_set_material(0, _mat_scatole(di_casse, colorata))
	return am


## Il materiale degli scatoloni: le casse di plastica, il cartone o il cartone verniciato coi disegni (le colorate).
func _mat_scatole(di_casse: bool, colorata: bool) -> StandardMaterial3D:
	var mb := StandardMaterial3D.new()
	if di_casse:
		mb.albedo_texture = load(DIR + "texture/cassa_pile.jpg")
		mb.roughness = 0.55
	else:
		mb.albedo_texture = load(DIR + ("texture/scatolone_colorato_pile.jpg" if colorata else "texture/scatolone_pile.jpg"))
		mb.roughness = 0.75 if colorata else 0.85
		mb.vertex_color_use_as_albedo = true   # la tinta di ogni scatola (MultiMesh)
	return mb


## Una scatola (centro, misure) nella SurfaceTool, con le facce verso fuori. Con [param uv_scatolone] le UV della texture
## degli scatoloni (genera_texture.py: i lati nelle celle (0..1, 0..1), sopra e sotto nella colonna 2, griglia 3 x 2).
func _scatola_uv(st: SurfaceTool, size: Vector3, c: Vector3, uv_scatolone: bool) -> void:
	var h := size * 0.5
	var facce := [
		[Vector3.RIGHT, Vector3.BACK, Vector3.UP, Vector2(0, 0)], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP, Vector2(1, 0)],
		[Vector3.BACK, Vector3.LEFT, Vector3.UP, Vector2(0, 1)], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP, Vector2(1, 1)],
		[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD, Vector2(2, 0)], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK, Vector2(2, 1)],
	]
	for fc in facce:
		var nrm: Vector3 = fc[0]
		var dx: Vector3 = fc[1]
		var dy: Vector3 = fc[2]
		var cella: Vector2 = fc[3]
		var centro := c + nrm * absf(nrm.dot(h))
		var ex := dx * absf(dx.dot(h))
		var ey := dy * absf(dy.dot(h))
		var q := [centro - ex - ey, centro + ex - ey, centro + ex + ey, centro - ex + ey]
		var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		# il verso dei triangoli: in Godot la faccia davanti gira in senso orario vista da fuori. Il prodotto vettoriale
		# dei lati concorde con la normale vuol dire antiorario da fuori: allora si gira. (Prima era al contrario, e le
		# unità si vedevano giuste solo dove la loro base era specchiata: riscontro dell'utente sulla v0.3.12, "le
		# scatole sono vuote da una parte".)
		var g: Vector3 = ((q[1] as Vector3) - q[0]).cross((q[2] as Vector3) - q[0])
		var ordine := [0, 2, 1, 0, 3, 2] if g.dot(nrm) > 0.0 else [0, 1, 2, 0, 2, 3]
		for idx in ordine:
			st.set_normal(nrm)
			if uv_scatolone:
				st.set_uv((cella + (uv[idx] as Vector2)) / Vector2(3, 2))
			else:
				st.set_uv(uv[idx])
			st.add_vertex(q[idx])


## La riva ovest del primo tratto, dalla vasca dell'imbarco verso nord, restava senza roccia: [method _giungla] salta i
## pannelli col retro verso la piazza e quelli vicino alla vasca (riscontro dell'utente sulla v0.3.11: "all'inizio del
## percorso in salvagente ci sono delle parti dove manca la roccia ai bordi, deve essere continua"). Qui, dopo tutto il
## resto (così il generatore casuale, e quindi la giungla, non cambiano), i pannelli che mancano, doppi schiena contro
## schiena (dalla piazza si vede roccia, non il retro piatto), lontani dalla strada fra la fila e la ciambella e dalle
## cose già messe sulla banchina.
func _rocce_imbarco() -> void:
	var gia: Array[Vector3] = []
	var cose: Array[Vector3] = []
	for c in get_children():
		if c is Node3D and String(c.name).begins_with("roccia_parete"):
			gia.append((c as Node3D).position)
		elif c is Node3D and not c is MeshInstance3D and not c is Light3D and c != _collisioni and c != _barriere \
				and (c as Node3D).position.y < 0.5:
			cose.append((c as Node3D).position)   # (solo le cose a terra: non le lampade e le liane in alto)
	var fila_a := Vector2(FINE_FILA.x, FINE_FILA.z)
	var fila_b := Vector2(ORMEGGIO.x, ORMEGGIO.z)
	var messe := 0
	var k := 0
	# (dall'inizio dello striscia, alla vasca, 5,2 m: dopo il cartello dei tuffi e la strada fra la fila e la ciambella;
	# poi un pannello ogni 3 m, larghi 4,2: si sovrappongono, così fra uno e l'altro non si vede il muro (collaudo del
	# 24 ottobre))
	for v in _lungo(_strisce[0], W * 0.5 + BANCA, 3.0, 5.2):
		var p: Vector3 = v[0]
		var rot: float = v[1]
		# solo la riva dalla parte della piazza, anche nella curva dove l'anello comincia a girare (prima lì finiva, e
		# dalla ciambella si vedeva il muro grigio)
		if not in_piazza(p):
			continue
		if gia.any(func(q: Vector3) -> bool: return Vector2(q.x, q.z).distance_to(Vector2(p.x, p.z)) < 2.2):
			continue
		var b := Basis(Vector3.UP, deg_to_rad(rot))
		var lato := b * Vector3.RIGHT
		var dietro := -(b * Vector3.BACK)
		var ok := true
		# il pannello va da 0,5 m davanti (verso l'acqua) a 0,5 m dietro (quello doppio)
		for u in [-2.1, 0.0, 2.1]:
			for w in [-0.45, 0.0, 0.5]:
				var q: Vector3 = p + lato * u + dietro * w
				if Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), fila_a, fila_b).distance_to(Vector2(q.x, q.z)) < 1.2:
					ok = false
				if not _sulla_banchina(q, 0.1):
					ok = false
				for c in cose:
					if Vector2(c.x, c.z).distance_to(Vector2(q.x, q.z)) < 0.5:
						ok = false
		if not ok:
			print("rocce della riva dell'imbarco: nessun posto in %s" % p.snappedf(0.01))
			continue
		await _pausa()
		_roccia(p, rot, k % 2 == 0)
		_roccia(p + dietro * 0.002, rot + 180.0, k % 2 == 1)
		k += 1
		messe += 1
	print("rocce della riva dell'imbarco: %d" % messe)


func _imbarco() -> void:
	# la cabina dell'imbarco con la tettoia di paglia e la luce ambra, la fila con le transenne
	# (70 cm più in là di prima, lontano dalla strada fra la fine della fila e l'imbarco: la gronda della tettoia,
	# a 1,1-1,6 m, ci passava sopra all'altezza della testa)
	var cab := Vector3(-VASCA - 2.6 - 0.5, 0, -VASCA - 0.6 + 0.48)
	_metti("tornello_imbarco", cab, 45.0)
	_ostacolo(cab, 0.45, 1.35)
	var tet := _metti("tettoia_paglia", cab + Vector3(-0.4, 0, -0.4), 45.0)
	tet.scale = Vector3.ONE * 0.8
	# la gronda di paglia scende fino a 1,1 m: sotto la tettoia non si passa (barriera, non ferma il getto)
	var bt := StaticBody3D.new()
	bt.name = "BarrieraTettoia"
	bt.collision_layer = Layers.BARRIERS
	bt.collision_mask = 0
	var ft := CollisionShape3D.new()
	var bxt := BoxShape3D.new()
	bxt.size = Vector3(4.0 * 0.8, 2.4, 3.42 * 0.8)
	ft.shape = bxt
	ft.transform = tet.transform.orthonormalized() * Transform3D(Basis(), Vector3(0, 1.2, 0))
	bt.add_child(ft)
	add_child(bt)
	_luce(cab + Vector3(0, 1.9, 0), Color(1.0, 0.6, 0.25), 2.5, 7.0, true)
	await _pausa()
	# la fila dell'imbarco: due file di transenne dall'ingresso alla cabina, che guidano alla vasca
	var da := Vector3(INGRESSO_X, 0, Z0 + 1.0)
	var a := FINE_FILA
	var dir := (a - da).normalized()
	var lato := dir.cross(Vector3.UP).normalized()
	var rot := rad_to_deg(atan2(-dir.z, dir.x))   # il lato lungo della transenna lungo la fila
	var lungo := da.distance_to(a)
	var k := 0
	while k * 2.1 + 1.0 < lungo:
		await _pausa()
		var c := da + dir * (k * 2.1 + 1.0)
		for sgn in [-1.0, 1.0]:
			var tp: Vector3 = c + lato * sgn * 0.85
			if _randf() < 0.12:
				# una transenna caduta
				var t := _metti("transenna", tp + lato * sgn * 0.5, rot + _randf_range(-20.0, 20.0))
				# (sempre verso fuori: cadendo tutte dallo stesso verso, quelle di un lato finivano 70 cm dentro il passaggio e
				# qualche sorteggio chiudeva la fila; collaudo, 24 dicembre)
				var cade := signf((Basis(Vector3.UP, deg_to_rad(t.rotation_degrees.y)) * Vector3.BACK).dot(lato * sgn))
				t.rotation_degrees.x = 88.0 * cade
				_a_terra(t)   # (prima a 27 cm a occhio: restava 5 mm sopra il pavimento)
				# a terra anche lei ferma i piedi (prima ci si passava attraverso)
				var fc := CollisionShape3D.new()
				var bc := BoxShape3D.new()
				bc.size = Vector3(2.0, 1.2, 0.2)
				fc.shape = bc
				fc.transform = t.transform * Transform3D(Basis(), Vector3(0, 0.6, 0))
				_collisioni.add_child(fc)
			else:
				_metti("transenna", tp, rot)
				var f := CollisionShape3D.new()
				var bx := BoxShape3D.new()
				bx.size = Vector3(2.0, 1.2, 0.2)
				f.shape = bx
				f.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(rot)), tp + Vector3(0, 0.6, 0))
				_collisioni.add_child(f)
		k += 1
	await _pausa()
	# la luce lungo la fila: lampade calde sul muro nord e sul muro dell'approdo
	# (le due del muro nord a x -12 e -2 e quella accesa del muro dell'approdo a z -18 sono rimaste dietro le pile di
	# scatoloni: ora sono appese alle pile lungo la fila, vedi _pile; scelta "a" dell'utente, 23 ottobre)
	_lampada_calda(Vector3(INGRESSO_X + 6.0, 3.0, Z0), 0.0, 3.0 * LUCE_CORRIDOIO)
	_lampada_calda(Vector3(MURO_APPRODO + 0.15, 3.0, -9.0), 90.0, 0.0)
	await _pausa()
	# la pila di ciambelle di ricambio, le ciambelle alla deriva nella vasca e nei canali
	# (ognuna appoggiata a quella sotto coi vertici veri: prima la prima stava 5 cm sopra il pavimento)
	var sotto := 0.0
	for i in 3:
		await _pausa()
		# (un metro più in là dalla riva: lì ora c'è la roccia, vedi _rocce_imbarco; e 36 cm più in là dalla fila, dove il piede della
		# transenna caduta entrava di 13 cm nella prima)
		var ci := _metti("ciambella", PILA_CIAMBELLE, i * 37.0)
		_a_terra(ci, sotto)
		sotto = _cima(ci)
	_ostacolo(PILA_CIAMBELLE, 0.6, sotto)
	# (quella della conca del bivio 1 un po' più in là: toccava la guida della chiusa; quella fra il bivio 2 e il 3 mezzo
	# metro verso il centro del canale: entrava nella parete, controllo del 23 ottobre)
	# (quelle lungo la strada giusta, nella conca del bivio 1, fra il bivio 2 e il 3 e all'uscita, stanno sulla riva:
	# _ciambelle_a_riva)
	for c in [[Vector3(2.2, GALLA, 2.0), 60.0], [Vector3(-1.4, GALLA, 2.4), 10.0]]:
		await _pausa()
		_metti("ciambella", c[0], c[1])
	await _pausa()
	# la capanna tiki, il totem, i cartelli a pittogrammi
	# (1,5 m più in là, a sud-ovest, dietro il muro di pile di sinistra: dov'era c'è il muro)
	_metti("capanna_tiki", Vector3(-15.1, 0, -4.98), 60.0)
	# (la collisione fin dove arriva la tettoia di paglia, 1,55 m dal centro fra 1 e 1,5 m d'altezza: con 1,3 m ci si
	# entrava con la testa, controllo del 23 ottobre)
	_ostacolo(Vector3(-15.1, 0, -4.98), 1.6, 2.1)
	# (il totem, la pila di ciambelle e la palma un metro più in là dalla riva: lì ora c'è la roccia)
	_metti("totem_tiki", Vector3(-VASCA - 1.9, 0, -VASCA - 7.4), 135.0)
	_ostacolo(Vector3(-VASCA - 1.9, 0, -VASCA - 7.4), 0.4, 2.5)
	# i cartelli guardano chi arriva (riscontro dell'utente sulla v0.3.11: "i cartelli sono girati a cazzo di cane,
	# devono essere rivolti verso la direzione da cui arriva il giocatore"): quello dei tuffi verso la fine della fila,
	# quello dei bambini verso la porta d'ingresso (prima: verso la vasca e di taglio dalla porta)
	var tuffi := Vector3(-VASCA - 0.6, 0, -VASCA - 2.4)
	_cartello_palo(tuffi, _verso(tuffi, FINE_FILA), "cartello_tuffi")
	var bimbi := Vector3(INGRESSO_X + 2.2, 0, Z0 + 1.05)   # (prima il palo stava dentro la prima transenna)
	_cartello_palo(bimbi, _verso(bimbi, Vector3(INGRESSO_X, 0, Z0 + 0.5)), "cartello_bimbi")
	# (sulla banchina fra l'acqua e la roccia della riva)
	_metti("salvagente", Vector3(-2.05, 0, -8.5), -90.0)
	_ostacolo(Vector3(-2.05, 0, -8.5), 0.5, 1.4)
	_lampada_calda(Vector3(INGRESSO_X + 1.4, 3.0, Z0), 0.0, 3.0 * LUCE_CORRIDOIO)
	_lampada_rossa(Vector3(INGRESSO_X - 1.2, 2.6, Z0), Vector3(0, -0.4, 1))
	# (la prima stava fra le transenne della fila, a 67 cm dal suo asse: ora 2,2 m fuori, sullo stesso lato)
	await _pausa()
	# (la prima 26 cm verso la fila e la seconda 1,5 m dietro il muro di pile di sinistra: le pile, 23 ottobre)
	for p in [Vector3(-10.09, 0, -13.32), Vector3(-13.7, 0, -5.08), Vector3(-VASCA - 2.0, 0, -VASCA - 10.5)]:
		_metti("palma_finta", p, _randf() * 360.0)
		# le foglie cominciano a 1,75 m e arrivano a 93 cm dal tronco: non ci si passa sotto con la testa
		_ostacolo(p, 0.95, 2.0)
	_metti("ciabatta", Vector3(-VASCA - 2.2, 0, -VASCA - 1.8), 35.0)
	_metti("paperella", Vector3(1.0, ACQUA - 0.02, 0.6), 70.0)
	_metti("secchiello", Vector3(-VASCA - 5.0, 0, -VASCA - 4.2), 20.0)
	# (davanti alla riva del ramo ovest, nella piazzetta dell'imbarco: dov'era ora c'è il muro di pile)
	_metti("detriti", Vector3(-8.6, 0, -3.0), 30.0)


## La rotazione (gradi intorno a +Y) che porta il +Z di un nodo in [param da] a guardare verso [param a].
static func _verso(da: Vector3, a: Vector3) -> float:
	return rad_to_deg(atan2(a.x - da.x, a.z - da.z))


## Palo zincato con un cartello quadrato a pittogrammi (50 cm) in cima, verso [param rot_y].
func _cartello_palo(pos: Vector3, rot_y: float, tex: String) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rot_y
	add_child(n)
	var mz := StandardMaterial3D.new()
	mz.albedo_color = Color(0.55, 0.56, 0.55)
	mz.metallic = 0.8
	mz.roughness = 0.5
	var palo := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.035
	cm.height = 2.2
	palo.mesh = cm
	palo.material_override = mz
	palo.position = Vector3(0, 1.1, 0)
	n.add_child(palo)
	var lastra := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.52, 0.52, 0.015)
	lastra.mesh = b
	lastra.material_override = mz
	lastra.position = Vector3(0, 1.85, 0.03 + 0.0075 + 0.001)   # appoggiata al palo (prima 7,5 mm davanti)
	n.add_child(lastra)
	var f := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	f.mesh = q
	var mf := StandardMaterial3D.new()
	mf.albedo_texture = load(DIR + "texture/" + tex + ".jpg")
	mf.roughness = 0.6
	f.material_override = mf
	f.position = Vector3(0, 1.85, 0.03 + 0.015 + 0.002)
	n.add_child(f)
	# il palo e la lastra all'altezza della testa: una collisione da terra, così non ci si passa sotto
	var fc := CollisionShape3D.new()
	var bc := BoxShape3D.new()
	bc.size = Vector3(0.55, 2.3, 0.12)
	fc.shape = bc
	fc.transform = n.transform * Transform3D(Basis(), Vector3(0, 1.15, 0))
	_collisioni.add_child(fc)


## L'approdo: la stanza a ovest separata dal resto da due muri (il canale passa in mezzo), la conca con
## la scaletta, la banchina e la porta di servizio verso la zona del personale.
func _approdo() -> void:
	var xm := MURO_APPRODO
	_muro_box(Vector3(0.3, TETTO, -W * 0.5 - BANCA * 0.0 - Z0), Vector3(xm, TETTO * 0.5, (Z0 - W * 0.5) * 0.5), mat_banca)
	_muro_box(Vector3(0.3, TETTO, Z1 - W * 0.5), Vector3(xm, TETTO * 0.5, (Z1 + W * 0.5) * 0.5), mat_banca)
	# sopra il canale il muro continua (il canale passa in un'apertura alta 3 m)
	_muro_box(Vector3(0.3, TETTO - 3.0, W), Vector3(xm, 3.0 + (TETTO - 3.0) * 0.5, 0.0), mat_banca)
	if NANNA:
		_approdo_galleria()
	else:
		var x1 := APPRODO.x - 2.2
		var sc := _metti("scaletta_banchina", Vector3(x1 + 0.05, FONDO + 0.05, APPRODO.y + 1.2), 90.0)
		sc.name = "Scaletta"
		# (prima galleggiava nella conca, a 1,4 m dall'asse dove arriva la ciambella del giocatore, davanti alla scaletta:
		# ora è stesa sulla banchina dell'approdo, contro il lato verso le pile, fuori dalla strada fra la scaletta e la porta)
		_a_terra(_metti("ciambella", Vector3(APPRODO.x - 5.2, 0, APPRODO.y - 2.45), 15.0))
		_metti("salvagente", Vector3(x1 - 1.0, 0, APPRODO.y - 2.9), 90.0)
		_ostacolo(Vector3(x1 - 1.0, 0, APPRODO.y - 2.9), 0.5, 1.4)
		# verso la ciambella che arriva dal ramo d'uscita
		var cartello := Vector3(x1 - 0.7, 0, APPRODO.y + 2.9)
		_cartello_palo(cartello, _verso(cartello, Vector3(-29.0, 0, 0.0)), "cartello_tuffi")
		var cb := _metti("corrimano_bambu", Vector3(x1 - 0.25, 0, APPRODO.y - 1.9), 90.0)
		var fcb := CollisionShape3D.new()
		var bcb := BoxShape3D.new()
		bcb.size = Vector3(2.0, 1.0, 0.12)
		fcb.shape = bcb
		fcb.transform = cb.transform * Transform3D(Basis(), Vector3(0, 0.5, 0))
		_collisioni.add_child(fcb)
		_metti("detriti", Vector3(X0 + 1.0, 0, APPRODO.y + 1.8), 0.0)
		_metti("ciabatta", Vector3(x1 - 1.6, 0, APPRODO.y + 0.9), 200.0)
		# la Polaroid 16 (i bambini che nuotano sott'acqua con lei, proposta del 25 ottobre notte): nell'angolo fra i detriti e
		# il muro, accanto alla porta del personale: dal fiume si esce a piedi di qui
		PolaroidPhoto.metti(self, 16, Vector3(X0 + 0.45, 0.03, APPRODO.y + 2.55), 140.0)
	_lampada_calda(Vector3(X0, 3.0, PORTA_Z - 1.6), 90.0, 3.0)
	# la rossa accanto alla porta: accende i muri e dice «si va lì». Con la Galleria fa ombra: se no attraversa il muro e ne
	# spegne il blu
	_lampada_rossa(Vector3(X0, 2.9, PORTA_Z + 1.4), Vector3(1, -0.6, 0), null, NANNA)
	for z in ([] if LabirintoCieli.attivo else [-14.0] if NANNA else [-14.0, 14.0]):      # (il palco la porterebbe ad altezza testa)
		_lampada_calda(Vector3(xm - 0.15, 3.0, z), -90.0, 2.5 if z < 0.0 else 0.0)



## L'approdo con la Galleria: la banchina davanti alla porta di servizio, dove finisce la corsia del ritorno. Le stesse cose di
## prima, al loro posto intorno alla strada fra la scaletta e la porta.
func _approdo_galleria() -> void:
	var sc := _metti("scaletta_banchina", Vector3(APPRODO.x + 1.1, FONDO + 0.05, 2.5), 180.0)
	sc.name = "Scaletta"
	# (i corrimano stanno sull'orlo: non ci si passa attraverso)
	_muro_box(Vector3(0.8, 0.75, 0.5), Vector3(APPRODO.x + 1.1, 0.375, 2.37), null)
	# (col labirinto davanti alla porta scende la sua scala: la ciambella sta dall'altra parte, il salvagente contro la quinta in fondo, fra la
	# grata e la scala)
	_a_terra(_metti("ciambella", Vector3(-31.6, 0, -2.2) if LabirintoCieli.attivo else Vector3(X0 + 1.0, 0, PORTA_Z - 2.5), 15.0))
	var salva := Vector3(-37.0, 0, LabirintoCieli.Z0 + LabirintoCieli.SPESSO + 0.09) if LabirintoCieli.attivo else Vector3(-35.9, 0, PORTA_Z - 2.7)
	_metti("salvagente", salva, 0.0)
	_ostacolo(salva, 0.5, 1.4)
	_metti("ciabatta", Vector3(-38.9, 0, -1.7), 200.0)
	PolaroidPhoto.metti(self, 16, Vector3(X0 + 0.45, 0.03, 2.0), 140.0)


func _mat_disco() -> ShaderMaterial:
	var md := ShaderMaterial.new()
	md.shader = load(DIR + "disco_strisce.gdshader")
	return md
