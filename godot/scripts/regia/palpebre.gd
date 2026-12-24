class_name Palpebre
extends ColorRect
## Gli occhi del giocatore chiusi e riaperti, a tutto schermo. Le usano DeathSequence e Dissolvenza (chi continua una
## partita). A schermo: shaders/ui/palpebre.gdshader (interfaccia); il primo, assets/regia/palpebre.gdshader, torna con
## [member shader_del_regista].
##   chiudi(secondi, luce)   si chiudono e, dentro, comincia a passare la luce di lei che culla
##   apri(secondi)           si aprono con un battito, e il nodo si nasconde

const SHADER := preload("res://shaders/ui/palpebre.gdshader")
static var shader_del_regista := false
## La culla: da un lato all'altro e ritorno in questi secondi (lo stesso della ninna nanna, genera_regia.py).
const CULLA := 4.2
const ROSA := Color(1.0, 0.30, 0.50)
const TURCHESE := Color(0.157, 0.667, 0.686)
const ACQUA := Color(0.16, 0.42, 0.46)

var apertura := 1.0
var luce := 0.0
## Dove tende la luce, e quanto in fretta ci va (al secondo).
var luce_meta := 0.0
var luce_passo := 0.8
var _t := 0.0
var _mat: ShaderMaterial
var _tw: Tween


func _init() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/regia/palpebre.gdshader") if shader_del_regista else SHADER
	material = _mat
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func colore(c: Color) -> void:
	_mat.set_shader_parameter(&"colore", c)


func chiudi(secondi := 0.0) -> void:
	if _tw:
		_tw.kill()
	visible = true
	if secondi <= 0.0:
		apertura = 0.0
	else:
		_tw = create_tween()
		_tw.tween_property(self, ^"apertura", 0.0, secondi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_aggiorna()


## Con [param battito] si aprono a metà, si richiudono quasi, e poi si aprono davvero.
func apri(secondi: float, battito := false) -> void:
	if _tw:
		_tw.kill()
	luce_meta = 0.0
	luce_passo = 1.6
	_tw = create_tween()
	if battito:
		_tw.tween_property(self, ^"apertura", 0.30, secondi * 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tw.tween_property(self, ^"apertura", 0.05, secondi * 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tw.tween_property(self, ^"apertura", 1.0, secondi * 0.52).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		_tw.tween_property(self, ^"apertura", 1.0, secondi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_callback(func(): visible = false)


func _process(delta: float) -> void:
	_t += delta
	luce = move_toward(luce, luce_meta, luce_passo * delta)
	_aggiorna()


func _aggiorna() -> void:
	var a := TAU * _t / CULLA + 0.6
	_mat.set_shader_parameter(&"apertura", apertura)
	_mat.set_shader_parameter(&"sfoca", 1.0 - smoothstep(0.35, 0.95, apertura))
	_mat.set_shader_parameter(&"tempo", _t)
	# respira appena, e va da una parte all'altra coi suoi passi
	_mat.set_shader_parameter(&"luce", (0.25 * signf(luce_meta) if DisegnoPastello.fermi else luce) * (0.86 + 0.14 * sin(a * 2.0)))
	_mat.set_shader_parameter(&"dove", Vector2(0.5 + 0.17 * sin(a), 0.44 + 0.035 * cos(a * 2.0)))
