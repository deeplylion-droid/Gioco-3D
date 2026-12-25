class_name LezioneOrma
extends Node3D
## L'orma. Sul terzo scoglio ci sono due orme di piede nudo, piccole, di sale: vanno dove vai tu. Una mano enorme esce dall'acqua, e
## pensi che cerchi te; invece con un polpastrello ne ripassa una, piano, tutto il contorno, perché non si cancelli. Poi se ne va.
## Si vede dal secondo scoglio. Dice anche che il terzo è tutto suo: ci arriva fino in mezzo. Tutta la scena è una funzione del tempo
## ([method a]).

const DURATA := 11.0
const LUNGA := 0.19
const SALE := Color(2.0, 1.65, 1.2, 0.95)
## Il contorno del piede in unità della lunghezza (x di lato, y in avanti dal centro).
const PIEDE := [Vector2(-0.10, -0.46), Vector2(0.09, -0.47), Vector2(0.17, -0.30), Vector2(0.14, -0.05), Vector2(0.21, 0.18), Vector2(0.24, 0.32), Vector2(0.16, 0.42), Vector2(0.02, 0.47),
	Vector2(-0.14, 0.50), Vector2(-0.22, 0.42), Vector2(-0.20, 0.20), Vector2(-0.10, 0.0), Vector2(-0.14, -0.22), Vector2(-0.10, -0.46)]

var zona: RapideGioco
var lei: LeiRapide
var fatta := false
var t := -1.0
var _orme: Array[Decal] = []
var _dove := Vector3.ZERO
var _avanti := Vector3.RIGHT
## Da dove arriva la mano: dal largo (la pozza a nord) verso lo scoglio.
var _via := Vector3(0.10, 0, 1.0).normalized()
var _pelo := -0.95
var _suoni := {}
var _curva := Curve2D.new()


func prepara(z: RapideGioco) -> void:
	zona = z
	lei = z.lei
	var c := PiantaRapide.scoglio("R3")
	var poi := PiantaRapide.scoglio("R4")
	_avanti = Vector3(poi.x - c.x, 0, poi.z - c.z).normalized()
	var lato := _avanti.cross(Vector3.UP).normalized()
	for q in PIEDE:
		_curva.add_point(q * LUNGA)
	for i in 2:
		var p := c - _via * 0.46 + _avanti * (-0.16 + 0.34 * i) + lato * (-0.06 if i == 0 else 0.06)
		p.y = z.guscio.a_terra(p.x, p.z, c.y + 1.2)
		var d := Decal.new()
		d.name = "Orma%d" % i
		d.texture_albedo = load(DisegnoBambino.IMPRONTE[i])
		d.size = Vector3(LUNGA * 0.46, 0.3, LUNGA)
		# asciugandosi hanno lasciato il sale: chiare sulla roccia scura
		d.modulate = SALE
		d.albedo_mix = 0.9
		d.distance_fade_enabled = true
		d.distance_fade_begin = 14.0
		d.position = p
		d.basis = Basis.looking_at(_avanti, Vector3.UP)
		add_child(d)
		_orme.append(d)
	_dove = _orme[0].position


func _process(delta: float) -> void:
	if zona == null or fatta:
		return
	if t < 0.0:
		var p := zona.piedi()
		if p == Vector3.INF or not zona.lezione.fatta or zona.progresso > 2:
			return
		var r2 := PiantaRapide.scoglio("R2")
		if Vector2(p.x - r2.x, p.z - r2.z).length() < 1.15 and absf(p.y - r2.y) < 0.8 and zona.libera_scena():
			t = 0.0
		return
	t += delta
	# chi le cammina incontro la fa ritirare
	var p2 := zona.piedi()
	if t < 9.0 and Vector2(p2.x - _dove.x, p2.z - _dove.z).length() < 1.0:
		t = 9.0
	a(t)
	if t >= DURATA:
		finita()


func finita() -> void:
	if t >= 0.0:
		zona.chiudi_scena()
	t = -1.0
	fatta = true


static func _k(x: float, da: float, a_: float) -> float:
	return smoothstep(da, a_, x)


func a(s: float) -> void:
	var o := zona.global_position
	var acqua := _dove - _via * 1.2
	acqua.y = _pelo - 0.38
	var forza := _k(s, 0.0, 1.0) * (1.0 - _k(s, 9.8, 11.0))
	zona.luce_di_scena(acqua - _via * 2.2 * (1.0 - _k(s, 0.0, 1.6) + _k(s, 9.6, 11.0)), forza, _k(s, 1.4, 1.9) * (1.0 - _k(s, 2.2, 2.6)))
	lei.mostra(s > 2.1 and s < 10.2)
	lei.luce.global_position = o + acqua
	lei.luce.light_energy = 2.0 * forza
	lei.luce.visible = forza > 0.01
	# esce alta, aperta, sopra lo scoglio, dalla tua parte: sembra che cerchi. Si ferma. Poi si abbassa sull'orma
	var fuori := _k(s, 2.1, 2.7) * (1.0 - _k(s, 9.3, 10.1))
	var giu := _k(s, 3.5, 4.3) * (1.0 - _k(s, 8.7, 9.2))
	var giro := clampf((s - 4.4) / 4.1, 0.0, 1.0)
	giro = giro * giro * (3.0 - 2.0 * giro) * 0.35 + giro * 0.65
	var q := _curva.sample_baked(giro * _curva.get_baked_length())
	var b := _orme[0].basis
	var punta := _dove + b.x * q.x - b.z * q.y + Vector3.UP * 0.012
	# il palmo posa sulla pietra, le dita distese davanti: è la punta che segue il contorno
	var pal := punta - _via * LeiRapide.PALMO_PUNTA
	pal.y = maxf(zona.guscio.a_terra(pal.x, pal.z, _dove.y + 0.8), _dove.y - 0.03) + 0.045
	punta.y = maxf(punta.y, zona.guscio.a_terra(punta.x, punta.z, _dove.y + 0.8) + 0.02)
	var dita_giu := (punta - pal).normalized()
	var palmo_giu := (Vector3.DOWN - dita_giu * Vector3.DOWN.dot(dita_giu)).normalized()
	var verso_te := Vector3(-1, 0, 0.1)
	var dita := (Vector3.UP * 0.75 + verso_te * 0.55 + _via * 0.3).normalized().slerp(dita_giu, giu).normalized()
	var palmo := (verso_te * 0.8 - Vector3.UP * 0.4).normalized().slerp(palmo_giu, giu).normalized()
	var alta := _dove - _via * 0.25 + Vector3.UP * 0.62
	var pm := acqua.lerp(alta.lerp(pal, giu), fuori)
	# (tutte le dita aperte finché cerca; distese anche mentre ripassa)
	lei.mano_tesa(o + pm, dita, palmo, _via, o.y + _pelo, lerpf(0.05, 0.10, giu))
	# (bagnata di fresco prende la luce di lei; poi torna sale)
	_orme[0].modulate = SALE.lerp(Color(3.4, 1.5, 2.0, 1.0), giro * _k(s, 4.4, 5.0) * (1.0 - 0.7 * _k(s, 9.0, 11.0)))
	for q2 in [[0.1, &"fossa_ribolle_loop", 0.0, 1.0], [2.15, &"riemersione", -8.0, 1.2], [4.4, &"lei_mm", -8.0, 1.0], [9.4, &"lei_scivola_sotto", -8.0, 1.2]]:
		if q2[2] != 0.0 and s >= q2[0] and s < float(q2[0]) + 0.3 and not _suoni.has(q2[1]):
			_suoni[q2[1]] = true
			Audio.suona(q2[1], o + _dove, q2[2], q2[3])
