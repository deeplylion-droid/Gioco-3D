class_name PassiDiLuce
extends Node
## Passi di luce. Dove lei è passata l'acqua per terra è viva: a ogni passo del giocatore si apre un anello rosa. Se resti
## fermo, a otto metri se ne apre uno piccolo; poi un altro, più vicino; ti girano intorno e si fermano a un metro e mezzo.
## Due piedini, uniti. Non c'è nessuno. Solo cerchi nell'acqua: nessun modello, nessuna animazione.
## Si aggiunge alla zona; [member zona] dice dove l'acqua è viva (nello spazio del genitore). La fila la chiede il regista:
##   passi.vengono()          # una volta; restituisce quanti secondi dura
## Le superfici bagnate la disegnano con passi_di_luce.gdshaderinc. [constant attivi] falso: niente.

signal fermi_accanto(dove: Vector3)

const FORZA_TUA := 2.9
const FORZA_PICCOLA := 2.55
const OGNI := 0.45
const LONTANO := 8.0
const VICINO := 1.5

static var attivi := true

@export var zona := AABB(Vector3(-20, -0.5, -24), Vector3(40, 1.5, 44))
## Il passo del giocatore (m).
@export var falcata := 0.85

var _ultimo := Vector3.INF
var _fila := PackedVector3Array()
var _t := 0.0


func _process(delta: float) -> void:
	var p := GameState.player
	if not attivi or p == null or not is_instance_valid(p) or not p.is_inside_tree():
		return
	if not _fila.is_empty():
		_t -= delta
		if _t <= 0.0:
			_t = OGNI
			_passo(_fila[0], FORZA_PICCOLA)
			var dove := _fila[0]
			_fila.remove_at(0)
			if _fila.is_empty():
				# i due piedini uniti
				_passo(dove + Vector3(0.11, 0, 0.02), FORZA_PICCOLA)
				fermi_accanto.emit(dove)
	var qui := p.global_position
	if not p.is_on_floor() or not viva(qui):
		return
	if _ultimo == Vector3.INF or _ultimo.distance_to(qui) > falcata:
		_ultimo = qui
		_passo(qui, FORZA_TUA)


## Vero se in [param p] (nel mondo) l'acqua per terra è sua.
func viva(p: Vector3) -> bool:
	var padre := get_parent() as Node3D
	return zona.has_point(padre.global_transform.affine_inverse() * p if padre else p)


func _passo(p: Vector3, forza: float) -> void:
	WaterManager.add_drop_ring(p, forza)


## La fila di passi piccoli che viene verso il giocatore, gli gira intorno per tre quarti e si ferma accanto, davanti a lui.
func vengono() -> float:
	var p := GameState.player
	if not attivi or p == null:
		return 0.0
	_fila = giro(p.global_position, -p.global_basis.z)
	_t = 0.0
	return _fila.size() * OGNI


## I punti della fila: da [constant LONTANO] m alle spalle, a spirale, fino a [constant VICINO] m davanti.
static func giro(centro: Vector3, avanti: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	avanti.y = 0.0
	avanti = avanti.normalized() if avanti.length() > 0.01 else Vector3.FORWARD
	var da := atan2(avanti.x, avanti.z) + PI * 1.5
	var a := 0.0
	while a < 1.0:
		var r := lerpf(LONTANO, VICINO, 1.0 - pow(1.0 - a, 2.0))
		var ang := da - a * PI * 1.5
		var lato := 0.06 if out.size() % 2 == 0 else -0.06
		out.append(centro + Vector3(sin(ang), 0, cos(ang)) * (r + lato))
		# passi da bambino, tutti uguali: mezzo metro
		var lungo := sqrt(pow(2.0 * (LONTANO - VICINO) * (1.0 - a), 2.0) + pow(r * PI * 1.5, 2.0))
		a += 0.5 / maxf(lungo, 1.0)
	out.append(centro + avanti * VICINO)
	return out
