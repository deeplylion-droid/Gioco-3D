extends Node
## Le ombre che si rifacevano da sole, a ogni fotogramma, anche con tutto fermo: nella torre 7.000 disegni e 28 milioni di triangoli.
##
## Il motore (Godot 4.7.2, LightStorage::shadow_atlas_update_light) dà a ogni luce con l'ombra un posto nell'atlante, grande quanto lei
## è grande sullo schermo; finiti i posti grandi gliene dà uno più piccolo. Da lì ne cerca uno migliore a ogni fotogramma, e finché non
## lo trova non segna più che l'ombra è stata rifatta: basta che qualcosa si muova una volta nella sua portata, e quell'ombra si rifà
## per sempre. Succede appena in vista ci sono più di quattro o cinque lampade con l'ombra.
##
## Qui, quando le ombre continuano a rifarsi, si svuotano i posti piccoli: nello stesso fotogramma il motore li ridà da capo e disegna
## quelle ombre una volta sola. Prima i più piccoli e al fotogramma dopo quelli di mezzo: per mezzo secondo chi ha appena preso un posto non
## ne cerca un altro, e così ognuno torna in uno grande come il suo. Le luci, i posti e le ombre sono gli stessi, l'immagine non cambia.
## Se non è servito, perché qualcosa si muove davvero, si riprova sempre più di rado. Prova: tests/squadre/tecnica/test_ombre_a_riposo.gd.

## Fotogrammi di fila con ombre rifatte prima di provarci, e quanti se ne guardano dopo (i primi tre rifanno tutto per forza).
const CONFERMA := 12
const DOPO := 9
const SCARTATI := 3
## È servita se le ombre rifatte calano almeno così.
const SERVE := 0.85
## I secondi fra una volta e l'altra: se serve, e al più se non serve.
const PRESTO := 0.5
const TARDI := 6.0
## I due quadranti si svuotano a meno di tanti ms l'uno dall'altro (il mezzo secondo del motore, shadow_atlas_realloc_tolerance_msec). A
## fotogrammi più lenti di così, sul renderer software, si svuotano insieme: qualche luce si scambia di posto, e la sua ombra è un filo più
## fine o più grossa.
const SUBITO_DOPO := 400
## I posti di un quadrante per ogni voce di Viewport.PositionalShadowAtlasQuadrantSubdiv.
const POSTI := [0, 1, 4, 16, 64, 256, 1024]

## L'interruttore, per confrontare: OMBRE_A_RIPOSO=0 nell'ambiente, o «godot -- senza_ombre_a_riposo».
## (si legge in _ready e non qui: una classe che calcola mentre si carica può fermare i caricamenti nel thread)
static var attiva := true

## Quante volte è servita, e quante no (per le prove).
var servite := 0
var inutili := 0
var _vista: RID
var _ultimo := 0
var _ultimo_ms := 0
var _da_svuotare: Array[int] = []   # i quadranti, uno per fotogramma
var _di_fila := 0
var _meno := 0
var _prima := 0
var _guarda := 0
var _attesa := 0.0
var _riprova := PRESTO
var _invano := 0   # quante se ne rifacevano l'ultima volta che non è servita (0: è servita)


func _ready() -> void:
	if OS.get_environment("OMBRE_A_RIPOSO") == "0" or OS.get_cmdline_user_args().has("senza_ombre_a_riposo"):
		attiva = false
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
	var ora := Time.get_ticks_msec()
	var durata := ora - _ultimo_ms
	_ultimo_ms = ora
	if not _da_svuotare.is_empty():
		_svuota(_da_svuotare.pop_front())
		return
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
			_invano = 0 if si else _meno
			_di_fila = 0
		return
	if n == 0:
		_di_fila = 0
		return
	_meno = n if _di_fila % CONFERMA == 0 else mini(_meno, n)
	_di_fila += 1
	if _di_fila % CONFERMA != 0:
		return
	if _invano > 0 and absi(_meno - _invano) > _invano * (1.0 - SERVE):
		# (non è più la scena di prima: chi si muoveva se n'è andato, o si guarda altrove)
		_riprova = PRESTO
		_attesa = 0.0
		_invano = 0
	if _attesa <= 0.0:
		_prima = _meno
		_meno = 1 << 30
		_guarda = DOPO
		_da_svuotare = _quadranti_piccoli()
		while not _da_svuotare.is_empty():
			_svuota(_da_svuotare.pop_front())
			if durata < SUBITO_DOPO:
				break


## I quadranti dell'atlante coi posti più piccoli dei più grandi, dal più fitto.
func _quadranti_piccoli() -> Array[int]:
	var posti := range(4).map(func(q: int) -> int: return POSTI[get_viewport().get_positional_shadow_atlas_quadrant_subdiv(q)])
	var usati := posti.filter(func(p: int) -> bool: return p > 0)
	var out: Array[int] = []
	for q in 4:
		if not usati.is_empty() and posti[q] > usati.min():
			out.append(q)
	out.sort_custom(func(a: int, b: int) -> bool: return posti[a] > posti[b])
	return out


## Il motore dimentica chi c'era nel quadrante [param q], e nel fotogramma che sta per disegnare gli ridà un posto.
func _svuota(q: int) -> void:
	var posti: int = POSTI[get_viewport().get_positional_shadow_atlas_quadrant_subdiv(q)]
	RenderingServer.viewport_set_positional_shadow_atlas_quadrant_subdivision(_vista, q, 0)
	RenderingServer.viewport_set_positional_shadow_atlas_quadrant_subdivision(_vista, q, posti)
