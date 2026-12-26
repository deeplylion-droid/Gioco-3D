class_name Dissolvenza
extends CanvasLayer
## Velo nero sopra tutto (gioco, HUD, post-processing e menu) che sopravvive ai cambi di scena:
## sta sotto la radice. Si scurisce prima di cambiare scena e si schiarisce quando la scena
## nuova è pronta, poi si toglie da solo. Ce n'è uno solo: Dissolvenza.di(get_tree()).
##
## Chi continua una partita non esce dal nero, si sveglia: [method chiudi_occhi] e [method apri_occhi] (interfaccia 5).

## Fine di una scurita (anche se interrotta da un'altra richiesta: chi aspetta non resta appeso).
signal scurito

const NOME := &"Dissolvenza"

var _occhi: Palpebre
var _nero: ColorRect
var _scritta: Label
var _tween: Tween
var _giro := 0  # cresce a ogni richiesta: una schiarita in attesa non ferma quelle dopo


## Il velo di adesso, anche se nell'albero ci entra solo alla fine del fotogramma ([method di]). Senza, chi guardava nello stesso
## fotogramma non lo trovava e nessuno lo toglieva più: dalla 0.7.0 alla 0.8.1 lo spot si sentiva e non si vedeva, perché il velo del
## vetro rotto gli restava davanti fino alla fine.
static var _attuale: Dissolvenza


## Il velo attuale, creato (trasparente) se non c'è.
static func di(albero: SceneTree) -> Dissolvenza:
	var d := _trova(albero)
	if d == null:
		d = Dissolvenza.new()
		d.name = NOME
		_attuale = d
		# Differito: la radice può essere occupata (per esempio durante un cambio di scena).
		albero.root.add_child.call_deferred(d)
	return d


static func _trova(albero: SceneTree) -> Dissolvenza:
	if is_instance_valid(_attuale) and not _attuale.is_queued_for_deletion():
		return _attuale
	var d := albero.root.get_node_or_null(NodePath(NOME)) as Dissolvenza
	return d if d != null and not d.is_queued_for_deletion() else null


## C'è un velo (per esempio lasciato dalla scena precedente)?
static func presente(albero: SceneTree) -> bool:
	return _trova(albero) != null


## Una scena aperta senza la schermata di caricamento (le scene di prova): il velo messo dal titolo lo toglie questo. Prima non lo
## toglieva nessuno, e dalla vasca dello show del menu di prova lo schermo restava nero per sempre.
static func apri_dopo_il_cambio(albero: SceneTree) -> void:
	if presente(albero):
		di(albero).schiarisci(1.2, 10)


## Lo schermo è libero dal velo: non c'è, o è del tutto trasparente (per chi deve aspettare che si veda tutto, come la
## scena dello squalo all'inizio).
static func schermo_libero(albero: SceneTree) -> bool:
	var d := _trova(albero)
	return d == null or d.opacita() <= 0.001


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
	if is_instance_valid(_occhi) and _occhi.visible:
		return maxf(_nero.modulate.a, 1.0 - smoothstep(0.1, 0.95, _occhi.apertura))
	return _nero.modulate.a


## Nero subito, senza dissolvenza.
func nero(testo := "") -> void:
	_ferma()
	_nero.modulate.a = 1.0
	_scritta.text = testo
	_scritta.modulate.a = 1.0 if testo != "" else 0.0


## Dal trasparente al nero in [param durata] secondi. Si può aspettare con await.
func scurisci(durata := 0.8, testo := "") -> void:
	_ferma()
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

## Hai gli occhi chiusi, da adesso (le stesse [Palpebre] della morte): chi continua una partita si sveglia.
func chiudi_occhi(colore := Palpebre.TURCHESE) -> void:
	_ferma()
	if not is_instance_valid(_occhi):
		_occhi = Palpebre.new()
		add_child(_occhi)
	_occhi.colore(colore)
	_occhi.chiudi()
	_occhi.luce_passo = 0.6
	_occhi.luce_meta = 0.7
	_nero.modulate.a = 0.0


## Si riaprono con un battito in [param secondi], e il velo si toglie. Si può aspettare con await.
func apri_occhi(secondi := 1.1) -> void:
	_ferma()
	if not is_instance_valid(_occhi):
		schiarisci(0.6)
		return
	_occhi.apri(secondi, true)
	while is_instance_valid(_occhi) and _occhi.visible:
		await (Engine.get_main_loop() as SceneTree).process_frame
	queue_free()


## Fra le ciglia, una macchia turchese fuori fuoco si stacca dal muro (dal punto [param da], nel mondo) e corre via.
func scappa(g: Player, da: Vector3) -> void:
	var cam := g.get_viewport().get_camera_3d()
	var schermo := g.get_viewport().get_visible_rect().size
	var qui := schermo * Vector2(0.62, 0.55)
	if cam and not cam.is_position_behind(da):
		var u := cam.unproject_position(da)
		if Rect2(Vector2.ZERO, schermo).grow(200).has_point(u):
			qui = u
	var lato := 1.0 if qui.x > schermo.x * 0.5 else -1.0
	var m := TextureRect.new()
	var t := GradientTexture2D.new()
	t.gradient = Gradient.new()
	t.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	t.gradient.colors = PackedColorArray([Color(TreMani.TURCHESE * 0.8, 0.85), Color(TreMani.TURCHESE * 0.6, 0.40), Color(TreMani.TURCHESE * 0.5, 0.0)])
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	m.texture = t
	m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.size = Vector2(210, 300)
	m.position = qui - m.size * 0.5
	add_child(m)
	move_child(m, 0)
	var tw := create_tween().set_parallel()
	tw.tween_property(m, ^"position:x", qui.x + lato * schermo.x * 0.75 - 105.0, 0.75).set_delay(0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(m, ^"size", Vector2(120, 190), 0.75).set_delay(0.38)
	tw.tween_property(m, ^"modulate:a", 0.0, 0.25).set_delay(0.95)
	var dove := da + Vector3.DOWN * 0.5
	var via := g.global_basis.x * lato
	Audio.suona(&"pastello_rotola", dove)
	for i in 7:
		var passo := create_tween()
		passo.tween_interval(0.30 + 0.19 * i)
		passo.tween_callback(func(): Audio.suona(&"passo_bambino_muta", dove + via * 0.55 * i, 2.0 - 1.6 * i))


func _ferma() -> void:
	_giro += 1
	if _tween and _tween.is_valid():
		_tween.kill()
		scurito.emit()
	_tween = null
