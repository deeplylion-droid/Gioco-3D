class_name Nuoto
extends Node
## Stare in acqua dove non si tocca: si cade, si torna su, si sta a galla con gli occhi un palmo sopra il pelo, si nuota
## piano, ci si aggrappa a un bordo e si risale. Uno per tutto il gioco, figlio del giocatore (Player.nuoto).
##
## PER LE ZONE: si nuota nei WaterVolume con [code]nuotabile = true[/code] e nelle vasche (WaterTank) con
## [code]nuotabile = true[/code]; dove si tocca si cammina come prima. Il volume è una scatola: isole e gommoni sono corpi
## solidi, ci si sale sopra.
##   - La corrente: WaterVolume.corrente (m/s, nel mondo) e WaterVolume.risucchi = [[Node3D, m/s, raggio], ...]
##   - I bordi: tutto quello che è solido, in piano e fra 35 cm sotto e [member arriva_a] m sopra il pelo. Un corpo nel
##     gruppo &"non_ci_si_aggrappa" no (il bordo della vasca dello show con l'argano girato).
##   - Anche ciò che galleggia o si muove: chi sale segue la cosa.
##   - Le scalette: WaterVolume.scalette = [Marker3D dove si arriva in piedi, ...]. Chi ci nuota contro da meno di
##     [constant SCALETTA] m sale lì, anche se tutto il resto è in &"non_ci_si_aggrappa". Un marker nascosto è una scaletta spenta.
##   - Le scale a pioli funzionano come a terra.
## Si sale andando contro il bordo, o col salto. L'acqua pesa: si parte e ci si ferma piano, e con la tanica piena di più.

signal caduto(velocita: float)
signal uscito
## Una bracciata: suoni e mani. [param forza] 0-1.
signal bracciata(forza: float)
## Le mani sul bordo: [param punto] e [param normale] del fianco (verso chi nuota), nel mondo.
signal aggrappato(punto: Vector3, normale: Vector3)
signal risalito

enum Stato { NO, NUOTA, APPESO, SALE }
var stato := Stato.NO

@export var velocita := 2.0
@export var velocita_svelta := 2.7
## Quanto in fretta l'acqua lascia partire e fermarsi (1/s). A terra è 9 e 11.
@export var parte := 2.4
@export var ferma := 1.3
@export var occhi_sopra := 0.22
## Con la tanica piena si va così più piano, e si sta tanto più bassi (m).
@export var pieno_rallenta := 0.18
@export var pieno_affonda := 0.05
@export var arriva_a := 0.75
## Fin dove si allungano le braccia, dal centro del corpo (m).
@export var arriva_avanti := 1.1
@export var appeso_tempo := 0.14
@export var sale_tempo := 0.78
@export var bracciata_ogni := 1.05
## Quanta acqua serve sopra i piedi per non toccare più (m).
const NON_SI_TOCCA := 1.28
const SI_TOCCA := 1.12
const SCALETTA := 1.5

var volume: WaterVolume
var pelo := 0.0
var _p: Player
var _t := 0.0
var _da := Vector3.ZERO
var _su_cosa: Node3D
var _a_locale := Vector3.ZERO
var _passo := 0.0
var _riprova := 0.0
var _fase := 0.0


func _init(p: Player) -> void:
	name = "Nuoto"
	_p = p


func attivo() -> bool:
	return stato != Stato.NO


## Il volume dove si nuota e in cui si è immersi fino al petto, o null.
func _cerca(soglia: float) -> WaterVolume:
	for a in _p.sensor.get_overlapping_areas():
		var v := a as WaterVolume
		if v and v.nuotabile and v.get_surface_height() > _p.global_position.y + soglia:
			return v
	return null


## Un passo di fisica. Vero se il giocatore è in acqua: allora si è già mosso (o ha già la velocità giusta).
func passo(delta: float) -> bool:
	_riprova = maxf(0.0, _riprova - delta)
	if stato == Stato.APPESO or stato == Stato.SALE:
		_risali(delta)
		return true
	if _p.ladder or _p.seduto or _p.binario:
		_esci()
		return false
	var v := _cerca(SI_TOCCA if stato == Stato.NUOTA else NON_SI_TOCCA)
	if v == null:
		_esci()
		return false
	volume = v
	pelo = v.get_surface_height()
	if stato == Stato.NO:
		if _p.is_on_floor() and pelo < _p.global_position.y + NON_SI_TOCCA:
			return false
		stato = Stato.NUOTA
		_passo = bracciata_ogni * 0.5
		var vel := _p.velocity.length()
		_p._stop_sliding(false)
		_p.slide_launched = false
		_p.velocity *= Vector3(0.4, 0.72, 0.4)   # (si va sotto davvero, poi si torna su)
		if vel > 2.0:
			Audio.suona(&"tuffo", null, linear_to_db(clampf(vel / 8.0, 0.25, 1.0)))
			SensoDiLei.rumore(_p.global_position, SensoDiLei.ATTERRAGGIO, &"tuffo", 0.6)
		caduto.emit(vel)
	_nuota(delta)
	return true


func _esci() -> void:
	if stato == Stato.NO:
		return
	stato = Stato.NO
	volume = null
	Audio.suona(&"riemersione", null, -8.0)
	uscito.emit()


func _piena() -> float:
	var z := _p.water_pack
	return clampf(z.tank_amount / z.tank_capacity, 0.0, 1.0) if z and z.equipped else 0.0


func _nuota(delta: float) -> void:
	var piena := _piena()
	_fase += delta
	# In su: una molla lenta verso il pelo, e il respiro dell'acqua.
	var meta := pelo + occhi_sopra - pieno_affonda * piena - _p.stand_eye_height + 0.02 * sin(_fase * 1.7)
	var su := clampf((meta - _p.global_position.y) * 3.0, -1.4, 2.4)
	_p.velocity.y = lerpf(_p.velocity.y, su, 1.0 - exp(-4.0 * delta))
	# In pianta: dove vuoi andare, più dove ti porta la corrente.
	var i := _p._move_input()
	var verso := Basis(Vector3.UP, _p.yaw_corpo if _p.guarda_dietro else _p.yaw) * Vector3(i.x, 0.0, i.y)
	var svelto := _p.sta_correndo() and i.y <= 0.0
	var v := (velocita_svelta if svelto else velocita) * (1.0 - pieno_rallenta * piena)
	# (la bracciata: la spinta va a onde, non è un motore)
	var ogni := bracciata_ogni * (0.78 if svelto else 1.0)
	if verso.length() > 0.2:
		_passo += delta
		if _passo >= ogni:
			_passo -= ogni
			Audio.suona_limitato("bracciata", 0.4, &"zaino_sciabordio", null, 0.0 if svelto else -4.0, 0.8)
			SensoDiLei.rumore(_p.global_position, 0.45 if svelto else 0.25, &"nuoto", 0.5)
			bracciata.emit(1.0 if svelto else 0.6)
		v *= 0.82 + 0.36 * exp(-_passo / ogni * 2.2)
	var corrente := volume.corrente_in(_p.global_position)
	var voluto := verso * v + corrente
	var hv := Vector3(_p.velocity.x, 0.0, _p.velocity.z)
	hv = hv.lerp(voluto, 1.0 - exp(-(parte if verso.length() > 0.2 else ferma) * delta))
	_p.velocity.x = hv.x
	_p.velocity.z = hv.z
	if _p.global_position.y < meta - 0.5 or _riprova > 0.0:
		return
	var salta := _p.input_enabled and Input.is_action_just_pressed(&"jump")
	if verso.length() > 0.3 or salta:
		_aggrappati(verso.normalized() if verso.length() > 0.3 else -Basis(Vector3.UP, _p.yaw).z)


## Cerca un bordo a cui arrivare con le mani, verso [param verso].
func _aggrappati(verso: Vector3) -> bool:
	for m: Node3D in volume.scalette:
		if not is_instance_valid(m) or not m.is_visible_in_tree():
			continue
		var la := (m.global_position - _p.global_position) * Vector3(1, 0, 1)
		if la.length() < SCALETTA and (la.length() < 0.1 or verso.dot(la.normalized()) > 0.4):
			_prendi(m, m.global_position, m.global_position, -la.normalized())
			return true
	var spazio := _p.get_world_3d().direct_space_state
	var maschera := Layers.WORLD | Layers.PROPS
	var qui := Vector3(_p.global_position.x, pelo, _p.global_position.z)
	for y: float in [0.12, -0.2, 0.4]:
		var r := _raggio(spazio, qui + Vector3.UP * y, qui + Vector3.UP * y + verso * arriva_avanti, maschera)
		if r.is_empty() or absf(r.normal.y) > 0.6 or verso.dot(-r.normal) < 0.35 or _vietato(r.collider):
			continue
		var fianco := Vector3(r.normal.x, 0.0, r.normal.z).normalized()
		# il piano sopra: si cerca dall'alto, appena oltre il fianco
		var sopra := Vector3(r.position.x, pelo + arriva_a + 0.3, r.position.z) - fianco * 0.12
		var g := _raggio(spazio, sopra, sopra + Vector3.DOWN * (arriva_a + 0.7), maschera)
		if g.is_empty() or g.normal.y < 0.75 or _vietato(g.collider):
			continue
		var alto: float = g.position.y - pelo
		if alto < -0.35 or alto > arriva_a:
			continue
		var arrivo: Vector3 = Vector3(r.position.x, g.position.y + 0.04, r.position.z) - fianco * (Player.BODY_RADIUS + 0.12)
		# (il pavimento c'è anche lì, e ci si sta: in piedi, o almeno accovacciati)
		var sotto := _raggio(spazio, arrivo + Vector3.UP * 0.4, arrivo + Vector3.DOWN * 0.4, maschera)
		if sotto.is_empty():
			continue
		arrivo.y = sotto.position.y + 0.03
		if not _ci_sta(spazio, arrivo):
			continue
		_prendi(sotto.collider as Node3D, arrivo, Vector3(r.position.x, g.position.y, r.position.z), fianco)
		return true
	return false


## Le mani su [param cosa]: si salirà in [param arrivo].
func _prendi(cosa: Node3D, arrivo: Vector3, mani: Vector3, fianco: Vector3) -> void:
	stato = Stato.APPESO
	_t = 0.0
	_da = _p.global_position
	_su_cosa = cosa
	_a_locale = cosa.global_transform.affine_inverse() * arrivo
	_p.velocity = Vector3.ZERO
	Audio.suona(&"zaino_sciabordio", null, 2.0, 1.15)
	Vibrazione.vibra(0.3, 0.2, 0.06, "bordo")
	aggrappato.emit(mani, fianco)


static func _vietato(c: Object) -> bool:
	return c is RigidBody3D and (c as RigidBody3D).mass < 60.0 or c is Node and (c as Node).is_in_group(&"non_ci_si_aggrappa")


func _raggio(s: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, m: int) -> Dictionary:
	return s.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, m, [_p.get_rid()]))


func _ci_sta(s: PhysicsDirectSpaceState3D, dove: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CylinderShape3D.new()
	c.radius = Player.BODY_RADIUS - 0.06
	c.height = _p.crouch_height - 0.12
	q.shape = c
	q.transform.origin = dove + Vector3.UP * (c.height * 0.5 + 0.08)
	q.collision_mask = _p.collision_mask
	q.exclude = [_p.get_rid()]
	return s.intersect_shape(q, 1).is_empty()


func _risali(delta: float) -> void:
	_t += delta
	if not is_instance_valid(_su_cosa) or not _su_cosa.is_inside_tree():
		_lascia_il_bordo()
		return
	# un attimo appesi: se torni indietro lasci la presa
	if stato == Stato.APPESO:
		_p.velocity = Vector3.ZERO
		if _p._move_input().y > 0.5:
			_lascia_il_bordo()
			return
		if _t < appeso_tempo:
			return
		stato = Stato.SALE
		_t = 0.0
	var arrivo := _su_cosa.global_transform * _a_locale
	# con la tanica piena si tira su più peso
	var k := clampf(_t / (sale_tempo * (1.0 + 0.25 * _piena())), 0.0, 1.0)
	var su := smoothstep(0.0, 0.68, k)
	var av := smoothstep(0.38, 1.0, k)
	_p.global_position = Vector3(lerpf(_da.x, arrivo.x, av), lerpf(_da.y, arrivo.y + 0.05 * sin(k * PI), su), lerpf(_da.z, arrivo.z, av))
	_p.velocity = Vector3.ZERO
	if k >= 1.0:
		stato = Stato.NO
		volume = null
		_su_cosa = null
		Audio.suona(&"atterraggio_bagnato", null, -6.0)
		SensoDiLei.rumore(_p.global_position, 0.3, &"risalita", 0.4)
		if not _p.can_stand_up():
			_p._set_crouching(true)
		risalito.emit()
		uscito.emit()


func _lascia_il_bordo() -> void:
	stato = Stato.NUOTA
	_su_cosa = null
	_riprova = 0.6
	_p.velocity = Vector3(0.0, -0.6, 0.0)


## Subito fuori (teletrasporti, ripartenze).
func azzera() -> void:
	stato = Stato.NO
	volume = null
	_su_cosa = null
