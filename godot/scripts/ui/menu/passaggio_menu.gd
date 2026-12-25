class_name PassaggioMenu
extends CanvasLayer
## Da «Nuova partita» allo spot senza uno stacco: un colpo, la crepa attraversa tutto, un quarto di secondo di silenzio,
## l'acqua entra dalla nostra parte e si affonda nel nero. Un tasto lo fa correre. Sta sotto la radice, come Dissolvenza.

signal finito

const COLPO := 0.25
const CREPA := 0.35
const SILENZIO := 0.25
const ACQUA := 0.8
const DISCESA := 1.2
## Un tasto: il resto va a questa velocità.
const FRETTA := 3.5

var t := 0.0
var _passo := 1.0
var _fatto := false
var _mat: ShaderMaterial
var _scena: MenuScena


static func rompi(albero: SceneTree, scena: MenuScena) -> PassaggioMenu:
	var p := PassaggioMenu.new()
	p.name = "PassaggioMenu"
	p._scena = scena
	albero.root.add_child(p)
	return p


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/menu/vetro_rotto.gdshader")
	_mat.set_shader_parameter(&"tex_crepa", preload("res://assets/menu/vetro/crepa.png"))
	r.material = _mat
	add_child(r)
	if is_instance_valid(_scena):
		# la luce arriva di corsa contro il vetro
		_scena.luce.scatta_a(_scena.camera.global_position - _scena.camera.global_basis.z * 0.9)
		_scena.scossa(1.0)
	aggiorna(0.0)


func _input(event: InputEvent) -> void:
	if t > 0.15 and event.is_pressed() and not event.is_echo() and not event is InputEventMouseMotion:
		_passo = FRETTA
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	aggiorna(delta * _passo)


func aggiorna(delta: float) -> void:
	var prima := t
	t += delta
	var a := t - COLPO
	if prima < COLPO and t >= COLPO:
		PrecaricaSala.comincia(get_tree())
		if is_instance_valid(_scena):
			_scena.scossa(1.6)
			_scena.suona(&"tre_colpi", 0.0)
		var audio := get_node_or_null(^"/root/Audio")
		if audio:
			audio.call(&"silenzio", SILENZIO + CREPA, -60.0)
	_mat.set_shader_parameter(&"tempo", t)
	_mat.set_shader_parameter(&"crepa", 1.05 * (1.0 - pow(1.0 - clampf(a / CREPA, 0.0, 1.0), 3.0)))
	var b := a - CREPA - SILENZIO
	_mat.set_shader_parameter(&"acqua", clampf(b / ACQUA, 0.0, 1.0))
	_mat.set_shader_parameter(&"fondo", clampf((b - ACQUA * 0.75) / DISCESA, 0.0, 1.0))
	if b >= ACQUA * 0.75 + DISCESA and not _fatto:
		_fatto = true
		finito.emit()
