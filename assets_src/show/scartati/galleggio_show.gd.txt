class_name GalleggioShow
extends Node
## Cadere nella vasca dello show: si torna a galla, si nuota piano (2 m/s) e si risale da un gommone, dalla scaletta
## dietro l'isola o da quella del bordo (finché l'argano non è girato) in 0,8 s. Muove il giocatore da fuori, senza toccare player.gd: gira subito prima
## di lui e gli corregge la velocità.

signal caduto
signal risalito

const NUOTO := 2.0
const OCCHI_SOPRA := 0.22
const RISALITA_T := 0.8

var zona: Node3D
var gommoni: Array = []        ## GommoneShow, indice 1-4
var bordo_aperto := true
var in_acqua := false
var risale := false

var _t := 0.0
var _da := Vector3.ZERO
var _a := Vector3.ZERO
var _fermo := 0.0


func _ready() -> void:
	process_physics_priority = -10


func _physics_process(delta: float) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or GameState.is_dying or zona == null:
		return
	if risale:
		_risali(p, delta)
		return
	var l := zona.to_local(p.global_position)
	var dentro := _sopra_acqua(l)
	if not in_acqua:
		if dentro and l.y < ReteShow.PELO - 0.45 and not p.is_on_floor():
			in_acqua = true
			caduto.emit()
			p.velocity *= Vector3(0.35, 0.45, 0.35)
			_fermo = 0.0
		return
	if not dentro and l.y > ReteShow.PELO - 0.4:
		in_acqua = false
		return
	# a galla: gli occhi un palmo sopra il pelo; la gravità che player.gd toglierà dopo si rende prima
	var meta := ReteShow.PELO + OCCHI_SOPRA - p.stand_eye_height
	var g: float = ProjectSettings.get_setting("physics/3d/default_gravity") * p.gravity_multiplier
	var su := clampf((meta - l.y) * 3.0, -1.5, 2.4)
	p.velocity.y = lerpf(p.velocity.y, su, 1.0 - exp(-4.0 * delta)) + g * delta
	var hv := Vector2(p.velocity.x, p.velocity.z).limit_length(NUOTO)
	p.velocity.x = hv.x
	p.velocity.z = hv.y
	if l.y < meta - 0.5:
		return
	var voglio := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if p.input_enabled else Vector2.ZERO
	var dir := Basis(Vector3.UP, p.yaw) * Vector3(voglio.x, 0, voglio.y)
	dir = zona.global_basis.inverse() * dir
	if dir.length() < 0.3:
		return
	var su_dove: Variant = _appiglio(l, dir.normalized())
	if su_dove != null:
		_da = l
		_a = su_dove
		_t = 0.0
		risale = true
		p.velocity = Vector3.ZERO


func _sopra_acqua(l: Vector3) -> bool:
	return ReteShow.in_acqua(Vector3(l.x, -1.0, l.z)) or Vector2(l.x, l.z).length() < ReteShow.ISOLA_R


## Dove può salire chi nuota da [param l] verso [param dir], o null.
func _appiglio(l: Vector3, dir: Vector3) -> Variant:
	for g in gommoni:
		if g == null or g.scoppiato or not g.ormeggiato:
			continue
		var c: Vector3 = g.posizione()
		var via := Vector3(c.x - l.x, 0, c.z - l.z)
		if via.length() < ReteShow.CANOTTO_R + 0.6 and via.normalized().dot(dir) > 0.4:
			return Vector3(c.x, ReteShow.PELO + 0.4, c.z) - via.normalized() * 0.55
	# le due scalette: dietro l'isola, e sul bordo
	if Vector2(l.x - ReteShow.SCALETTA_ISOLA.x, l.z - ReteShow.SCALETTA_ISOLA.z).length() < 0.95 and l.z < -1.6 and dir.z > 0.3:
		return Vector3(ReteShow.SCALETTA_ISOLA.x, 0.12, -1.25)
	if bordo_aperto and l.z > 12.3 and absf(l.x - ReteShow.SCALETTA_BORDO.x) < 0.7 and dir.z > 0.4:
		return Vector3(l.x, 0.05, 13.75)
	return null


func _risali(p: Player, delta: float) -> void:
	_t += delta
	var k := clampf(_t / RISALITA_T, 0.0, 1.0)
	var su := smoothstep(0.0, 0.65, k)
	var av := smoothstep(0.35, 1.0, k)
	var q := Vector3(lerpf(_da.x, _a.x, av), lerpf(_da.y, _a.y + 0.08, su), lerpf(_da.z, _a.z, av))
	p.global_position = zona.to_global(q)
	p.velocity = Vector3.ZERO
	if k >= 1.0:
		risale = false
		in_acqua = false
		risalito.emit()
