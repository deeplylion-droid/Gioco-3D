extends Node
## Ombre più vere (scelta dall'autore il 30 dicembre fra gli effetti da vedere): nette dove l'oggetto tocca, morbide lontano, come
## con una lampadina vera. La prendono le quattro lampade con l'ombra che contano di più nella vista, solo ad alto e ultra; non si
## accende e non si sposta niente, e nessuna lampada in più fa ombra. La crea RegiaLuce.

## L'interruttore: falso finché l'autore non l'ha vista.
static var accesa := false

const QUANTE := 4
const OGNI := 0.4
const LONTANO := 14.0
## La grandezza della lampadina (m).
const TONDA := 0.07
const FARO := 0.06
## Da netta a morbida, in metri al secondo.
const PIANO := 0.15

var _mie := {}       # luce (instance id) -> [luce, la grandezza che aveva, quella che vuole]
var _t := 0.0


func _process(delta: float) -> void:
	if not accesa and _mie.is_empty():
		return
	_t -= delta
	if _t <= 0.0:
		_t = OGNI
		_scegli()
	for id: int in _mie.keys():
		var m: Array = _mie[id]
		if not is_instance_valid(m[0]):
			_mie.erase(id)
			continue
		var l: Light3D = m[0]
		l.light_size = move_toward(l.light_size, m[2], delta * PIANO)
		if is_equal_approx(l.light_size, m[1]) and is_equal_approx(m[1], m[2]):
			_mie.erase(id)


func _scegli() -> void:
	for m: Array in _mie.values():
		m[2] = m[1]
	var cam := get_viewport().get_camera_3d()
	if not accesa or cam == null or int(Grafica.valore("ombre")) < 3:
		return
	var da := cam.global_position
	var avanti := -cam.global_basis.z
	var voti: Array = []
	for l in LuciBianche.luci():
		if not is_instance_valid(l) or l is DirectionalLight3D or not l.shadow_enabled or not l.is_visible_in_tree() or l.light_energy < 0.15:
			continue
		var d := l.global_position.distance_to(da)
		if d > minf(LONTANO, l.get_param(Light3D.PARAM_RANGE) + 6.0):
			continue
		var davanti := clampf((l.global_position - da).normalized().dot(avanti) + 0.6, 0.3, 1.0)
		voti.append([l.light_energy * davanti / (1.0 + d), l])
	voti.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for v: Array in voti.slice(0, QUANTE):
		var l: Light3D = v[1]
		var id := l.get_instance_id()
		var vuole := FARO if l is SpotLight3D else TONDA
		var prima: float = _mie[id][1] if _mie.has(id) else l.light_size
		if prima < vuole:      # (chi l'ha già più grande resta com'è)
			_mie[id] = [l, prima, vuole]
