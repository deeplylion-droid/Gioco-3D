extends Node
## Le ombre che si rifacevano da sole, a ogni fotogramma, anche con tutto fermo: nella torre 7.000 disegni e 28 milioni di triangoli.
##
## Il motore (Godot 4.7.2, LightStorage::shadow_atlas_update_light) dà a ogni luce con l'ombra un posto nell'atlante, grande quanto lei
## è grande sullo schermo; finiti i posti grandi gliene dà uno più piccolo. Da lì ne cerca uno migliore a ogni fotogramma, e finché non
## lo trova non segna più che l'ombra è stata rifatta: basta che qualcosa si muova una volta nella sua portata, e quell'ombra si rifà
## per sempre. Succede appena in vista ci sono più di quattro o cinque lampade con l'ombra.
##
## Qui, quando le ombre continuano a rifarsi, si svuotano i posti piccoli: nello stesso fotogramma il motore li ridà da capo, nello
## stesso ordine, e disegna quelle ombre una volta sola. Le luci, i posti e le ombre sono gli stessi, l'immagine non cambia. Se non è
## servito, perché qualcosa si muove davvero, si riprova sempre più di rado. Prova: tests/prova_ombre_atlante.gd.

## Fotogrammi di fila con ombre rifatte prima di provarci, e quanti se ne guardano dopo (i primi tre rifanno tutto per forza).
const CONFERMA := 12
const DOPO := 9
const SCARTATI := 3
## È servita se le ombre rifatte calano almeno così.
const SERVE := 0.85
## I secondi fra una volta e l'altra: se serve, e al più se non serve.
const PRESTO := 0.5
const TARDI := 6.0
## I posti di un quadrante per ogni voce di Viewport.PositionalShadowAtlasQuadrantSubdiv.
const POSTI := [0, 1, 4, 16, 64, 256, 1024]

## L'interruttore, per confrontare: OMBRE_A_RIPOSO=0 nell'ambiente, o «godot -- senza_ombre_a_riposo».
static var attiva := OS.get_environment("OMBRE_A_RIPOSO") != "0" and not OS.get_cmdline_user_args().has("senza_ombre_a_riposo")

## Quante volte è servita, e quante no (per le prove).
var servite := 0
var inutili := 0
var _vista: RID
var _ultimo := 0
var _di_fila := 0
var _meno := 0
var _prima := 0
var _guarda := 0
var _attesa := 0.0
var _riprova := PRESTO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 2000
	_vista = get_viewport().get_viewport_rid()
	set_process(DisplayServer.get_name() != "headless")
	get_tree().node_added.connect(_su_nodo)


## Le particelle non fanno ombra, dovunque nascano (nella sala lo faceva già OmbreFerme): sono gocce e bolle di un centimetro, e bastava che
## ce ne fosse un getto vicino a una lampada perché la sua ombra si rifacesse sempre.
func _su_nodo(n: Node) -> void:
	if attiva and (n is GPUParticles3D or n is CPUParticles3D):
		_senza_ombra.call_deferred(n.get_instance_id())


func _senza_ombra(id: int) -> void:
	var g := instance_from_id(id) as GeometryInstance3D
	if g:
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_attesa -= delta
	# (si conta per fotogrammi disegnati davvero: con la finestra ridotta a icona, o dietro un caricamento, non se ne disegnano)
	if not attiva or Engine.get_frames_drawn() == _ultimo:
		return
	_ultimo = Engine.get_frames_drawn()
	var n := RenderingServer.viewport_get_render_info(_vista, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW,
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	if _guarda > 0:
		_guarda -= 1
		if _guarda < DOPO - SCARTATI:
			_meno = mini(_meno, n)
		if _guarda == 0:
			var si := _meno < _prima * SERVE
			servite += int(si)
			inutili += int(not si)
			_riprova = PRESTO if si else minf(_riprova * 2.0, TARDI)
			_attesa = _riprova
			_di_fila = 0
		return
	if n == 0:
		_di_fila = 0
		return
	_meno = n if _di_fila % CONFERMA == 0 else mini(_meno, n)
	_di_fila += 1
	if _di_fila >= CONFERMA and _di_fila % CONFERMA == 0 and _attesa <= 0.0:
		_prima = _meno
		_meno = 1 << 30
		_guarda = DOPO
		_svuota()


## Svuota i quadranti dell'atlante coi posti più piccoli dei più grandi: il motore dimentica chi c'era, e li ridà subito.
func _svuota() -> void:
	var vp := get_viewport()
	var posti := []
	for q in 4:
		posti.append(POSTI[vp.get_positional_shadow_atlas_quadrant_subdiv(q)])
	var grandi := 1 << 30
	for p: int in posti:
		if p > 0:
			grandi = mini(grandi, p)
	for q in 4:
		if posti[q] > grandi:
			RenderingServer.viewport_set_positional_shadow_atlas_quadrant_subdivision(_vista, q, 0)
	for q in 4:
		if posti[q] > grandi:
			RenderingServer.viewport_set_positional_shadow_atlas_quadrant_subdivision(_vista, q, posti[q])
