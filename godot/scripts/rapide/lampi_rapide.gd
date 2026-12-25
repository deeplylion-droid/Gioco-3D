class_name LampiRapide
extends Node3D
## Tre lampi in tutta la zona, dietro la tela. Al primo si vedono le centine e una catena tesa di traverso; al secondo, dalla cengia, si
## capisce che alla catena c'è un bambino con la testa quadrata, e che tira; il terzo è nel buio, dopo la caduta: è in piedi, con la
## catena rotta in mano (lo chiama GiroRapide). I primi due aspettano che si guardi verso il sole, ma non per sempre.

const PAZIENZA := 14.0
## [tappa da cui vale, quanto dopo (s), posa per SoleFinto.lampeggia]
const LAMPI := [[2, 1.6, SoleFinto.POSA_CATENA], [5, 2.4, SoleFinto.POSA_TIRA]]

var zona: RapideGioco
var fatti := 0
var _t := 0.0


func prepara(z: RapideGioco) -> void:
	zona = z


func _physics_process(delta: float) -> void:
	if zona == null or fatti >= LAMPI.size() or zona.giro.fase != GiroRapide.Fase.NIENTE:
		return
	var q: Array = LAMPI[fatti]
	if zona.progresso < int(q[0]) or zona.piedi() == Vector3.INF:
		_t = 0.0
		return
	_t += delta
	if _t < float(q[1]) or not (guarda_il_sole() or _t > PAZIENZA):
		return
	_t = 0.0
	fatti += 1
	zona.sole.lampeggia(q[2])
	# il tuono arriva dopo, dal legno della nave; al secondo, dietro la tela, qualcuno prende fiato
	var dopo := create_tween()
	if fatti == 2:
		dopo.tween_interval(0.5)
		dopo.tween_callback(func() -> void: Audio.suona(&"fiato_boccata", zona.sole.luce, -2.0, 1.45))
	dopo.tween_interval(1.3)
	dopo.tween_callback(func() -> void: Audio.suona(&"tuono_lontano", zona.sole.luce, 2.0, 0.9))


func guarda_il_sole() -> bool:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return false
	var v := zona.sole.luce.global_position - c.global_position
	var a := -c.global_basis.z
	return Vector2(v.x, v.z).normalized().dot(Vector2(a.x, a.z).normalized()) > 0.86
