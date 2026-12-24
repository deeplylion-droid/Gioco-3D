class_name Dissolvenza
extends CanvasLayer
## Velo nero sopra tutto (gioco, HUD, post-processing e menu) che sopravvive ai cambi di scena:
## sta sotto la radice. Si scurisce prima di cambiare scena e si schiarisce quando la scena
## nuova è pronta, poi si toglie da solo. Ce n'è uno solo: Dissolvenza.di(get_tree()).
##
## Fra la morte e la ripartenza il velo non è nero: hai gli occhi chiusi (modo PALPEBRE, build di stupore, interfaccia 1).
## [method chiudi_occhi] li chiude di colpo, e chi ti riporta indietro passa davanti con la sua luce; [method apri_occhi]
## aspetta il suo tempo minimo, ferma la luce su di te, e li apre: la prima volta a metà. I segnali dicono a che punto è
## (il Regista ci mette la ninna nanna, il cerotto, la scia).

## La luce si è fermata davanti a te: fra [param secondi] gli occhi si aprono. Qui va il cerotto.
signal luce_ferma(secondi: float)
## La prima fessura.
signal fessura
## Occhi aperti, schermo libero.
signal aperti

## Fine di una scurita (anche se interrotta da un'altra richiesta: chi aspetta non resta appeso).
signal scurito

const NOME := &"Dissolvenza"

enum Modo { NERO, PALPEBRE }

## Falso: fra morte e ripartenza il nero di prima. Nei test (--script) è spento, chi lo vuole lo accende.
static var palpebre := not OS.get_cmdline_args().has("--script")
const LUCI := {&"lei": Color(1.0, 0.30, 0.62), &"bambini": Color(0.157, 0.667, 0.686)}
## Quanto restano chiusi almeno, e in quanto si aprono: la prima volta in quel punto, e dalla seconda.
const CHIUSI := [2.2, 0.4]
const APRONO := [0.9, 0.35]
## La luce attraversa in tanto, e nelle attese lunghe ripassa ogni tanto.
const PASSA := 2.0
const RIPASSA := 3.2

var modo := Modo.NERO
## Chi ti porta: &"lei" o &"bambini".
var chi: StringName = &"lei"
var breve := false

var _mat: ShaderMaterial
var _chiusi_da := 0.0
var _apertura := 0.0
var _luce_t := 0.0
var _ferma_da := -1.0
var _forza := 0.0
var _canto: Node

var _nero: ColorRect
var _scritta: Label
var _tween: Tween
var _giro := 0  # cresce a ogni richiesta: una schiarita in attesa non ferma quelle dopo


## Il velo attuale, creato (trasparente) se non c'è.
static func di(albero: SceneTree) -> Dissolvenza:
	var d := albero.root.get_node_or_null(NodePath(NOME)) as Dissolvenza
	if d == null or d.is_queued_for_deletion():
		d = Dissolvenza.new()
		d.name = NOME
		# Differito: la radice può essere occupata (per esempio durante un cambio di scena).
		albero.root.add_child.call_deferred(d)
	return d


## C'è un velo (per esempio lasciato dalla scena precedente)?
static func presente(albero: SceneTree) -> bool:
	var d := albero.root.get_node_or_null(NodePath(NOME))
	return d != null and not d.is_queued_for_deletion()


## Lo schermo è libero dal velo: non c'è, o è del tutto trasparente (per chi deve aspettare che si veda tutto, come la
## scena dello squalo all'inizio).
static func schermo_libero(albero: SceneTree) -> bool:
	var d := albero.root.get_node_or_null(NodePath(NOME)) as Dissolvenza
	return d == null or d.is_queued_for_deletion() or d.opacita() <= 0.001


func _init() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_nero = ColorRect.new()
	_nero.color = Color.BLACK
	_nero.modulate.a = 0.0
	_nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_nero)
	# Scritta piccola in basso a destra, per le attese lunghe a schermo nero.
	_scritta = Label.new()
	_scritta.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_scritta.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_scritta.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_scritta.offset_right = -56
	_scritta.offset_bottom = -40
	_scritta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_scritta.add_theme_font_override("font", StileMenu.barlow())
	_scritta.add_theme_font_size_override("font_size", 17)
	_scritta.add_theme_color_override("font_color", StileMenu.TESTO_SPENTO)
	_scritta.modulate.a = 0.0
	_nero.add_child(_scritta)


## Quanto è nero (0 trasparente, 1 nero).
func opacita() -> float:
	if modo == Modo.PALPEBRE:
		return 1.0 - smoothstep(0.1, 1.2, _apertura)
	return _nero.modulate.a


## Nero subito, senza dissolvenza.
func nero(testo := "") -> void:
	_ferma()
	_solo_nero()
	_nero.modulate.a = 1.0
	_scritta.text = testo
	_scritta.modulate.a = 1.0 if testo != "" else 0.0


## Dal trasparente al nero in [param durata] secondi. Si può aspettare con await.
func scurisci(durata := 0.8, testo := "") -> void:
	_ferma()
	_solo_nero()
	_scritta.text = testo
	_tween = _nuovo_tween()
	_tween.tween_property(_nero, ^"modulate:a", 1.0, durata * (1.0 - _nero.modulate.a))
	if testo != "":
		_tween.parallel().tween_property(_scritta, ^"modulate:a", 1.0, durata * 0.5).set_delay(durata * 0.5)
	_tween.finished.connect(scurito.emit)
	await scurito


## Dal nero al trasparente, dopo [param attesa_frame] frame disegnati (per lasciare alla scena
## nuova il tempo di prepararsi: shader, ombre, GI). Alla fine il velo si toglie.
func schiarisci(durata := 1.2, attesa_frame := 0) -> void:
	_ferma()
	_solo_nero()
	var giro := _giro
	var albero := Engine.get_main_loop() as SceneTree
	for i in attesa_frame:
		await albero.process_frame
	if giro != _giro:
		return  # nel frattempo è arrivata un'altra richiesta
	_tween = _nuovo_tween()
	_tween.tween_property(_scritta, ^"modulate:a", 0.0, minf(0.3, durata))
	_tween.parallel().tween_property(_nero, ^"modulate:a", 0.0, durata).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.finished.connect(queue_free)


func _nuovo_tween() -> Tween:
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	return t


# --- A occhi chiusi ----------------------------------------------------------------------------

## Hai gli occhi chiusi, da adesso. [param chi_ti_porta]: &"lei" (rosa) o &"bambini" (turchese). [param corta]: dalla
## seconda volta nello stesso punto.
func chiudi_occhi(chi_ti_porta: StringName = &"lei", corta := false) -> void:
	_ferma()
	modo = Modo.PALPEBRE
	chi = chi_ti_porta
	breve = corta
	_scritta.modulate.a = 0.0
	_nero.modulate.a = 1.0
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/ui/palpebre.gdshader")
	_nero.material = _mat
	_mat.set_shader_parameter(&"luce", LUCI.get(chi, LUCI[&"lei"]))
	_chiusi_da = 0.0
	_apertura = 0.0
	_luce_t = 0.0
	_ferma_da = -1.0
	_forza = 0.0
	_scrivi_palpebre()
	if chi == &"lei" and not breve and palpebre:
		_canto = Audio.suona(&"ninna_vicina" if preload("res://addons/audio/catalogo.gd").SUONI.has(&"ninna_vicina") else &"pausa_canto_a")


func occhi_chiusi() -> bool:
	return modo == Modo.PALPEBRE and _apertura <= 0.0


## Il mondo è pronto: quando è passato il tempo minimo la luce si ferma su di te, e gli occhi si aprono. Alla fine il velo si
## toglie. Si può aspettare con await.
func apri_occhi() -> void:
	if modo != Modo.PALPEBRE:
		await schiarisci(0.6)
		return
	var giro := _giro
	var albero := Engine.get_main_loop() as SceneTree
	var i := 1 if breve else 0
	var fermata := 0.0 if breve else 0.55
	while _chiusi_da < CHIUSI[i] - fermata:
		await albero.process_frame
		if giro != _giro:
			return
	if not breve:
		_ferma_da = 0.0
		luce_ferma.emit(fermata)
		if is_instance_valid(_canto):
			var tc := _nuovo_tween()
			tc.tween_property(_canto, ^"volume_db", -60.0, 0.5)
			tc.tween_callback(_canto.stop)
		while _ferma_da < fermata:
			await albero.process_frame
			if giro != _giro:
				return
	fessura.emit()
	_tween = _nuovo_tween()
	var durata: float = APRONO[i]
	if breve:
		_tween.tween_method(_apri_a, 0.0, 1.4, durata).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	else:
		# la prima volta a metà, si richiudono quasi, poi davvero
		_tween.tween_method(_apri_a, 0.0, 0.30, durata * 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween.tween_method(_apri_a, 0.30, 0.05, durata * 0.17).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween.tween_method(_apri_a, 0.05, 1.4, durata * 0.53).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var fine := _tween
	await fine.finished
	if giro == _giro:
		aperti.emit()
		queue_free()


func _apri_a(v: float) -> void:
	_apertura = v


func _process(delta: float) -> void:
	if modo != Modo.PALPEBRE:
		return
	# (mentre la scena cambia il gioco si ferma un attimo: la luce non salta, riprende da dov'era)
	var dt := minf(delta, 1.0 / 20.0)
	_chiusi_da += dt
	_luce_t += dt
	if _ferma_da >= 0.0:
		_ferma_da += dt
	_scrivi_palpebre()


## La luce attraversa da sinistra a destra, piano, e nelle attese lunghe ripassa; quando il mondo è pronto si ferma davanti
## a te e si spegne.
func _scrivi_palpebre() -> void:
	var dove := Vector2.ZERO
	var voluta := 0.0
	if _ferma_da >= 0.0:
		var da: Vector2 = _mat.get_shader_parameter(&"dove")
		dove = da.lerp(Vector2.ZERO, 0.12)
		voluta = 1.0 - smoothstep(0.3, 0.55, _ferma_da)
	elif breve:
		dove = Vector2(lerpf(-0.7, 0.9, _luce_t / 0.5), 0.0)
		voluta = 0.7 * sin(PI * clampf(_luce_t / 0.45, 0.0, 1.0))
		if _luce_t > 1.2:
			voluta = _passata(_luce_t - 1.2, dove)
			dove = _strada(_luce_t - 1.2)
	else:
		dove = _strada(_luce_t - 0.15)
		voluta = _passata(_luce_t - 0.15, dove)
	_forza = voluta
	_mat.set_shader_parameter(&"tempo", _luce_t)
	_mat.set_shader_parameter(&"dove", dove)
	_mat.set_shader_parameter(&"forza", clampf(_forza, 0.0, 1.0) if not DisegnoPastello.fermi else 0.25)
	_mat.set_shader_parameter(&"apertura", _apertura)


static func _strada(t: float) -> Vector2:
	var k := clampf(fposmod(t, RIPASSA) / PASSA, 0.0, 1.0) if t >= 0.0 else 0.0
	return Vector2(lerpf(-1.05, 1.05, k), 0.04 * sin(k * 9.0))


static func _passata(t: float, _dove: Vector2) -> float:
	return sin(PI * clampf(fposmod(t, RIPASSA) / PASSA, 0.0, 1.0)) if t >= 0.0 else 0.0


## Torna il velo nero di sempre.
func _solo_nero() -> void:
	if modo == Modo.PALPEBRE:
		_nero.modulate.a = opacita()
		_nero.material = null
		modo = Modo.NERO


func _ferma() -> void:
	_giro += 1
	if _tween and _tween.is_valid():
		_tween.kill()
		scurito.emit()
	_tween = null
