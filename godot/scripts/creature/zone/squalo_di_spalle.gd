class_name SqualoDiSpalle
extends Node3D
## Il bagnino in mezzo alla strada, di spalle. Non fa niente. Respira, e le branchie gli si accendono di rosa a ogni respiro. Bisogna passargli accanto.
## Quando sei a meno di [member trattiene_a] metri il respiro si ferma: ti ha sentito. Non si volta. Quando ti allontani ricomincia. Se poi torni a
## guardare, da lontano e dopo averlo perso di vista, non c'è più: resta la pozza. Mai un attacco, mai uno scatto.
## Non lo si sposta. Se gli spari l'acqua gli scorre addosso e lui respira più forte: basta.
## Origine fra i suoi piedi, guarda verso +Z (chi arriva gli arriva da -Z). Vuole almeno [constant VARCO] m liberi per lato.

signal passato
signal andato

## Mezza larghezza del corpo che non si attraversa, e quanto spazio deve restare da una parte (m).
const RAGGIO := 0.56
const VARCO := 0.85

@export var trattiene_a := 2.6
## Quanto dura un respiro (s).
@export var respiro := 3.6

var squalo: SqualoFiume
var _t := 0.0
var _oltre := false
var _perso := 0.0
var _suonato := false
## Quanto è appena stato bagnato (0-1): il respiro si fa più forte e corto, e cala in 6 s.
var bagnato := 0.0


func _ready() -> void:
	squalo = SqualoFiume.new()
	squalo.name = "Bagnino"
	add_child(squalo)
	squalo.set_process(false)
	squalo.set_physics_process(false)
	squalo._muso.monitorable = false
	squalo.posa(&"strada_spalle", global_transform)
	var corpo := StaticBody3D.new()
	corpo.name = "Corpo"
	# [avanti (m), raggio, altezza]: il busto con le braccia, la testa china in avanti, la coda. Niente di lui si attraversa.
	for q: Array in [[0.0, 0.56, 1.9], [0.52, 0.50, 1.9], [-0.62, 0.26, 1.5], [-1.15, 0.22, 1.2]]:
		var f := CollisionShape3D.new()
		var c := CapsuleShape3D.new()
		c.radius = q[1]
		c.height = q[2]
		f.shape = c
		f.position = Vector3(0.0, float(q[2]) * 0.5, q[0])
		corpo.add_child(f)
	add_child(corpo)
	var h := WaterHitbox.new()
	h.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
	h.name = "Pelle"
	var fh := CollisionShape3D.new()
	var ch := CapsuleShape3D.new()
	ch.radius = RAGGIO + 0.10
	ch.height = 2.1
	fh.shape = ch
	fh.position.y = 1.05
	h.add_child(fh)
	add_child(h)
	h.water_hit.connect(func(_l: float, _p: Vector3, _d: Vector3) -> void: bagnato = 1.0)


## Quanto sono accese le branchie adesso (0-1).
func fiato() -> float:
	return pow(0.5 - 0.5 * cos(TAU * _t / respiro), 2.0)


## Da adesso se ne va appena non lo si vede.
func congeda() -> void:
	_oltre = true


func _process(delta: float) -> void:
	var cam := Vista.camera()
	var qui := to_local(cam.global_position) if cam else Vector3(0, 0, -20)
	var d := Vector2(qui.x, qui.z).length()
	# (si ferma a polmoni pieni: le branchie restano accese)
	var vicino := d < trattiene_a
	bagnato = move_toward(bagnato, 0.0, delta / 6.0)
	if bagnato > 0.05 or not (vicino and fiato() > 0.9):
		_t += delta * lerpf(1.0, 2.4, smoothstep(0.0, 0.5, bagnato))
	var dentro := fposmod(_t / respiro, 1.0)
	if dentro > 0.55 and not _suonato:
		_suonato = true
		_suona(&"squalo_sbuffo", lerpf(-10.0, -1.0, bagnato), lerpf(0.8, 0.7, bagnato))
	elif dentro < 0.5:
		_suonato = false
	if squalo._pelle_mat:
		squalo._pelle_mat.set_shader_parameter(&"firma_accesa", fiato())
		squalo._pelle_mat.set_shader_parameter(&"bagnato_ruvido", lerpf(0.18, 0.04, bagnato))
		squalo._pelle_mat.set_shader_parameter(&"bagnato_scuro", lerpf(0.7, 0.5, bagnato))
	if not _oltre and qui.z > 1.2:
		_oltre = true
		passato.emit()
	if _oltre and cam:
		var visto := Vista.scatola_inquadrata(cam, AABB(global_position - Vector3(1.0, 0.0, 1.0), Vector3(2.0, 2.0, 2.0)), 4.0)
		_perso = 0.0 if visto or d < 6.0 else _perso + delta
		if _perso > 1.0:
			andato.emit()
			queue_free()


func _suona(n: StringName, db: float, tono: float) -> void:
	var a := get_node_or_null(^"/root/Audio")
	if a:
		a.call(&"suona", n, global_position + global_basis.z * 0.3 + Vector3.UP * 1.3, db, tono)
