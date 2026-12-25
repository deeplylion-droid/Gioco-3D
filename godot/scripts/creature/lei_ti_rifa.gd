class_name LeiTiRifa
extends Node
## L'oblò del personale: lei è di spalle, un braccio teso, una lancia che non c'è, e rifà i tuoi primi secondi con lo
## zaino (RegistroGesti, ImitaGesti). Quando finisce rimette la mano sul petto, si gira, viene al vetro e aspetta.
## Se distogli lo sguardo prima, è sparita. Una volta sola. Si attacca da sola all'oblò col nome giusto
## ([constant OBLO]); per un altro oblò: oblo.add_child(LeiTiRifa.new()). Se eri sempre fermo, l'oblò fa come prima.
## Spenta fino alla 0.8.0 (direttore, 24 dicembre): si accende con LeiTiRifa.acceso = true.

const OBLO := &"ObloPersonale"
static var acceso := false

enum Fase { ASPETTA, DI_SPALLE, RIFA, SI_GIRA, AL_VETRO, FINITA }
var fase := Fase.ASPETTA
## Quanto è di sbieco, di spalle (gradi): il braccio teso si stacca dal corpo.
const SBIECO := 52.0
## Il collo al centro del vetro, tanto indietro (m).
const DIETRO := 0.8
## Spostata verso il bordo (m): nel vetro ci deve stare anche il braccio.
const DI_LATO := -0.13

var _o: ObloLei
var _im: ImitaGesti
var _clip := {}
var _t := 0.0
var _luce0 := Vector3.ZERO
var _da := Transform3D.IDENTITY


static func aggancia_a(n: Node) -> void:
	if n is ObloLei and n.name == OBLO and acceso and n.get_node_or_null(^"LeiTiRifa") == null:
		n.add_child.call_deferred(LeiTiRifa.new())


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
	if l == null or l.lei == null:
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
	l.lei.segui_con_la_testa(0.0, 0.01)
	# La sua luce fra il vetro e lei, in alto: disegna la schiena, i capelli e il braccio teso.
	_luce0 = l._luce.position
	l._luce.light_energy = 2.6
	l._luce.global_position = _o.centro_vetro() - _o.normale() * 0.3 + Vector3.UP * 0.42 + lato * 0.05
	_vai(Fase.DI_SPALLE)


func _vai(f: Fase) -> void:
	fase = f
	_t = 0.0
	if f == Fase.SI_GIRA and _o.lei and _o.lei.lei:
		_da = _o.lei.lei.transform


func _process(delta: float) -> void:
	if fase == Fase.ASPETTA or fase == Fase.FINITA:
		return
	var l := _o.lei
	if l == null or l.lei == null:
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
			if _t - delta < 0.5 and _t >= 0.5:
				l._anima("oblo_schiacciata", 1.1)
			# in arco: prima si volta, poi viene al vetro
			var b := _da.basis.get_rotation_quaternion().slerp(Quaternion.IDENTITY, clampf(e * 1.35, 0.0, 1.0))
			l.lei.transform = Transform3D(Basis(b), _da.origin.lerp(Vector3.ZERO, smoothstep(0.35, 1.0, k)))
			l._luce.light_energy = move_toward(l._luce.light_energy, 4.0, delta)
			l._luce.position = l._luce.position.lerp(_luce0, 1.0 - exp(-3.0 * delta))
			if k >= 1.0:
				l.lei.transform = Transform3D.IDENTITY
				_vai(Fase.AL_VETRO)


func _staccata() -> void:
	if fase == Fase.ASPETTA or fase == Fase.FINITA:
		return
	var l := _o.lei
	if is_instance_valid(_im):
		_im.smetti()
	if l and l.lei and fase != Fase.AL_VETRO:
		var tw := create_tween()
		tw.tween_property(l.lei, ^"transform", Transform3D.IDENTITY, 0.3)
	# (l'ha vista: non si ripete)
	fase = Fase.FINITA


func save_state() -> Dictionary:
	return {"finita": fase == Fase.FINITA}


func load_state(d: Dictionary) -> void:
	fase = Fase.FINITA if bool(d.get("finita", false)) else Fase.ASPETTA
