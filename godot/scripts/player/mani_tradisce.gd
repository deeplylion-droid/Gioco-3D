class_name CorpoTradisce
extends Node
## I momenti in cui il corpo ti tradisce (0.8.0). Tutti piccoli, tutti saltabili sparando, mai due insieme:
## - riapri gli occhi dopo una presa: la sinistra resta su un momento e trema (il tremito passa in venti secondi);
## - lei si avvicina: il segno al polso si accende prima che lei si veda;
## - spari a vuoto: la destra scuote la lancia, una volta;
## - esci dall'acqua: ti scrolli le dita, una volta.

static var attivi := true

## Da che vicinanza (Lei.vicinanza) il segno avvisa, e quanto deve passare prima che lo rifaccia (s).
const SOGLIA := 0.30
const RIPOSO_SEGNO := 45.0
const RIPOSO_ACQUA := 25.0
const SCROLLA := 0.72
const SCUOTE := 0.46

var corpo: Corpo
## Che cosa sta facendo la sinistra: &"", &"trema", &"segno", &"scrolla".
var fa: StringName = &""
var _t := 0.0
var _dura := 0.0
var _scuote := -1.0
var _scosso := 0.0
var _avvisa_tra := 6.0
var _scrolla_tra := 0.0
var _dentro := 0.0
var _fuori := 0.0
var _armato := true
var _pack: WaterPack


func _init(c: Corpo = null) -> void:
	corpo = c
	process_priority = 43


func _libera() -> bool:
	var g := corpo.mano(Corpo.SINISTRA)
	return attivi and Corpo.attivo and corpo.player.input_enabled and g.libera() and not corpo.gesti.in_corso and not corpo.strada._attaccata \
			and corpo._ozio_fase < 0.0 and not corpo._copre and not corpo.player.is_on_ladder() and fa == &""


func _process(dt: float) -> void:
	var p := corpo.player
	if p == null:
		return
	if corpo.pack != _pack and corpo.pack:
		_pack = corpo.pack
		if not _pack.tank_empty.is_connected(a_vuoto):
			_pack.tank_empty.connect(a_vuoto)
	_scosso = maxf(0.0, _scosso - dt)
	if _scuote >= 0.0:
		_scuote += dt / SCUOTE
		if _scuote > 1.0:
			_scuote = -1.0
	_avvisa_tra = maxf(0.0, _avvisa_tra - dt)
	_scrolla_tra = maxf(0.0, _scrolla_tra - dt)
	if fa != &"":
		_t += dt
		if _pack and _pack.is_spraying or not p.input_enabled or corpo.gesti.in_corso or corpo.mano(Corpo.SINISTRA).libera():
			smetti(0.22)
		elif _t > _dura:
			smetti(0.55)
		return
	_lei_arriva()
	_acqua(p, dt)


## Basta sparare: la mano torna giù e il gesto non si rifà.
func smetti(durata := 0.3) -> void:
	if fa == &"":
		return
	if fa == &"segno":
		corpo.segno_riposo()
	fa = &""
	if not corpo.gesti.in_corso:
		corpo.mano(Corpo.SINISTRA).lascia(durata)


# --- Dopo la presa -------------------------------------------------------------------------------------------------------

## Lo chiama PreseMani quando il nastro se n'è andato: la mano è già davanti, e trema.
func trema() -> void:
	if not attivi or fa != &"":
		return
	fa = &"trema"
	_t = 0.0
	_dura = 2.4 if not corpo.timore.quieto() else 0.6


# --- La tessera che non c'è più ---------------------------------------------------------------------------------------------

## Te l'hanno strappata: la sinistra sale con pollice e indice ancora chiusi su niente, poi le dita si aprono.
func mano_vuota() -> void:
	if not _libera():
		return
	fa = &"vuota"
	_t = 0.0
	_dura = 1.9
	var g := corpo.mano(Corpo.SINISTRA)
	g.vai(Transform3D(Corpo.base_mano(Vector3(0.40, 0.45, -0.80), Vector3(-0.55, 0.55, 0.45)), Vector3(-0.175, -0.190, -0.35)), &"pinza", 0.32, true)
	g.occupa_davanti = false
	corpo.spavento(0.35, 3.0)
	get_tree().create_timer(0.85, false).timeout.connect(func() -> void:
		if is_inside_tree() and fa == &"vuota":
			g.posa(&"abbandonata"))


# --- Il segno prima di lei -------------------------------------------------------------------------------------------------

func _lei_arriva() -> void:
	var v := Lei.vicinanza
	if v < SOGLIA * 0.5:
		_armato = true
	if not _armato or v < SOGLIA or _avvisa_tra > 0.0:
		return
	_armato = false
	if _si_vede() or not _libera():
		return
	_avvisa_tra = RIPOSO_SEGNO
	avvisa()


## Il polso entra appena dal bordo in basso, il segno batte due volte, e torna giù.
func avvisa() -> void:
	fa = &"segno"
	_t = 0.0
	_dura = 1.9
	corpo.mano(Corpo.SINISTRA).vai(Transform3D(Corpo.base_mano(Vector3(0.62, 0.34, -0.72), Vector3(-0.30, 0.86, 0.42)), Vector3(-0.165, -0.165, -0.41)), &"riposo", 0.5, true)
	corpo.mano(Corpo.SINISTRA).occupa_davanti = false
	corpo.segno_vai(0.85, 0.35)
	corpo.segno_batti()


func _si_vede() -> bool:
	var cam := corpo.player.camera
	for g in [MedusaAffacciata.GRUPPO_LEI, AcquaDiLei.LEI_IN_SCENA]:
		for n in get_tree().get_nodes_in_group(g):
			if n is Node3D and (n as Node3D).is_visible_in_tree() and cam.is_position_in_frustum((n as Node3D).global_position + Vector3.UP * 1.5) \
					and (n as Node3D).global_position.distance_to(cam.global_position) < 25.0:
				return true
	return false


# --- A vuoto -----------------------------------------------------------------------------------------------------------------

func a_vuoto() -> void:
	if not attivi or corpo.timore.quieto() or _scosso > 0.0 or corpo.stato_lancia == Corpo.Lancia.APPESA:
		return
	_scosso = 2.5
	_scuote = 0.0


## Quanto ruota la lancia adesso (rad): giù, su, e ferma.
func scossa() -> Vector3:
	if _scuote < 0.0:
		return Vector3.ZERO
	var e := sin(PI * _scuote)
	return Vector3(sin(TAU * 2.0 * _scuote) * 0.13, 0.0, sin(TAU * 2.0 * _scuote + 0.7) * 0.09) * e


# --- Fuori dall'acqua -------------------------------------------------------------------------------------------------------

func _acqua(p: Player, dt: float) -> void:
	if p.is_in_water(0.75):
		_dentro += dt
		_fuori = 0.0
		return
	if _dentro < 0.8:
		_dentro = 0.0
		return
	_fuori += dt
	if _fuori < 0.45 or not p.is_on_floor():
		return
	if _scrolla_tra <= 0.0 and _libera():
		_dentro = 0.0
		_scrolla_tra = RIPOSO_ACQUA
		scrolla()
	elif _fuori > 3.0:
		_dentro = 0.0


## Due colpi di polso verso terra, le dita che si aprono.
func scrolla() -> void:
	fa = &"scrolla"
	_t = 0.0
	_dura = 0.30 + SCROLLA
	var g := corpo.mano(Corpo.SINISTRA)
	var fermo := corpo.timore.quieto()
	g.vai(func() -> Transform3D:
		var k := clampf((_t - 0.24) / SCROLLA, 0.0, 1.0)
		var colpo := 0.0 if fermo else absf(sin(TAU * k)) * (1.0 - 0.35 * k)
		var b := Corpo.base_mano(Vector3(0.22, lerpf(0.30, -0.62, colpo), -0.80), Vector3(-0.25, 0.85, 0.35))
		return corpo.global_transform * Transform3D(b, Vector3(-0.200, -0.190 - 0.035 * colpo, -0.36)), &"riposo", 0.30)
	g.occupa_davanti = false
	get_tree().create_timer(0.36, false).timeout.connect(func() -> void:
		if is_inside_tree() and fa == &"scrolla":
			g.posa(&"tesa")
			corpo.suona(&"goccia_acqua", null, -10.0, 1.2)
			corpo.bagnato = minf(corpo.bagnato, 0.55))
