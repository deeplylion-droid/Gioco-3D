class_name CameraCorpo
extends Node
## I piccoli movimenti della camera che vengono dal corpo (documento mani, sezione 9): partenza, arresto, passo di lato,
## il chinarsi per raccogliere. L'orizzonte sta fermo: niente tremori, mai rollio e beccheggio insieme, velocità sotto 12°/s.
## È l'unico posto in cui le mani scrivono sulla camera, e solo se nessuna scena la sta usando (input spento).

## 0-1: «Movimento della testa» delle opzioni.
var testa := 1.0
## Di quanto ci si china (m, positivo = giù) e ci si sporge in avanti: lo chiedono i gesti.
var china := 0.0
var sporge := 0.0

const BECCHEGGIO := 0.8
const ROLLIO := 0.7
## Gradi al secondo, al massimo.
const VEL_MAX := 11.0

var corpo: Corpo
var _china := 0.0
var _sporge := 0.0
var _b := 0.0
var _r := 0.0
var _vel_prima := 0.0
var _spinta := 0.0
var _messo := false
## Il fiato entra piano (3 s) dopo una scena: quando il giocatore riprende la camera è esattamente la sua.
var _respira := 0.0
var _pos := Vector3.ZERO
var _rot := Vector3.ZERO


func _init(c: Corpo = null) -> void:
	corpo = c
	process_priority = 20


func _process(dt: float) -> void:
	var p := corpo.player
	if p == null or dt <= 0.0:
		return
	var libera := p.input_enabled and not p.is_sliding and p.camera.current
	if not libera:
		if _messo:
			_togli(p.camera)
		return
	testa = 1.0 if p.head_bob_enabled else 0.0
	var v := p.get_aim_basis().inverse() * p.velocity
	var piano := Vector2(p.velocity.x, p.velocity.z).length() if p.is_on_floor() else _vel_prima
	# partire e fermarsi: la testa cade un filo in avanti o indietro e torna in un quarto di secondo
	var a := (piano - _vel_prima) / dt
	_vel_prima = piano
	_spinta = lerpf(_spinta, clampf(a / 16.0, -1.0, 1.0), 1.0 - exp(-dt / 0.08))
	var meta_b := -BECCHEGGIO * _spinta * testa
	var meta_r := -ROLLIO * clampf(v.x / 3.4, -1.0, 1.0) * testa if p.is_on_floor() else 0.0
	if absf(meta_b) > 0.25:
		meta_r *= 0.0
	_b = move_toward(_b, lerpf(_b, meta_b, 1.0 - exp(-10.0 * dt)), VEL_MAX * dt)
	_r = move_toward(_r, lerpf(_r, meta_r, 1.0 - exp(-6.0 * dt)), VEL_MAX * dt)
	_china = lerpf(_china, china, 1.0 - exp(-9.0 * dt))
	_sporge = lerpf(_sporge, sporge, 1.0 - exp(-9.0 * dt))
	_respira = move_toward(_respira, 1.0, dt / 3.0)
	var cam := p.camera
	# giù nel mondo, non lungo lo sguardo
	var giu := p.head.global_basis.inverse() * Vector3(0.0, -_china - 0.0025 * corpo.fiato() * testa * _respira * _respira, 0.0)
	var avanti := p.head.global_basis.inverse() * (Basis(Vector3.UP, p.yaw) * Vector3(0.0, 0.0, -_sporge))
	_pos = giu + avanti
	_rot = Vector3(deg_to_rad(_b), 0.0, deg_to_rad(_r))
	cam.position = _pos
	cam.rotation = _rot
	_messo = true


func _togli(cam: Camera3D) -> void:
	_messo = false
	_respira = 0.0
	_china = 0.0
	_sporge = 0.0
	china = 0.0
	sporge = 0.0
	_b = 0.0
	_r = 0.0
	# si toglie solo quello che ci abbiamo messo noi: se una scena l'ha già presa in mano, è sua
	if cam.position.is_equal_approx(_pos):
		cam.position = Vector3.ZERO
	if cam.rotation.is_equal_approx(_rot):
		cam.rotation = Vector3.ZERO
