class_name FotoSviluppo
extends Control
## La schermata di chi continua: buio, e davanti una Polaroid tiepida che si sviluppa col caricamento (build di stupore,
## interfaccia 5). È il posto dove hai smesso; quando è finita, nel punto più scuro, c'è una lucina rosa. Se sei stato via
## una notte o più, nella foto ci sei tu che dormi ([FotoDiChiDorme]). Niente parole, niente percentuali.

## Lo sviluppo non va più in fretta di così (s), anche con un disco velocissimo.
const ALMENO := 2.8
const LATO := 540.0

var avanzamento := 0.0
var notti := 0

var _carta: TextureRect
var _mat: ShaderMaterial
var _mostrato := 0.0
var _t := 0.0
var _intruso := 0.0
var _vuole_intruso := false


static func nuova(notti_via := 0) -> FotoSviluppo:
	var f := FotoSviluppo.new()
	f.notti = notti_via
	return f


func _ready() -> void:
	name = "FotoSviluppo"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fondo := ColorRect.new()
	fondo.color = Color(0.006, 0.006, 0.008)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	# la luce della foto sul buio: la tieni tu, a due palmi
	var alone := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.gradient.colors = PackedColorArray([Color(0.30, 0.29, 0.27, 0.20), Color(0.16, 0.16, 0.16, 0.06), Color(0, 0, 0, 0)])
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	alone.texture = g
	alone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	alone.set_anchors_preset(Control.PRESET_CENTER)
	alone.offset_left = -640
	alone.offset_right = 640
	alone.offset_top = -480
	alone.offset_bottom = 480
	alone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(alone)
	_carta = TextureRect.new()
	_carta.name = "Polaroid"
	_carta.texture = load("res://assets/ui/foto/carta.png")
	_carta.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_carta.stretch_mode = TextureRect.STRETCH_SCALE
	_carta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carta.set_anchors_preset(Control.PRESET_CENTER)
	var alta := LATO * 1245.0 / 1024.0
	_carta.offset_left = -LATO * 0.5
	_carta.offset_right = LATO * 0.5
	_carta.offset_top = -alta * 0.5
	_carta.offset_bottom = alta * 0.5
	_carta.pivot_offset = Vector2(LATO, alta) * 0.5
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/ui/sviluppo.gdshader")
	_carta.material = _mat
	add_child(_carta)
	_metti_foto()
	_scrivi()


func _metti_foto() -> void:
	var im := FotoDiChiDorme.immagine(notti) if notti > 0 else null
	var dorme := im != null
	if im == null:
		im = FotoDelLuogo.immagine()
	var d := FotoDelLuogo.dati()
	_mat.set_shader_parameter(&"c_e_foto", 1.0 if im else 0.0)
	if im:
		_mat.set_shader_parameter(&"foto", ImageTexture.create_from_image(im))
	var dove: Array = d.get("dove", [0.72, 0.42])
	_mat.set_shader_parameter(&"dove", Vector2(dove[0], dove[1]))
	# (la lucina solo dopo il blackout, e solo nella foto vuota)
	_vuole_intruso = im != null and not dorme and bool(d.get("buio", false))


## Vero quando la foto è finita: si può entrare.
func finita() -> bool:
	return _mostrato >= 1.0 and (not _vuole_intruso or _intruso >= 1.0)


func _process(delta: float) -> void:
	_t += delta
	_mostrato = move_toward(_mostrato, maxf(avanzamento, _mostrato), delta / ALMENO)
	if _mostrato >= 0.9 and _vuole_intruso:
		_intruso = move_toward(_intruso, 1.0, delta / 0.9)
	_scrivi()


func _scrivi() -> void:
	_mat.set_shader_parameter(&"sviluppo", _mostrato)
	_mat.set_shader_parameter(&"intruso", smoothstep(0.0, 1.0, _intruso))
	_mat.set_shader_parameter(&"tempo", _t)
	# la tieni in mano: respira
	if not DisegnoPastello.fermi:
		_carta.rotation = -0.032 + 0.006 * sin(_t * 0.9)
		_carta.position.y = size.y * 0.5 - _carta.size.y * 0.5 + 3.0 * sin(_t * 1.25)


## Per gli scatti.
func a(quanto: float, intruso := 0.0) -> void:
	_mostrato = quanto
	_intruso = intruso
	_scrivi()
