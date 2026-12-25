class_name LezioneSale
extends Node3D
## L'ultimo centimetro: la regola delle rapide, fatta vedere da lei prima che costi qualcosa. Una mano esce dalla laguna, sale sul
## fianco dello scoglio R2 per prendere un pallone e si ferma dove comincia la roccia asciutta, come contro un vetro. Tasta.
## Graffia il sale. Poi il pallone rotola giù da solo (di là c'è uno zoccoletto), e lei lo porta sotto. Tutta la scena è una
## funzione del tempo: [method a].

signal finita

const DURATA := 11.5
## Da dove si vede: il fianco di R2 verso la pedana.
const FIANCO := Vector3(-0.42, 0, -0.907)

var zona: RapideGioco
var lei: LeiRapide
var pallone: Node3D
var fatta := false
var t := -1.0
var _pelo := -0.95
var _riga := -0.45
var _c := Vector3.ZERO
var _su := {}            # quota -> punto sul fianco
var _palla0 := Vector3.ZERO
var _suoni := {}


func prepara(z: RapideGioco) -> void:
	zona = z
	lei = z.lei
	_c = PiantaRapide.scoglio("R2")
	_riga = _pelo + float(PiantaRapide.dati()["laguna"]["mano"])
	for i in 24:
		var y := _pelo - 0.1 + i * 0.05
		_su[i] = _fianco(y)
	# il pallone sull'orlo, sopra la riga
	var q := _c + FIANCO * 0.62
	_palla0 = Vector3(q.x, z.guscio.a_terra(q.x, q.z, 1.2), q.z)
	pallone = z.guscio.modello("pallone", _palla0, 30.0)


## Il punto della roccia sul fianco alla quota [param y] (R).
func _fianco(y: float) -> Vector3:
	var o := zona.global_position
	var da := o + Vector3(_c.x, y, _c.z) + FIANCO * 2.6
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(da, da - FIANCO * 2.6, Layers.WORLD))
	return h["position"] - o if not h.is_empty() else Vector3(_c.x, y, _c.z) + FIANCO * 0.95


func _sul_fianco(y: float) -> Vector3:
	var i := clampf((y - (_pelo - 0.1)) / 0.05, 0.0, 22.99)
	return (_su[int(i)] as Vector3).lerp(_su[int(i) + 1], fmod(i, 1.0))


func parte() -> void:
	if fatta or t >= 0.0:
		return
	t = 0.0


func _process(delta: float) -> void:
	if t < 0.0:
		return
	t += delta
	a(t)
	if t >= DURATA:
		t = -1.0
		fatta = true
		lei.mostra(false)
		zona.luce_di_scena(Vector3.ZERO, 0.0, 0.0)
		finita.emit()


static func _k(x: float, da: float, a_: float) -> float:
	return smoothstep(da, a_, x)


## Lo stato della scena all'istante [param s].
func a(s: float) -> void:
	# la luce arriva da sotto (0-2), si ferma, le fiammelle tornano intere (2-3,5)
	var fuori := _c + FIANCO * 1.75
	var via := _c + FIANCO * 4.6 + Vector3(1.0, 0, 0)
	var arriva := _k(s, 0.0, 2.2) - _k(s, 9.6, 11.4)
	var dove := via.lerp(fuori, arriva)
	dove.y = _pelo - 0.38
	var forza := _k(s, 0.0, 1.2) * (1.0 - _k(s, 10.2, 11.4))
	zona.luce_di_scena(dove, forza * 1.1, _k(s, 2.0, 2.6) * (1.0 - _k(s, 3.5, 3.9)))
	var o := zona.global_position
	if s < 3.4:
		lei.mostra(false)
		pallone.position = _palla0
	else:
		lei.mostra(true)
	lei.luce.global_position = o + dove
	lei.luce.light_energy = 2.2 * forza
	lei.luce.visible = forza > 0.01
	# la mano: esce, sbatte, sale a tastoni fino alla riga; ci si ferma; tre volte ci prova; graffia
	var alto := lerpf(_pelo - 0.55, _pelo + 0.10, _k(s, 3.4, 3.8))
	alto = lerpf(alto, _riga - 0.20, _k(s, 4.3, 5.0) * 0.6 + _k(s, 5.2, 5.6) * 0.4)
	# (il palmo sta 14 cm sotto la punta delle dita: le dita si fermano sulla riga, mai oltre)
	var spinta := maxf(_colpo(s, 6.0, 0.5), maxf(_colpo(s, 6.9, 0.5), _colpo(s, 7.7, 0.35)))
	alto += 0.045 * spinta - 0.05 * _k(s, 8.1, 8.6)
	var giu := _k(s, 9.35, 9.9)
	var p := _sul_fianco(alto)
	var chiuse := 0.55 - 0.45 * _k(s, 3.7, 3.95) + 0.10 * sin(s * 7.0) * _k(s, 4.2, 4.6) * (1.0 - _k(s, 5.6, 5.9)) + 0.35 * _k(s, 8.0, 8.5)
	var dita := (Vector3.UP + Vector3(0.12 * sin(s * 2.3), 0, 0.12 * cos(s * 1.9)) * (1.0 - spinta)).normalized()
	var palmo := -FIANCO
	# il pallone rotola giù: lei lo segue, lo prende, va
	var cade := _k(s, 8.9, 9.05)
	if s > 8.75:
		var f := clampf((s - 8.75) / 0.60, 0.0, 1.0)
		var orlo := _palla0 + FIANCO * (0.30 * f + 0.30 * f * f)
		pallone.position = Vector3(orlo.x, _palla0.y - 1.05 * f * f, orlo.z)
		pallone.rotation = Vector3(f * 5.0, 0.5, f * 2.0)
	if cade > 0.0:
		var acqua := _c + FIANCO * 1.55 + Vector3.UP * (_pelo + 0.12)
		p = p.lerp(acqua, _k(s, 9.0, 9.35)) - Vector3.UP * 0.95 * giu
		palmo = (-FIANCO).lerp(Vector3.DOWN, _k(s, 9.0, 9.3)).normalized()
		dita = dita.lerp(-FIANCO + Vector3.UP * 0.2, _k(s, 9.0, 9.3)).normalized()
		chiuse = lerpf(chiuse, 0.45, _k(s, 9.2, 9.4))
		if s > 9.35:
			pallone.position = acqua + Vector3.UP * (-0.22 - 0.95 * giu)
			pallone.visible = giu < 0.98
	if lei.modello.visible:
		lei.illumina(o + p, FIANCO, 1.6 * forza)
		lei.mano(o + p, dita, palmo, -FIANCO, o.y + _pelo, chiuse)
	_suona(s)


static func _colpo(s: float, quando: float, lungo: float) -> float:
	return smoothstep(0.0, lungo * 0.35, s - quando) * (1.0 - smoothstep(lungo * 0.6, lungo, s - quando))


func _suona(s: float) -> void:
	var o := zona.global_position
	for q in [[0.2, &"fossa_ribolle_loop", 0.0, 0.0], [3.45, &"riemersione", -8.0, 1.3], [3.85, &"passo_bagnato", -2.0, 0.8], [5.0, &"passo_bagnato", -8.0, 1.1], [6.1, &"passo_bagnato", -9.0, 1.3], [7.0, &"passo_bagnato", -9.0, 1.35],
			[8.75, &"passo_agnellino", -4.0, 1.0], [9.35, &"atterraggio_acqua", -6.0, 1.3], [9.9, &"lei_scivola_sotto", -8.0, 1.2]]:
		if s >= q[0] and not _suoni.has(q[0]) and s < float(q[0]) + 0.3:
			_suoni[q[0]] = true
			if q[2] != 0.0:
				Audio.suona(q[1], o + _c + FIANCO + Vector3.UP * _pelo, q[2], q[3])
