class_name FacciaCera
extends Node
## La faccia di cera del cubo (visione «bambini e squalo», intervento 6): il sorriso è disegnato col pastello e lui lo rifà, ogni volta
## che lo rivedi è un po' diverso (cambia solo quando non lo vedi). Se lo bagni cola in meno di mezzo secondo: si ferma, si tocca
## dove c'era il sorriso, ti dà le spalle e se ne va camminando. La volta dopo è storta, rifatta in fretta. Mai dolore: non grida e
## non cade. Si mette come figlio del Bambino col cubo; quello che ricorda è di tutta la partita (statico, si salva coi
## checkpoint di BambinoSfuggita e si azzera con StatoStoria).
##
## La fiducia: scappa a 9 m, poi a 7,5, poi a 6, poi a 4,5; bagnandolo ne aggiunge 3 ([method distanza]).
## Per tornare alla faccia fissa: [member attiva] = false (e il getto non gli fa niente).

signal lavata

const FACCE := preload("res://assets/models/bambini/firme/facce_cera.png")
const PULITA := preload("res://assets/models/bambini/firme/faccia_pulita.png")
## Secondi di getto perché coli del tutto.
const TEMPO := 0.4
const STORTA := 6

static var attiva := true
static var quale := 0
static var incontri := 0
static var lavaggi := 0

var scioglie := 0.0
var _voluta := 0.0
var _bagnato_ms := -10000
var _fatto := false
var _b: Bambino
var bersaglio: WaterHitbox


static func azzera() -> void:
	quale = 0
	incontri = 0
	lavaggi = 0


static func stato() -> Array:
	return [quale, incontri, lavaggi]


static func rimetti(s: Array) -> void:
	if s.size() == 3:
		quale = int(s[0])
		incontri = int(s[1])
		lavaggi = int(s[2])


## A che distanza scappa adesso (m).
static func distanza() -> float:
	return maxf(4.5, 9.0 - 1.5 * maxi(incontri - 1, 0)) + 3.0 * mini(lavaggi, 2)


## Un incontro nuovo: una faccia diversa dall'ultima (la prima è quella di sempre; dopo un lavaggio quella rifatta in fretta).
static func incontro() -> void:
	incontri += 1
	if incontri == 1:
		quale = 0
	elif quale >= STORTA:
		quale = STORTA + 1 if lavaggi < 2 else STORTA
	else:
		quale = [0, 1, 5, 2, 4, 3][(incontri - 1) % 6]


func _ready() -> void:
	_b = get_parent() as Bambino
	set_process(false)
	if not attiva or _b == null:
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	metti(quale)
	bersaglio = WaterHitbox.new()
	bersaglio.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
	bersaglio.name = "Testa"
	var cs := CollisionShape3D.new()
	var sf := SphereShape3D.new()
	sf.radius = 0.24
	cs.shape = sf
	bersaglio.add_child(cs)
	bersaglio.top_level = true
	add_child(bersaglio)
	bersaglio.water_hit.connect(_colpito)
	set_process(true)


func _firma() -> FirmaLuce:
	return _b.get_node_or_null(^"Firma") as FirmaLuce


## La faccia [param i] (0..7), asciutta.
func metti(i: int) -> void:
	var f := _firma()
	if f == null:
		return
	quale = i
	scioglie = 0.0
	_voluta = 0.0
	_fatto = false
	for m in f._chiusi:
		m.set_shader_parameter(&"facce_tex", FACCE)
		m.set_shader_parameter(&"pulita_tex", PULITA)
		m.set_shader_parameter(&"faccia", i)
		m.set_shader_parameter(&"scioglie", 0.0)


func _colpito(_litri: float, _dove: Vector3, _verso: Vector3) -> void:
	if not _b.is_visible_in_tree() or _b.e_rivelato:
		return
	_bagnato_ms = Time.get_ticks_msec()


func _process(delta: float) -> void:
	if _b._piedi.is_empty() or not _b.is_visible_in_tree():
		return
	var sk := _b._piedi[0][1] as Skeleton3D
	bersaglio.global_position = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin + _b.global_basis.y * 0.17
	if _bagnato_ms > 0 and bersaglio.is_being_hit(0.12):
		if _voluta == 0.0:
			_b.suona(&"cera_cola")
		_voluta = minf(1.0, _voluta + delta / TEMPO)
	elif _voluta > 0.05:
		_voluta = minf(1.0, _voluta + delta * 0.10)       # (la cera calda continua a scendere un poco da sola)
	if absf(scioglie - _voluta) > 0.001:
		scioglie = _voluta
		_firma().imposta(&"scioglie", scioglie)
	if scioglie >= 0.95 and not _fatto:
		_fatto = true
		lavaggi += 1
		quale = STORTA
		lavata.emit()
