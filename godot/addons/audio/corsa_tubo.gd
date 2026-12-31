extends Node
## Dentro uno scarico: il vento che cresce con la velocità e i giunti sotto la schiena. Lo sveglia il giocatore quando sale sul
## binario (Player.sali_sul_binario), e da lì legge da sé la velocità; fuori dal tubo muore da solo e torna a dormire.
## Audio.corsa.modo(&"vetro") nell'anello sul mare: tace tutto, resta la pioggia sul vetro sentita da dentro. &"vuoto": non resta
## niente (gli ultimi metri, le braccia). &"tubo": come prima. Fuori dal tubo torna da solo a &"tubo". Niente musica: il ritmo lo fanno i giunti.

const GIUNTO := 2.4
## Sopra questi metri al secondo il giunto è un colpo secco, sotto un tonfo.
const SVELTO := 8.0
const PIENO := 16.0

var _audio: Node
var _vento: AudioLoop
var _v := 0.0
var _chiamato := 0.0
var _strada := 0.0
var _modo := &"tubo"
var _pioggia: AudioLoop
## Quanti giunti sono passati (per i test).
var giunti := 0


func prepara(audio: Node) -> void:
	_audio = audio
	set_process(false)


func sveglia() -> void:
	set_process(true)


func _process(delta: float) -> void:
	aggiorna(delta)
	if _chiamato <= -2.0:
		set_process(false)


func va(velocita: float) -> void:
	_v = maxf(velocita, 0.0)
	_chiamato = 0.2
	set_process(true)


func modo(m: StringName) -> void:
	if m == _modo:
		return
	sveglia()
	if _modo != &"tubo":
		_audio.quadro(&"vetro_mare", 0.6, false)
	_modo = m
	if m != &"tubo":
		_audio.quadro(&"vetro_mare", 0.4)
	if m == &"vetro" and _pioggia == null:
		_pioggia = _audio.crea_loop_2d(&"pioggia_vetro_loop", self, -6.0, &"Interfaccia")      # (il bus che nessun quadro abbassa)
		if _pioggia:
			_pioggia.rapidita_volume = 4.0
	if _pioggia:
		_pioggia.volume = 1.0 if m == &"vetro" else 0.0


func aggiorna(delta: float) -> void:
	var g: Node = GameState.player
	if is_instance_valid(g) and g.get(&"binario") != null:
		va(float(g.get(&"binario").get(&"v")))
	_chiamato -= delta
	if _chiamato <= 0.0:
		_v = 0.0
		if _modo != &"tubo":
			modo(&"tubo")
		if _vento:
			_vento.volume = 0.0
		return
	if _vento == null:
		_vento = _audio.crea_loop_2d(&"tubo_vento_loop", self, 4.0)
		if _vento == null:
			return
		_vento.rapidita_volume = 5.0
	var k := clampf(_v / PIENO, 0.0, 1.2)
	_vento.volume = pow(k, 1.5) if _modo == &"tubo" else 0.0
	_vento.tono = lerpf(0.7, 1.45, k)
	_strada += _v * delta
	if _strada >= GIUNTO:
		_strada = fmod(_strada, GIUNTO)
		giunti += 1
		if _modo != &"tubo":
			return
		_audio.suona(&"giunto_veloce" if _v >= SVELTO else &"giunto_tubo", null, lerpf(-6.0, 0.0, minf(k, 1.0)))
