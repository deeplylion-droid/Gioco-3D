class_name GuidaMano
extends RefCounted
## Porta una mano da qualche parte e ce la tiene. La meta può essere una trasformazione rispetto alla camera, una
## trasformazione del mondo, un nodo che si muove, o una funzione che restituisce la trasformazione del mondo.

signal arrivata

var corpo: Corpo
var braccio: BraccioMano
var lato := 0
## Vero mentre la mano lavora davanti al giocatore: la lancia si fa da parte.
var occupa_davanti := false
## 0 = si parte, 1 = arrivata.
var quanto := 1.0

var _meta: Callable
var _locale := false
var _da := Transform3D.IDENTITY
var _da_mondo := Transform3D.IDENTITY
var _t := 0.0
var _durata := 0.0
var _a_casa := true
var _posa: StringName = &"riposo"
var _arco := Vector3.ZERO


func libera() -> bool:
	return _a_casa


## Manda la mano in [param dove]: Transform3D, Node3D o Callable -> Transform3D. [param locale]: rispetto alla camera.
func vai(dove: Variant, posa_: StringName = &"tesa", durata := 0.35, locale := false, arco := Vector3(0.0, 0.02, 0.0)) -> void:
	_da = braccio.polso
	_t = 0.0
	_durata = maxf(durata, 0.0)
	quanto = 0.0 if _durata > 0.0 else 1.0
	_locale = locale
	_a_casa = false
	occupa_davanti = lato == Corpo.SINISTRA
	_arco = arco
	if dove is Callable:
		_meta = dove
	elif dove is Node3D:
		# (per numero e non per riferimento: una lambda che tiene un nodo liberato scrive un errore a ogni fotogramma)
		var chi := (dove as Node3D).get_instance_id()
		var ultima: Array[Transform3D] = [(dove as Node3D).global_transform.orthonormalized()]
		_meta = func() -> Transform3D:
			var n := instance_from_id(chi) as Node3D
			if n and n.is_inside_tree():
				ultima[0] = n.global_transform.orthonormalized()
			return ultima[0]
	else:
		var t: Transform3D = dove
		_meta = func() -> Transform3D: return t
	posa(posa_)


## Tiene la mano ma cambia le dita.
func posa(nome: StringName) -> void:
	_posa = nome
	braccio.posa(nome)


func lascia(durata := 0.45) -> void:
	if _a_casa:
		return
	_da = braccio.polso
	_t = 0.0
	quanto = 0.0
	_durata = durata
	_a_casa = true
	occupa_davanti = false
	posa(&"riposo")


func a_casa_subito() -> void:
	_a_casa = true
	_t = 1.0
	_durata = 0.0
	quanto = 1.0
	occupa_davanti = false
	braccio.posa_subito(&"riposo")
	braccio.polso = _casa()


## Lungo il corpo, sotto il bordo dello schermo.
func _casa() -> Transform3D:
	var s := -1.0 if lato == Corpo.SINISTRA else 1.0
	return Transform3D(Corpo.base_mano(Vector3(-0.15 * s, -0.55, -0.80), Vector3(0.85 * s, 0.35, -0.2)), Vector3(0.25 * s, -0.52, -0.20))


func passo(dt: float) -> void:
	var b := Transform3D.IDENTITY
	if _a_casa:
		if lato == Corpo.DESTRA and _tiene_lancia():
			b = _sulla_lancia()
			braccio.posa(&"lancia")
		else:
			b = _casa()
			if _posa != &"riposo" or braccio.dita_meta != PoseMani.posa(&"riposo"):
				posa(&"riposo")
	else:
		b = _meta.call()
		if not _locale:
			b = corpo.global_transform.affine_inverse() * b
	b = b.orthonormalized()
	if _durata > 0.0 and _t < _durata:
		_t += dt
		var k := clampf(_t / _durata, 0.0, 1.0)
		quanto = k
		# parte piano, arriva piano, con un arco
		var s := k * k * k * (k * (k * 6.0 - 15.0) + 10.0)
		b = Transform3D(Basis(_da.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), s)),
				_da.origin.lerp(b.origin, s) + _arco * sin(PI * s))
		if _t >= _durata:
			quanto = 1.0
			arrivata.emit()
	# il fiato e la paura muovono le mani libere, non quelle appoggiate
	if _a_casa or _locale:
		if not (lato == Corpo.DESTRA and _tiene_lancia()):
			b.origin.y += corpo.fiato() * 0.004
			var trema := corpo.tremore()
			if trema > 0.01:
				var t := Time.get_ticks_msec() * 0.001
				b.origin += Vector3(sin(t * 57.0 + lato), sin(t * 63.0), cos(t * 51.0)) * (0.0036 if lato == Corpo.SINISTRA else 0.002) * trema
	braccio.polso = b


func _tiene_lancia() -> bool:
	return corpo.pack != null and corpo.pack.equipped and corpo.pack.view_model.visible and corpo.stato_lancia != Corpo.Lancia.APPESA


func _sulla_lancia() -> Transform3D:
	# (la lancia è figlia della stessa camera: si legge la sua trasformazione locale, già spostata da Corpo)
	return corpo.pack.view_model.transform * PoseMani.base_oggetto(&"lancia")
