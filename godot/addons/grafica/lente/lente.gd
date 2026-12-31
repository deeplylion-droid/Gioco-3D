class_name Lente
extends CanvasLayer
## LA LENTE: l'unico effetto a schermo intero che chiede una scena, le palpebre che scendono (la ninna nanna del fiume). A riposo è
## spenta e non costa niente: l'immagine del gioco è quella del passaggio finale (post_processing.gdshader), com'era nella 0.6.1.
##
##   Lente.palpebre(0.8, 0.4)     0 aperte, 1 chiuse; [param secondi] è quanto ci mettono ad arrivarci (0: subito)
##
## Restano dove sono finché non le riapri: chi le chiude le riapre anche quando esce dalla scena.
##
## I LIVELLI A SCHERMO
##   45      la Lente, solo quando serve
##   50      il passaggio finale (vignettatura, luminosità)
##   60      l'HUD    80-95   le scene che coprono tutto    100+   menu, opzioni, caricamento

const LIVELLO := 45
const PALPEBRE := preload("res://addons/grafica/lente/palpebre.gdshader")

static var attiva: Lente

## Falso nelle schermate 2D, che non vogliono niente sopra (Grafica.post_processing_visibile).
var permessa := true

var _chiuse := 0.0
var _vuole := 0.0
var _passo := INF
var _mat: ShaderMaterial
## I fotogrammi in cui si disegna a vuoto, appena si vede lo schermo: la sua pipeline si compila all'avvio, sullo schermo vero, e
## non la prima volta che serve.
var _scalda := 3


static func palpebre(chiuse: float, secondi := 0.3) -> void:
	if attiva == null:
		return
	attiva._vuole = clampf(chiuse, 0.0, 1.0)
	attiva._passo = absf(attiva._vuole - attiva._chiuse) / secondi if secondi > 0.0 else INF
	if secondi <= 0.0:
		attiva._chiuse = attiva._vuole


func _init() -> void:
	name = "Lente"
	layer = LIVELLO
	_mat = ShaderMaterial.new()
	_mat.shader = PALPEBRE
	var r := ColorRect.new()
	r.name = "Vetro"
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = _mat
	add_child(r)


func _enter_tree() -> void:
	attiva = self


func _exit_tree() -> void:
	if attiva == self:
		attiva = null


func _process(delta: float) -> void:
	_chiuse = move_toward(_chiuse, _vuole, _passo * delta) if is_finite(_passo) else _vuole
	var a_vuoto := _scalda > 0 and permessa
	if a_vuoto:
		_scalda -= 1
	visible = permessa and (a_vuoto or _chiuse > 0.001)
	if visible:
		_mat.set_shader_parameter(&"palpebre", _chiuse)
