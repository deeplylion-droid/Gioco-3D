class_name WaterHitbox
extends Area3D
## Bersaglio del getto d'acqua dello zaino-pompa (livello fisico "bersagli_acqua").
## Serve una CollisionShape3D figlia. Turbine, pulsanti e nemici si collegano a water_hit.
##
## Una sola lingua per i bersagli: scegli una [member classe] e ascolta [signal progresso] e [signal riuscito]
## invece di contare i litri da te:
##   var b := WaterHitbox.new()
##   b.classe = WaterHitbox.Classe.TENUTA     # tocco 0,5 l, tenuta 3 l, sforzo 8 l
##   b.progresso.connect(func(k): ...)        # 0-1: cresce colpendo, cala da solo di [member perdita] l/s
##   b.riuscito.connect(apri)                 # una volta; poi resta a 1 finché non chiami riarma()
## Con LIBERO (di serie) non cambia niente rispetto a prima: arriva solo water_hit.
## Se sta dentro o a fior di pelle di una cosa solida (un peluche, una leva), il getto si ferma sulla cosa: il bersaglio va messo nel gruppo
## [constant SOTTO_LA_PELLE], e WaterPack lo cerca lì sotto. Solo quelli del gruppo: gli enigmi di prima restano com'erano.
## Chi vuole sapere CHE acqua è arrivata legge [member miscuglio] dentro water_hit (WaterMix: chiara, sua, colorata).

## Colpito dal getto. [param amount]: litri arrivati in questo tick fisico.
## [param point]: punto d'impatto. [param direction]: direzione dell'acqua (normalizzata).
signal water_hit(amount: float, point: Vector3, direction: Vector3)
## Quanto manca, da 0 a 1 (solo se è cambiato, al più una volta a tick).
signal progresso(k: float)
## Colpito abbastanza: è fatta.
signal riuscito

const GRUPPO := &"bersagli_acqua"
const SOTTO_LA_PELLE := &"sotto_la_pelle"

enum Classe { LIBERO, TOCCO, TENUTA, SFORZO }
const LITRI := {Classe.LIBERO: 0.0, Classe.TOCCO: 0.5, Classe.TENUTA: 3.0, Classe.SFORZO: 8.0}

## Moltiplica l'acqua ricevuta (per bersagli più o meno sensibili).
@export var multiplier := 1.0
## Pulsanti e dischi: TOCCO. Valvola, leva, muso, viso: TENUTA. Paratie e turbine: SFORZO.
@export var classe := Classe.LIBERO:
	set(v):
		classe = v
		set_physics_process(v != Classe.LIBERO)
## Litri persi al secondo quando non è colpito.
@export var perdita := 1.0
## Se più di zero, i litri che servono al posto di quelli della classe (solo per i bersagli già tarati).
@export var litri_su_misura := 0.0
## Se falso l'acqua arriva (water_hit) ma non conta per il progresso.
@export var attivo := true

## Litri ricevuti in totale.
var total_received := 0.0
## L'acqua dell'ultimo colpo (WaterMix; vuoto = chiara).
var miscuglio := {}
## I litri che contano adesso per il progresso.
var litri := 0.0
var fatto := false
var _last_hit_msec := -100000
var _k_detto := 0.0
var _colpito_ora := false


func _init() -> void:
	collision_layer = Layers.WATER_TARGETS
	collision_mask = 0
	monitoring = false
	set_physics_process(false)


## Il bersaglio del gruppo [constant SOTTO_LA_PELLE] che sta dentro o a fior di pelle della cosa solida colpita in [param punto], o null: un
## peluche, un interruttore o una leva hanno il corpo solido davanti al loro bersaglio, e senza questo l'acqua si fermava lì.
static func sotto_la_pelle(spazio: PhysicsDirectSpaceState3D, punto: Vector3, raggio := 0.09) -> WaterHitbox:
	if _sonda == null:
		_sonda = PhysicsShapeQueryParameters3D.new()
		_sonda.shape = SphereShape3D.new()
		_sonda.collision_mask = Layers.WATER_TARGETS
		_sonda.collide_with_areas = true
		_sonda.collide_with_bodies = false
	(_sonda.shape as SphereShape3D).radius = raggio
	_sonda.transform = Transform3D(Basis.IDENTITY, punto)
	for r in spazio.intersect_shape(_sonda, 8):
		var b := r.collider as WaterHitbox
		if b and b.attivo and b.is_in_group(SOTTO_LA_PELLE):
			return b
	return null


static var _sonda: PhysicsShapeQueryParameters3D


func _enter_tree() -> void:
	add_to_group(GRUPPO)


func _ready() -> void:
	# (il motore accende da sé il passo di fisica a chi ce l'ha, dopo _init: senza questa riga lo farebbe a vuoto ogni bersaglio del gioco)
	set_physics_process(classe != Classe.LIBERO)


func receive_water(amount: float, point: Vector3, direction: Vector3, mix := {}) -> void:
	var a := amount * multiplier
	total_received += a
	miscuglio = mix
	_last_hit_msec = Time.get_ticks_msec()
	water_hit.emit(a, point, direction)
	if classe == Classe.LIBERO or not attivo or fatto:
		return
	_colpito_ora = true
	litri = minf(litri + a, soglia())
	_di()
	if litri >= soglia() - 0.0001:
		fatto = true
		riuscito.emit()


## I litri che servono.
func soglia() -> float:
	return litri_su_misura if litri_su_misura > 0.0 else LITRI[classe]


## Da 0 a 1.
func avanzamento() -> float:
	return clampf(litri / soglia(), 0.0, 1.0) if classe != Classe.LIBERO else _dichiarato


var _dichiarato := 0.0


## Per chi tiene già il suo conto (una paratia che si apre a tempo, un pulsante che si rilascia): dice a che punto è, e
## il mirino e RispostaBersaglio lo mostrano come per tutti gli altri. Con [member classe] LIBERO.
func dichiara(k: float) -> void:
	var prima := _dichiarato
	_dichiarato = clampf(k, 0.0, 1.0)
	fatto = _dichiarato >= 1.0
	if _dichiarato != prima:
		progresso.emit(_dichiarato)
		if fatto:
			riuscito.emit()


## Pronto a ricominciare (un pulsante che si può premere di nuovo).
func riarma() -> void:
	fatto = false
	litri = 0.0
	_di()


func _physics_process(delta: float) -> void:
	if fatto:
		return
	if not _colpito_ora and litri > 0.0:
		litri = maxf(0.0, litri - perdita * delta)
		_di()
	_colpito_ora = false


func _di() -> void:
	var k := avanzamento()
	if k != _k_detto:
		_k_detto = k
		progresso.emit(k)


## Vero se è stato colpito negli ultimi [param seconds] secondi.
func is_being_hit(seconds := 0.15) -> bool:
	return Time.get_ticks_msec() - _last_hit_msec <= int(seconds * 1000.0)
