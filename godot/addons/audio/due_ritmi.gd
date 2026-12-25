extends RefCounted
## La caccia: due ritmi, il tuo e il suo. Lei corre sulle pareti con le mani bagnate, un colpo ogni 2,6 metri che fa lei; i tuoi
## stivali uno ogni 1,3 che fai tu. Dietro di te senti due passi diversi. Sotto gli 8 metri i suoi scivolano sui tuoi, in
## tre secondi: quando ogni tuo passo ha sotto il suo, non serve voltarsi.
## Lo usa Audio.Statua mentre lei insegue (al posto del tamburo inseguimento_colpo). Indietro: Statua.ritmo_mani = false.

const PASSO_SUO := 2.6
const VICINA := 8.0
const AGGANCIA_IN := 3.0
const COLPO := &"lei_tentacolo"
const LARGO := 1.7

## Quanto i suoi colpi sono già sui tuoi passi (0-1).
var aggancio := 0.0
var colpi := 0
var _strada := 0.0
var _prima := Vector3.INF
var _lato := 1.0
var _ultimo := 0.0
var _t := 0.0


func _colpisci(a, dove: Vector3, verso: Vector3, db: float) -> void:
	var fianco := verso.cross(Vector3.UP).normalized() if verso.length() > 0.01 else Vector3.RIGHT
	_lato = -_lato
	a.suona(COLPO, dove + fianco * _lato * LARGO + Vector3.UP * randf_range(0.6, 2.2), db)
	colpi += 1
	_ultimo = _t


## A ogni fotogramma mentre insegue. [param lei] dove sta, [param tu] dove stai.
func aggiorna(a, delta: float, lei: Vector3, tu: Vector3) -> void:
	_t += delta
	var d := lei.distance_to(tu)
	aggancio = move_toward(aggancio, 1.0 if d < VICINA else 0.0, delta / AGGANCIA_IN)
	if _prima == Vector3.INF:
		_prima = lei
	var mossa := lei - _prima
	_prima = lei
	if mossa.length() > 4.0:      # (rimessa altrove: non è una corsa)
		return
	_strada += mossa.length()
	if _strada >= PASSO_SUO:
		_strada = fmod(_strada, PASSO_SUO)
		if randf() >= aggancio:
			_colpisci(a, lei, mossa, 0.0)


## Un tuo passo: se lei è addosso, il suo ci cade sotto.
func tuo_passo(a, lei: Vector3, verso: Vector3) -> void:
	if aggancio > 0.05 and randf() < aggancio and _t - _ultimo > 0.12:
		_colpisci(a, lei, verso, 1.0)
