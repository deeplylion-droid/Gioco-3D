extends Node
## «Adesso conta lei» (deposito dei premi): le note contate a bocca chiusa, un colpo sull'acqua per ciascuna. L'ultima è quella che
## le hai insegnato tu nello show, intera: vuol dire «arrivo». Il ritmo lo decide chi chiama: 10 in 12 s, 8 in 8, 6 in 5.
##
##   var conta := Audio.ContaLei.new()
##   lei.add_child(conta)
##   conta.nota.connect(func(k): ...)      # a ogni nota, k da 1: i muri si accendono qui
##   conta.finita.connect(apre_l_occhio)   # allo scadere dei secondi
##   conta.comincia(lei, 10, 12.0)

signal nota(k: int)
signal finita

const TUTTE := 10

var _dove: Node3D
var _quante := 0
var _passo := 1.0
var _t := -1.0
var _fatte := 0


## L'ultima nota cade un passo prima della fine: resta il tempo di fermarsi.
func comincia(dove: Node3D, quante := TUTTE, secondi := 12.0) -> void:
	_dove = dove
	_quante = clampi(quante, 1, TUTTE)
	_passo = secondi / float(_quante)
	_fatte = 0
	_t = 0.0


## Il getto in faccia, la morte: smette a metà.
func ferma() -> void:
	_t = -1.0


func conta() -> bool:
	return _t >= 0.0


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	if not is_instance_valid(_dove):
		ferma()
		return
	while _fatte < _quante and _t >= _fatte * _passo:
		_fatte += 1
		_canta(_fatte)
		nota.emit(_fatte)
		if _t < 0.0:
			return
	_t += delta
	if _t >= _quante * _passo:
		_t = -1.0
		finita.emit()


func _canta(k: int) -> void:
	Audio.suona(&"passo_acqua", _dove, -10.0, 0.7)
	if k == _quante:
		Audio.suona(&"lei_conta_ultima", _dove)
		return
	var p := Audio.suona(&"lei_conta", _dove) as AudioStreamPlayer3D
	if p:       # (nel catalogo le dieci note sono varianti dello stesso nome: qui serve proprio quella giusta)
		p.stream = load(Audio.Catalogo.SUONI[&"lei_conta"][k - 1])
		p.pitch_scale = 1.0
		Audio._avvia(p)
