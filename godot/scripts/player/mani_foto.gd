class_name FotoInMano
extends Node3D
## La Polaroid resta nel mondo: la tieni con due dita a un palmo dagli occhi, alla luce che c'è, e intorno il gioco va avanti.
## La si abbassa con E, camminando via o tornando alla lancia. Se lei sta arrivando la foto non sale (si guarda poi
## dall'album). Senza corpo o senza gesti resta la schermata di prima (photo_viewer.gd).

static var attiva := true

const CAMPO := 50.0
const DAVANTI := Vector3(0.004, -0.004, -0.182)

var corpo: Corpo
var _t := 0.0
var _via := false
var _fov0 := 62.0
var _dove0 := Vector3.ZERO
var _luce: OmniLight3D
var _molla := MollaMano.new(2.2, 0.55)
var _g0 := Vector2.ZERO


## Vero se la foto si guarda in mano.
static func comincia(c: Corpo, foto: Node3D) -> bool:
	if not attiva or c == null or not Corpo.attivo or not GestiMani.attivi or (Game.is_automated() and not GestiMani.forza_nei_test):
		return false
	if AcquaDiLei.distanza_lei(c.player.global_position) < 7.0:
		return true       # (lei arriva: la foto va in tasca, niente visore)
	var f := FotoInMano.new()
	f.corpo = c
	f.name = "FotoInMano"
	c.add_child(f)
	f._prendi(foto)
	return true


func _prendi(foto: Node3D) -> void:
	for q in foto.find_children("*", "MeshInstance3D", true, false):
		var mi := q as MeshInstance3D
		var m := MeshInstance3D.new()
		m.mesh = mi.mesh
		for k in mi.mesh.get_surface_count():
			m.set_surface_override_material(k, LanceRig.materiale_vicino(mi.get_active_material(k)))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Strati.metti(m, 2)
		m.transform = foto.global_transform.affine_inverse() * mi.global_transform
		add_child(m)
	# parte da dov'era
	transform = corpo.global_transform.affine_inverse() * foto.global_transform
	_da = transform
	_fov0 = corpo.player.camera.fov
	_dove0 = corpo.player.global_position
	_g0 = Vector2(corpo.player.yaw, corpo.player.pitch)
	_luce = OmniLight3D.new()
	_luce.light_color = Color(1.0, 0.90, 0.78)
	_luce.omni_range = 0.6
	_luce.light_energy = 0.0
	_luce.light_cull_mask = 2
	_luce.shadow_enabled = false
	_luce.position = Vector3(0.10, 0.12, 0.02)
	corpo.add_child(_luce)
	process_priority = 55


var _da := Transform3D.IDENTITY


## Dritta davanti agli occhi: la faccia della foto (+Y del modello) verso di te, l'alto (-Z) in su.
func _posto() -> Transform3D:
	var p := corpo.player
	var g := Vector2(wrapf(p.yaw - _g0.x, -PI, PI), p.pitch - _g0.y)
	_g0 = _g0.lerp(Vector2(p.yaw, p.pitch), 0.12)
	_molla.passo(Vector3(clampf(g.x, -0.4, 0.4), clampf(g.y, -0.4, 0.4), 0.0) * 0.5, get_process_delta_time())
	var b := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	# inclinata come la tiene una mano, e un filo mossa dallo sguardo e dal fiato
	var i := Basis.from_euler(Vector3(-0.05 + _molla.x.y, -0.09 - _molla.x.x, 0.055 + 0.006 * corpo.fiato()))
	return Transform3D(i * b, DAVANTI + Vector3(-_molla.x.x * 0.05, _molla.x.y * 0.05 + 0.0015 * corpo.fiato(), 0.0))


func _process(dt: float) -> void:
	_t += dt
	var p := corpo.player
	if p == null or not is_instance_valid(p):
		queue_free()
		return
	var k := smoothstep(0.0, 0.42, _t)
	var posto := _posto()
	if _via:
		var j := smoothstep(0.0, 0.40, _t)
		var giu := Transform3D(Basis.from_euler(Vector3(-0.9, 0.3, 0.2)) * posto.basis, Vector3(-0.16, -0.34, -0.26))
		transform = Transform3D(Basis(posto.basis.get_rotation_quaternion().slerp(giu.basis.get_rotation_quaternion(), j)), posto.origin.lerp(giu.origin, j))
		p.camera.fov = lerpf(CAMPO * _fov0 / 62.0, _fov0, j)
		_luce.light_energy = 0.16 * (1.0 - j)
		if _t > 0.42:
			p.camera.fov = _fov0
			queue_free()
	else:
		transform = Transform3D(Basis(_da.basis.get_rotation_quaternion().slerp(posto.basis.get_rotation_quaternion(), k)), _da.origin.lerp(posto.origin, k) + Vector3(0.0, 0.03, 0.0) * sin(PI * k))
		p.camera.fov = lerpf(_fov0, CAMPO * _fov0 / 62.0, k)
		_luce.light_energy = 0.16 * k
		var lascia := _t > 0.7 and (Input.is_action_just_pressed(&"interact") or Input.is_action_just_pressed(&"skip"))
		lascia = lascia or _t > 0.45 and (Input.is_action_pressed(&"spray") or Input.is_action_pressed(&"suck") or p.global_position.distance_to(_dove0) > 0.9 \
				or not p.input_enabled or AcquaDiLei.distanza_lei(p.global_position) < 6.0)
		if lascia:
			_via = true
			_t = 0.0
	# la mano: le dita dietro la foto, il pollice davanti, sull'angolo in basso a sinistra
	var presa := Transform3D(transform.basis * Corpo.base_mano(Vector3(0.52, 0.0, -0.85), Vector3(-0.05, -1.0, 0.0)), transform * Vector3(-0.088, -0.0165, 0.118))
	corpo.mano(Corpo.SINISTRA).vai(presa, &"foto", 0.0, true)


func _exit_tree() -> void:
	if is_instance_valid(_luce):
		_luce.queue_free()
	if corpo and is_instance_valid(corpo) and corpo.is_inside_tree():
		corpo.mano(Corpo.SINISTRA).lascia(0.4)
