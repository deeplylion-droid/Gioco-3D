class_name GuidaLumini
extends Node
## Decide quale lumino si accende e quando (RegiaLuce.lumini). Dopo il blackout, se resti fermo al buio per
## [constant FERMO] secondi, si accende quello più vicino sulla strada che devi ancora fare. Mai due in quattro minuti, mai
## più di sette a partita, mai indietro. Il regista può chiederne uno quando sei smarrito: RegiaLuce.lumini.chiedi().
## Un lumino si accende in vista solo col suo clic; se lo spegni col getto, il prossimo lo trovi già acceso, col cerotto.

signal acceso(lumino: LuminoNotte)

const FERMO := 8.0
const RAGGIO := 9.0
const PAUSA := 240.0
const MASSIMO := 7

var quanti := 0
## Il regista lo spegne nelle scene sue (silenzio, inseguimento).
var automatica := true
var _ultimo := -1
var _da_ultimo := PAUSA
var _fermo := 0.0
var _debito := false


func _process(delta: float) -> void:
	_da_ultimo += delta
	var p := GameState.player
	if not LuminoNotte.attivi or p == null or not is_instance_valid(p) or not p.is_inside_tree() or GameState.is_dying \
			or GameState.luci != GameState.Luci.BLACKOUT:
		_fermo = 0.0
		return
	if _debito:
		_accendi_il_prossimo_col_cerotto(p)
	if not automatica:
		return
	# (fermo: anche se si guarda intorno, ma non se sta usando il getto o parlando con un pannello)
	var v := p.velocity
	v.y = 0.0
	_fermo = _fermo + delta if v.length() < 0.15 and p.is_on_floor() else 0.0
	if _fermo > FERMO:
		_fermo = 0.0
		chiedi()


## Accende il lumino giusto per dove sta il giocatore adesso. Falso se non ce n'è uno, o se è troppo presto.
func chiedi(raggio := RAGGIO) -> bool:
	if not LuminoNotte.attivi or quanti >= MASSIMO or _da_ultimo < PAUSA or GameState.player == null:
		return false
	var l := _il_prossimo(GameState.player.global_position, raggio)
	if l == null:
		return false
	_segna(l)
	l.accendi()
	return true


func _segna(l: LuminoNotte) -> void:
	quanti += 1
	_ultimo = l.ordine
	_da_ultimo = 0.0
	if not l.spenta_col_getto.is_connected(_su_spenta):
		l.spenta_col_getto.connect(_su_spenta)
	acceso.emit(l)


func _il_prossimo(da: Vector3, raggio: float) -> LuminoNotte:
	var scelto: LuminoNotte = null
	for n in get_tree().get_nodes_in_group(LuminoNotte.GRUPPO):
		var l := n as LuminoNotte
		if l == null or l.solo_vetro or l.acceso or l.spenta_da_te or l.ordine <= _ultimo or not l.is_visible_in_tree():
			continue
		if l.global_position.distance_to(da) > raggio or absf(l.global_position.y - da.y) > 3.0:
			continue
		if scelto == null or l.global_position.distance_to(da) < scelto.global_position.distance_to(da):
			scelto = l
	return scelto


## Quella dopo una spenta da te è già accesa prima che la si veda.
func _accendi_il_prossimo_col_cerotto(p: Player) -> void:
	var l := _il_prossimo(p.global_position, 40.0)
	if l == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam and cam.is_position_in_frustum(l.global_position):
		return
	_debito = false
	_segna(l)
	l.con_cerotto()


func _su_spenta() -> void:
	_debito = true


## Una partita nuova.
func azzera() -> void:
	quanti = 0
	_ultimo = -1
	_da_ultimo = PAUSA
	_fermo = 0.0
	_debito = false
