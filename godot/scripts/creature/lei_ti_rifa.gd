class_name LeiTiRifa
extends Node
## L'oblò del personale: lei è di spalle, un braccio teso, una lancia che non c'è, e rifà i tuoi primi secondi con lo
## zaino (RegistroGesti, ImitaGesti). Quando finisce rimette la mano sul petto e si gira. E adesso ti copia dal vivo, mezzo
## secondo dopo di te. Poi, mentre stai fermo, una volta sola, lo fa **prima** di te. La pupilla diventa un punto; abbassa
## il braccio, viene al vetro e aspetta.
## Se distogli lo sguardo prima, è sparita. Una volta sola. Si attacca da sola all'oblò col nome giusto
## ([constant OBLO]); per un altro oblò: oblo.add_child(LeiTiRifa.new()). Se eri sempre fermo, l'oblò fa come prima.
## Accesa dalla 0.8.0. Indietro: LeiTiRifa.acceso = false.

const OBLO := &"ObloPersonale"
static var acceso := true

enum Fase { ASPETTA, DI_SPALLE, RIFA, SI_GIRA, AL_VETRO, FINITA, COPIA, PRIMA, VIENE }
var fase := Fase.ASPETTA
## Quanto è di sbieco, di spalle (gradi): il braccio teso si stacca dal corpo.
const SBIECO := 52.0
## Il collo al centro del vetro, tanto indietro (m).
const DIETRO := 0.8
## Di fronte, mentre ti copia: più indietro, il braccio teso non deve toccare il vetro (m).
const INDIETRO := 1.55
## Mentre ti copia la sua luce indietreggia con lei (m): se resta al vetro il viso e il braccio si perdono nel nero.
const LUCE_INDIETRO := 0.85
const MEZZO_SECONDO := 0.5
## Quanto ti copia prima di farlo lei: almeno questi secondi e due gesti tuoi, o comunque dopo i secondi massimi.
const COPIA := Vector2(4.5, 11.0)
## Spostata verso il bordo (m): nel vetro ci deve stare anche il braccio.
const DI_LATO := -0.13

var _o: ObloLei
var _im: ImitaGesti
var _clip := {}
var _t := 0.0
var _luce0 := Vector3.ZERO
var _da := Transform3D.IDENTITY
var _fronte := Transform3D.IDENTITY
var _fermo := 0.0


## La chiama ogni oblò quando nasce (ObloLei._ready): così c'è sempre, anche con «Continua» e dopo una morte, e c'è già quando il
## salvataggio rimette le cose a posto («già vista» compreso).
static func aggancia_a(n: ObloLei) -> void:
	if n.name == OBLO and acceso and n.get_node_or_null(^"LeiTiRifa") == null:
		n.add_child(LeiTiRifa.new())


func _ready() -> void:
	name = "LeiTiRifa"
	add_to_group(&"persist")
	_o = get_parent() as ObloLei
	if _o:
		_o.comparsa.connect(_comparsa)
		_o.staccata.connect(_staccata)


func _comparsa() -> void:
	if fase == Fase.FINITA or not acceso:
		return
	_clip = RegistroGesti.la_piu_mossa(&"primo_zaino")
	if _clip.is_empty():
		return
	var l := _o.lei
	if not is_instance_valid(l) or not is_instance_valid(l.lei):
		return
	l.posa = "schiacciata"
	l._anima("incombe", 0.0)
	var sk := l.lei.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	if is_instance_valid(_im):
		_im.queue_free()
	_im = ImitaGesti.new()
	sk.add_child(_im)
	_im.finita.connect(func() -> void: _vai(Fase.SI_GIRA))
	_im.spruzzo.connect(func(si: bool) -> void:
		if si:
			Audio.suona(&"lei_fa_la_pompa", _o.global_position))
	# (la testa in «incombe» sta in un altro punto che nelle pose degli oblò: si misura, e si porta il collo al vetro)
	var collo := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("collo")).origin
	var giro := Basis(Vector3.UP, PI + deg_to_rad(SBIECO))
	var qui := l.lei.global_transform
	var rel := qui.affine_inverse() * collo
	var base := l.global_basis * giro
	var lato := Vector3.UP.cross(_o.normale())
	var dove := _o.centro_vetro() - _o.normale() * DIETRO + Vector3.UP * 0.02 - lato * DI_LATO
	l.lei.global_transform = Transform3D(base, dove - base * rel)
	# (dove starà di fronte, a braccio teso)
	var fronte := l.global_basis
	_fronte = l.global_transform.affine_inverse() * Transform3D(fronte, _o.centro_vetro() - _o.normale() * INDIETRO + Vector3.DOWN * 0.10 - fronte * rel)
	l.lei.segui_con_la_testa(0.0, 0.01)
	# La sua luce fra il vetro e lei, in alto: disegna la schiena, i capelli e il braccio teso.
	_luce0 = l._luce.position
	l._luce.light_energy = 2.6
	l._luce.global_position = _o.centro_vetro() - _o.normale() * 0.3 + Vector3.UP * 0.42 + lato * 0.05
	_vai(Fase.DI_SPALLE)


func _vai(f: Fase) -> void:
	fase = f
	_t = 0.0
	_fermo = 0.0
	if f == Fase.SI_GIRA and _o.lei and _o.lei.lei:
		_da = _o.lei.lei.transform


func _process(delta: float) -> void:
	if fase == Fase.ASPETTA or fase == Fase.FINITA:
		return
	var l := _o.lei
	if not is_instance_valid(l) or not is_instance_valid(l.lei):
		return
	if not is_instance_valid(_im):
		return
	_t += delta
	match fase:
		Fase.DI_SPALLE:
			# comincia quando la guardi (prima è solo una schiena nel buio), non oltre due secondi dopo
			if _o.stato == ObloLei.Stato.VISTA or _o._t_vista > 0.35:
				_im.rifai(_clip)
				_vai(Fase.RIFA)
		Fase.SI_GIRA:
			# (il braccio è già tornato sul petto: solo allora si volta)
			if _im.peso > 0.01:
				_t = 0.0
				return
			var k := clampf(_t / 1.7, 0.0, 1.0)
			var e := k * k * (3.0 - 2.0 * k)
			var b := _da.basis.get_rotation_quaternion().slerp(_fronte.basis.get_rotation_quaternion(), clampf(e * 1.2, 0.0, 1.0))
			l.lei.transform = Transform3D(Basis(b), _da.origin.lerp(_fronte.origin, e))
			l._luce.light_energy = move_toward(l._luce.light_energy, 2.7, delta)
			var luce_qui := _o.centro_vetro() - _o.normale() * LUCE_INDIETRO + Vector3.UP * 0.22
			l._luce.global_position = l._luce.global_position.lerp(luce_qui, 1.0 - exp(-3.0 * delta))
			if l.lei.vivo and _t <= delta * 1.5:
				l.lei.vivo.mette(&"luce", 1.0, 1.2)
			if k >= 1.0:
				_im.specchio(MEZZO_SECONDO)
				_vai(Fase.COPIA)
		Fase.COPIA:
			var g := GameState.player
			var fermo := g and is_instance_valid(g) and _sta_fermo()
			_fermo = _fermo + delta if fermo else 0.0
			if (_t > COPIA.x and _im.rifatti >= 2 or _t > COPIA.y) and _fermo > 0.8:
				_im.prima_di_te()
				_vai(Fase.PRIMA)
		Fase.PRIMA:
			# (l'ha fatto prima lei: se ne accorge anche lei)
			if _t - delta < 1.15 and _t >= 1.15:
				if l.lei.vivo:
					l.lei.vivo.pupilla_a(0.5, 0.12)
			if _t > 2.3:
				_im.smetti()
				_vai(Fase.VIENE)
		Fase.VIENE:
			if _im.peso > 0.01:
				_t = 0.0
				return
			if _t <= delta * 1.5:
				l._anima("oblo_schiacciata", 1.1)
				if l.lei.vivo:
					l.lei.vivo.lascia(&"pupilla")
					l.lei.vivo.lascia(&"luce")
			var k := clampf(_t / 1.6, 0.0, 1.0)
			var e := k * k * (3.0 - 2.0 * k)
			l.lei.transform = _fronte.interpolate_with(Transform3D.IDENTITY, e)
			l._luce.position = l._luce.position.lerp(_luce0, 1.0 - exp(-3.0 * delta))
			if k >= 1.0:
				l.lei.transform = Transform3D.IDENTITY
				_vai(Fase.AL_VETRO)


## Non ti muovi e non spari: adesso tocca a lei.
func _sta_fermo() -> bool:
	var a := RegistroGesti.quando(0.0)
	var b := RegistroGesti.quando(0.3)
	return not a.is_empty() and float(a.getto) < 0.2 and float(a.passo) < 0.4 and absf(wrapf(float(a.yaw) - float(b.yaw), -PI, PI)) < 0.06


func _staccata() -> void:
	if fase == Fase.ASPETTA or fase == Fase.FINITA:
		return
	var l := _o.lei
	if is_instance_valid(_im):
		_im.smetti()
	if not is_instance_valid(l) or not is_instance_valid(l.lei):
		fase = Fase.FINITA
		return
	if l.lei.vivo:
		l.lei.vivo.lascia(&"luce")
	if l and l.lei and fase != Fase.AL_VETRO:
		var tw := create_tween()
		tw.tween_property(l.lei, ^"transform", Transform3D.IDENTITY, 0.3)
	# (l'ha vista: non si ripete)
	fase = Fase.FINITA


func save_state() -> Dictionary:
	return {"finita": fase == Fase.FINITA}


func load_state(d: Dictionary) -> void:
	fase = Fase.FINITA if bool(d.get("finita", false)) else Fase.ASPETTA
