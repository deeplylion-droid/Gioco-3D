class_name Percezione
extends Node
## LA PAURA TOGLIE, NON AGGIUNGE. L'unico che guarda dov'è lei e decide che cosa succede agli occhi del giocatore: scrive
## LutViva.lei, Lente.lati, GocceOcchi, Pupilla.fissa e il fermo di RegiaCamera. La crea Grafica, una per tutto il gioco.
##   il freddo   il nero va da petrolio a vino in 6 s; le luci non cambiano
##   i lati      il fuoco si perde appena ai bordi, al posto del nero
##   il corpo    nel mezzo secondo di silenzio prima che esca si ferma tutto: una fotografia
##   le gocce    vanno da lei (GocceOcchi). Non mentono mai
##
##   Percezione.fiato(0.7)                    quanto fiato trattiene (0-1): lo scrive respiro.gd di meccaniche
##   Percezione.espira()                      gli è scappato: il vetro si appanna dal basso (rosa, se lei è vicina)
##   Percezione.chiama(punto, 1.0)            nel copione: le gocce vanno a quel punto del mondo, finché non lo si toglie con
##   Percezione.libera()                      (il risveglio, il finale). SOLO se lì c'è davvero lei, o il giocatore nel finale
##   Percezione.verso_di_te(true)             il finale: vengono al centro
##   Percezione.vicinanza()                   0-1, quanto è vicina lei secondo gli occhi (per l'HUD, le mani)
##
## Ritorno: Percezione.accesa = false (gli occhi della 0.6.1; restano le gocce, che cadono e basta).

const FREDDO_SALE := 1.0 / 6.0
const FREDDO_SCENDE := 1.0 / 4.0
const LATI_MAX := 0.8
## Oltre questi metri la luce di lei che gira non muove le gocce.
const RAGGIO := 14.0
const BAGNA_USCITA := 18
const BAGNA_LEI := 8
const BAGNA_GETTO := 6
const BAGNA_SCIVOLO := 3.0       # al secondo

static var attiva: Percezione
static var accesa := true

var _vicina := 0.0
var _vino := 0.0
var _tiro := 0.0
var _fermo := 0.0
var _lati := 0.0
var _punto := Vector3.ZERO
var _lato := 1.0
var _fase := -1
var _fiato := 0.0
var _copione := false
var _copione_tiro := 0.0
var _centro := false
var _scivolo := 0.0
var _getto_ms := -10000
var _zaino: WaterPack
var _esposta := false
var _presa := false
var _retina_t := -1000.0
var _t_guarda := 0.0
var _fissa := 0.0
var _tunnel: SalaSottomarino


static func fiato(quanto: float) -> void:
	if attiva:
		attiva._fiato = clampf(quanto, 0.0, 1.0)


static func espira() -> void:
	if attiva == null:
		return
	attiva._fiato = 0.0
	var rosa := Color(1.0, 0.45, 0.75) * attiva._vicina
	Lente.condensa(0.62, Vector2.DOWN, 0.25, rosa)
	attiva.get_tree().create_timer(0.35, false).timeout.connect(func(): Lente.condensa(0.0, Vector2.DOWN, 0.9))


static func chiama(punto: Vector3, tiro := 1.0) -> void:
	if attiva:
		attiva._copione = true
		attiva._centro = false
		attiva._copione_tiro = tiro
		attiva._punto = punto


static func verso_di_te(acceso: bool) -> void:
	if attiva:
		attiva._copione = acceso
		attiva._centro = acceso
		attiva._copione_tiro = 1.0


## Le gocce ferme (0-1) mentre un copione le tiene: il fiato prima che partano.
static func trattieni(fermo: float) -> void:
	if attiva:
		attiva._copione = true
		attiva._copione_tiro = 0.0
		attiva._fermo = fermo


static func libera() -> void:
	if attiva:
		attiva._copione = false
		attiva._centro = false


static func vicinanza() -> float:
	return attiva._vicina if attiva else 0.0


static func azzera() -> void:
	if attiva == null:
		return
	var a := attiva
	a._vicina = 0.0
	a._vino = 0.0
	a._tiro = 0.0
	a._fermo = 0.0
	a._lati = 0.0
	a._fiato = 0.0
	a._fase = -1
	libera()
	Pupilla.azzera()


## Dove sta un punto del mondo sullo schermo, in UV, anche se è di lato o alle spalle (0,5 0,5 è il centro; a sinistra
## fuori dallo schermo la x è negativa). Va per angoli, così passa dietro senza salti.
static func sullo_schermo(punto: Vector3, cam: Camera3D) -> Vector2:
	var q := cam.global_transform.affine_inverse() * punto
	var giro := atan2(q.x, -q.z)
	var alto := atan2(q.y, Vector2(q.x, q.z).length())
	var dim := cam.get_viewport().get_visible_rect().size
	var mezzo := deg_to_rad(cam.fov) * 0.5
	var largo := atan(tan(mezzo) * dim.x / maxf(dim.y, 1.0))
	if absf(giro) < largo * 0.95 and absf(alto) < mezzo * 0.95:
		return cam.unproject_position(punto) / dim
	return Vector2(0.5 + 0.5 * giro / largo, 0.5 - 0.5 * alto / mezzo)


func _init() -> void:
	name = "Percezione"
	process_priority = RegiaCamera.PRIORITA - 10
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _enter_tree() -> void:
	attiva = self


func _exit_tree() -> void:
	if attiva == self:
		attiva = null


func _ready() -> void:
	get_tree().node_added.connect(_nodo)
	(func():
		var stato := get_node_or_null(^"/root/GameState")
		if stato:
			stato.connect(&"player_respawned", _riparte)).call_deferred()


## Si riparte: camera, vetro e occhi a posto. Le gocce restano se la scena ne ha lasciate (la presa: dieci, sue).
func _riparte() -> void:
	if GameState.last_death_cause == &"medusa" and _presa:
		GocceOcchi.asciuga()
		GocceOcchi.bagna(10)
	_presa = false
	azzera()
	RegiaCamera.azzera()
	for k in Lente.ORDINE:
		if k != &"palpebre":
			Lente.attiva._vuoi(k, 0.0, 0.0)


func _nodo(n: Node) -> void:
	if n is UnderwaterEffect:
		# le gocce di prima (uno strato uguale per tutti, dentro lo shader sott'acqua) lasciano il posto a quelle vere
		(n as UnderwaterEffect).lens_wet_time = 0.001
		(n as UnderwaterEffect).exited_water.connect(func(): GocceOcchi.bagna(BAGNA_USCITA))
	elif n is SalaSottomarino:
		_tunnel = n
		RipreseFinale.segui.call_deferred(n)
	elif n is Tempesta:
		(n as Tempesta).lampo.connect(_lampo)
	elif n is OmniLight3D and n.name == &"LuceSottacqua":
		AloneDiLei.su(n)          # (finché la luce rosa non è di LuceDiLei, che se lo mette da sé)


func _process(delta: float) -> void:
	Pupilla.passo(delta)
	_presa = _presa or GameState.is_dying
	var g := RegiaCamera.giocatore()
	var cam := Vista.camera()
	if g == null or cam == null or GameState.is_dying:
		_esposizione()
		return
	_bagnato(g, delta)
	var tiro := 0.0
	var fermo := 0.0
	var vicina := 0.0
	var fase := -1
	var lei := _lei_nell_acqua()
	if lei:
		fase = lei.fase
		vicina = lei.vicinanza
		var d := lei.punto_luce.distance_to(cam.global_position)
		if not _copione and vicina > 0.0:
			_punto = lei.punto_luce
		match lei.fase:
			AcquaDiLei.Fase.ARRIVA:
				tiro = 1.0
			AcquaDiLei.Fase.SPEGNE:
				tiro = 0.45
			AcquaDiLei.Fase.SILENZIO:
				fermo = 1.0
			AcquaDiLei.Fase.ESCE:
				tiro = 0.0
			AcquaDiLei.Fase.SU, AcquaDiLei.Fase.PRESA:
				tiro = 0.8
			AcquaDiLei.Fase.SCENDE:
				tiro = 0.0        # respinta: ricadono. È così che sai di essere salvo
				vicina *= 0.3
			_:
				tiro = vicina if lei.in_giro() and d < RAGGIO else 0.0
	elif is_instance_valid(_tunnel) and _tunnel.lei_tunnel and _tunnel.lei_tunnel.lei.visible and not _tunnel.finito:
		var gap := _tunnel._s_bersaglio - _tunnel.lei_s
		if gap > 0.0 and gap < 30.0:
			if not _copione:
				_punto = _tunnel.lei_tunnel.lei.global_position + Vector3.UP * 1.6
			vicina = clampf(1.0 - (gap - 3.0) / 15.0, 0.0, 1.0)
			tiro = 0.0 if _tunnel.lei_stato == SalaSottomarino.Lei.RESPINTA else lerpf(0.35, 1.0, vicina)
	if fase != _fase:
		if fase == AcquaDiLei.Fase.SILENZIO and accesa:
			RegiaCamera.ferma(0.5)
		if fase == AcquaDiLei.Fase.ESCE and lei:
			GocceOcchi.bagna(BAGNA_LEI)
			GocceOcchi.schizza(_uv(cam))
		_fase = fase
	_vicina = vicina
	if _copione:
		tiro = _copione_tiro
		fermo = _fermo if _copione_tiro <= 0.0 else 0.0
	_tiro = move_toward(_tiro, tiro, delta * (4.0 if tiro > _tiro else 2.5))
	_fermo = move_toward(_fermo, fermo, delta * 12.0)
	var gocce := GocceOcchi.attive
	if gocce:
		gocce.tiro = _tiro if accesa else 0.0
		gocce.fermo = _fermo if accesa else 0.0
		gocce.punto = Vector2(0.5, 0.5) if _centro else _uv(cam)
	_togli(delta, vicina if accesa else 0.0, cam)
	_esposizione()


## Il lampo ti regala la sala, e poi la paghi: per un paio di secondi il buio è più buio. Due volte in tutta la partita,
## nella sala, quello che hai visto ti resta negli occhi: sempre vero. La bugia (la terza) è dei tecnici, che chiamano
## Lente.retina dopo Regista.fatto(&"retina_bugia"): da lì non succede più.
func _lampo(forza: float) -> void:
	if not accesa or LutViva.attiva == null or not LutViva.attiva.nome in [&"sala_accesa", &"sala_buio"]:
		return
	var cam := Vista.camera()
	if cam == null or RegiaCamera.giocatore() == null or GameState.is_dying:
		return
	await get_tree().create_timer(0.05, false).timeout
	if forza >= 0.9 and LutViva.attiva.nome == &"sala_accesa" and _puo_restare():
		var id := &"retina_1" if not Regista.visto(&"retina_1") else &"retina_2"
		if Regista.chiedi(&"retina"):
			Regista.fatto(id, 1)
			_retina_t = Regista.tempo
			Lente.retina(1.0)
	await get_tree().create_timer(0.04, false).timeout
	if not is_instance_valid(cam):
		return
	# (chi guardava la cupola la paga tutta, chi guardava per terra meno della metà)
	var su := smoothstep(-0.2, 0.6, -cam.global_basis.z.y)
	Pupilla.ferisci(1.1 * clampf(forza, 0.0, 1.0) * lerpf(0.4, 1.0, su))


func _puo_restare() -> bool:
	return Regista.tempo - _retina_t > 120.0 and not Regista.visto(&"retina_2") and not Regista.visto(&"retina_bugia")


func _togli(delta: float, vicina: float, cam: Camera3D) -> void:
	_vino = move_toward(_vino, vicina, delta * (FREDDO_SALE if vicina > _vino else FREDDO_SCENDE))
	LutViva.lei(smoothstep(0.0, 1.0, _vino))
	var lati := smoothstep(0.45, 1.0, vicina) * LATI_MAX
	_lati = move_toward(_lati, lati, delta * (0.5 if lati > _lati else 0.25))
	Lente.lati(maxf(_lati, 0.0))
	# trattenere il fiato: i lati si perdono, il centro resta (la nitidezza la fa già la Lente)
	if _fiato > 0.0 and accesa:
		Lente.lati(maxf(_lati, _fiato * 0.7))
	# fissare la sua luce costa tutto il resto
	_t_guarda -= delta
	if _t_guarda <= 0.0:
		_t_guarda = 0.2
		_fissa = 0.4 * vicina if vicina > 0.05 and _guarda_la_luce(cam) else 0.0
	Pupilla.fissa(move_toward(Pupilla._fissa, _fissa, delta * 0.3))


func _guarda_la_luce(cam: Camera3D) -> bool:
	return (-cam.global_basis.z).angle_to(cam.global_position.direction_to(_punto)) < deg_to_rad(12.0) and Vista.guarda(_punto, 12.0)


## La direzione di lei sullo schermo. Proprio alle spalle destra e sinistra si scambierebbero a ogni passo: resta l'ultimo lato.
func _uv(cam: Camera3D) -> Vector2:
	var uv := sullo_schermo(_punto, cam)
	var q := cam.global_transform.affine_inverse() * _punto
	if q.z > 0.0 and absf(atan2(q.x, -q.z)) > deg_to_rad(155.0):
		uv.x = 0.5 + absf(uv.x - 0.5) * _lato
	else:
		_lato = 1.0 if uv.x >= 0.5 else -1.0
	return uv


## L'istanza di lei nell'acqua che conta adesso: la più vicina, se c'è.
func _lei_nell_acqua() -> AcquaDiLei:
	var meglio: AcquaDiLei = null
	for n in get_tree().get_nodes_in_group(AcquaDiLei.GRUPPO):
		var a := n as AcquaDiLei
		if a == null or not a.is_inside_tree():
			continue
		if a.fase == AcquaDiLei.Fase.LONTANA and a.vicinanza <= 0.0:
			continue
		if meglio == null or a.vicinanza > meglio.vicinanza:
			meglio = a
	return meglio


func _bagnato(g: Player, delta: float) -> void:
	if not is_instance_valid(_zaino) or g.water_pack != _zaino:
		_zaino = g.water_pack
		if _zaino:
			_zaino.jet_hit.connect(_getto)
	if g.is_sliding:
		_scivolo += delta * BAGNA_SCIVOLO
		while _scivolo >= 1.0:
			_scivolo -= 1.0
			GocceOcchi.bagna(1)


func _getto(_corpo: Object, punto: Vector3, _normale: Vector3) -> void:
	var cam := Vista.camera()
	if cam and Time.get_ticks_msec() - _getto_ms > 2500 and cam.global_position.distance_to(punto) < 1.0:
		_getto_ms = Time.get_ticks_msec()
		GocceOcchi.bagna(BAGNA_GETTO)


## La pupilla passa da RegiaLuce; nelle zone senza una scheda sua la mette Grafica.
func _esposizione() -> void:
	var f := Pupilla.fattore()
	if RegiaLuce.attiva and RegiaLuce.scheda():
		RegiaLuce.imposta_fattore(&"pupilla", f)
		return
	if f > 0.999 and not _esposta:
		return
	_esposta = f <= 0.999
	Grafica.esponi(f)
