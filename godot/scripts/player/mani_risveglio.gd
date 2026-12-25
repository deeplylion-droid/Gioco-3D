class_name ManiRisveglio
extends Node
## I primi novanta secondi visti dalle mani (documento mani, sezione 5). Legge i tempi di RisveglioSqualo e non tocca né
## la camera né lui: se la scena cambia ritmo, le mani la seguono.
## Si aggancia da sola: Corpo la crea quando il livello ha un RisveglioSqualo.

static var attive := true

var corpo: Corpo
var scena: RisveglioSqualo
var _t := -1.0
var _fatti := {}
var _nastro: NastroPolso
var _base := Transform3D.IDENTITY
var _spinta := 0.0
var _indietro := 0.0
var _seg := false


func _init(c: Corpo = null, s: RisveglioSqualo = null) -> void:
	corpo = c
	scena = s
	process_priority = 40


func _tempo(nome: String, altrimenti: float) -> float:
	return float(scena.tempi.get(nome, altrimenti))


## Vero una volta sola, quando il tempo della scena passa [param t].
func _ora(chiave: String, t: float) -> bool:
	if _t < t or _fatti.has(chiave):
		return false
	_fatti[chiave] = true
	return true


func _process(dt: float) -> void:
	if not attive or not is_instance_valid(scena) or not is_instance_valid(corpo):
		return
	if scena.in_prologo():
		return
	if not scena.in_corso():
		if _t >= 0.0:
			_fine()
		return
	if _t < 0.0:
		_inizio()
	_t = scena._t
	var luce := _tempo("luce", 2.4)
	var apre := _tempo("apre", 5.0)
	var sin := corpo.mano(Corpo.SINISTRA)
	var des := corpo.mano(Corpo.DESTRA)
	# 0-1,6: il nastro si allenta, lascia un giro alla volta, scivola via
	if _nastro:
		_nastro.giri = 3.0 * (1.0 - smoothstep(0.25, 1.25, _t))
		_nastro.via = clampf((_t - 1.15) / 0.75, 0.0, 1.0)
		_nastro.forza = lerpf(0.75, 0.25, smoothstep(0.9, 1.9, _t))
		if _nastro.via >= 1.0:
			_nastro.queue_free()
			_nastro = null
	if _ora("molla", 0.95):
		sin.posa(&"difesa")
	if _ora("cade", 1.22):
		# lasciata andare, la mano ricade davanti alla faccia, e piano si chiude
		sin.vai(Transform3D(Corpo.base_mano(Vector3(0.66, 0.10, -0.74), Vector3(0.05, 0.80, 0.60)), Vector3(-0.165, -0.150, -0.345)), &"riposo", 0.55, true, Vector3(0.0, -0.015, 0.0))
		corpo.segno_vai(0.30, 1.2)
	if _ora("chiude", 1.85):
		sin.posa(&"pugno")
	# la luce resta: ci si tira su sulle mani, la sinistra si alza, una difesa da niente
	if _ora("su", luce + 0.08):
		des.vai(func() -> Transform3D: return _base * Transform3D(Corpo.base_mano(Vector3(-0.2, -0.12, -1.0), Vector3(0.1, 1.0, 0.0)), Vector3(0.24, 0.045, -0.20)), &"aperta", 0.30)
		sin.vai(_difesa, &"difesa", 0.42, false, Vector3(-0.03, 0.0, 0.05))
	# si ferma a fiutare il segno: un battito, e le dita che non stanno ferme
	if _ora("fiuta", 3.55):
		corpo.segno_lampo(0.75, 1.3)
		sin.posa(&"tesa")
	if _ora("lascia_terra", luce + 2.0):
		des.vai(_difesa_destra, &"difesa", 0.6, false)
	if _ora("bocca", apre):
		sin.posa(&"difesa")
	# i morsi: le mani scattano indietro di dieci centimetri e tornano, tremando
	var vicino := 0.0
	for m in scena.tempi.get("morsi", []):
		var d: float = _t - float(m[0])
		vicino = maxf(vicino, smoothstep(-0.10, 0.02, d) * (1.0 - smoothstep(float(m[1]) + 0.08, float(m[1]) + 0.55, d)))
	_indietro = lerpf(_indietro, vicino, 1.0 - exp(-30.0 * dt))
	corpo.paura = smoothstep(luce - 1.9, luce + 0.4, _t) * (1.0 - 0.75 * smoothstep(_tempo("corsa", 12.7), _tempo("porta", 13.9), _t))
	# lei chiama: il segno risponde
	var chiama := _tempo("richiamo", 8.4)
	if _ora("richiamo", chiama):
		corpo.segno_vai(0.12, 0.4)
		corpo.segno_lampo(1.2, 1.1)
	if _ora("abbassa", _tempo("arretra", 9.05) + 0.9):
		sin.vai(func() -> Transform3D: return _base * Transform3D(Corpo.base_mano(Vector3(0.25, 0.1, -1.0), Vector3(-0.5, 1.0, 0.1)), Vector3(-0.20, _occhi() - 0.42, -0.28)), &"pugno", 1.1)
		des.lascia(0.9)
	if _ora("posa_giu", _tempo("corsa", 12.7) + 0.3):
		sin.lascia(0.8)
	# ci si alza: la sinistra cerca il muro, poi si asciuga la faccia
	var alza := _tempo("porta", 13.9) + 1.9
	if _ora("muro", alza + 0.05):
		var m := _muro()
		if m != Transform3D.IDENTITY:
			sin.vai(m, &"appoggio", 0.45)
	if _ora("faccia", alza + 1.05):
		asciuga_faccia(corpo)


## La mano passa sulla faccia da sinistra a destra: vicina, sfocata dal movimento, 0,7 s.
static func asciuga_faccia(c: Corpo) -> void:
	var g := c.mano(Corpo.SINISTRA)
	var b := Corpo.base_mano(Vector3(0.80, 0.42, -0.25), Vector3(-0.15, 0.1, -1.0))
	var dove := func() -> Transform3D:
		var k := smoothstep(0.0, 1.0, g.quanto)
		return c.global_transform * Transform3D(b, Vector3(lerpf(-0.24, 0.10, k), lerpf(-0.13, -0.04, k), -0.135))
	g.vai(Transform3D(b, Vector3(-0.24, -0.13, -0.15)), &"appoggio", 0.24, true, Vector3(0.0, 0.0, -0.04))
	await g.arrivata
	g.vai(dove, &"appoggio", 0.42)
	await g.arrivata
	g.lascia(0.35)


func _occhi() -> float:
	return (_base.affine_inverse() * corpo.global_position).y


## Dritto davanti allo sguardo (solo l'imbardata della camera: l'orizzonte non c'entra).
func _davanti() -> Transform3D:
	var f := -corpo.global_basis.z
	return Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z)), corpo.global_position)


## Il polso davanti alla faccia, il palmo verso di lui: più in basso della bocca, mai in mezzo allo schermo.
func _difesa() -> Transform3D:
	var o := Vector3(-0.135, -0.178, -0.335 + 0.085 * _indietro)
	return _fuori(_davanti() * Transform3D(Corpo.base_mano(Vector3(0.24, 1.0, -0.06 + 0.22 * _indietro), Vector3(-0.22, 0.05, 1.0)), o))


func _difesa_destra() -> Transform3D:
	return _fuori(_davanti() * Transform3D(Corpo.base_mano(Vector3(-0.30, 1.0, -0.22), Vector3(0.45, 0.05, 1.0)), Vector3(0.185, -0.225, -0.31 + 0.08 * _indietro)))


## Mai dentro la pelle di lui: se palmo o dita sono a meno di 3 cm la mano arretra verso la camera.
func _fuori(m: Transform3D) -> Transform3D:
	var indietro := (corpo.global_position - m.origin).normalized()
	var pelle := scena._pelle_vicina(m.origin)
	if pelle.is_empty():
		_spinta = move_toward(_spinta, 0.0, 0.01)
		return m
	var serve := 0.0
	for q in [Vector3(0, 0, -0.17), Vector3(0, -0.02, -0.09), Vector3(0.05, 0, -0.13), Vector3(-0.05, 0, -0.13)]:
		var p: Vector3 = m * (q as Vector3)
		for v in pelle:
			var d := v - p
			# davanti a noi per meno di 5 cm (i vertici sono radi: uno ogni 8 cm)
			serve = maxf(serve, 0.05 - d.length())
	_spinta = maxf(serve, _spinta * 0.92)
	m.origin += indietro * minf(_spinta, 0.14)
	return m


func _muro() -> Transform3D:
	var p := corpo.player
	var da := p.global_position + Vector3.UP * 1.12 + _base.basis * Vector3(0.0, 0.0, -0.22)
	var q := PhysicsRayQueryParameters3D.create(da, da + _base.basis * Vector3(-0.95, 0.0, 0.0), Layers.WORLD, [p.get_rid()])
	var h := p.get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty():
		return Transform3D.IDENTITY
	var n: Vector3 = h.normal
	return Transform3D(Corpo.base_mano(Vector3.UP + _base.basis * Vector3(0.0, 0.0, -0.55), n), h.position + n * 0.026)


func _inizio() -> void:
	_fatti.clear()
	_t = 0.0
	var p := corpo.player
	_base = Transform3D(Basis(Vector3.UP, p.yaw), p.global_position)
	corpo.lancia(Corpo.Lancia.APPESA)
	var sin := corpo.mano(Corpo.SINISTRA)
	# qualcuno ti tiene per mano: il braccio alzato, molle, appeso al nastro
	var su := func() -> Transform3D:
		var o := sin_lento(corpo)
		return corpo.global_transform * Transform3D(Corpo.base_mano(Vector3(0.62, 0.16 + o * 0.03, -0.76), Vector3(0.10, 0.75, 0.65)), Vector3(-0.115, -0.055 + o * 0.004, -0.40))
	sin.vai(su, &"riposo", 0.0)
	sin.braccio.posa_subito(&"riposo")
	corpo.mano(Corpo.DESTRA).a_casa_subito()
	corpo.segno_vai(0.85, 0.02)
	_nastro = NastroPolso.crea(corpo)
	_nastro.coda = _base * Vector3(-1.15, 0.0, 0.15)


static func sin_lento(_c: Corpo) -> float:
	return sin(Time.get_ticks_msec() * 0.0016)


func _fine() -> void:
	_t = -1.0
	if _nastro:
		_nastro.queue_free()
		_nastro = null
	corpo.lancia(Corpo.Lancia.AUTO)
	corpo.segno_riposo()
	var tw := corpo.create_tween()
	tw.tween_property(corpo, ^"paura", 0.0, 9.0)
