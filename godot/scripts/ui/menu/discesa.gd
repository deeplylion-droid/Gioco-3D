class_name Discesa
extends ColorRect
## Il caricamento di una partita nuova, come scena (interfaccia, 0.8.0). Si affonda lungo la fiancata: gli oblò accesi salgono e
## si spengono, dietro uno c'è qualcuno di piccolo, la luce di lei passa lontano. In fondo un vetro, e lei che ti guarda: il
## video dell'autore (Caricamento.VIDEO_JILLY). La profondità è l'avanzamento vero: niente barre, niente parole.
## Il moto è una molla lenta sull'orologio vero: un fotogramma lungo del riscaldamento non fa saltare niente.

## Quanto ci mette almeno, se il disco è pronto subito (s), e quanto si resta davanti a lei: la prima volta da quando il
## gioco è aperto. Le altre volte, o se si preme un tasto dopo il primo secondo, si va svelti.
const MINIMO := 6.0
const DAVANTI := 1.4
const MINIMO_SVELTO := 2.0
const DAVANTI_SVELTO := 0.4
const TASTI_DOPO := 1.0

static var vista := false

var svelta := false

## Quello vero, 0-1: lo scrive Caricamento.
var avanzamento := 0.0
var fondo := 0.0
var _vel := 0.0
var _t := 0.0
var _arrivato := 0.0
var _prima := 0
var _mat: ShaderMaterial
var _video: VideoStreamPlayer


static func nuova(video: VideoStreamPlayer) -> Discesa:
	var d := Discesa.new()
	d.name = "Discesa"
	d._video = video
	return d


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/ui/discesa.gdshader")
	_mat.set_shader_parameter(&"rumore", load("res://addons/acqua/textures/noise_rgba.png"))
	material = _mat
	_prima = Time.get_ticks_msec()
	svelta = vista
	vista = true
	resized.connect(_misura)
	_misura()
	_scrivi()


func _misura() -> void:
	_mat.set_shader_parameter(&"asp", size.x / maxf(size.y, 1.0))


## Si è davanti a lei da abbastanza: si può entrare.
func finita() -> bool:
	return _arrivato >= (DAVANTI_SVELTO if svelta else DAVANTI)


func _input(e: InputEvent) -> void:
	if svelta or _t < TASTI_DOPO or not e.is_pressed() or e.is_echo():
		return
	if e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton:
		svelta = true


func _process(_delta: float) -> void:
	var ora := Time.get_ticks_msec()
	# (l'orologio vero, ma un blocco non diventa un salto)
	avanti(minf((ora - _prima) / 1000.0, 0.1))
	_prima = ora


## Un passo di [param dt] secondi (anche per test e scatti).
func avanti(dt: float) -> void:
	_t += dt
	# si scende verso dove è arrivato il caricamento; se si ferma lui, si galleggia appena più giù, mai del tutto fermi
	var meta := minf(avanzamento, 1.0)
	var voluta := clampf((meta - fondo) * (4.0 if svelta else 1.6), 0.0, 1.25 / (MINIMO_SVELTO if svelta else MINIMO))
	if meta < 1.0:
		voluta = maxf(voluta, 0.006 * clampf((0.90 - fondo) * 10.0, 0.0, 1.0))
	elif fondo < 1.0:
		voluta = maxf(voluta, 0.18 if svelta else 0.05)
	_vel = lerpf(_vel, voluta, 1.0 - exp((-6.0 if svelta else -2.2) * dt))
	fondo = minf(fondo + _vel * dt, 1.0)
	if fondo >= 0.999:
		fondo = 1.0
		_arrivato += dt
	_scrivi()


func _scrivi() -> void:
	_mat.set_shader_parameter(&"fondo", fondo)
	_mat.set_shader_parameter(&"tempo", _t)
	if _video and fondo > 0.70:
		var t := _video.get_video_texture()
		_mat.set_shader_parameter(&"lei", t)
		_mat.set_shader_parameter(&"c_e", 1.0 if t else 0.0)
