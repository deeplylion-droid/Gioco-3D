class_name LanternaViva
extends Node3D
## La tanica di acqua viva (WaterMix.VIVA): l'unica luce che hai dopo il blackout. Fa luce quanta ne porti, batte come un
## cuore e accelera con lei, si spegne da sola 1,5 s prima che esca, muore piano (l'acqua torna chiara).
## Si mette come figlia del serbatoio sulla lancia (nodo Indicatore); trova da sola lo zaino.
##
## Per le altre squadre:
##   LanternaViva.attuale          # quella del giocatore, o null
##   .litri, .luce (0-1 adesso, con battito e mano), .batte (0-1, la fase del battito), .coperta (0-1)
##   segnali: battito (a ogni colpo: suono, segno al polso), spenta_da_lei, riaccesa, coperta_cambiata(k)
##   .scopri_per(0.6)              # la mano serve altrove (E): si toglie e poi torna
##   LanternaViva.annuncia(1.5)    # una scena sua, fuori da AcquaDiLei (fossa, tunnel): la tanica si spegne adesso
##   LanternaViva.fattore_zona = 0.3   # nella stanza delle pozze, dove contano i colori
## La mano la disegna la squadra mani, seguendo [member coperta]. Interruttore: LanternaViva.acqua_viva = false.

signal battito
signal spenta_da_lei
signal riaccesa
signal coperta_cambiata(k: float)

static var attuale: LanternaViva
## Falso: le sorgenti danno acqua chiara e la tanica non fa luce (la 0.6.1).
static var acqua_viva := true
static var fattore_zona := 1.0

const PIENA := 20.0
## Energia misurata dal reparto luce: con 2,8 dieci litri danno 40/255 sul pavimento a 3 m (con 1,6 erano 7).
const ENERGIA := 2.8
const PORTATA := Vector2(2.2, 4.0)
const BATTITI := Vector2(55.0, 140.0)
## Litri al secondo che tornano acqua chiara, fuori dal suo corpo.
const MUORE := 0.10
const MANO_TEMPO := 0.22
const MANO_RESTA := 0.10
const LAMPO := 0.35

## Litri di acqua viva nella tanica.
var litri := 0.0
## Quanto è accesa adesso, da 0 a 1: litri, battito, mano, spegnimento.
var luce := 0.0
var batte := 0.0
var coperta := 0.0
## Vero mentre lei l'ha spenta (il segnale: sta per uscire).
var spenta := false

var _pack: WaterPack
var _omni: OmniLight3D
var _fase := 0.0
var _accesa := 1.0
var _lampo := 0.0
var _scoperta_per := 0.0
static var _annuncio := 0.0


# --- Le curve (statiche: le usano anche i test e gli altri reparti) -------------------------------------------------

static func energia(l: float) -> float:
	return ENERGIA * sqrt(clampf(l / PIENA, 0.0, 1.0))


## Metri.
static func portata(l: float) -> float:
	return PORTATA.x + PORTATA.y * sqrt(clampf(l / PIENA, 0.0, 1.0)) if l > 0.0 else 0.0


## Colpi al minuto, con la vicinanza di lei da 0 a 1.
static func battiti(vicinanza: float) -> float:
	return lerpf(BATTITI.x, BATTITI.y, clampf(vicinanza, 0.0, 1.0))


## Un battito: due colpi (tum-tum) e il riposo. [param f] è la fase 0-1; ritorna 0-1. Fra un colpo e l'altro la luce
## cala ma non muore: si cammina anche nel mezzo.
static func onda(f: float) -> float:
	var primo := exp(-pow((f - 0.12) / 0.055, 2.0))
	var secondo := 0.62 * exp(-pow((f - 0.34) / 0.075, 2.0))
	return clampf(primo + secondo, 0.0, 1.0)


## Quanto è vicina lei, da 0 a 1. La dice il cervello di jilly-mente (autoload Lei) se c'è, se no gli specchi d'acqua.
static func vicinanza_di_lei() -> float:
	var albero := Engine.get_main_loop() as SceneTree
	if albero == null:
		return 0.0
	var v := 0.0
	var mente := albero.root.get_node_or_null(^"Lei")
	if mente and &"vicinanza" in mente:
		v = float(mente.get(&"vicinanza"))
	for n in albero.get_nodes_in_group(AcquaDiLei.GRUPPO):
		v = maxf(v, float(n.get(&"vicinanza")))
	return clampf(v, 0.0, 1.0)


## Vero nel secondo e mezzo prima che esca (il canto che muore e il silenzio), da qualunque specchio.
static func lei_sta_per_uscire() -> bool:
	if _annuncio > 0.0:
		return true
	var albero := Engine.get_main_loop() as SceneTree
	if albero:
		for n in albero.get_nodes_in_group(AcquaDiLei.GRUPPO):
			var f: int = n.get(&"fase")
			if f == AcquaDiLei.Fase.SPEGNE or f == AcquaDiLei.Fase.SILENZIO:
				return true
	return false


static func annuncia(secondi: float) -> void:
	_annuncio = maxf(_annuncio, secondi)


# --- Il nodo --------------------------------------------------------------------------------------------------------

func _ready() -> void:
	attuale = self
	_annuncio = 0.0
	_omni = OmniLight3D.new()
	_omni.name = "LuceViva"
	_omni.light_color = WaterMix.COLORI[WaterMix.VIVA]
	_omni.light_energy = 0.0
	_omni.light_bake_mode = Light3D.BAKE_DISABLED
	_omni.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	_omni.visible = false
	add_child(_omni)
	_trova.call_deferred()


func _exit_tree() -> void:
	if attuale == self:
		attuale = null


func _trova() -> void:
	var n: Node = self
	while n and not (n is Player):
		n = n.get_parent()
	if n:
		_pack = (n as Player).water_pack


func scopri_per(secondi: float) -> void:
	_scoperta_per = maxf(_scoperta_per, secondi)


func _physics_process(delta: float) -> void:
	_annuncio = maxf(0.0, _annuncio - delta)
	if _pack == null or not acqua_viva:
		litri = 0.0
		_mostra()
		return
	litri = WaterMix.litri(_pack.water_mix, _pack.tank_amount, WaterMix.VIVA)
	if litri > 0.0 and _pack.tank_enabled:
		_pack.set_water_mix(WaterMix.schiarisci(_pack.water_mix, _pack.tank_amount, WaterMix.VIVA, minf(MUORE * delta, litri)))
	_mano(delta)
	_spegni_e_riaccendi(delta)
	var prima := _fase
	_fase = fposmod(_fase + battiti(vicinanza_di_lei()) / 60.0 * delta, 1.0)
	if _fase < prima and litri > 0.05 and not spenta:
		battito.emit()
	batte = onda(_fase)
	_lampo = move_toward(_lampo, 0.0, delta / LAMPO)
	luce = _accesa * lerpf(0.62, 1.0, batte) * lerpf(1.0, MANO_RESTA, coperta)
	var p := _pack.player
	SensoDiLei.tieni(&"luce", p.global_position, SensoDiLei.forza_luce(litri, coperta) * _accesa)
	_mostra()


func _mano(delta: float) -> void:
	_scoperta_per = maxf(0.0, _scoperta_per - delta)
	var p := _pack.player
	var vuole := litri > 0.05 and _scoperta_per <= 0.0 and p.input_enabled and _pack.equipped \
			and InputMap.has_action(&"copri") and Input.is_action_pressed(&"copri")
	var k := move_toward(coperta, 1.0 if vuole else 0.0, delta / MANO_TEMPO)
	if k != coperta:
		coperta = k
		coperta_cambiata.emit(k)


func _spegni_e_riaccendi(delta: float) -> void:
	var via := lei_sta_per_uscire()
	if via and not spenta:
		spenta = true
		spenta_da_lei.emit()
	elif not via and spenta:
		spenta = false
		_lampo = 1.0
		riaccesa.emit()
	# (si spegne in due decimi, come una candela fra le dita; torna di colpo)
	_accesa = move_toward(_accesa, 0.0 if spenta else 1.0, delta / (0.2 if spenta else 0.05))


func _mostra() -> void:
	var e := energia(litri) * luce * fattore_zona * (1.0 + 1.5 * _lampo)
	_omni.visible = e > 0.002
	_omni.light_energy = e
	_omni.omni_range = maxf(portata(litri), 0.1)
