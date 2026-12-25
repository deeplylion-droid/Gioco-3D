extends Node3D
## La cassetta degli uccelli delle rapide: gira da trent'anni e rallenta col sole. All'inizio sono pappagalli, alla fine sono uomini
## che si lamentano. Quando il sole cade si ferma a metà di una parola. Il nodo sta dov'è l'altoparlante.
##
##   var nastro := Audio.NastroUccelli.new()
##   altoparlante.add_child(nastro)
##   nastro.ora(sole.ora())        # a ogni scatto del sole (o a ogni fotogramma): 0 giorno, 1 tramonto
##   nastro.cade()                 # alla catena
##   nastro.tamburi()              # nel nero: si riaccende da solo, coi tamburi; nastro.cade() ferma anche questi

const GIORNO := 1.0
const TRAMONTO := 0.62
## In quanti secondi il nastro si pianta.
const MUORE := 0.35

var _p: AudioStreamPlayer3D
var _meta := GIORNO
var _tono := GIORNO
var _muore := -1.0
var _acceso := false


func _ready() -> void:
	_metti(&"nastro_uccelli_loop")


func ora(o: float) -> void:
	_meta = lerpf(GIORNO, TRAMONTO, clampf(o, 0.0, 1.0))


func cade() -> void:
	if _acceso and _muore < 0.0:
		_muore = 0.0


func tamburi() -> void:
	_metti(&"tamburi_nastro_loop")
	_meta = GIORNO
	_tono = 0.5            # (il motorino che riprende giri)


func gira() -> bool:
	return _acceso and _muore < 0.0


func _metti(nome: StringName) -> void:
	_muore = -1.0
	_acceso = true
	if _p == null:
		_p = AudioStreamPlayer3D.new()
		_p.unit_size = 5.0
		_p.max_distance = 45.0
		add_child(_p)
	_p.stream = Audio.stream_di(nome)
	_p.bus = Audio.bus_di(nome, &"Effetti")
	_p.volume_db = 0.0
	Audio._avvia(_p)


func _process(delta: float) -> void:
	if not _acceso:
		return
	if _muore >= 0.0:
		_muore += delta / MUORE
		if _muore >= 1.0:
			_acceso = false
			_p.stop()
			return
		_p.pitch_scale = maxf(_tono * (1.0 - _muore), 0.05)
		_p.volume_db = -14.0 * _muore * _muore
		return
	# (uno strappo, non una scala: il motorino segue lo scatto del sole in mezzo secondo)
	_tono = lerpf(_tono, _meta, 1.0 - exp(-delta * 5.0))
	_p.pitch_scale = _tono
