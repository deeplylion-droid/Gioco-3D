extends Node
## La nave geme con un respiro solo, sul rollio di Nave. Figlio dell'autoload Audio (Audio.respiro).
##
## Pende: la lamiera si tira, un lamento che sale di tono per 2,2 secondi. Al fine corsa uno schiocco. Poi si muove quello che
## è appeso. Un gemito ogni 14-30 s, sempre da un osso: uno di dodici punti fissi della stanza, presi su una parete, un
## soffitto o una porta veri, mai nel vuoto. trattieni(n): per n volte la nave si tira e lo schiocco non arriva.
##
## Sostituisce i rumori a caso della 0.6.1. Indietro: attivo = false (e tornano loro).

const ANTICIPO := 2.2
const OSSA := 12
const PAUSA := Vector2(14.0, 30.0)
## Il fine corsa deve valere la pena: sotto, la nave si muove e tace.
const CORSA_MIN := 0.3

## Un gemito è partito, da quel punto: chi vuole far cadere polvere o oscillare qualcosa lo ascolti.
signal geme(dove: Vector3)
signal schiocca(dove: Vector3)

var attivo := true
var _audio: Node
var _ossa := {}             # nome della stanza -> Array[Vector3]
var _attesa := 8.0
var _in_corso := -1.0       # quanto manca al fine corsa
var _osso := Vector3.ZERO
var _trattieni := 0
var _appesi: Array = []     # [quando, volume]
var _caso := RandomNumberGenerator.new()
## Per i test: [istante di Nave, distanza dal fine corsa più vicino, punto].
var storia: Array = []


func prepara(audio: Node) -> void:
	_audio = audio
	_caso.seed = 12
	var nave := _nave()
	if nave:
		nave.connect(&"colpo", _su_colpo)
		nave.connect(&"onda", _su_onda)


func _nave() -> Node:
	return get_node_or_null(^"/root/Nave")


## Le prossime [param volte] la nave si tira e non schiocca. È del Regista: sei volte in tutto il gioco.
func trattieni(volte := 1) -> void:
	_trattieni += volte


## Le ossa della stanza: punti su superfici vere, trovati a raggi la prima volta e poi sempre quelli.
func ossa() -> Array:
	var st: StringName = _audio.stanze.nome
	var mie: Array = _ossa.get_or_add(st, [])
	if mie.size() < OSSA:
		var o: Vector3 = _audio.ascoltatore()
		for i in 6:
			var d := Vector3(_caso.randfn(0, 1), absf(_caso.randfn(0, 1)) * 0.6, _caso.randfn(0, 1)).normalized()
			var h: Dictionary = _audio.stanze._raggio(o, o + d * 30.0)
			if not h.is_empty() and o.distance_to(h["position"]) > 2.5 and mie.size() < OSSA \
					and mie.all(func(q: Vector3) -> bool: return q.distance_to(h["position"]) > 1.5):
				mie.append(h["position"] + h["normal"] * 0.15)
	return mie


func _scegli_osso() -> Vector3:
	var mie := ossa()
	if mie.is_empty():
		return Vector3.INF
	var o: Vector3 = _audio.ascoltatore()
	var vicine := mie.filter(func(q: Vector3) -> bool: return q.distance_to(o) < 35.0)
	return vicine[_caso.randi() % vicine.size()] if not vicine.is_empty() else Vector3.INF


func aggiorna(delta: float) -> void:
	var nave := _nave()
	if not attivo or nave == null or not bool(nave.get(&"attiva")) or not is_instance_valid(_audio._giocatore):
		return
	delta *= float(nave.get(&"ritmo"))
	_attesa -= delta
	for i in range(_appesi.size() - 1, -1, -1):
		_appesi[i][0] -= delta
		if _appesi[i][0] <= 0.0:
			var q := _scegli_osso()
			if q != Vector3.INF:
				_audio.suona(&"nave_catena" if _caso.randf() < 0.35 else &"nave_tic", q, _appesi[i][1])
			_appesi.remove_at(i)
	if _in_corso >= 0.0:
		_in_corso -= delta
		if _in_corso <= 0.0:
			_in_corso = -1.0
			_fine_corsa(absf(float(nave.get(&"u"))))
		return
	if _attesa > 0.0 or not _audio.nave_parla() or _audio._morte or not _arriva(nave):
		return
	var forza := float(nave.get(&"forza"))
	_attesa = lerpf(PAUSA.y, PAUSA.x, forza) * _caso.randf_range(0.85, 1.15)
	_osso = _scegli_osso()
	if _osso == Vector3.INF:
		return
	_in_corso = ANTICIPO
	var p: Node = _audio.suona(&"nave_gemito", _osso, lerpf(-6.0, 2.0, forza))
	storia.append([float(nave.get(&"tempo")), _osso])
	geme.emit(_osso)
	if p and p.get(&"playing"):
		# il tono segue la velocità: sale finché la nave corre, si ferma con lei
		p.set(&"pitch_scale", 0.94)
		var gettone: float = p.get_meta(&"partito", 0.0)
		create_tween().tween_method(func(x: float) -> void:
			if is_instance_valid(p) and float(p.get_meta(&"partito", -1.0)) == gettone:
				p.set(&"pitch_scale", x), 0.94, 1.04, ANTICIPO).set_trans(Tween.TRANS_SINE)


## Fra ANTICIPO secondi (a un decimo) la nave è a un fine corsa?
func _arriva(nave: Node) -> bool:
	var t: float = nave.get(&"tempo")
	var a: float = nave.call(&"angolo", t + ANTICIPO - 0.1)
	var b: float = nave.call(&"angolo", t + ANTICIPO)
	var c: float = nave.call(&"angolo", t + ANTICIPO + 0.1)
	return absf(b) > CORSA_MIN and (b - a) * (c - b) <= 0.0 and signf(b - a) == signf(b)


func _fine_corsa(quanto: float) -> void:
	if _trattieni > 0:
		_trattieni -= 1        # lo schiocco non arriva
		return
	_audio.suona(&"nave_scricchiolio", _osso, lerpf(-10.0, -2.0, quanto))
	schiocca.emit(_osso)
	for i in _caso.randi_range(1, 4):
		_appesi.append([_caso.randf_range(0.25, 1.9), _caso.randf_range(-8.0, -1.0)])


func _su_colpo(forza: float) -> void:
	if not attivo:
		return
	var q := _scegli_osso()
	if q != Vector3.INF:
		_audio.suona(&"mare_colpo", q, lerpf(-4.0, 6.0, forza))
		for i in int(3 + forza * 4.0):
			_appesi.append([_caso.randf_range(0.1, 1.6), _caso.randf_range(-6.0, 2.0)])


## La grande onda: a 1,2 s dal vuoto tutto tace; al vuoto le catene si allentano; poi il colpo (che arriva da _su_colpo).
func _su_onda(fase: StringName, tra: float) -> void:
	if not attivo:
		return
	if fase == &"annuncio":
		get_tree().create_timer(maxf(tra - 1.2, 0.0), false).timeout.connect(func() -> void: _audio.silenzio(1.2, -30.0))
	elif fase == &"vuoto":
		for i in 5:
			_appesi.append([i * 0.08, _caso.randf_range(-4.0, 0.0)])
