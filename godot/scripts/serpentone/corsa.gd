class_name Corsa
extends CanvasLayer
## La velocità addosso nei tubi del Serpentone (torre_inseguimento.md, intervento 7): il campo visivo che si apre, i
## bordi che si allungano, le gocce che scappano sul vetro, il colpo secco a ogni giunto, i sipari al nero. Vale solo
## finché c'è un binario ([method avvia]), poi tutto torna com'era.
## Chi soffre il movimento: con «Oscillazione della camera» spenta il campo resta fisso, niente inclinazione, niente
## bordi allungati e niente colpi ai giunti; con «Riduci i lampi» il flash è un quarto e gli anelli sono di un colore.

const V0 := 4.0
const V1 := 16.0
const FOV_PIU := 14.0
const FOV_MAX := 100.0
## Il colpo del giunto: quanto scende la camera (m) e in quanto si spegne (1/s).
const SCOSSA := 0.006

var binario: BinarioTubo
var rett: ColorRect
var mat: ShaderMaterial
## Quanto stringere il campo oltre alla velocità (in fondo allo scivolo): gradi da togliere.
var stringi := 0.0
var bagnato := 1.0
## 0-1, i bordi scuri quando lei è addosso.
var buio := 0.0

var _fov := 0.0
var _corsa := 0.0
var _schiaffo := 0.0
var _nero := 0.0
var _nero_tieni := 0.0
var _bianco := 0.0
var _tempo := 0.0
var _scossa := 0.0
var _giocatore: Player
var _calmo := false
var _lampi := 1.0


func _ready() -> void:
	name = "Corsa"
	layer = 0
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/serpentone/corsa_schermo.gdshader")
	mat.set_shader_parameter(&"rumore", load("res://assets/ambiente/serpentone/rumore.jpg"))
	rett = ColorRect.new()
	rett.material = mat
	rett.set_anchors_preset(Control.PRESET_FULL_RECT)
	rett.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rett)
	# (due fotogrammi accesa e trasparente, mentre la torre si prepara: la sua pipeline si compila lì)
	set_process(false)
	if DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if binario == null:
		visible = false


static func opzione(chiave: String, se_manca: Variant) -> Variant:
	var g := (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"Grafica")
	var v: Variant = g.call(&"valore", chiave) if g and g.has_method(&"valore") else null
	return se_manca if v == null else v


func avvia(b: BinarioTubo, p: Player) -> void:
	binario = b
	_giocatore = p
	_calmo = not bool(opzione("oscillazione_camera", true))
	_lampi = 0.25 if bool(opzione("riduci_lampi", false)) else 1.0
	b.giunto.connect(_su_giunto)
	visible = true
	set_process(true)


## Il binario è finito: gli effetti si spengono da soli in meno di un secondo.
func finisci() -> void:
	if binario and binario.giunto.is_connected(_su_giunto):
		binario.giunto.disconnect(_su_giunto)
	binario = null
	stringi = 0.0
	buio = 0.0


## Il sipario: [param secondi] di nero pieno e lo schiaffo d'acqua che cola dopo.
func sipario(secondi := 0.12) -> void:
	_nero = 1.0
	_nero_tieni = secondi
	_schiaffo = 1.0


func schiaffo(quanto := 1.0) -> void:
	_schiaffo = maxf(_schiaffo, quanto)


## Lei ti ha preso: il rosa entra dai bordi e diventa nero ([param k] 0-1).
func presa(k: float) -> void:
	buio = lerpf(0.4, 1.0, k)
	_nero = maxf(_nero, smoothstep(0.62, 0.95, k))


func flash() -> void:
	_bianco = 1.0 * _lampi


func _su_giunto(v: float) -> void:
	_scossa = clampf(v / 15.0, 0.25, 1.0)


func _process(delta: float) -> void:
	_tempo += delta * (0.6 + _corsa * 1.2)
	var v := binario.v if binario else 0.0
	var k := smoothstep(V0, V1, v) if not _calmo else 0.0
	_fov = lerpf(_fov, k, 1.0 - exp(-delta / (0.35 if k > _fov else 0.8) * 2.0))
	_corsa = lerpf(_corsa, k, 1.0 - exp(-4.0 * delta))
	if _nero_tieni > 0.0:
		_nero_tieni -= delta
	else:
		_nero = move_toward(_nero, 0.0, delta / 0.12)
	_schiaffo *= exp(-2.6 * delta)
	_bianco = move_toward(_bianco, 0.0, delta / 0.9)
	_scossa *= exp(-30.0 * delta)
	mat.set_shader_parameter(&"corsa", _corsa)
	mat.set_shader_parameter(&"bagnato", bagnato * smoothstep(2.0, 12.0, v))
	mat.set_shader_parameter(&"schiaffo", _schiaffo if _schiaffo > 0.01 else 0.0)
	mat.set_shader_parameter(&"buio", buio)
	mat.set_shader_parameter(&"nero", _nero)
	mat.set_shader_parameter(&"bianco", _bianco * _bianco)
	mat.set_shader_parameter(&"tempo", _tempo)
	if _giocatore and is_instance_valid(_giocatore):
		var cam := _giocatore.camera
		var base := float(opzione("fov", 75.0))
		cam.fov = clampf(base + minf(FOV_PIU, maxf(FOV_MAX - base, 0.0)) * _fov - stringi, 30.0, 110.0)
		cam.position.y = 0.0 if _calmo else -SCOSSA * _scossa
		if binario == null and _fov < 0.004 and _nero <= 0.0 and _bianco <= 0.0 and _schiaffo < 0.02:
			cam.fov = base
			cam.position.y = 0.0
			visible = false
			set_process(false)
	elif binario == null:
		visible = false
		set_process(false)
