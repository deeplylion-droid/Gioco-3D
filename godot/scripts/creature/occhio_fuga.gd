class_name OcchioFuga
extends RefCounted
## Come scappi, visto da lei (jilly-mente, 8): quattro numeri, e la prossima mossa del tunnel. Non tocca niente: la logica
## del tunnel la riempie e le chiede. Sta in Lei.fuga.
##   a ogni passo:   Lei.fuga.passo(delta, gradi, metri)   gradi fra la tua corsa e il tuo sguardo (0 avanti, 180 verso di lei)
##   lei tace:       Lei.fuga.silenzio()
##   spari:          Lei.fuga.getto(colpita)               (una volta per getto; colpita: in faccia)
##   e adesso:       Lei.mossa_tunnel()                    &"carica", &"sotto", &"doppia", &"veglia"
## carica: quella di sempre (8 m, 2,5 s). sotto: non ti volti mai, la luce ti passa sotto e ti aspetta avanti. doppia:
## spari al primo silenzio, il primo è finto. veglia: stai lontano, si ferma e ti guarda finché non rallenti.

const MOSSE: Array[StringName] = [&"carica", &"sotto", &"doppia", &"veglia"]
## Prima di questi secondi di fuga non ha ancora capito niente: carica.
const CAPISCE_DOPO := 10.0
const VOLTATO := 100.0

## Se non è vuota, sempre questa (prove, e i test del tunnel che contano sulla carica).
var mossa_fissa: StringName = &""
var ultima: StringName = &""

var _t := 0.0
var _voltato := 0.0
var _distanza := 0.0
var _silenzio := -1.0
var _ritardo := 2.0
var _a_vuoto := 0
var _getti := 0
var _usate := {}


func azzera() -> void:
	_t = 0.0
	_voltato = 0.0
	_distanza = 0.0
	_silenzio = -1.0
	_ritardo = 2.0
	_a_vuoto = 0
	_getti = 0
	_usate.clear()
	ultima = &""


func passo(dt: float, gradi: float, metri: float) -> void:
	_t += dt
	# (gli ultimi venti secondi pesano più dei primi: se cambi modo, se ne accorge)
	var k := 1.0 - exp(-dt / minf(maxf(_t, 1.0), 20.0))
	_voltato = lerpf(_voltato, 1.0 if absf(gradi) > VOLTATO else 0.0, k)
	_distanza = lerpf(_distanza, metri, k)
	if _silenzio >= 0.0:
		_silenzio += dt


func silenzio() -> void:
	_silenzio = 0.0


func getto(colpita: bool) -> void:
	_getti += 1
	if not colpita:
		_a_vuoto += 1
	if _silenzio >= 0.0:
		_ritardo = lerpf(_ritardo, _silenzio, 0.6)
		_silenzio = -1.0


## Quanto ti si addice ogni mossa (0-1).
func punti() -> Dictionary:
	if _t < CAPISCE_DOPO:
		return {&"carica": 1.0, &"sotto": 0.0, &"doppia": 0.0, &"veglia": 0.0}
	var vuoto := float(_a_vuoto) / _getti if _getti > 0 else 0.0
	return {
		&"carica": 0.45,
		&"sotto": clampf(1.0 - _voltato / 0.12, 0.0, 1.0),
		&"doppia": clampf((1.3 - _ritardo) / 0.8, 0.0, 1.0) * 0.9 + 0.1 * vuoto if _getti > 0 else 0.0,
		&"veglia": clampf((_distanza - 11.0) / 5.0, 0.0, 1.0) * 0.8,
	}


## La prossima, mai uguale a quella di prima (dopo i primi secondi).
func scegli() -> StringName:
	if mossa_fissa != &"":
		return mossa_fissa
	var p := punti()
	var meglio: StringName = &"carica"
	var m := -INF
	for k in MOSSE:
		if k == ultima and _t >= CAPISCE_DOPO:
			continue
		# (a pari merito quella che hai visto meno)
		var quanto: float = p[k] - 0.02 * int(_usate.get(k, 0))
		if quanto > m:
			m = quanto
			meglio = k
	ultima = meglio
	_usate[meglio] = int(_usate.get(meglio, 0)) + 1
	return meglio
