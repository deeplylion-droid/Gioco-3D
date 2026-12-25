class_name MenuLuce
extends RefCounted
## La luce rosa che cerca, sotto il pelo dell'acqua: va dove sta il puntatore o la voce scelta, con un secondo di
## ritardo; se nessuno si muove torna a girare dietro la bambola, e quando l'acqua la tocca ci entra. Uno strattone del
## mouse la fa scattare contro il vetro. Solo numeri: la posizione la legge MenuScena.

## La luce ha sbattuto contro il vetro, da sotto.
signal tonfo

const SOTTO := 0.7
const VELOCITA := 1.1
const SCATTO := 6.0
const STRATTONE := 2500.0
## Secondi per cui segue il puntatore dopo un movimento, e la voce dopo un cambio.
const MEMORIA := 3.5
## Una reazione ogni tanto, non sempre.
const PAUSA_TONFO := 45.0

## Capitolo finito: resta lontana, in fondo, e non cerca nessuno.
var lontana := false
var posizione := Vector3(-0.35, 1.25, -0.9)
var _interesse := 0.0
var _meta := Vector3.ZERO
var _scatta := 0.0
var _riposo := 0.0
var _t := 0.0


## C'è qualcosa da cercare lì (un punto del mondo, la quota la decide lei).
func cerca(punto: Vector3) -> void:
	_meta = punto
	_interesse = MEMORIA


## Il puntatore si è mosso a [param velocita] pixel al secondo.
func strattone(velocita: float, al_vetro: Vector3) -> bool:
	if velocita < STRATTONE or _riposo > 0.0:
		return false
	_riposo = PAUSA_TONFO
	_scatta = 0.6
	_meta = al_vetro
	_interesse = MEMORIA
	return true


## Di corsa verso un punto, senza aspettare niente (il vetro che si rompe).
func scatta_a(punto: Vector3) -> void:
	_scatta = 0.6
	_meta = punto
	_interesse = MEMORIA


func avanza(dt: float, pelo: float, fase: MenuRegia.Fase) -> void:
	_t += dt
	_interesse = maxf(_interesse - dt, 0.0)
	_riposo = maxf(_riposo - dt, 0.0)
	var meta: Vector3
	var vel := VELOCITA
	if lontana:
		meta = Vector3(-2.6 + 1.2 * sin(_t * 0.09), 0.75, -5.6)
		if _t < 0.1:
			posizione = meta
	elif fase in [MenuRegia.Fase.TOCCA, MenuRegia.Fase.POSSEDUTA, MenuRegia.Fase.GUARDA]:
		meta = Vector3(0.0, pelo - 0.45, 0.15)      # dentro di lei
	elif _interesse > 0.0:
		meta = _meta
		meta.y = pelo - SOTTO
	else:
		# gira piano dietro il piedistallo, in controluce
		meta = Vector3(-0.35 + 1.3 * sin(_t * 0.23), pelo - 0.8 + 0.12 * sin(_t * 0.41), -0.9 + 0.35 * cos(_t * 0.19))
	if _scatta > 0.0:
		vel = SCATTO
		var prima := _scatta
		_scatta -= dt
		if posizione.distance_to(meta) < 0.15 or (prima > 0.0 and _scatta <= 0.0):
			_scatta = 0.0
			tonfo.emit()
	# rallenta arrivando: nuota, non scivola su un binario
	var d := meta - posizione
	var passo := minf(vel, d.length() * (8.0 if vel > VELOCITA else 1.3)) * dt
	if d.length() > 0.001:
		posizione += d.normalized() * minf(passo, d.length())
