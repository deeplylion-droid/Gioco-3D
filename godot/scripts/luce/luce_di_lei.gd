extends Node
## Autoload "LuceDiLei": l'unico rosa e l'unico cuore del gioco. Tutto quello che è suo (la luce sott'acqua, la bava, i
## tentacoli, le pozze, la tanica, le medusine) batte da qui, e se lei si avvicina accelera insieme.
##
##   luce.light_color = LuceDiLei.colore
##   luce.light_energy = 3.0 * LuceDiLei.pulsa(0.6, 1.0)     # fra 0,6 e 1 a tempo col cuore
##   LuceDiLei.segnala(self, 0.7, global_position)           # chi la muove, ogni fotogramma: quanto è vicina e dov'è
## Negli shader (variabili globali di project.godot):
##   global uniform float lei_battito;    // 0..1, il colpo del cuore (fermo a 0 mentre trattiene il fiato)
##   global uniform vec4 lei_dove;        // xyz dov'è la sua luce, w quanto è vicina (0..1)
##   global uniform vec3 lei_rosa;        // il rosa di adesso, lineare
## Le istanze di AcquaDiLei (gruppo lei_nell_acqua) si leggono da sole. Il rosa non mente mai: niente rosa senza lei.

## Un colpo del cuore (il primo dei due): per i suoni, la vibrazione, gli shader a scatti.
signal colpo(vicinanza: float)

const GRUPPO := &"lei_nell_acqua"
const BATTITI_CALMA := 55.0
const BATTITI_CACCIA := 140.0
## Quanto in fretta il cuore segue la vicinanza (al secondo).
const SALE := 0.9
const SCENDE := 0.35

## Quanto è vicina adesso (0 lontana, 1 addosso), già ammorbidita.
var vicinanza := 0.0
## I battiti al minuto adesso.
var battiti := BATTITI_CALMA
## Il colpo del cuore, 0..1.
var battito := 0.0
## 1 di solito; scende a 0 mentre trattiene il fiato (il canto che muore e il silenzio, prima di uscire).
var fiato := 1.0
## Dov'è la sua luce (nel mondo). Vale solo se [member vicinanza] è più di 0.
var punto := Vector3.ZERO
## Quanto caccia e quanto è ferita o attirata (0..1): li scrive il suo cervello; spostano il colore.
var caccia := 0.0
var ferita := 0.0
## Il rosa di adesso.
var colore := ColoriLuce.LEI

var _fase := 0.0
var _segnali := {}   # chi (instance id) -> [vicinanza, punto, fotogramma]
var _fiato_chiesto := {}


func _ready() -> void:
	process_priority = 900   # dopo chi la muove


## Chi muove la sua luce lo dice ogni fotogramma; se smette, il segnale cade da solo.
func segnala(chi: Node, quanto_vicina: float, dove: Vector3) -> void:
	_segnali[chi.get_instance_id()] = [clampf(quanto_vicina, 0.0, 1.0), dove, Engine.get_process_frames()]


## Fa trattenere il fiato (true) o respirare (false) per conto di [param chi]: il cuore si ferma, e con lui tutto il rosa.
func trattieni(chi: Node, si: bool) -> void:
	if si:
		_fiato_chiesto[chi.get_instance_id()] = true
	else:
		_fiato_chiesto.erase(chi.get_instance_id())


## A che punto del battito siamo (0..1), per l'onda che corre sul suo corpo (CorpoVivo).
func fase() -> float:
	return _fase


## Un valore che va da [param minimo] a [param massimo] a tempo col cuore.
func pulsa(minimo := 0.7, massimo := 1.0) -> float:
	return lerpf(minimo, massimo, battito)


func _process(delta: float) -> void:
	var piu := 0.0
	var trattiene := false
	var ora := Engine.get_process_frames()
	for id in _segnali.keys():
		var s: Array = _segnali[id]
		if ora - int(s[2]) > 2:
			_segnali.erase(id)
		elif float(s[0]) > piu:
			piu = s[0]
			punto = s[1]
	for n in get_tree().get_nodes_in_group(GRUPPO):
		var v := float(n.get(&"vicinanza"))
		if v > piu:
			piu = v
			punto = n.get(&"punto_luce")
		if n.get(&"fase_canto") in [&"spegne", &"silenzio"]:
			trattiene = true
	for id in _fiato_chiesto.keys():
		if is_instance_id_valid(id):
			trattiene = true
		else:
			_fiato_chiesto.erase(id)
	vicinanza = move_toward(vicinanza, piu, delta * (SALE if piu > vicinanza else SCENDE))
	fiato = move_toward(fiato, 0.0 if trattiene else 1.0, delta / (0.8 if trattiene else 0.12))
	battiti = lerpf(BATTITI_CALMA, BATTITI_CACCIA, vicinanza)
	var prima := _fase
	_fase = fposmod(_fase + delta * battiti / 60.0, 1.0)
	if _fase < prima and fiato > 0.5:
		colpo.emit(vicinanza)
	battito = onda(_fase) * fiato
	colore = ColoriLuce.di_lei(caccia, ferita)
	RenderingServer.global_shader_parameter_set(&"lei_battito", battito)
	RenderingServer.global_shader_parameter_set(&"lei_dove", Vector4(punto.x, punto.y, punto.z, vicinanza))
	var l := colore.srgb_to_linear()
	RenderingServer.global_shader_parameter_set(&"lei_rosa", Vector3(l.r, l.g, l.b))


## La forma del battito ([param f] 0..1 lungo un ciclo): due colpi vicini, il secondo più piano, poi il vuoto.
static func onda(f: float) -> float:
	return clampf(_colpetto(f) + 0.6 * _colpetto(f - 0.27), 0.0, 1.0)


static func _colpetto(t: float) -> float:
	if t < 0.0:
		return 0.0
	return smoothstep(0.0, 0.06, t) * exp(-maxf(t - 0.06, 0.0) * 9.0)
