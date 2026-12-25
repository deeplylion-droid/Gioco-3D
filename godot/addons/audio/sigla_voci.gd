extends Node
## La sigla dello show in tre voci, una per cassa: carillon, organetto, banda. Girano sempre insieme, in passo al campione:
## accendere una cassa a metà vuol dire sentirla entrare a tempo. Diciassette secondi e mezzo, e muore al posto del do.
##
##   var sigla := Audio.SiglaVoci.new()
##   add_child(sigla)
##   sigla.comincia([cassa_a, cassa_b, cassa_c])       # tre Node3D; partono zitte
##   sigla.cassa(0, true)                              # la cassa A suona, da dove è arrivata la sigla
##   sigla.finita.connect(...)                         # la sigla è arrivata al posto vuoto

signal finita

const NOMI: Array[StringName] = [&"sigla_voce_carillon", &"sigla_voce_organetto", &"sigla_voce_banda"]
## Dove cadrebbe il do (s).
const POSTO_VUOTO := 17.5
const ZITTA := -60.0

var tempo := -1.0
var _p: Array[AudioStreamPlayer3D] = []
var _accese: Array[bool] = [false, false, false]


func comincia(casse: Array) -> void:
	ferma()
	for i in mini(casse.size(), NOMI.size()):
		var p := AudioStreamPlayer3D.new()
		p.stream = Audio.stream_di(NOMI[i])
		p.bus = Audio.bus_di(NOMI[i], &"Musica")
		p.unit_size = 8.0
		p.max_distance = 70.0
		p.volume_db = ZITTA
		(casse[i] as Node3D).add_child(p)
		_p.append(p)
	for p in _p:           # (tutte nello stesso fotogramma: partono nello stesso blocco di campioni)
		Audio._avvia(p)
	tempo = 0.0


func cassa(i: int, accesa: bool) -> void:
	_accese[i] = accesa


func ferma() -> void:
	for p in _p:
		if is_instance_valid(p):
			p.queue_free()
	_p.clear()
	_accese = [false, false, false]
	tempo = -1.0


func _process(delta: float) -> void:
	if tempo < 0.0:
		return
	var prima := tempo
	tempo += delta
	for i in _p.size():
		if is_instance_valid(_p[i]):
			var db := 0.0 if _accese[i] else ZITTA
			_p[i].volume_db = move_toward(_p[i].volume_db, db, delta * (600.0 if _accese[i] else 200.0))
	if prima < POSTO_VUOTO and tempo >= POSTO_VUOTO:
		finita.emit()
	if tempo > POSTO_VUOTO + 2.5:
		ferma()


func _exit_tree() -> void:
	ferma()
