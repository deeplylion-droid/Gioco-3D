extends Node
## Dentro uno scarico: il vento che cresce con la velocità e i giunti sotto la schiena. Audio.corsa.va(velocità) a ogni
## fotogramma finché si scivola; quando nessuno lo chiama più muore da solo. Niente musica: il ritmo lo fanno i giunti.

const GIUNTO := 2.4
## Sopra questi metri al secondo il giunto è un colpo secco, sotto un tonfo.
const SVELTO := 8.0
const PIENO := 16.0

var _audio: Node
var _vento: AudioLoop
var _v := 0.0
var _chiamato := 0.0
var _strada := 0.0
## Quanti giunti sono passati (per i test).
var giunti := 0


func prepara(audio: Node) -> void:
	_audio = audio


func va(velocita: float) -> void:
	_v = maxf(velocita, 0.0)
	_chiamato = 0.2


func aggiorna(delta: float) -> void:
	_chiamato -= delta
	if _chiamato <= 0.0:
		_v = 0.0
		if _vento:
			_vento.volume = 0.0
		return
	if _vento == null:
		_vento = _audio.crea_loop_2d(&"tubo_vento_loop", self, 4.0)
		if _vento == null:
			return
		_vento.rapidita_volume = 5.0
	var k := clampf(_v / PIENO, 0.0, 1.2)
	_vento.volume = pow(k, 1.5)
	_vento.tono = lerpf(0.7, 1.45, k)
	_strada += _v * delta
	if _strada >= GIUNTO:
		_strada = fmod(_strada, GIUNTO)
		giunti += 1
		_audio.suona(&"giunto_veloce" if _v >= SVELTO else &"giunto_tubo", null, lerpf(-6.0, 0.0, minf(k, 1.0)))
