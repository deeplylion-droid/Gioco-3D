class_name InvitoSguardo
extends Area3D
## Un invito a guardare, mai un ordine: la camera resta del giocatore. Se entra qui e per un attimo non sta girando lo
## sguardo, la testa va piano verso il punto (al più [constant SVELTA] gradi al secondo, come quando ci si volta a un rumore) e il
## campo si stringe di poco. Appena tocca il mouse o la levetta smette, per sempre: chi guarda altrove ha ragione lui.
##
##   add_child(InvitoSguardo.crea(&"show_entrata", AABB(Vector3(-2, 0, -2), Vector3(4, 3, 4)), bersaglio))
##   ... .campo = -4.0        quanto si stringe il campo (0: niente)
##   ... .aspetta = func(): return lei.visible         non prima che ci sia qualcosa da vedere
##   ... .accettato / .rifiutato                        i segnali, per far partire la scena quando sta guardando davvero
##
## Una volta per partita (Regista.visto). Vale entro [constant CONO] gradi da dove guarda: oltre sarebbe uno strattone.
## Con «Movimento della testa» a zero o l'oscillazione spenta non muove niente, ma i segnali arrivano lo stesso.

signal accettato
signal rifiutato

const SVELTA := 16.0
const CONO := 75.0
## Lo sguardo fermo da tanto (s) prima di cominciare, e quanto può durare in tutto.
const QUIETE := 0.45
const DURATA := 4.0
## A tanto dal punto (gradi) lo sta guardando.
const ARRIVATO := 5.0

var id: StringName
var bersaglio: Node3D
## Un punto fisso (nel mondo), se non c'è il bersaglio.
var punto := Vector3.ZERO
var campo := -3.0
var aspetta: Callable

var _g: Player
var _sguardo := Vector2.INF
var _fermo := 0.0
var _t := 0.0
var _vel := 0.0
var _muove := false


static func crea(nome: StringName, scatola: AABB, verso: Node3D = null, punto_fisso := Vector3.ZERO) -> InvitoSguardo:
	var i := InvitoSguardo.new()
	i.name = "Invito_" + String(nome)
	i.id = nome
	i.bersaglio = verso
	i.punto = punto_fisso
	i.position = scatola.get_center()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = scatola.size
	cs.shape = b
	i.add_child(cs)
	return i


func _init() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	monitorable = false
	# (prima del giocatore: la sua testa usa lo sguardo deciso qui, senza un fotogramma di ritardo)
	process_priority = -10


func _ready() -> void:
	set_process(false)
	body_entered.connect(func(c: Node3D):
		if c is Player and not Regista.visto(id):
			_g = c
			set_process(true))
	body_exited.connect(func(c: Node3D):
		if c == _g and not _muove:
			set_process(false))


func _exit_tree() -> void:
	RegiaCamera.campo(&"invito", 0.0, 0.5)


func _process(delta: float) -> void:
	if not is_instance_valid(_g) or GameState.is_dying:
		_finito(false)
		return
	if not _g.input_enabled or RegiaCamera.occupata() or (aspetta.is_valid() and not aspetta.call()):
		_sguardo = Vector2.INF
		return
	var ora := Vector2(_g.yaw, _g.pitch)
	# chi muove lo sguardo ha ragione lui: prima di cominciare si aspetta, dopo si smette
	if _sguardo == Vector2.INF or absf(wrapf(ora.x - _sguardo.x, -PI, PI)) + absf(ora.y - _sguardo.y) > 0.0006:
		if _muove:
			_finito(false)
			return
		_fermo = 0.0
	_sguardo = ora
	_fermo += delta
	var dove := bersaglio.global_position if is_instance_valid(bersaglio) else punto
	var d := dove - _g.get_eye_position()
	var vuole := Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	var manca := Vector2(wrapf(vuole.x - ora.x, -PI, PI), vuole.y - ora.y)
	var gradi := rad_to_deg(manca.length())
	if gradi < ARRIVATO:
		_finito(true)
		return
	if gradi > CONO or _fermo < QUIETE:
		return
	if not _g.head_bob_enabled or float(Grafica.valore("movimento_testa")) <= 0.0:
		return
	if not _muove:
		_muove = true
		RegiaCamera.campo(&"invito", campo, 1.6)
	_t += delta
	if _t > DURATA:
		_finito(false)
		return
	# parte piano, arriva piano
	_vel = minf(minf(_vel + 20.0 * delta, SVELTA), maxf(gradi * 1.6, 2.0))
	_g.set_look(ora.x + manca.normalized().x * deg_to_rad(_vel) * delta, ora.y + manca.normalized().y * deg_to_rad(_vel) * delta)
	_sguardo = Vector2(_g.yaw, _g.pitch)


func _finito(si: bool) -> void:
	set_process(false)
	_muove = false
	RegiaCamera.campo(&"invito", 0.0, 1.8)
	Regista.fatto(id, 0)
	if si:
		accettato.emit()
	else:
		rifiutato.emit()
	queue_free()
