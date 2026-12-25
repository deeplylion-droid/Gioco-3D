class_name RispostaBersaglio
extends Node
## La risposta comune dei bersagli d'acqua: dal primo litro la cosa colpita trema, la sua nota sale, la sua luce cresce;
## quando è fatta, sessanta millisecondi di silenzio e poi lo scatto. Così ogni bersaglio del gioco parla la stessa
## lingua. Si mette come figlio di un WaterHitbox con una classe:
##   var r := RispostaBersaglio.new()
##   r.corpo = $Valvola                  # che cosa trema (vuoto: niente tremito)
##   r.luci = [$Lampada]                 # OmniLight3D o SpotLight3D che crescono col progresso
##   r.suono_scatto = &"..."             # dal catalogo dell'audio
##   bersaglio.add_child(r)
##   r.scattato.connect(apri)            # dopo il silenzio: qui si muove la cosa vera
## I materiali da accendere (il sole di pastello): r.materiali = [mat], col parametro "progresso" se è uno shader, o
## l'emissione se è uno StandardMaterial3D.

## Dopo i 60 ms di silenzio.
signal scattato

const SILENZIO := 0.06
## La nota: parte da qui (Hz) e sale di una quinta e un'ottava fino al traguardo.
const NOTA := 196.0
const SALE := 1.58

@export var corpo: Node3D
@export var luci: Array[Light3D] = []
@export var materiali: Array[Material] = []
@export var suono_scatto := &"pulsante_premuto"
## Metri e gradi di tremito quando manca pochissimo.
@export var tremito := 0.006
@export var tremito_gradi := 0.8
@export var energia_luci := 1.4
## (vuoto: lo scatto lo suona già qualcun altro)
## Falso: niente nota (la cosa ha già la sua voce).
@export var nota := true
## Falso: a cosa fatta il corpo non sobbalza (si muove già da sé: una paratia che si alza).
@export var sobbalza := true

## Il progresso mostrato, da 0 a 1.
var k := 0.0

var _b: WaterHitbox
var _base := Transform3D.IDENTITY
var _t := 0.0
var _colpo := 0.0
## Quanto è fresca l'acqua (1 mentre arriva, 0 dopo un terzo di secondo): senza acqua niente tremito né nota.
var _fresco := 0.0
var _voce: AudioLoop
var _energie: Array[float] = []
static var _onda: AudioStreamWAV


func _ready() -> void:
	_b = get_parent() as WaterHitbox
	if _b == null:
		push_warning("RispostaBersaglio va messo sotto un WaterHitbox")
		return
	_b.progresso.connect(_su_progresso)
	_b.riuscito.connect(_su_riuscito)
	if corpo:
		_base = corpo.transform
	for l in luci:
		_energie.append(l.light_energy)
	set_process(false)


func _su_progresso(v: float) -> void:
	# (il primo colpo si sente subito: la cosa sobbalza anche se manca ancora tanto)
	if v > k:
		_fresco = 1.0
		if k <= 0.001:
			_colpo = 1.0
			if corpo:
				_base = corpo.transform   # (può essersi spostato da quando siamo nati)
	k = v
	set_process(true)
	_applica()


func _su_riuscito() -> void:
	k = 1.0
	if corpo:
		corpo.transform = _base
	_colpo = 0.0
	if _voce:
		_voce.salta(0.0)
	await get_tree().create_timer(SILENZIO, false, true).timeout
	if not is_inside_tree():
		return
	_colpo = 1.0 if sobbalza else 0.0
	if corpo and sobbalza:
		_base = corpo.transform
	set_process(true)
	if suono_scatto != &"":
		Audio.suona(suono_scatto, _dove())
	Vibrazione.vibra(0.5, 0.2, 0.05, "bersaglio")
	scattato.emit()


func _process(delta: float) -> void:
	_t += delta
	_colpo = move_toward(_colpo, 0.0, delta / 0.18)
	_fresco = move_toward(_fresco, 0.0, delta / 0.33)
	_applica()
	if k <= 0.0 and _colpo <= 0.0 or (_b and _b.fatto and _colpo <= 0.0):
		if corpo and (sobbalza or not _b.fatto):
			corpo.transform = _base
		set_process(false)


func _applica() -> void:
	var vivo := _b != null and not _b.fatto
	if corpo and (vivo or sobbalza and _colpo > 0.0):
		var q := (0.25 + 0.75 * k) * k * _fresco if vivo else 0.0
		q = maxf(q, _colpo * _colpo * 0.8)
		var s := Vector3(sin(_t * 71.0), sin(_t * 83.0 + 1.3), sin(_t * 59.0 + 2.1)) * tremito * q
		var g := deg_to_rad(tremito_gradi) * q
		corpo.transform = _base * Transform3D(Basis.from_euler(Vector3(sin(_t * 67.0), 0.0, sin(_t * 77.0)) * g), s)
	for i in luci.size():
		luci[i].light_energy = _energie[i] + energia_luci * k
	for m in materiali:
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter(&"progresso", k)
		elif m is BaseMaterial3D:
			(m as BaseMaterial3D).emission_enabled = k > 0.0
			(m as BaseMaterial3D).emission_energy_multiplier = energia_luci * k
	if nota and vivo and k > 0.0 and _voce == null:
		_voce = _crea_voce()
	if _voce:
		_voce.volume = (0.35 + 0.65 * k) * _fresco if vivo and k > 0.0 else 0.0
		_voce.tono = pow(2.0, SALE * k)


func _dove() -> Vector3:
	return corpo.global_position if corpo else _b.global_position


func _crea_voce() -> AudioLoop:
	var l := AudioLoop.new()
	l.prepara(_stream(), &"Effetti", true, 3.0, 25.0)
	l.volume_db_base = -9.0
	l.rapidita_volume = 16.0
	l.rapidita_tono = 20.0
	_b.add_child(l)
	return l


## La nota: un bicchiere sfregato (fondamentale, quinta e ottava, con un battimento lento). Fatta una volta sola.
static func _stream() -> AudioStreamWAV:
	if _onda:
		return _onda
	var hz := 22050
	# (2 s esatti: con frequenze intere il giro si chiude senza scatti)
	var n := hz * 2
	var dati := PackedByteArray()
	dati.resize(n * 2)
	for i in n:
		var t := float(i) / hz
		var v := 0.5 * sin(TAU * NOTA * t) + 0.22 * sin(TAU * NOTA * 1.5 * t) + 0.16 * sin(TAU * (NOTA * 2.0 + 1.0) * t) \
				+ 0.05 * sin(TAU * NOTA * 5.0 * t)
		dati.encode_s16(i * 2, int(clampf(v * 0.75, -1.0, 1.0) * 32000.0))
	_onda = AudioStreamWAV.new()
	_onda.format = AudioStreamWAV.FORMAT_16_BITS
	_onda.mix_rate = hz
	_onda.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_onda.loop_end = n
	_onda.data = dati
	return _onda
