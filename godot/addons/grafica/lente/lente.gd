class_name Lente
extends CanvasLayer
## LA LENTE: l'occhio del giocatore. L'unico passaggio a schermo intero del gioco: chi vuole un effetto sullo schermo lo
## chiede qui, non mette un CanvasLayer suo.
##
## I LIVELLI A SCHERMO (uguali per tutti)
##   0       bordi e cose sotto la lente: solo provvisorio, non aggiungerne
##   45      la Lente
##   46      le gocce sugli occhi (GocceOcchi)
##   60      l'HUD: mirino, disegnini, serbatoio, sottotitoli. La lente non lo sporca
##   80-95   le scene che coprono tutto (nero della morte, foglio del finale)
##   100+    menu, album, opzioni, spot, caricamento
##
## COSA SI CHIEDE. Tutte statiche: funzionano da ovunque, non serve cercare niente, senza schermo non fanno nulla.
## [param secondi] è quanto ci mettono ad arrivare lì (0: subito). Restano finché non le rimetti a zero, o fino ad azzera().
##   Lente.torsione(5.0, Vector2(0.25, -0.18))    il fondo del corridoio gira di 5° e si sposta (metri); sotto i 4 m niente
##   Lente.condensa(0.6, Vector2.DOWN, 0.9)       il vetro si appanna da quel lato dello schermo
##   Lente.palpebre(0.8, 0.4)                     0 aperte, 1 chiuse
##   Lente.copri(maschera, 1.0, 0.5, Rect2(0, 0, 0.5, 1))   garza, pollice: una texture con l'alfa, fuori fuoco
##   Lente.pelo(0.0, Vector2.UP)                  l'acqua sull'occhio: -1 niente, 0 a metà, 1 sotto; Vector2 = il lato asciutto
##   Lente.pelo_via(0.5)
##   Lente.lati(1.0, 6.0)                         i lati perdono il fuoco (lo scrive Percezione)
##   Lente.retina(1.0)                            quello che vedi adesso ti resta negli occhi per 2,5 s
##   Lente.abbaglio(Vector2(0.5, 0.4), 0.8)       una luce negli occhi, in UV (di solito si passa da Pupilla.abbaglia)
##   Lente.glitch(1.0)                            lo schermo che si rompe: solo il morso
##   Lente.azzera()                               via tutto (lo fanno già la morte e il cambio di scena)
## Le gocce: GocceOcchi.bagna(6). La camera: RegiaCamera. I colori: LutViva.
##
## AL MASSIMO DUE COSE INSIEME: se ne arriva una terza, quella che conta meno si spegne da sola ([constant ORDINE]).
## Ritorno: Lente.accesa = false rimette post_processing.gdshader a livello 50, com'era nella 0.6.1.

const LIVELLO := 45
const LIVELLO_GOCCE := 46
const LIVELLO_HUD := 60
const ASCIUTTA := preload("res://addons/grafica/lente/lente.gdshader")
const BAGNATA := preload("res://addons/grafica/lente/lente_bagnata.gdshader")
## Chi conta di più viene prima: dal terzo in poi non si vedono.
const ORDINE: Array[StringName] = [&"glitch", &"pelo", &"palpebre", &"copri", &"abbaglio", &"torsione", &"retina", &"condensa", &"lati"]
const INSIEME := 2
const NITIDEZZA := 0.25
const BORDI := 0.18
const RETINA_DURATA := 2.5
## Con «Riduci i lampi» la retina resta al 40%, l'abbaglio a metà, e il glitch è un disturbo leggero.
const RIDOTTI := {&"retina": 0.4, &"abbaglio": 0.5, &"glitch": 0.35}

static var attiva: Lente
## Falso: il passaggio finale della 0.6.1.
static var accesa := true:
	set(v):
		accesa = v
		if Grafica.has_method(&"aggiorna_lente"):
			Grafica.aggiorna_lente()

## Un effetto: quanto c'è, quanto ce ne vuole, quanto cambia al secondo, e quanto gli lasciano gli altri (0-1).
class Voce:
	var ora := 0.0
	var vuole := 0.0
	var passo := INF
	var posto := 1.0

## Al preset basso: senza [constant SOLO_RICCHI].
var povera := false
const SOLO_RICCHI: Array[StringName] = [&"lati", &"retina"]

var _voci := {}
var _rett: ColorRect
var _asciutta: ShaderMaterial
var _bagnata: ShaderMaterial
var _torsione := Vector3.ZERO
var _quota := -1.0
var _quota_vuole := -1.0
var _quota_passo := INF
var _retina_tex: Texture2D
var _retina_eta := 99.0
var _seme := 0.0
var _t := 0.0
## I fotogrammi in cui la lente bagnata e una goccia si disegnano a vuoto, appena si vede lo schermo: le loro pipeline si
## compilano all'avvio, sullo schermo vero, e non alla prima paura.
var _scalda := 3


# --- Quello che si chiede ------------------------------------------------------

static func torsione(gradi: float, metri := Vector2.ZERO, fuga := Vector2(0.5, 0.5)) -> void:
	if attiva == null:
		return
	attiva._torsione = Vector3(gradi, metri.x, metri.y)
	attiva._bagnata.set_shader_parameter(&"torsione_fuga", fuga)
	attiva._vuoi(&"torsione", 0.0 if attiva._torsione.is_zero_approx() else 1.0, 0.0)


static func condensa(quanto: float, da := Vector2.DOWN, secondi := 0.5, luce := Color.BLACK) -> void:
	if attiva == null:
		return
	if quanto > 0.0:
		attiva._bagnata.set_shader_parameter(&"condensa_da", da)
		attiva._bagnata.set_shader_parameter(&"condensa_luce", Vector3(luce.r, luce.g, luce.b))
	attiva._vuoi(&"condensa", quanto, secondi)


static func palpebre(chiuse: float, secondi := 0.3) -> void:
	if attiva:
		attiva._vuoi(&"palpebre", chiuse, secondi)


static func copri(maschera: Texture2D, quanto := 1.0, secondi := 0.4, dove := Rect2(0, 0, 1, 1)) -> void:
	if attiva == null:
		return
	if maschera:
		attiva._bagnata.set_shader_parameter(&"maschera", maschera)
		attiva._bagnata.set_shader_parameter(&"copri_dove", Vector4(dove.position.x, dove.position.y, dove.size.x, dove.size.y))
	attiva._vuoi(&"copri", quanto, secondi)


## [param asciutto]: il lato dello schermo che resta fuori dall'acqua (Vector2.UP in piedi; Vector2.RIGHT sdraiati su
## un fianco). La quota la decide chi chiama: non è il pelo vero, che a filo dell'occhio salta.
static func pelo(quota: float, asciutto := Vector2.UP, secondi := 0.0, tinta := Color(0.30, 0.42, 0.40)) -> void:
	if attiva == null:
		return
	var l := attiva
	if l._voce(&"pelo").vuole <= 0.0 and l._voce(&"pelo").ora <= 0.0:
		l._quota = -1.0 if secondi > 0.0 else quota
	l._quota_vuole = clampf(quota, -1.0, 1.0)
	l._quota_passo = INF if secondi <= 0.0 else absf(l._quota_vuole - l._quota) / secondi
	l._bagnata.set_shader_parameter(&"pelo_su", asciutto.normalized())
	l._bagnata.set_shader_parameter(&"pelo_tinta", Vector3(tinta.r, tinta.g, tinta.b))
	l._vuoi(&"pelo", 1.0, 0.0)


static func pelo_via(secondi := 0.5) -> void:
	if attiva:
		attiva._vuoi(&"pelo", 0.0, secondi)


static func lati(quanto: float, secondi := 0.0) -> void:
	if attiva:
		attiva._vuoi(&"lati", quanto, secondi)


static func retina(forza := 1.0) -> void:
	if attiva:
		attiva._guarda()
		attiva._retina_eta = 0.0
		attiva._vuoi(&"retina", forza, 0.0)


static func abbaglio(dove: Vector2, forza: float, colore := Color(1.0, 0.93, 0.8), secondi := 0.0) -> void:
	if attiva == null:
		return
	attiva.set_meta(&"abbaglio_dove", dove)
	attiva._bagnata.set_shader_parameter(&"abbaglio_colore", Vector3(colore.r, colore.g, colore.b))
	attiva._vuoi(&"abbaglio", forza, secondi)


static func glitch(forza: float) -> void:
	if attiva:
		attiva._vuoi(&"glitch", forza, 0.0)


static func azzera(secondi := 0.0) -> void:
	if attiva == null:
		return
	for k in ORDINE:
		attiva._vuoi(k, 0.0, secondi)
	GocceOcchi.asciuga()


## Quanto c'è adesso di un effetto (per i test e per chi deve sapere se lo schermo è libero).
static func quanto(voce: StringName) -> float:
	return attiva._voce(voce).ora * attiva._voce(voce).posto if attiva else 0.0


# --- Dentro ----------------------------------------------------------------------

func _init() -> void:
	name = "Lente"
	layer = LIVELLO
	for k in ORDINE:
		_voci[k] = Voce.new()
	_asciutta = ShaderMaterial.new()
	_asciutta.shader = ASCIUTTA
	_bagnata = ShaderMaterial.new()
	_bagnata.shader = BAGNATA
	_bagnata.set_shader_parameter(&"rumore", load("res://addons/acqua/textures/noise_rgba.png"))
	_rett = ColorRect.new()
	_rett.name = "Vetro"
	_rett.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rett.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rett.material = _asciutta
	add_child(_rett)


func _enter_tree() -> void:
	attiva = self


func _exit_tree() -> void:
	if attiva == self:
		attiva = null


## I due materiali, per il riscaldamento degli shader.
func materiali() -> Array[ShaderMaterial]:
	return [_asciutta, _bagnata]


## Le Opzioni (Grafica._applica_post).
func imposta(bordi: float, nitidezza: float, gamma: float, grana: float, aberrazione: float) -> void:
	for m in [_asciutta, _bagnata]:
		m.set_shader_parameter(&"bordi", bordi)
		m.set_shader_parameter(&"nitidezza", nitidezza)
		m.set_shader_parameter(&"gamma", gamma)
		m.set_shader_parameter(&"grana", grana)
		m.set_shader_parameter(&"aberrazione", aberrazione)


func _voce(k: StringName) -> Voce:
	return _voci[k]


func _vuoi(k: StringName, quanto_vuole: float, secondi: float) -> void:
	var v := _voce(k)
	v.vuole = 0.0 if povera and k in SOLO_RICCHI else clampf(quanto_vuole, 0.0, 1.0)
	if secondi <= 0.0:
		v.passo = INF
		v.ora = v.vuole
	else:
		v.passo = absf(v.vuole - v.ora) / secondi


func _process(delta: float) -> void:
	_t += delta
	_retina_eta += delta
	if _retina_eta > RETINA_DURATA:
		_vuoi(&"retina", 0.0, 0.0)
	_quota = move_toward(_quota, _quota_vuole, _quota_passo * delta) if is_finite(_quota_passo) else _quota_vuole
	var attivi := 0
	var visti := false
	var ridotti := bool(Grafica.valore("riduci_lampi"))
	for k in ORDINE:
		var v := _voce(k)
		v.ora = v.vuole if not is_finite(v.passo) else move_toward(v.ora, v.vuole, v.passo * delta)
		if v.ora > 0.001:
			attivi += 1
			visti = true
			# (la terza cede il posto in un quarto di secondo e lo riprende quando si libera)
			v.posto = move_toward(v.posto, 1.0 if attivi <= INSIEME else 0.0, delta * 4.0)
		else:
			v.posto = 1.0 if attivi < INSIEME else 0.0
	if _scalda > 0 and visible:
		_scalda -= 1
		_scrivi()
		_rett.material = _bagnata
		if GocceOcchi.attive:
			GocceOcchi.attive.visible = true
		return
	if not visti:
		if _rett.material != _asciutta:
			_rett.material = _asciutta
			_retina_tex = null
		return
	_rett.material = _bagnata
	_scrivi(ridotti)


func _scrivi(ridotti := false) -> void:
	for k in ORDINE:
		var x := quanto(k) * (float(RIDOTTI.get(k, 1.0)) if ridotti else 1.0)
		match k:
			&"torsione":
				_bagnata.set_shader_parameter(&"torsione", _torsione * x)
			&"abbaglio":
				var d: Vector2 = get_meta(&"abbaglio_dove", Vector2(0.5, 0.5))
				_bagnata.set_shader_parameter(&"abbaglio", Vector3(d.x, d.y, x))
			&"retina":
				_bagnata.set_shader_parameter(&"retina_forza", x)
			_:
				_bagnata.set_shader_parameter(k, x)
	_bagnata.set_shader_parameter(&"pelo_quota", _quota)
	_bagnata.set_shader_parameter(&"retina_eta", _retina_eta)
	_bagnata.set_shader_parameter(&"glitch_seme", floorf(_t * (12.0 if ridotti else 30.0)))
	var cam := get_viewport().get_camera_3d()
	if cam:
		_bagnata.set_shader_parameter(&"torsione_f", 0.5 / tan(deg_to_rad(cam.fov) * 0.5))


## Copia lo schermo a 320×180 sulla scheda, senza rileggerlo: è quello che resta negli occhi.
func _guarda() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not _retina_tex:
		var t := DrawableTexture2D.new()
		t.setup(320, 180, DrawableTexture2D.DRAWABLE_FORMAT_RGBA8, Color.BLACK, true)
		_retina_tex = t
		_bagnata.set_shader_parameter(&"retina", t)
	var d := _retina_tex as DrawableTexture2D
	d.blit_rect(Rect2i(0, 0, 320, 180), get_viewport().get_texture())
	d.generate_mipmaps()
