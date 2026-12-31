class_name Appeso
extends RefCounted
## Una cosa appesa alla nave: un pendolo smorzato che cerca la verticale vera. Lo crea [method Nave.appendi]; il ciclo
## è uno solo, dentro Nave. Una lampada corta segue subito; la catena della torre (28 m) arriva in ritardo, e di più.

const G := 9.81
## Sotto questi angoli visivi (rad) uno spostamento non si vede: un terzo di pixel a 1080p per la cosa, un pixel per la luce che getta sui
## muri. La cosa resta dov'è finché non li passa: spostarla ogni volta di un decimo di millimetro costava le ombre di tutte le lampade vicine.
const INVISIBILE := 0.00033
const INVISIBILE_LUCE := 0.001

## Quanto pende rispetto al vero (1: a piombo davvero). Le cose lunghe più di 6 m partono da 1.
var guadagno := 2.5
var smorza := 0.22
var limite := deg_to_rad(9.0)
var lungo := 1.0
## Se non è zero oscilla solo attorno a questo asse del mondo (un'anta, un cartello su due catene).
var asse := Vector3.ZERO
## L'inclinazione adesso (rad): x verso +X, y verso +Z.
var pende := Vector2.ZERO
var velocita := Vector2.ZERO

var _messo := Vector2.INF           # l'inclinazione che ha adesso il nodo
var _braccio := 1.0                 # dal perno al punto più lontano della cosa (m)
var _getto := 0.0                   # fin dove arriva, all'incirca, la luce che porta (m)
var _nodo: WeakRef
var _perno_loc := Vector3.ZERO      # nello spazio del genitore
var _base := Transform3D.IDENTITY   # com'era (locale)
var _dove := Vector3.ZERO
var _come: StringName = &""
var _come_t := 0.0


func _init(nodo: Node3D, perno: Vector3, quanto_lungo: float, limite_gradi: float) -> void:
	_nodo = weakref(nodo)
	_base = nodo.transform
	_dove = perno
	_perno_loc = _genitore(nodo).affine_inverse() * perno
	lungo = maxf(quanto_lungo, 0.1)
	limite = deg_to_rad(limite_gradi)
	if lungo > 6.0:
		guadagno = 1.0
	for l in nodo.find_children("*", "Light3D", true, false) + ([nodo] if nodo is Light3D else []):
		(l as Light3D).light_bake_mode = Light3D.BAKE_DISABLED
		_getto = maxf(_getto, (l as Light3D).get_param(Light3D.PARAM_RANGE) * 0.6)
	_braccio = lungo
	for g in nodo.find_children("*", "GeometryInstance3D", true, false) + ([nodo] if nodo is GeometryInstance3D else []):
		if (g as Node3D).is_inside_tree():
			var b: AABB = (g as Node3D).global_transform * (g as GeometryInstance3D).get_aabb()
			_braccio = maxf(_braccio, (b.get_center() - perno).length() + b.size.length() * 0.5)


func vivo() -> bool:
	var n: Variant = _nodo.get_ref()
	return n != null and not (n as Node).is_queued_for_deletion()


func nodo() -> Node3D:
	return _nodo.get_ref()


## Il perno, nel mondo.
func dove() -> Vector3:
	return _dove


func vicino(p: Vector3, raggio: float) -> bool:
	var n: Node3D = _nodo.get_ref()
	return n != null and n.is_visible_in_tree() and _dove.distance_to(p) < raggio + lungo


func sfasa(come: StringName, secondi: float) -> void:
	_come = come
	_come_t = secondi


## Rimette il nodo com'era.
func rimetti() -> void:
	var n: Node3D = _nodo.get_ref()
	if n:
		n.transform = _base


func _genitore(n: Node3D) -> Transform3D:
	var g := n.get_parent_node_3d()
	return g.global_transform if g and g.is_inside_tree() else Transform3D.IDENTITY


func _meta(nave: Node) -> Vector2:
	var giu: Vector3 = nave.giu
	var m := Vector2(atan2(giu.x, -giu.y), atan2(giu.z, -giu.y)) * guadagno
	match _come:
		&"ferma":
			m = Vector2.ZERO
		&"contro":
			m = -m
		&"doppio":
			m.x = deg_to_rad(nave.ampiezza(nave.forza)) * nave.angolo(nave.tempo * 2.0) * guadagno * 1.4
		&"verso":
			var v: Vector3 = nave.attrazione() - _dove
			m = Vector2(v.x, v.z).normalized() * limite * 0.8
	return m


## [param quiete] da 0 a 1: a 1 è a piombo e fermo (resta solo una spinta).
func muovi(nave: Node, dt: float, quiete := 0.0) -> void:
	if _come_t > 0.0:
		_come_t -= dt
		if _come_t <= 0.0:
			_come = &""
	var n: Node3D = _nodo.get_ref()
	if n == null or dt <= 0.0:
		return
	var w := sqrt(G / lungo)
	var z := 0.9 if _come == &"ferma" else smorza
	var meta := _meta(nave)
	var passi := clampi(ceili(dt * w * 4.0), 1, 8)
	var h := minf(dt, 0.1) / passi
	for i in passi:
		velocita += ((meta - pende) * w * w - velocita * 2.0 * z * w) * h
		pende += velocita * h
	if quiete > 0.0:
		pende = pende.lerp(meta, quiete * quiete)
		velocita *= 1.0 - quiete
	if pende.length() > limite:
		pende = pende.normalized() * limite
		velocita *= 0.5
	var quanto := pende.distance_to(_messo)
	var lontano := maxf(_dove.distance_to(nave.occhi) - _braccio, 0.3)
	if quanto * _braccio > INVISIBILE * lontano or quanto * _getto > INVISIBILE_LUCE * lontano:
		_metti(n)


## Subito nella posa di equilibrio (nave ferma).
func assesta(nave: Node) -> void:
	velocita = Vector2.ZERO
	pende = _meta(nave).limit_length(limite)
	var n: Node3D = _nodo.get_ref()
	if n:
		_metti(n)


func _metti(n: Node3D) -> void:
	_messo = pende
	var verso := Vector3(tan(pende.x), -1.0, tan(pende.y)).normalized()
	var q := Quaternion(Vector3.DOWN, verso)
	if asse != Vector3.ZERO:
		var a := asse.normalized()
		var piano := verso - a * verso.dot(a)
		q = Quaternion(a, Vector3.DOWN.signed_angle_to(piano, a))
	var g := _genitore(n)
	_dove = g * _perno_loc
	# la rotazione è nel mondo: nello spazio del genitore
	var b := g.basis.orthonormalized()
	var loc := Transform3D(b.inverse() * Basis(q) * b, Vector3.ZERO)
	n.transform = Transform3D(Basis.IDENTITY, _perno_loc) * loc * Transform3D(Basis.IDENTITY, -_perno_loc) * _base
