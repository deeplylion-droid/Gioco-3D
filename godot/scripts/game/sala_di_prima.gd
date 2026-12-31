class_name SalaDiPrima
extends Node
## La sala ha due età. Chi entra vede quella di sempre (la 0.6.1); quello che è arrivato dopo c'è già, ma dorme: non si disegna, non ha
## corpi, non fa ombra, non pensa. Si sveglia in due tempi, e mai davanti agli occhi:
##   PISCINA   superata la vasca di lei: la nuvola si apre (Campana), comincia a piovere dai buchi della cupola (SalaNave), le cose della
##             piscina e dell'area bimbi prendono posto una alla volta, quando nessuno le inquadra (palme e scivoli, CieloSala; i fogli
##             che diventano barche), e i tubi di troppo muoiono alle spalle di chi gioca (LuciSalaRegia)
##   BUIO      al blackout, mentre chi gioca è di sotto: le lampade basse, i muri, gli oblò, l'ordine, la torta
## Ripartendo da dopo, subito. Lo mette la sala appena entra in scena (sala_principale.gd), prima di tutti gli altri.
##
##   SalaDiPrima.adesso() >= SalaDiPrima.Tempo.BUIO
##   SalaDiPrima.nascondi([mesh, corpo], SalaDiPrima.Tempo.PISCINA)       dormono fino ad allora
##   SalaDiPrima.aspetta(self, SalaDiPrima.Tempo.BUIO, _cambia_gli_oblo)   subito, se è già l'ora
##   SalaDiPrima.scambia(scatola, SalaDiPrima.Tempo.PISCINA, _foglio_in_barca)   una cosa piccola, appena nessuno la vede
##
## Dove non c'è la sala intera (lo spot, una prova con un pezzo solo) non dorme niente.

signal cambiato(tempo: Tempo)

enum Tempo { PRIMA, PISCINA, BUIO }

## La sala; la linea oltre la quale comincia la piscina (z), o quanto più in basso (y); e da quale quota si è nelle stanze di sotto, che
## stanno anche fuori dalla sala.
const SALA := AABB(Vector3(-20.5, -14.0, -24.5), Vector3(41.0, 40.0, 44.6))
const OLTRE := 4.0
const SOTTO := -0.6
const STANZE_SOTTO := -3.0
## I muri che al blackout diventano quelli nuovi (Superfici). La cupola per prima: Campana la riveste subito dopo. Piscina e area bimbi
## li hanno da sempre: dall'ingresso non si vedono.
const MURI: Array[NodePath] = [^"Sala/Cupola", ^"Sala/Architettura", ^"Sala/VascaCentrale", ^"Sala/TorreScivoli", ^"Sala/Interattivi"]
## Da quanto una cosa non è inquadrata prima di mostrarla (s), e quanto lontano deve stare chi gioca (m).
const FUORI_VISTA := 0.35
const LONTANO := 2.0
const OGNI := 0.1
## Quante cose piccole si guardano per volta.
const PICCOLE := 8
## (process_priority) Se una cosa si vede si decide dopo RegiaCamera (900), sulla posa che si disegnerà: girandosi di scatto, quella del
## fotogramma prima guarda altrove.
const DOPO_LA_CAMERA := 950

static var attuale: SalaDiPrima
static var _tempo := Tempo.PRIMA

var _dormono: Array[Dorme] = []
var _attese: Array = []          # [chi, tempo, cosa]
var _scambi: Array = []          # [scatola, tempo, cosa]
var _fila: Array[Callable] = []  # il lavoro del blackout, un pezzo per fotogramma
var _tra := 0.0
var _giro := 0
var _giro_piccole := 0


class Dorme:
	var nodi: Array = []
	var modi: Array = []          # il process_mode che avevano
	var fino_a: Tempo
	var punti: PackedVector3Array = []
	var raggio := 0.5
	var secondi := 0.0


# --- Chi la mette ------------------------------------------------------------------------------

static func entra(livello: Node) -> void:
	if livello.has_node(^"SalaDiPrima"):
		return
	_tempo = _da_dove_si_comincia()
	var s := SalaDiPrima.new()
	s.name = "SalaDiPrima"
	attuale = s
	livello.add_child(s)


static func _da_dove_si_comincia() -> Tempo:
	if not GameState.is_restoring():
		return Tempo.BUIO if GameState.luci == GameState.Luci.BLACKOUT else Tempo.PRIMA
	if int(GameState.snapshot.get("luci", 0)) >= GameState.Luci.FLASH:
		return Tempo.BUIO
	var p: Array = (GameState.snapshot.get("player", {}) as Dictionary).get("position", [])
	return Tempo.PISCINA if p.size() == 3 and oltre(Vector3(p[0], p[1], p[2])) else Tempo.PRIMA


static func adesso() -> Tempo:
	return _tempo if is_instance_valid(attuale) else Tempo.BUIO


## Oltre la vasca di lei, o già in basso.
static func oltre(p: Vector3) -> bool:
	return p.y < STANZE_SOTTO or SALA.has_point(p) and (p.z < OLTRE or p.y < SOTTO)


# --- Chi la usa --------------------------------------------------------------------------------

## [param cosa] al momento giusto: subito, se è già l'ora.
static func aspetta(chi: Object, tempo: Tempo, cosa: Callable) -> void:
	if adesso() >= tempo:
		cosa.call()
	else:
		attuale._attese.append([chi, tempo, cosa])


## Una cosa piccola che cambia da [param tempo] in poi (un foglio che diventa una barchetta): [param cosa] la cambia, appena nessuno vede
## [param scatola]. Ognuna per conto suo.
static func scambia(scatola: AABB, tempo: Tempo, cosa: Callable) -> void:
	if adesso() >= tempo:
		cosa.call()
	else:
		attuale._scambi.append([scatola, tempo, cosa])


## Toglie dalla vista una copia sola di una MultiMesh ([param t] è dove sta), e dalle trasformazioni che legge il controllo di posizionamento.
static func togli_copia(mm: MultiMeshInstance3D, i: int, t: Transform3D) -> void:
	mm.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), t.origin))
	(mm.get_meta(&"trasformazioni", []) as Array).erase(t)


## I nodi [param nodi] (una cosa sola: la mesh e il suo corpo) dormono fino a [param tempo]; poi compaiono insieme, quando nessuno li
## inquadra. [param punti] e [param raggio]: dove guardare, per le cose lunghe che con la loro scatola occuperebbero mezza sala.
static func nascondi(nodi: Array, tempo: Tempo, punti := PackedVector3Array(), raggio := 0.5) -> void:
	if adesso() >= tempo:
		return
	var d := Dorme.new()
	d.fino_a = tempo
	d.punti = punti
	d.raggio = raggio
	for n: Node in nodi:
		d.nodi.append(n)
		d.modi.append(n.process_mode)
	attuale._dormono.append(d)
	_dormi(d)


static func _dormi(d: Dorme) -> void:
	for n: Node in d.nodi:
		if n is Node3D:
			(n as Node3D).visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED      # (e i corpi escono dalla fisica: CollisionObject3D.disable_mode)


static func _sveglia(d: Dorme) -> void:
	for i in d.nodi.size():
		var n: Node = d.nodi[i]
		if is_instance_valid(n):
			n.process_mode = d.modi[i]
			if n is Node3D:
				(n as Node3D).visible = true


# --- Il tempo ----------------------------------------------------------------------------------

func _ready() -> void:
	process_priority = DOPO_LA_CAMERA
	GameState.luci_cambiate.connect(_su_luci)
	if adesso() == Tempo.BUIO:
		CodaSala.dopo(self, _rivesti_i_muri.bind(true))      # (quando la sala c'è tutta)
	else:
		aspetta(self, Tempo.BUIO, _rivesti_i_muri)


func _exit_tree() -> void:
	if attuale == self:
		attuale = null


func _su_luci(f: GameState.Luci) -> void:
	if f == GameState.Luci.BLACKOUT:
		_vai(Tempo.BUIO)


func _vai(a: Tempo) -> void:
	while _tempo < a:
		_tempo = (_tempo + 1) as Tempo
		cambiato.emit(_tempo)
		var pronte := _attese.filter(func(e: Array) -> bool: return e[1] <= _tempo)
		_attese = _attese.filter(func(e: Array) -> bool: return e[1] > _tempo)
		for e: Array in pronte:
			if is_instance_valid(e[0]):
				(e[2] as Callable).call()
	if _tempo == Tempo.BUIO:
		_tutto_adesso()      # (chi gioca è di sotto: qui non c'è nessuno che guarda)


## Quello che aspettava questo tempo, senza guardare se qualcuno lo vede.
func _tutto_adesso() -> void:
	for d in _dormono.filter(func(d: Dorme) -> bool: return d.fino_a <= _tempo):
		_sveglia(d)
		_dormono.erase(d)
	var pronti := _scambi.filter(func(e: Array) -> bool: return e[1] <= _tempo)
	_scambi = _scambi.filter(func(e: Array) -> bool: return e[1] > _tempo)
	for e: Array in pronti:
		(e[2] as Callable).call()


## A [param tempo] in un colpo solo, tutto al suo posto: per le prove e gli scatti.
static func vai_subito(tempo: Tempo) -> void:
	if is_instance_valid(attuale):
		attuale._vai(tempo)
		attuale._tutto_adesso()


func _process(delta: float) -> void:
	if not _fila.is_empty():
		(_fila.pop_front() as Callable).call()
	_tra -= delta
	if _tra > 0.0 or _tempo == Tempo.BUIO:
		return
	_tra = OGNI
	var g := GameState.player
	if g == null or not is_instance_valid(g) or not g.is_inside_tree():
		return
	if _tempo == Tempo.PRIMA:
		if oltre(g.global_position):
			_vai(Tempo.PISCINA)
		return
	_guarda_le_piccole()
	# una cosa per volta: guardare costa qualche raggio
	var tocca := _dormono.filter(func(d: Dorme) -> bool: return d.fino_a <= _tempo)
	if tocca.is_empty():
		return
	_giro = (_giro + 1) % tocca.size()
	var d := tocca[_giro] as Dorme
	d.secondi = 0.0 if _si_vedrebbe(d) or _vicino(d, g.global_position) else d.secondi + OGNI * tocca.size()
	if d.secondi >= FUORI_VISTA:
		_sveglia(d)
		_dormono.erase(d)


func _guarda_le_piccole() -> void:
	for k in mini(PICCOLE, _scambi.size()):
		_giro_piccole = (_giro_piccole + 1) % _scambi.size()
		var e: Array = _scambi[_giro_piccole]
		if e[1] <= _tempo and not Vista.vede_scatola(e[0]):
			(e[2] as Callable).call()
			_scambi.remove_at(_giro_piccole)
			if _scambi.is_empty():
				return


func _si_vedrebbe(d: Dorme) -> bool:
	if d.punti.is_empty():
		return d.nodi.any(func(n: Node) -> bool: return n is Node3D and Vista.vede(n as Node3D))
	for p in d.punti:
		if Vista.vede_scatola(AABB(p - Vector3.ONE * d.raggio, Vector3.ONE * d.raggio * 2.0)):
			return true
	return false


func _vicino(d: Dorme, p: Vector3) -> bool:
	if not d.punti.is_empty():
		return Array(d.punti).any(func(q: Vector3) -> bool: return q.distance_to(p + Vector3.UP) < d.raggio + LONTANO)
	for n: Node in d.nodi:
		if n is GeometryInstance3D and Vista.ingombro(n as Node3D).grow(LONTANO).has_point(p + Vector3.UP):
			return true
	return false


## A che punto è, e chi dorme ancora (prove e scatti).
func racconta() -> String:
	return "%s, %d cose piccole da cambiare, dormono: %s" % [Tempo.keys()[_tempo], _scambi.size(), ", ".join(_dormono.map(func(d: Dorme) -> String:
		return "%s fino a %s" % [d.nodi[0].name if is_instance_valid(d.nodi[0]) else &"?", Tempo.keys()[d.fino_a]]))]


# --- I muri nuovi ------------------------------------------------------------------------------

## [param subito]: tutti insieme, a schermo ancora nero.
func _rivesti_i_muri(subito := false) -> void:
	var livello := get_parent()
	for i in MURI.size():
		var r := livello.get_node_or_null(MURI[i])
		if r == null:
			continue
		var veste := func() -> void:
			if is_instance_valid(r):
				Superfici.applica(r, "sala")
		if i == 0 or subito:
			veste.call()
		else:
			_fila.append(veste)
