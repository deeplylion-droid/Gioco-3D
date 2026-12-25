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
signal bussato
signal spenta_da_lei
signal riaccesa
signal coperta_cambiata(k: float)

static var attuale: LanternaViva
## Falso: le sorgenti danno acqua chiara e la tanica non fa luce (la 0.6.1).
static var acqua_viva := true
static var fattore_zona := 1.0

## Il rosa della luce: più caldo del liquido, se no la nebbia e il buio lo tirano al viola.
const LUCE := Color(1.0, 0.35, 0.6)
const PIENA := 20.0
## Energia misurata dal reparto luce: con 2,8 dieci litri danno 40/255 sul pavimento a 3 m (con 1,6 erano 7).
const ENERGIA := 2.8
## Il disegno delle caustiche toglie luce in media: la si rimette (misurata sul pavimento).
const CAUSTICHE_PIENE := 3.6
## Quanto cade: forte entro tre o quattro metri, niente a otto (direttore, 24 dicembre).
const ATTENUA := 1.5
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
var _vicina: OmniLight3D
var _acqua: ShaderMaterial
var _giro := Vector3.ZERO
var _onda := Vector3.ZERO
var _guardo := Vector2.ZERO
var _mostrata := 0.0
var _fase := 0.0
var _accesa := 1.0
var _lampo := 0.0
var _scoperta_per := 0.0
static var _annuncio := 0.0
static var _minimo := 0.0
# La luce comandata da una scena: -1 nessuno, se no la forza (0-1); coi battiti al minuto (0: ferma).
var _comando := -1.0
var _comando_battiti := 0.0
var _bussa := 0.0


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


## Gli specchi d'acqua di lei e il suo cervello, cercati due volte al secondo (mai nei gruppi a ogni passo).
static var _specchi: Array[AcquaDiLei] = []
static var _mente: Node
static var _cerca_t := 0.0


static func _cerca(delta: float) -> void:
	_cerca_t -= delta
	if _cerca_t > 0.0:
		return
	_cerca_t = 0.5
	var albero := Engine.get_main_loop() as SceneTree
	_mente = albero.root.get_node_or_null(^"Lei")
	_specchi.assign(albero.get_nodes_in_group(AcquaDiLei.GRUPPO))


## Quanto è vicina lei, da 0 a 1. La dice il suo cervello (autoload Lei), o lo specchio d'acqua più acceso.
static func vicinanza_di_lei() -> float:
	var v := float(_mente.get(&"vicinanza")) if is_instance_valid(_mente) else 0.0
	for a in _specchi:
		if is_instance_valid(a):
			v = maxf(v, a.vicinanza)
	return clampf(v, 0.0, 1.0)


## Vero nel secondo e mezzo prima che esca (il canto che muore e il silenzio), da qualunque specchio.
static func lei_sta_per_uscire() -> bool:
	if _annuncio > 0.0:
		return true
	for a in _specchi:
		if is_instance_valid(a) and a.fase in [AcquaDiLei.Fase.SPEGNE, AcquaDiLei.Fase.SILENZIO]:
			return true
	return false


static func specchi() -> Array[AcquaDiLei]:
	return _specchi


## Litri di acqua viva che nella tanica ci sono sempre (tunnel e finale: 3, se no non c'è nessuno a bussare).
static func almeno(l: float) -> void:
	_minimo = maxf(l, 0.0)


static func annuncia(secondi: float) -> void:
	_annuncio = maxf(_annuncio, secondi)


# --- Il nodo --------------------------------------------------------------------------------------------------------

func _ready() -> void:
	attuale = self
	_annuncio = 0.0
	_omni = OmniLight3D.new()
	_omni.name = "LuceViva"
	_omni.light_color = LUCE
	_omni.light_energy = 0.0
	_omni.light_bake_mode = Light3D.BAKE_DISABLED
	_omni.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	# Le caustiche: la luce passa nell'acqua della tanica, che si muove (con l'ombra accesa, da Medio in su).
	_omni.light_projector = load("res://addons/grafica/caustiche_lanterna.png")
	_omni.omni_attenuation = ATTENUA
	# (niente rimbalzo sui muri lontani: è una bolla intorno a te, non una vernice sulla stanza)
	_omni.light_indirect_energy = 0.0
	_omni.light_size = 0.0
	_omni.shadow_enabled = true
	_omni.shadow_bias = 0.03
	_omni.shadow_opacity = 1.0
	_omni.light_volumetric_fog_energy = 0.45
	_omni.light_cull_mask &= ~2   # strati: fuori scena
	_omni.set_meta(&"grafica_priorita_ombra", 0)
	_omni.set_meta(&"risveglio_ignora", true)
	_omni.visible = false
	_omni.top_level = true
	add_child(_omni)
	# (la lancia e i guanti stanno troppo vicini: hanno una luce loro, piccola, senza ombra)
	_vicina = OmniLight3D.new()
	_vicina.name = "LuceVivaLancia"
	_vicina.light_color = _omni.light_color
	_vicina.light_energy = 0.0
	_vicina.omni_range = 0.8
	_vicina.omni_attenuation = 1.4
	_vicina.light_cull_mask = 2   # strati: fuori scena
	_vicina.light_volumetric_fog_energy = 0.0
	_vicina.light_bake_mode = Light3D.BAKE_DISABLED
	_vicina.set_meta(&"risveglio_ignora", true)
	_vicina.visible = false
	add_child(_vicina)
	CodaSala.dopo(self, _trova)


func _exit_tree() -> void:
	if attuale == self:
		attuale = null


func _trova() -> void:
	var n: Node = self
	while n and not (n is Player):
		n = n.get_parent()
	if n:
		_pack = (n as Player).water_pack


## Una scena prende in mano la luce: [param forza] 0-1, [param battiti_al_minuto] (0: fissa). Vale finché non si chiama
## [method lascia]; spegnerla di colpo è [code]comanda(0.0)[/code]. Mano, lei e litri non contano.
func comanda(forza: float, battiti_al_minuto := 0.0) -> void:
	_comando = clampf(forza, 0.0, 1.0)
	_comando_battiti = battiti_al_minuto


func lascia() -> void:
	_comando = -1.0


## Colpi da dentro la tanica: sussulta in mano, si accende e si sente. [param volte], uno ogni [param ogni] s.
func bussa(volte := 1, ogni := 2.0) -> void:
	for i in volte:
		get_tree().create_timer(maxf(ogni * i, 0.001), false).timeout.connect(func() -> void:
			_bussa = 1.0
			Audio.suona(&"tanica_bussa")
			Vibrazione.vibra(0.2, 0.6, 0.07, "bussa")
			bussato.emit())


func scopri_per(secondi: float) -> void:
	_scoperta_per = maxf(_scoperta_per, secondi)


func _physics_process(delta: float) -> void:
	_annuncio = maxf(0.0, _annuncio - delta)
	_cerca(delta)
	if _pack == null or not acqua_viva:
		litri = 0.0
		_mostra()
		return
	litri = WaterMix.litri(_pack.water_mix, _pack.tank_amount, WaterMix.VIVA)
	if litri > 0.0 and _pack.tank_enabled:
		_pack.set_water_mix(WaterMix.schiarisci(_pack.water_mix, _pack.tank_amount, WaterMix.VIVA, minf(MUORE * delta, litri)))
	if litri < _minimo:
		_pack.prendi_viva(_minimo - litri)
		litri = _minimo
	_bussa = move_toward(_bussa, 0.0, delta / 0.6)
	_mano(delta)
	_spegni_e_riaccendi(delta)
	var prima := _fase
	_fase = fposmod(_fase + (_comando_battiti if _comando >= 0.0 else battiti(vicinanza_di_lei())) / 60.0 * delta, 1.0)
	if _fase < prima and litri > 0.05 and not spenta:
		battito.emit()
	batte = onda(_fase)
	_lampo = move_toward(_lampo, 0.0, delta / LAMPO)
	luce = _accesa * lerpf(0.62, 1.0, batte) * lerpf(1.0, MANO_RESTA, coperta)
	if _comando >= 0.0:
		luce = _comando * (lerpf(0.45, 1.0, batte) if _comando_battiti > 0.0 else 1.0)
	luce = maxf(luce, _bussa)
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
	_omni.omni_range = maxf(portata(litri), 0.1)
	_mostrata = e
	_omni.visible = e > 0.002
	_vicina.visible = _omni.visible
	_omni.light_energy = e * CAUSTICHE_PIENE
	_vicina.light_energy = e * 0.10


## Le caustiche girano piano e sciabordano quando ti muovi o ti volti: l'acqua è dentro la tanica che porti.
func _process(delta: float) -> void:
	if not _omni.visible or _pack == null:
		_dai_al_liquido(0.0)
		return
	var p := _pack.player
	var look := Vector2(p.yaw, p.pitch)
	var d := Vector2(wrapf(look.x - _guardo.x, -PI, PI), look.y - _guardo.y)
	_guardo = look
	_onda += Vector3(d.y * 0.9, -d.x * 0.6, 0.0) + Vector3(p.get_step_bob().x, 0.0, p.get_step_bob().y) * delta * 0.7
	_onda *= exp(-1.6 * delta)
	_giro += Vector3(0.037, 0.061, 0.023) * delta * (1.0 + 1.4 * batte)
	_omni.global_transform = Transform3D(Basis.from_euler(_giro * TAU * 0.6 + _onda), global_position)
	_dai_al_liquido(luce * (1.0 + 1.5 * _lampo))


func _dai_al_liquido(l: float) -> void:
	if _acqua == null:
		var g := get_parent()
		if g is ReservoirGauge:
			_acqua = (g as ReservoirGauge).materiale_dell_acqua()
	if _acqua and _pack:
		_acqua.set_shader_parameter(&"viva", WaterMix.frazione(_pack.water_mix, WaterMix.VIVA) if acqua_viva else 0.0)
		_acqua.set_shader_parameter(&"luce_viva", l * 1.5)
