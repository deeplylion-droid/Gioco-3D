extends CanvasLayer
## Una Polaroid in mano (build di stupore, interfaccia 8): appena raccolta, o riaperta dall'album. Il gioco è fermo finché la
## guardi. Il mouse o la levetta destra la inclinano, E (X) la gira: dietro c'è un pezzo di disegno, e i sedici retri sono un
## foglio solo. Se nella tanica hai la sua acqua, la carta è più onesta: nastri rosa attorno alle caviglie di chi sorride.
## Si mette via con Esc, Spazio, un clic, A o B, o camminando. Nessuna parola: le prime due volte, il disegno di come si gira.
## Raccogliendone una, per un attimo sopra il mazzo c'è la foto nera (FotoNera), com'è adesso: poi scivola via. Nessuno lo dice mai.
## Il visore della 0.6.1: scripts/ui/scartati/photo_viewer_061.gd.

const CARTELLA := "res://assets/ui/polaroid/"
## Le foto che hanno i nastri, nell'ordine del loro foglio (4 x 2; assets_src/polaroid/retri_e_nastri.py).
const NASTRI := [1, 2, 3, 4, 12, 13, 14, 15]
const INCLINA := 16.0
const GIRA := 0.45
const VOLTE_AIUTO := 2
## Quanto si vede la foto nera sopra il mazzo; di più se da quella di prima è cresciuta. E quanto ci mette a scivolare via.
const NERA_S := 0.6
const NERA_CRESCIUTA_S := 0.9
const NERA_VIA := 0.38
const CRESCIUTA := 0.015

var texture: Texture2D
## Vero: è la foto nera, dall'album (senza texture: se la fa lei).
var nera := false
## Falso: chiudendo il gioco resta in pausa (dall'album, che sta nel menu di pausa).
var riprendi := true
## Il livello del CanvasLayer: dall'album sopra il menu di pausa (100).
var livello := 90

## Vero quando si vede il retro.
var girata := false
## Quanto è illuminata dalla sua acqua (0-1).
var rosa := 0.0

var _t := 0.0
var _mat: ShaderMaterial
var _closing := false
var _mira := Vector2.ZERO          # dove tende l'inclinazione (-1..1)
var _ora := Vector2.ZERO
var _faccia := 0.0                 # 0 davanti, 1 dietro
var _aiuto: Control
var _tacche: Control
var _sopra: ShaderMaterial          # la foto nera sul mazzo
var _sopra_rett: ColorRect
var _sopra_s := 0.0                # quando finisce di stare ferma


func _ready() -> void:
	layer = livello
	process_mode = Node.PROCESS_MODE_ALWAYS
	var r := ColorRect.new()
	r.name = "Foto"
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/ui/foto_in_mano.gdshader")
	r.material = _mat
	add_child(r)
	var n := numero()
	_mat.set_shader_parameter(&"foto", texture)
	_mat.set_shader_parameter(&"retri", load(CARTELLA + "retri.jpg"))
	_mat.set_shader_parameter(&"nastri", load(CARTELLA + "nastri.png"))
	var i := maxi(n - 1, 0)
	_mat.set_shader_parameter(&"ritaglio_retro", Vector4((i % 4) * 0.25, (i / 4) * 0.25, 0.25, 0.25))
	var k := NASTRI.find(n)
	_mat.set_shader_parameter(&"ritaglio_nastri", Vector4((k % 4) * 0.25, (k / 4) * 0.5, 0.25, 0.5) if k >= 0 else Vector4.ZERO)
	if n == 0 and not nera:
		# (una stampa: dietro è carta e basta)
		_mat.set_shader_parameter(&"retri", _carta_bianca())
		_mat.set_shader_parameter(&"ritaglio_retro", Vector4(0, 0, 1, 1))
	if nera:
		_mat.set_shader_parameter(&"foto", _carta_nera(false))
		_mat.set_shader_parameter(&"retri", _carta_nera(true))
		_mat.set_shader_parameter(&"ritaglio_retro", Vector4(0, 0, 1, 1))
		Interfaccia.memoria["nera_guardata"] = FotoNera.sviluppo()
	elif riprendi and FotoNera.accesa and n > 0:
		_metti_sopra()
	rosa = _luce_di_lei()
	_mat.set_shader_parameter(&"rosa", rosa)
	if rosa > 0.3 and not nera:
		Traguardi.dai(&"luce")
	if Interfaccia.volte(&"foto_girata") < VOLTE_AIUTO:
		_metti_aiuto()
	if riprendi:
		_metti_tacche()
	get_tree().paused = true
	_scrivi()


## La foto nera davanti o dietro, come una carta di Polaroid: la disegna FotoNera al punto di sviluppo di adesso.
func _carta_nera(dietro: bool) -> Texture2D:
	var v := SubViewport.new()
	v.size = Vector2i(658, 800)
	v.disable_3d = true
	v.positional_shadow_atlas_size = 0
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c := FotoNera.riquadro(800.0, dietro)
	c.size = Vector2(v.size)
	v.add_child(c)
	add_child(v)
	return v.get_texture()


static func _carta_bianca() -> Texture2D:
	var im := Image.create(8, 8, false, Image.FORMAT_RGB8)
	im.fill(Color(0.80, 0.785, 0.74))
	return ImageTexture.create_from_image(im)


func _metti_sopra() -> void:
	var ora := FotoNera.sviluppo()
	var cresciuta: bool = ora - float(Interfaccia.memoria.get("nera_mazzo", 0.0)) > CRESCIUTA
	Interfaccia.memoria["nera_mazzo"] = ora
	_sopra_s = NERA_CRESCIUTA_S if cresciuta else NERA_S
	_sopra = ShaderMaterial.new()
	_sopra.shader = _mat.shader
	_sopra.set_shader_parameter(&"foto", _carta_nera(false))
	_sopra.set_shader_parameter(&"buio", 0.0)
	_sopra_rett = ColorRect.new()
	_sopra_rett.name = "FotoNeraSulMazzo"
	_sopra_rett.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sopra_rett.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sopra_rett.material = _sopra
	add_child(_sopra_rett)


## Il numero della foto (1-16), dalla texture; 0 se non è una delle sedici.
func numero() -> int:
	var f := texture.resource_path.get_file() if texture else ""
	return int(f.substr(1, 2)) if f.begins_with("P") else 0


## La luce della tanica: quanta della sua acqua ci porti.
static func _luce_di_lei() -> float:
	var g := GameState.player
	if not is_instance_valid(g) or g.water_pack == null or not g.water_pack.equipped:
		return 0.0
	var pack := g.water_pack
	return clampf(sqrt(WaterMix.litri(pack.water_mix, pack.tank_amount, WaterMix.VIVA) / 8.0), 0.0, 1.0)


## I retri visti, di tutte le partite: tutti e sedici fanno «Un foglio solo».
func _segna_retro() -> void:
	for n in range(1, PolaroidPhoto.NOMI_RACCOLTA.size() + 1):
		if texture == PolaroidPhoto.texture_di(n):
			Interfaccia.memoria["retro_%d" % n] = true
	if range(1, PolaroidPhoto.NOMI_RACCOLTA.size() + 1).all(func(n): return Interfaccia.memoria.has("retro_%d" % n)):
		Traguardi.dai(&"foglio")


func gira() -> void:
	girata = not girata
	Interfaccia.conta(&"foto_girata")
	_segna_retro()
	Audio.suona(&"polaroid_chiudi", null, -8.0, 1.25)
	if _aiuto:
		_aiuto.create_tween().tween_property(_aiuto, ^"modulate:a", 0.0, 0.25)


func _process(delta: float) -> void:
	_t += delta
	var lev := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if lev.length() > 0.18:
		_mira = _mira.lerp(lev.limit_length(1.0), 1.0 - exp(-8.0 * delta))
	elif Tasti.usa_joypad():
		_mira = _mira.lerp(Vector2.ZERO, 1.0 - exp(-3.0 * delta))
	_ora = _ora.lerp(_mira, 1.0 - exp(-10.0 * delta))
	_faccia = move_toward(_faccia, 1.0 if girata else 0.0, delta / GIRA)
	_scrivi()


func _scrivi() -> void:
	# sale dal basso, un po' storta, come presa in mano; respira appena
	var k := 1.0 - pow(1.0 - clampf(_t / 0.35, 0.0, 1.0), 3.0)
	var respiro := Vector2(sin(_t * 0.9), sin(_t * 1.25)) * (0.0 if DisegnoPastello.fermi else 0.010)
	var yaw := deg_to_rad(INCLINA) * _ora.x + PI * smoothstep(0.0, 1.0, _faccia) + respiro.x
	var pitch := deg_to_rad(INCLINA) * _ora.y + respiro.y
	var b := Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, lerpf(-0.20, -0.035, k) * (1.0 - 2.0 * smoothstep(0.0, 1.0, _faccia)))
	_mat.set_shader_parameter(&"giro", b)
	_mat.set_shader_parameter(&"centro", Vector3(0.0, lerpf(-0.30, 0.02, k), 1.62 + 0.10 * sin(PI * _faccia)))
	_mat.set_shader_parameter(&"comparsa", k)
	_mat.set_shader_parameter(&"tempo", _t)
	if _sopra == null:
		return
	# stessa mano, un dito più vicina e appena più dritta; poi il pollice la spinge via di lato
	var via := clampf((_t - 0.35 - _sopra_s) / NERA_VIA, 0.0, 1.0)
	if via >= 1.0:
		_sopra = null
		_sopra_rett.queue_free()
		return
	var spinta := via * via
	_sopra.set_shader_parameter(&"giro", b * Basis(Vector3.BACK, 0.05 - 0.5 * spinta))
	_sopra.set_shader_parameter(&"centro", Vector3(1.9 * spinta, lerpf(-0.30, 0.02, k) - 0.35 * spinta, 1.60))
	_sopra.set_shader_parameter(&"comparsa", k)


func _input(event: InputEvent) -> void:
	if _closing:
		return
	if event is InputEventMouseMotion:
		_mira = (_mira + (event as InputEventMouseMotion).screen_relative * 0.0032).limit_length(1.0)
		get_viewport().set_input_as_handled()
		return
	if _t < 0.3 or _sopra != null:
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		gira()
		return
	var via: bool = event.is_action_pressed("skip") or event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") \
		or event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed)
	for a in [&"move_forward", &"move_back", &"move_left", &"move_right"]:
		via = via or _t > 0.8 and event.is_action_pressed(a, false, true)
	if via:
		chiudi()


func chiudi() -> void:
	if _closing:
		return
	_closing = true
	get_viewport().set_input_as_handled()
	if riprendi:
		get_tree().paused = false
	queue_free()


## Il disegno di come si gira, e il suo tasto: le prime due volte, dopo un attimo.
func _metti_aiuto() -> void:
	_aiuto = VBoxContainer.new()
	_aiuto.name = "Aiuto"
	_aiuto.add_theme_constant_override("separation", 0)
	_aiuto.set_anchors_preset(Control.PRESET_CENTER)
	_aiuto.offset_left = 330
	_aiuto.offset_top = 90
	_aiuto.modulate.a = 0.0
	add_child(_aiuto)
	var d := DisegnoPastello.nuovo("gira_foto", 96, 0.4)
	d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_aiuto.add_child(d)
	_aiuto.add_child(TastoDisegnato.nuovo([&"interact"]))
	var tw := _aiuto.create_tween()
	tw.tween_interval(1.4)
	tw.tween_callback(func():
		if not girata:
			_aiuto.modulate.a = 1.0
			d.traccia())


## Quante ne hai: una riga di sedici tacche sotto la foto, per due secondi e mezzo («Polaroid 9 su 16», senza dirlo).
func _metti_tacche() -> void:
	var fila := HBoxContainer.new()
	fila.name = "Tacche"
	fila.add_theme_constant_override("separation", 5)
	fila.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	fila.grow_horizontal = Control.GROW_DIRECTION_BOTH
	fila.offset_top = -26
	fila.offset_bottom = -12
	var n := numero()
	for i in PolaroidPhoto.NOMI_RACCOLTA.size():
		var r := ColorRect.new()
		r.custom_minimum_size = Vector2(12, 14)
		r.color = Color(TreMani.TU if i + 1 == n else TreMani.CREMA, 0.95 if i + 1 == n else (0.75 if PolaroidPhoto.trovata(i + 1) else 0.16))
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila.add_child(r)
	add_child(fila)
	_tacche = fila
	var tw := fila.create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(fila, ^"modulate:a", 0.0, 0.5)


## Per gli scatti: inclinata e girata così, da subito.
func posa(inclinazione: Vector2, dietro: bool, luce := -1.0) -> void:
	_t = 5.0
	if _sopra:
		_sopra = null
		_sopra_rett.queue_free()
	_mira = inclinazione
	_ora = inclinazione
	girata = dietro
	_faccia = 1.0 if dietro else 0.0
	if luce >= 0.0:
		_mat.set_shader_parameter(&"rosa", luce)
	_scrivi()
