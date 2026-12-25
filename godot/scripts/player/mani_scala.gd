class_name ManiScala
extends Node
## Le mani sui pioli veri (gesto 11) e sul volantino (gesto 13). Sulla scala la lancia è appesa allo zaino e le mani salgono
## alternate, due pioli per volta, solo quando il piolo di prima è sceso sotto il petto.

static var attive := true

## Una mano sta su un piolo finché è in questa fascia, rispetto agli occhi (m); poi va al prossimo libero.
const SU := 0.26
const GIU := -0.62
const LARGO := 0.15
## Il piolo del modello: z davanti alla scala, primo piolo da terra (vedi Ladder._rebuild).
const Z_PIOLO := 0.10
const PRIMO := 0.30

var corpo: Corpo
var _scala: Ladder
var _piolo := [-1, -1]
var _in_viaggio := [false, false]
var _ultima := 1


func _init(c: Corpo = null) -> void:
	corpo = c
	process_priority = 32


func _process(_dt: float) -> void:
	var p := corpo.player
	if p == null or not attive or not Corpo.attivo:
		return
	_guarda_ruota(_dt)
	if p.ladder != _scala:
		if _scala != null:
			for lato in 2:
				corpo.mano(lato).lascia(0.30)
		_scala = p.ladder
		_piolo = [-1, -1]
		if _scala != null:
			corpo.gesti.interrompi()
	if _scala == null or not is_instance_valid(_scala) or not p.input_enabled:
		return
	var occhi := p.get_eye_position().y - _scala.global_position.y
	for lato in 2:
		var y := _quota(_piolo[lato]) - occhi if _piolo[lato] >= 0 else -99.0
		var fuori: bool = y < GIU or y > SU
		var altra := 1 - lato
		# una mano per volta: l'altra tiene
		if fuori and (_piolo[lato] < 0 or corpo.mano(altra).quanto >= 0.85) and corpo.mano(lato).quanto >= 0.85 or _piolo[lato] < 0:
			# salendo si va in alto, scendendo in basso; mai tutte e due sullo stesso piolo
			var meta := occhi + (0.10 if p.velocity.y >= -0.05 else -0.38)
			var k := clampi(roundi((meta - PRIMO) / _scala.rung_spacing), 0, maxi(0, int((_scala.height - PRIMO + 0.05) / _scala.rung_spacing)))
			if k == _piolo[altra]:
				k += 1 if p.velocity.y >= -0.05 and k * _scala.rung_spacing + PRIMO + _scala.rung_spacing <= _scala.height + 0.05 else -1
			if k < 0 or k == _piolo[lato]:
				continue
			_piolo[lato] = k
			_prendi(lato, k)


func _quota(k: int) -> float:
	return PRIMO + k * _scala.rung_spacing


func _prendi(lato: int, k: int) -> void:
	var s := -1.0 if lato == Corpo.SINISTRA else 1.0
	var n := _scala.get_climb_normal()
	var x := Vector3.UP.cross(n).normalized()       # la destra di chi sale
	var piolo := _scala.global_transform * Vector3(0.0, _quota(k), Z_PIOLO) + x * s * minf(LARGO, _scala.width * 0.5 - 0.08)
	# le dita scavalcano il piolo da sopra, il palmo lo prende davanti
	var dita := (-n * 0.72 + Vector3.UP * 0.62 - x * s * 0.12).normalized()
	var dorso := (Vector3.UP * 0.75 + n * 0.70).normalized()
	var b := Corpo.base_mano(dita, dorso)
	# il piolo sta nella piega delle dita: 8,6 cm dal polso, 3 cm sotto il dorso
	corpo.mano(lato).vai(Transform3D(b, piolo - b * Vector3(0.0, -0.030, -0.086)), &"barra", 0.20, false, n * 0.05 + Vector3.UP * 0.02)
	corpo.suona(&"mano_piolo", piolo, -8.0)


## Tutte e due le mani su un volantino che gira (gesto 13): si tengono a due punti del cerchio, lo seguono, e quando il
## polso non va oltre si staccano, una per volta, e riprendono più indietro.
## [param volante] gira attorno al suo [param asse] (nello spazio del nodo; il verso non conta: vale quello che guarda chi
## gira); [param raggio] in metri. Con [param da_solo] le mani lasciano quando la ruota si ferma; se no, con
## [method lascia_volantino].
const MOLLA_A := 0.75

var _ruota := 0
var _ruota_ang := 0.0
var _ruota_ferma := 0.0
var _ruota_prima := 0.0
var _ruota_mossa := false
var _da_solo := true


func su_volantino(volante: Node3D, raggio: float, asse := Vector3.BACK, da_solo := true) -> void:
	corpo.lancia(Corpo.Lancia.APPESA)
	var chi := volante.get_instance_id()
	_ruota = chi
	_ruota_ang = 0.0
	_ruota_prima = 0.0
	_ruota_ferma = 0.0
	_ruota_mossa = false
	_da_solo = da_solo
	asse = asse.normalized()
	var fermo := volante.transform.basis.orthonormalized()
	var u := asse.cross(Vector3.UP if absf(asse.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := asse.cross(u)
	var giro := {"a": 0.0, "f": -1}
	# l'angolo della ruota da quando la si è presa, senza salti a ogni giro
	var angolo := func(v: Node3D) -> float:
		if int(giro["f"]) != Engine.get_process_frames():
			giro["f"] = Engine.get_process_frames()
			var q: Vector3 = fermo.inverse() * v.transform.basis.orthonormalized() * u
			giro["a"] = float(giro["a"]) + wrapf(atan2(q.dot(w), q.dot(u)) - float(giro["a"]), -PI, PI)
			_ruota_ang = float(giro["a"])
		return float(giro["a"])
	for lato in 2:
		var s := -1.0 if lato == Corpo.SINISTRA else 1.0
		# (la destra è mezza presa più avanti: non si staccano mai insieme)
		var stato := {"a": deg_to_rad(90.0 - s * 62.0), "r0": 0.0, "t": 1.0, "da": 0.0, "soglia": MOLLA_A * (0.5 if s > 0.0 else 1.0)}
		corpo.mano(lato).vai(func() -> Transform3D:
			var v := instance_from_id(chi) as Node3D
			if v == null or not v.is_inside_tree():
				return corpo.global_transform * corpo.braccia[lato].polso
			var padre := v.get_parent_node_3d().global_transform.basis if v.get_parent_node_3d() else Basis.IDENTITY
			var n := (padre * fermo * asse).normalized()
			var verso := 1.0 if n.dot(corpo.player.get_eye_position() - v.global_position) >= 0.0 else -1.0
			n *= verso
			var tot: float = angolo.call(v) * verso
			var g: float = tot - float(stato["r0"])
			if absf(g) > float(stato["soglia"]) and float(stato["t"]) >= 1.0:
				# riprende dall'altra parte, davanti al verso in cui gira
				stato["r0"] = tot + MOLLA_A * signf(g)
				stato["da"] = g + MOLLA_A * signf(g)
				stato["t"] = 0.0
				stato["soglia"] = MOLLA_A
				g = -MOLLA_A * signf(g)
			stato["t"] = minf(1.0, float(stato["t"]) + corpo.get_process_delta_time() / 0.15)
			var k := smoothstep(0.0, 1.0, float(stato["t"]))
			var ang: float = float(stato["a"]) + g + float(stato["da"]) * (1.0 - k)
			var su := (Vector3.UP - n * n.y).normalized()
			var ds := su.cross(n)
			var fuori := ds * cos(ang) + su * sin(ang)
			var q := v.global_position + fuori * raggio + n * 0.045 * sin(PI * k)
			var dita := (-n * 0.55 - fuori * 0.80).normalized()
			var b := Corpo.base_mano(dita, (n * 0.9 - fuori * 0.4).normalized())
			return Transform3D(b, q - b * Vector3(0.0, -0.030, -0.086)), &"barra", 0.34)


func _guarda_ruota(dt: float) -> void:
	if _ruota == 0:
		return
	var v := instance_from_id(_ruota) as Node3D
	if v == null or not v.is_inside_tree() or _da_solo and v.global_position.distance_to(corpo.player.get_eye_position()) > 1.35:
		lascia_volantino()
		return
	if not _da_solo or corpo.mano(Corpo.SINISTRA).quanto < 1.0:
		return
	var mosso := absf(_ruota_ang - _ruota_prima) > 0.0005
	_ruota_prima = _ruota_ang
	if mosso:
		_ruota_mossa = true
		_ruota_ferma = 0.0
	else:
		_ruota_ferma += dt
	if _ruota_ferma > (0.22 if _ruota_mossa else 0.9):
		lascia_volantino()


func lascia_volantino() -> void:
	if _ruota == 0:
		return
	_ruota = 0
	for lato in 2:
		corpo.mano(lato).lascia(0.4)
	corpo.lancia(Corpo.Lancia.AUTO)
