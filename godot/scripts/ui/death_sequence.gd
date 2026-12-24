class_name DeathSequence
extends CanvasLayer
## Sequenza di morte. Si salta tenendo premuto "skip" (Spazio, E o Invio; A sul joypad) per
## [member hold_to_skip] secondi. Alla fine emette [signal finished]: GameState ricarica il
## livello dall'ultimo checkpoint e poi chiama fade_in().
## - Se ti prende lei (causa &"medusa", con la medusa nel gruppo "medusa_che_prende"): la camera
##   viene tirata verso il suo viso mentre la fauce si apre e l'occhio si riempie di vene (lo fa
##   la medusa, MedusaStatue.attacca()), lampo rosso al morso, poi nero; sopra, il jumpscare
##   (JumpscareGlitch: glitch dello schermo, scosse, il suo urlo).
## - Le altre cause (la caduta nella torre): la camera cade, lampo rosso, poi nero ([constant DURATA_CADUTA] s).

signal finished(skipped: bool)

## Durata della sequenza se non viene saltata (s).
@export var duration := 5.0
## Secondi da tenere premuto per saltarla.
@export var hold_to_skip := 1.0
## Durata della dissolvenza dal nero dopo la ripartenza (s).
@export var fade_in_time := 0.6

## Causa della morte (per scegliere in futuro la scena giusta).
var cause: StringName = &"generico"
## Dalla seconda morte di fila allo stesso checkpoint (GameState.morti_al_checkpoint) la scena dura [constant DURATA_BREVE]
## s: la presa com'è fino al morso (1 s, a tempo con il suono "morso" e la fauce, Audio.MORSO_COLPO), poi subito nero
## (ripartenze, parte B). La prima resta intera.
var breve := false
const DURATA_BREVE := 1.1
## Chi cade: niente da vedere dopo il nero, si riparte presto (prima 5 s, con una scritta provvisoria).
const DURATA_CADUTA := 1.7
## Vero: la presa e la caduta della 0.6.1 (dieci raffiche, tremito, camera che crolla).
static var presa_061 := false
var elapsed := 0.0
var hold := 0.0

var _done := false
var _fading_in := false
var _flash: ColorRect
var _black: ColorRect
var _hint: Label
var _bar: ProgressBar
# Lei che ti prende, e da dove partiva la camera.
var _lei: Node3D
var _camera_da := Transform3D.IDENTITY
var _ripresa: Ripresa
var _fatti := {}


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_flash = _rect(Color(0.6, 0.0, 0.0, 0.0))
	_black = _rect(Color(0, 0, 0, 0))
	if cause == &"caduta":
		duration = minf(duration, DURATA_CADUTA)
	if breve:
		duration = DURATA_BREVE
	if cause == &"medusa":
		_lei = get_tree().get_first_node_in_group(&"medusa_che_prende") as Node3D
		# Il jumpscare: glitch, scosse e il suo urlo (addons/grafica/jumpscare_glitch.gd).
		add_child(JumpscareGlitch.new())
	var p := RegiaCamera.giocatore()
	if p:
		_camera_da = p.camera.global_transform
	_hint = _label("", 0.88, 18)
	# (il tasto del dispositivo in uso: Spazio o A, e cambia se si passa dall'uno all'altro)
	_hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_aggiorna_invito()
	_hint.visible = not breve and presa_061
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.anchor_left = 0.4
	_bar.anchor_right = 0.6
	_bar.anchor_top = 0.92
	_bar.anchor_bottom = 0.92
	_bar.offset_bottom = 6
	_bar.visible = not breve and presa_061
	add_child(_bar)


func _process(delta: float) -> void:
	if _fading_in:
		_black.color.a = move_toward(_black.color.a, 0.0, delta / maxf(fade_in_time, 0.01))
		if _black.color.a <= 0.0:
			queue_free()
		return
	if _done:
		return
	elapsed += delta
	if _lei and is_instance_valid(_lei):
		# Il morso dopo un attimo: lampo, poi nero.
		var lampo := clampf(1.0 - absf(elapsed - 1.0) / 0.35, 0.0, 1.0) * 0.6
		if not presa_061:
			# (il rosso scatta col morso, non prima: fino a lì c'è la sua iride)
			lampo = 0.4 * clampf(1.0 - (elapsed - 1.0) / 0.22, 0.0, 1.0) if elapsed >= 1.0 else 0.0
		_flash.color.a = 0.0 if Grafica.valore("riduci_lampi") else lampo
		_black.color.a = smoothstep(1.0, 1.08, elapsed) if breve else smoothstep(1.1, 2.0, elapsed)
		_camera_medusa()
	else:
		_flash.color.a = clampf(1.0 - elapsed / 0.8, 0.0, 1.0) * 0.55 if presa_061 else 0.0
		_black.color.a = smoothstep(0.5, 1.05, elapsed) if breve else smoothstep(1.0, 1.4, elapsed)
		_animate_camera()
	_aggiorna_invito()
	if Input.is_action_pressed(&"skip"):
		hold += delta
	else:
		hold = maxf(0.0, hold - delta * 2.0)
	_bar.value = hold / hold_to_skip
	# (l'invito a saltare compare solo se si preme: scritto sopra la sua iride rovinava tutto)
	if not presa_061:
		_hint.visible = hold > 0.0
		_bar.visible = hold > 0.0
	if hold >= hold_to_skip:
		_finish(true)
	elif elapsed >= duration:
		_finish(false)


## Salta subito alla fine (per test e debug).
func skip() -> void:
	if not _done:
		_finish(true)


## Dissolvenza dal nero dopo la ripartenza, poi la sequenza si chiude.
func fade_in() -> void:
	_done = true
	_fading_in = true
	_black.color.a = 1.0
	_hint.visible = false
	_bar.visible = false


func _finish(skipped: bool) -> void:
	_done = true
	_black.color.a = 1.0
	_flash.color.a = 0.0
	_hint.visible = false
	_bar.visible = false
	finished.emit(skipped)


## Lei ti prende: la camera va davanti al suo viso, poi la fauce. La muove RegiaCamera (scena «morte»), che la ridà da sé
## alla ripartenza.
func _camera_medusa() -> void:
	if RegiaCamera.giocatore() == null:
		return
	if _lei.has_meta(&"camera_morte"):
		# (le pozze, modo MANO: ti trascina. La camera cade verso il grigliato accanto alla caviglia, poi è tirata fino al
		# bordo della pozza, sopra il pelo, e guarda il braccio che rientra; AcquaDiLei.camera_morte_mano)
		var cm: Array = _lei.get_meta(&"camera_morte")
		var caduta: Vector3 = cm[0]
		var arrivo_m: Vector3 = cm[1]
		var bersaglio: Vector3 = cm[2]
		var k1 := smoothstep(0.0, 0.35, elapsed)          # cade
		var k2 := smoothstep(0.3, 0.95, elapsed)          # trascinata
		var pos_m := _camera_da.origin.lerp(caduta, k1).lerp(arrivo_m, k2)
		# (trascinata passa alta sopra le braccia e i tentacoli stesi sul grigliato, e scende al pelo solo alla fine)
		pos_m.y += 0.35 * sin(PI * k2) * (1.0 - smoothstep(0.75, 0.95, elapsed) * 0.0)
		# (strattoni mentre è trascinata)
		var strappo := Vector3(0.0, 0.03 * sin(elapsed * 31.0), 0.0) * k2 * (1.0 - k2) * 4.0
		var giu := Vector3(-_camera_da.basis.z.x, -1.6, -_camera_da.basis.z.z).normalized()   # cadendo guarda a terra
		# (si gira presto verso la pozza: a 0,7 s guarda già il liquido, la mano e il braccio sono di lato)
		var kd := smoothstep(0.25, 0.6, elapsed)
		var dir := (-_camera_da.basis.z).slerp(giu, k1 * (1.0 - kd)).slerp((bersaglio - pos_m).normalized(), kd).normalized()
		if absf(dir.y) > 0.99:
			dir = (dir + Vector3(0.0, 0.0, 0.05)).normalized()
		RegiaCamera.scena(&"morte", Transform3D(Basis.looking_at(dir, Vector3.UP), pos_m + strappo))
		return
	var viso: Vector3 = _lei.call(&"get_eye_position") if _lei.has_method(&"get_eye_position") else _lei.global_position + Vector3.UP * 1.6
	var bocca := viso + Vector3.DOWN * 0.22
	var verso := _camera_da.origin - bocca
	verso.y = maxf(verso.y, 0.0)
	var arrivo := bocca + verso.normalized() * 0.6
	if presa_061:
		var t := smoothstep(0.0, 0.95, elapsed)
		var pos := _camera_da.origin.lerp(arrivo, t)
		var tremito := Vector3(sin(elapsed * 53.0), sin(elapsed * 47.0 + 1.3), 0.0) * 0.012 * t
		if pos.distance_to(bocca) > 0.05:
			RegiaCamera.scena(&"morte", Ripresa.posa(pos + tremito, bocca))
		return
	# È lei che ti gira il viso: prima un colpo solo, poi piano, come a un bambino, finché sei davanti alla sua iride;
	# un decimo di fotografia; il morso, a tempo col suono (Audio.MORSO_COLPO, 1 s) e con la fauce.
	var piano := smoothstep(0.10, 0.90, elapsed)
	var morso := clampf((elapsed - 1.0) / 0.05, 0.0, 1.0)
	var guardavo := _camera_da.origin - _camera_da.basis.z * maxf(_camera_da.origin.distance_to(viso), 0.5)
	var dove := guardavo.lerp(viso, piano).lerp(bocca, morso)
	var posa_ora := _camera_da.origin.lerp(arrivo, piano).lerp(bocca + verso.normalized() * 0.46, morso)
	var campo := lerpf(lerpf(float(Grafica.valore("fov")), 46.0, piano), 84.0, morso)
	# (la testa si piega un poco dalla parte delle sue dita, e si raddrizza al morso)
	RegiaCamera.scena(&"morte", Ripresa.posa(posa_ora, dove, 7.0 * piano * (1.0 - morso)), campo)
	RegiaCamera.fuoco(maxf(posa_ora.distance_to(viso), 0.2), piano * (1.0 - morso), 0.0)
	_a_tempo(0.0, func(): RegiaCamera.colpo(_nella_camera(viso), 4.0, 9.0))
	_a_tempo(0.1, func():
		Lente.condensa(0.45, Vector2.DOWN, 0.8, Color(1.0, 0.45, 0.75) * 0.6)
		Lente.lati(0.9, 0.6)
		Pupilla.ferisci(0.7))
	_a_tempo(1.0, func():
		Lente.condensa(0.0, Vector2.DOWN, 0.0)
		Lente.lati(0.0)
		RegiaCamera.scia(1.0, 0.0))
	_a_tempo(1.05, func(): Lente.pelo(1.0, Vector2.UP, 0.5, Color(0.62, 0.22, 0.42)))


## Chi cade muore come si è svegliato: un colpo, l'orizzonte che va giù di lato, e l'acqua che copre l'occhio.
func _animate_camera() -> void:
	if presa_061:
		var t := smoothstep(0.0, 1.1, elapsed)
		RegiaCamera.scena(&"morte", _camera_da * Transform3D(Basis.from_euler(Vector3(0.25 * t, 0.0, 1.2 * t)), Vector3(0.0, -1.15 * t, 0.0)))
		return
	if _ripresa == null:
		var avanti := (-_camera_da.basis.z * Vector3(1, 0, 1)).normalized()
		if avanti.length_squared() < 0.5:
			avanti = Vector3.FORWARD
		var o := _camera_da.origin
		var campo := float(Grafica.valore("fov"))
		_ripresa = Ripresa.da([
			{"t": 0.0, "pos": o, "guarda": o - _camera_da.basis.z * 3.0, "campo": campo},
			{"t": 0.42, "pos": o + avanti * 0.25 + Vector3.DOWN * 1.42, "guarda": o + avanti * 3.0 + Vector3.DOWN * 1.35, "rollio": 78.0, "curva": &"cade"},
			{"t": 0.60, "pos": o + avanti * 0.28 + Vector3.DOWN * 1.40, "rollio": 72.0, "curva": &"svelta"},
			{"t": 0.95, "pos": o + avanti * 0.28 + Vector3.DOWN * 1.43, "rollio": 78.0}])
	_ripresa.applica(&"morte", elapsed)
	_a_tempo(0.0, func(): RegiaCamera.scia(1.0, 0.0))
	_a_tempo(0.42, func():
		RegiaCamera.colpo(Vector3.UP, 2.5, 4.0)
		RegiaCamera.scia(0.0, 0.1))
	_a_tempo(0.55, func(): Lente.pelo(1.0, Vector2.RIGHT, 0.6))


## Una volta sola, quando la scena passa per [param t] secondi.
func _a_tempo(t: float, fai: Callable) -> void:
	if elapsed >= t and not _fatti.has(t):
		_fatti[t] = true
		fai.call()


## Il verso di un punto del mondo, nello spazio della camera (per RegiaCamera.colpo).
func _nella_camera(punto: Vector3) -> Vector3:
	return (_camera_da.affine_inverse() * punto).normalized()


func _rect(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


## «Tieni premuto … per saltare» col tasto del dispositivo in uso (Tasti).
func _aggiorna_invito() -> void:
	var t := Lingua.t("Tieni premuto %s per saltare") % Tasti.primo(&"skip")
	if _hint.text != t:
		_hint.text = t


func _label(text: String, y_anchor: float, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.anchor_right = 1.0
	l.anchor_top = y_anchor
	l.anchor_bottom = y_anchor
	l.offset_top = -20
	l.offset_bottom = 20
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l
