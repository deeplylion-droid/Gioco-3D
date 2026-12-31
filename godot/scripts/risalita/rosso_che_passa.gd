class_name RossoChePassa
extends Node3D
## Il rosso che passa (docs/visione/reparti/risalita_fiume.md, 12): la lampada d'emergenza a muro diventa un giro. Ogni
## [member periodo] s il fascio spazza il corridoio, poi va nel muro e per la metà del giro resta quasi buio: si vede solo il
## rosa dell'oblò. Con «riduci lampi» respira piano invece di girare. [member ferma] = la luce fissa di prima (0.6.1).
## L'asse Y del nodo è quello del giro; il corridoio sta verso +Z.

@export var periodo := 3.0
## Sfasamento (giri): lungo un corridoio le lampade si passano la luce, una dopo l'altra.
@export var fase := 0.0
## (a 12, dove il fascio passa in faccia, il corridoio era cinque volte più chiaro che nella 0.6.1: così la media del giro è quella)
@export var energia := 7.0
@export var portata := 11.0
@export var ferma := false

const ROSSO := Color(1.0, 0.13, 0.07)
var _fascio: SpotLight3D
var _resto: OmniLight3D


func _ready() -> void:
	_fascio = SpotLight3D.new()
	_fascio.name = "FascioRosso"
	_fascio.light_color = ROSSO
	_fascio.spot_range = portata
	_fascio.spot_angle = 44.0
	_fascio.spot_angle_attenuation = 0.7
	_fascio.spot_attenuation = 0.9
	_fascio.light_volumetric_fog_energy = 3.0
	_fascio.shadow_enabled = true
	_fascio.shadow_bias = 0.05
	_fascio.set_meta(&"risveglio_ignora", true)
	_fascio.set_meta(&"grafica_priorita_ombra", 2)
	add_child(_fascio)
	_resto = OmniLight3D.new()
	_resto.name = "RestoRosso"
	_resto.light_color = ROSSO
	_resto.omni_range = 6.0
	_resto.omni_attenuation = 1.3
	_resto.set_meta(&"risveglio_ignora", true)
	add_child(_resto)


## A che punto è il giro (0-1); il fascio è nel corridoio da 0 a 0,5.
func giro() -> float:
	return fposmod(Time.get_ticks_msec() / 1000.0 / periodo + fase, 1.0)


## È la metà buia del giro, e lo resta per almeno [param ancora] s: chi vuole comparire al buio lo chiede qui.
func e_buio(ancora := 0.3) -> bool:
	var g := giro()
	return not ferma and g > 0.52 and g < 0.98 - ancora / periodo


func _process(_delta: float) -> void:
	metti(giro())


func metti(g: float) -> void:
	if ferma or Grafica.fattore_lampi() < 0.9:
		var r := 1.0 if ferma else 0.55 + 0.45 * sin(g * TAU)
		_fascio.visible = false
		_resto.light_energy = 1.8 * r
		_resto.omni_range = 7.0
		return
	# da -100 a +100 gradi in mezzo giro: entra da un capo del corridoio, esce dall'altro; poi è dietro, nel muro
	var a := lerpf(-1.75, 1.75, g / 0.5) if g < 0.5 else 0.0
	var forza := smoothstep(0.0, 0.05, g) * (1.0 - smoothstep(0.43, 0.5, g)) if g < 0.5 else 0.0
	_fascio.visible = forza > 0.001
	_fascio.light_energy = energia * forza
	_fascio.basis = Basis(Vector3.UP, a) * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.16)
	_resto.omni_range = 6.0
	_resto.light_energy = 0.3 + 0.4 * forza
