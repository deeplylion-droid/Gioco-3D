class_name StoffaInterni
extends Node3D
## La stoffa: l'unica cosa bianca e asciutta della nave, e l'unica cosa che il mare non sa fare (docs/visione/reparti/interni.md,
## intervento 5 e sezione 4). Qui stanno gli scambi: niente si muove mai sotto gli occhi.
## - il mucchio di asciugamani sotto il neon non c'è più, e nel fascio dell'oblò c'è un cigno (mentre giri il volantino);
## - lui, nel letto, ha la testa girata verso la porta (quando te ne vai);
## - il guardiano del gabbiotto, passato il tornello, guarda te;
## - la figura di spugna sul tavolo della biancheria adesso ha una mano (quando sei nelle docce).

signal scambiato(nome: StringName)

## Spento: le cose restano al loro posto (il mucchio, il letto rifatto).
@export var attiva := true

const FLOP := 0.95                    # s dopo l'inizio del giro del volantino
const TESTA_GIRATA := 64.0            # gradi, verso la porta

var fatti := {}                       # nome -> true
var _r: Node3D                        # gli ambienti
var _mucchio: Node3D
var _cigno: Node3D
var _testa: Node3D
var _testa_riposo: Transform3D
var _mano: Node3D
var _guardiano: Node3D
var _guardiano_riposo: Transform3D
var _oltre_tornello := false
var _mucchio_corpo: StaticBody3D
var _vicino_al_letto := false
var _t := 0.0


func prepara(ambienti: Node3D) -> void:
	_r = ambienti
	_mucchio = ambienti.find_child("asciugamano_corridoio", true, false) as Node3D
	_cigno = ambienti.find_child("cigno", true, false) as Node3D
	_testa = ambienti.find_child("testa_lui", true, false) as Node3D
	_mano = ambienti.find_child("figura_mano", true, false) as Node3D
	_guardiano = ambienti.find_child("guardiano_testa", true, false) as Node3D
	if _guardiano:
		_guardiano_riposo = _guardiano.transform
	if _testa:
		_testa_riposo = _testa.transform
	if _cigno:
		_cigno.visible = false
	if _mano:
		_mano.visible = false
	if _mucchio is MeshInstance3D:
		_mucchio_corpo = _corpo(_mucchio as MeshInstance3D)
	add_to_group(&"persist")


func _corpo(m: MeshInstance3D) -> StaticBody3D:
	var bb := m.get_aabb()
	var c := StaticBody3D.new()
	c.name = "Corpo"
	c.collision_layer = Layers.WORLD
	c.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = bb.size * Vector3(0.8, 0.9, 0.8)
	cs.shape = b
	cs.position = bb.get_center()
	c.add_child(cs)
	m.add_child(c)
	return c


## Il volantino ha cominciato a girare: il giocatore ha la faccia contro la porta, un secondo e mezzo.
func sul_volantino() -> void:
	if not attiva or fatti.has(&"cigno"):
		return
	await get_tree().create_timer(FLOP).timeout
	if _cigno:
		Audio.suona(&"stoffa_flop", _cigno.global_position, -2.0)
	_fai(&"cigno")


func _fai(nome: StringName) -> void:
	if fatti.has(nome):
		return
	fatti[nome] = true
	_applica(nome)
	scambiato.emit(nome)


func _applica(nome: StringName) -> void:
	match nome:
		&"cigno":
			if _mucchio:
				_mucchio.visible = false
			if _mucchio_corpo:
				_mucchio_corpo.process_mode = Node.PROCESS_MODE_DISABLED
				_mucchio_corpo.collision_layer = 0
			if _cigno:
				_cigno.visible = true
		&"testa":
			if _testa:
				_testa.transform = _testa_riposo * Transform3D(Basis(_testa_riposo.basis.inverse() * Vector3.RIGHT, deg_to_rad(TESTA_GIRATA)), Vector3.ZERO)
		&"guardiano":
			if _guardiano:
				# dal tornello alla strada verso la saracinesca: gira la testa a nord-ovest
				_guardiano.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-52.0)) * _guardiano_riposo.basis, _guardiano_riposo.origin)
		&"mano":
			if _mano:
				_mano.visible = true


func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or not attiva or GameState.player == null or _r == null:
		return
	_t = 0.1
	var p := GameState.player
	var q := _r.to_local(p.global_position)
	if _testa and not fatti.has(&"testa"):
		var nella_cabina := q.x > 0.0 and q.x < 2.8 and q.z < -6.6 and q.z > -10.2
		if nella_cabina and q.distance_to(Vector3(1.0, 0.0, -8.0)) < 1.1 and q.x > 0.65:
			_vicino_al_letto = true
		# se ne va: è verso la porta e non lo guarda
		elif _vicino_al_letto and q.x < 0.75 and not VistaInterni.vede(p, _testa.global_position, 0.3):
			_fai(&"testa")
	if _mano and not fatti.has(&"mano"):
		if q.x > 3.6 and q.z < -11.0 and not VistaInterni.vede(p, _mano.global_position, 0.5):
			_fai(&"mano")

	if _guardiano and not fatti.has(&"guardiano") and q.z < -17.2 and q.z > -20.4 and q.x > 8.6 and q.x < 10.8:
		if not VistaInterni.vede(p, _guardiano.global_position, 0.35):
			_fai(&"guardiano")


func save_state() -> Dictionary:
	return {"fatti": fatti.keys()}


func load_state(d: Dictionary) -> void:
	for n in d.get("fatti", []):
		if not fatti.has(StringName(n)):
			fatti[StringName(n)] = true
			_applica(StringName(n))
