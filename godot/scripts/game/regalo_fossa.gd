class_name RegaloFossa
extends Node3D
## La mano di lei che ti fa un regalo (jilly-mente, 4): porta su la Polaroid dall'acqua, la posa sul bordo, ci mette sopra un dito
## e la spinge verso di te. Sopra la clip «offre», che dà il corpo, la testa e i tempi; il braccio destro va sul bordo vero
## (BracciaDiLei) e la foto si muove solo perché la muove il dito: quando la spinge è il polpastrello che decide dov'è.
##   var g := RegaloFossa.crea(medusa, foto, da, a)     da, a: il centro della foto sul bordo, prima e dopo (mondo)
##   g.posata: la foto è sul bordo; g.spinta: è arrivata, si può prendere. g.lascia(): le spari, o se ne va prima.

## Lo spessore del polpastrello, e dove sta il suo centro oltre l'ultima giuntura dell'indice (m, misurati sulla mesh).
const POLPASTRELLO := 0.017
const PUNTA := 0.040
const FOTO_ALTA := 0.004
## La foto sporge davanti al dito mentre la porta; mentre la spinge il dito è sulla metà vicina a lei.
const DAVANTI := 0.045
const SOPRA := 0.034
## I tempi della clip (gesti.json).
const PRENDE := 0.60
const POSA := 1.60
const SPINGE := 2.25
const SPINTO := 2.85
const VIA := 3.05

signal arrivata

var medusa: MedusaAffacciata
var foto: Node3D
var braccia: BracciaDiLei
var t := 0.0
var posata := false
var spinta := false
## Quanto il polpastrello è lontano dalla foto adesso (m; 0 la tocca). Per la prova.
var distacco := INF
var _da := Vector3.ZERO
var _a := Vector3.ZERO
var _sk: Skeleton3D
var _indice := -1
var _punta := Vector3.ZERO
var _corr := Vector3.ZERO
var _presa_a := Vector3.ZERO
var _finito := false


static func crea(m: MedusaAffacciata, f: Node3D, da: Vector3, a: Vector3) -> RegaloFossa:
	var g := RegaloFossa.new()
	g.name = "Regalo"
	g.medusa = m
	g.foto = f
	g._da = da
	g._a = a
	m.add_child(g)
	return g


func _ready() -> void:
	_sk = medusa.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_indice = _sk.find_bone("indice_3.R")
	braccia = BracciaDiLei.new()
	braccia.name = "BraccioDelRegalo"
	_sk.add_child(braccia)
	_sk.skeleton_updated.connect(_leggi)
	# (la medusa della fossa non porta le clip dell'inseguimento: i gesti si aggiungono adesso)
	var ap := medusa.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and not ap.has_animation_library(&"gesti"):
		ap.add_animation_library(&"gesti", load(MedusaAffacciata.GESTI) as AnimationLibrary)
	if medusa.gesto(&"offre", &"offre_attesa", 0.3).is_empty():
		push_warning("RegaloFossa: manca la clip offre")
	foto.visible = false
	if foto is Interactable:
		(foto as Interactable).enabled = false


func _leggi() -> void:
	var b := _sk.global_transform * _sk.get_bone_global_pose(_indice)
	_punta = b.origin + b.basis.y.normalized() * PUNTA


## Dove deve stare il polpastrello al secondo [param s] (mondo).
func _dove(s: float) -> Vector3:
	var x := medusa.global_transform.orthonormalized()
	var su := Vector3.UP
	var av := (_a - _da).normalized()
	var lato := x.basis.x
	var tocca := su * (FOTO_ALTA + POLPASTRELLO)
	var chiavi := [
		[0.0, _da - av * 0.26 - su * 0.34 - lato * 0.06],
		[0.75, _da - av * 0.26 - su * 0.30 - lato * 0.06],
		[1.15, _da - av * 0.17 + su * 0.17 - lato * 0.02],
		[1.42, _da - av * 0.08 + su * 0.08],
		[POSA, _da - av * DAVANTI + tocca],
		[1.78, _da - av * DAVANTI + tocca],
		[2.00, _da - av * 0.06 + su * 0.06],
		[SPINGE - 0.05, _da - av * SOPRA + tocca],
		[SPINGE + 0.05, _da - av * SOPRA + tocca],
		[SPINTO, _a - av * SOPRA + tocca],
		[2.93, _a - av * SOPRA + tocca],
		[3.20, _a - av * 0.12 + su * 0.13],
		[9.0, _a - av * 0.12 + su * 0.13]]
	for i in range(1, chiavi.size()):
		if s < float(chiavi[i][0]):
			var k := smoothstep(float(chiavi[i - 1][0]), float(chiavi[i][0]), s)
			return (chiavi[i - 1][1] as Vector3).lerp(chiavi[i][1], k)
	return chiavi[-1][1]


func _physics_process(delta: float) -> void:
	if _finito or not is_instance_valid(medusa):
		return
	t += delta
	var x := medusa.global_transform.basis.orthonormalized()
	var meta := _dove(t)
	# (il braccio arriva dove la catena delle ossa lo porta: si guarda dov'è il polpastrello e si corregge)
	if t > PRENDE and _punta != Vector3.ZERO:
		_corr = (_corr + (meta - _punta) * minf(delta * 16.0, 1.0)).limit_length(0.35)
	var dita := x * Vector3(0.05, -0.42, 0.90)
	braccia.porta(&"R", meta - dita.normalized() * 0.14 + _corr, dita, x * Vector3(0.0, -0.90, -0.42))
	# le dita: raccolte sulla foto, poi stese, poi solo l'indice
	var solo := smoothstep(1.85, 2.15, t) * (1.0 - smoothstep(2.95, 3.3, t))
	braccia.chiuse[&"R"] = [0.10, lerpf(0.12, 0.85, solo), lerpf(0.15, 0.95, solo), lerpf(0.2, 1.0, solo)]
	braccia.gomito[&"R"] = x * Vector3(-0.7, 0.25, -0.3)
	braccia.peso[&"R"] = smoothstep(PRENDE - 0.15, PRENDE + 0.2, t) * (1.0 - smoothstep(VIA, VIA + 0.7, t))
	# (la foto è quasi sotto di lei: china un poco anche la testa, che il viso si veda; poi la testa torna del gesto, che si volta altrove)
	if t > 0.9 and t - delta <= 0.9:
		medusa.segui_con_la_testa(0.4, 0.5)
	if t > SPINTO + 0.1 and t - delta <= SPINTO + 0.1:
		medusa.segui_con_la_testa(0.0, 0.6)
	_muovi_la_foto()
	if t > VIA + 0.8:
		_smonta()


func _muovi_la_foto() -> void:
	if not is_instance_valid(foto) or not foto.is_inside_tree() or t < 0.8 or spinta:
		return
	var av := (_a - _da).normalized()
	var piatta := Basis.looking_at(av, Vector3.UP, true)
	foto.visible = true
	if t < POSA:
		# fra le dita: sale inclinata, che si veda, e arriva piatta
		var su := deg_to_rad(38.0) * (1.0 - smoothstep(1.15, POSA - 0.03, t))
		var b := Basis(piatta.x, -su) * piatta
		foto.global_transform = Transform3D(b, _punta - b.y * (POLPASTRELLO + FOTO_ALTA) + b.z * DAVANTI)
		if t > 1.25:
			# (sopra il bordo: l'angolo più basso ci arriva, non ci entra)
			foto.global_position.y = maxf(foto.global_position.y, _da.y + 0.0535 * sin(su))
	elif t < SPINGE:
		posata = true
		foto.global_transform = Transform3D(piatta, _da)
		_presa_a = _punta
	else:
		var passi := clampf((_punta - _presa_a).dot(av), 0.0, _da.distance_to(_a))
		foto.global_position = _da + av * passi
		if t >= SPINTO + 0.06:
			spinta = true
			if foto is Interactable:
				(foto as Interactable).enabled = true
			arrivata.emit()
	distacco = _punta.y - POLPASTRELLO - (foto.global_position.y + FOTO_ALTA)


## Finisce prima: la foto resta sul bordo dov'è; se l'aveva ancora in mano le cade lì, e la mano se ne va.
func lascia() -> void:
	if _finito:
		return
	if is_instance_valid(foto) and foto.is_inside_tree() and not spinta:
		if not posata:
			foto.global_transform = Transform3D(Basis.looking_at((_a - _da).normalized(), Vector3.UP, true), _da)
		foto.visible = true
		if foto is Interactable:
			(foto as Interactable).enabled = true
	posata = true
	spinta = true
	if is_instance_valid(medusa):
		medusa.segui_con_la_testa(0.0, 0.2)
	_smonta()


func _smonta() -> void:
	_finito = true
	if is_instance_valid(braccia):
		braccia.queue_free()
	if _sk and _sk.skeleton_updated.is_connected(_leggi):
		_sk.skeleton_updated.disconnect(_leggi)


func _exit_tree() -> void:
	if is_instance_valid(braccia):
		braccia.queue_free()
