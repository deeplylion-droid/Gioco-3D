extends Node
## «Canta dal primo secondo». Sotto la pioggia, dal menu alla fine, lei canticchia a bocca chiusa, e nessuno la può sentire:
## ogni istante del suo canto sta sotto la soglia di quello che la pioggia copre (lo calcola e lo controlla in CI
## assets_src/audio/genera_nascosta.py). Pioggia e canto sono un suono solo, in passo al campione. Figlio di Audio (Audio.nascosta).
##
## La rivelazione: quando il mare trattiene il fiato (Nave.trattieni) la pioggia muore in quattro decimi, passa un secondo di
## niente, e sotto c'è la voce, a metà di una frase. Non comincia: continua. Al posto della settima il mare ricade.
##
## Per il menu: Audio.nascosta.pioggia(-12.0, 3.0) abbassa la pioggia e non il canto, che affiora; pioggia(0.0, 2.0) la rimette.
## Indietro: attiva = false (la traccia a -80 dB).

const TABELLA := "res://addons/audio/nascosta.json"
const PIOGGIA := &"pioggia_cupola_loop"
const CANTO := &"canto_nascosto_loop"
## Il margine cresce col capitolo: nel menu è 3 dB sotto la soglia, in sala alla soglia, nella sala al buio 3 dB sopra (il 2%
## del tempo: qualcuno giurerà di averla sentita).
const MARGINE := {&"menu": -3.0, &"sala": 0.0, &"buio": 3.0}
const SPEGNE := 0.4
const NIENTE := 1.0
## Quanto sale mentre canta da sola (dB), e in quanto.
const DA := -9.0
const A := 0.0

signal rivelata

var attiva := true:
	set(v):
		attiva = v
		_metti()
var dati := {}
var margine := 0.0
var _audio: Node
var _due: AudioStreamSynchronized
var _pioggia_db := 0.0
var _pioggia_meta := 0.0
var _pioggia_passo := 60.0
var _voce: AudioStreamPlayer
var _dura := 0.0
var _t := -1.0


func prepara(audio: Node) -> void:
	_audio = audio
	dati = JSON.parse_string(FileAccess.get_file_as_string(TABELLA))
	var nave := get_node_or_null(^"/root/Nave")
	if nave:
		nave.connect(&"fiato_mare", _su_fiato)


## La pioggia col canto sotto, al posto della pioggia.
func pioggia_e_canto(pioggia: AudioStream, canto: AudioStream) -> AudioStream:
	if pioggia == null or canto == null:
		return pioggia
	_due = AudioStreamSynchronized.new()
	_due.stream_count = 2
	_due.set_sync_stream(0, pioggia)
	_due.set_sync_stream(1, canto)
	_metti()
	return _due


## La pioggia sola va a [param db] in [param secondi]: il canto resta dov'è.
func pioggia(db: float, secondi := 1.0) -> void:
	_pioggia_meta = db
	_pioggia_passo = absf(db - _pioggia_db) / maxf(secondi, 0.01)


## La pioggia tace e lei è scoperta, adesso.
func scoperta() -> bool:
	return _t >= 0.0


func _metti() -> void:
	if _due:
		# quando la pioggia si abbassa davvero lei affiora: finché la copre, mai un decibel in più
		var affiora := clampf(-(_pioggia_db + 6.0) * 1.5, 0.0, 16.0) if not scoperta() else 0.0
		_due.set_sync_stream_volume(0, _pioggia_db)
		_due.set_sync_stream_volume(1, float(dati["sotto_db"]) + margine + affiora if attiva else -80.0)


func aggiorna(delta: float) -> void:
	var st: StringName = _audio.stanze.nome
	var gs := get_node_or_null(^"/root/GameState")
	var buio: bool = st == &"sala" and gs != null and int(gs.get(&"luci")) == 2         # GameState.Luci.BLACKOUT
	var m: float = MARGINE[&"menu"] if st == &"menu" else (MARGINE[&"buio"] if buio else MARGINE[&"sala"])
	if m != margine or _pioggia_db != _pioggia_meta:
		margine = m
		_pioggia_db = move_toward(_pioggia_db, _pioggia_meta, _pioggia_passo * delta)
		_metti()
	if _t >= 0.0:
		_t += delta
		if _voce and _t > NIENTE:
			var u := clampf((_t - NIENTE) / 0.25, 0.0, 1.0)
			var s := clampf((_t - NIENTE) / maxf(_dura - NIENTE, 0.1), 0.0, 1.0)
			_voce.volume_db = linear_to_db(maxf(u, 0.0001)) + lerpf(DA, A, s)


func _su_fiato(trattenuto: bool) -> void:
	if not attiva or _audio.stanze.cielo < 0.5:
		return
	if trattenuto:
		rivela(float(get_node(^"/root/Nave").get(&"_fiato_t")))
	else:
		ricade()


## La pioggia tace per [param secondi], e resta lei. Con 4,6 s la voce si scopre a metà della seconda nota e il mare ricade
## esattamente al posto della settima.
func rivela(secondi: float) -> void:
	_dura = secondi
	_t = 0.0
	pioggia(-80.0, SPEGNE)
	_audio.missaggio.silenzio(secondi, -80.0, [&"Lei"], SPEGNE)
	# la frase in cui la settima cade alla fine: di quelle in cui lei non ci prova
	var f: Dictionary = dati["frasi"].filter(func(x: Dictionary) -> bool: return not x["ci_prova"])[-1]
	if _voce == null:
		_voce = AudioStreamPlayer.new()
		_voce.name = "Rivelata"
		add_child(_voce)
	_voce.stream = _audio.stream_di(CANTO)
	_voce.bus = &"Lei"
	_voce.volume_db = -80.0
	_audio._avvia(_voce)
	if _voce.playing:
		_voce.seek(maxf(float(f["settima"]) - secondi, 0.0))
	rivelata.emit()


## Il mare ricade tutto insieme e la copre.
func ricade() -> void:
	if _t < 0.0:
		return
	_t = -1.0
	pioggia(0.0, 0.12)
	_audio.missaggio.rompi(true)
	_audio.suona(&"mare_ricade")
	if _voce:
		_audio.dissolvi(_voce, 0.15)
