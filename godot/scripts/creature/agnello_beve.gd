class_name AgnelloBeve
extends Node
## L'agnellino bagnato beve (visione «bambini e squalo», 6): la lana si gonfia, il rosa brilla il doppio per [constant DURA] secondi, e
## ride. Se c'è acqua profonda lì vicino, lei arriva: lo dice [signal ha_bevuto] (la ascolta chi muove lei). Figlio dell'agnellino.

signal ha_bevuto(dove: Vector3)

const DURA := 8.0
const LITRI_TEMPO := 0.35     ## secondi di getto perché beva

static var attivo := true

var bersaglio: WaterHitbox
var _b: Bambino
var _sorso := 0.0
var _resta := 0.0


func _ready() -> void:
	_b = get_parent() as Bambino
	if not attivo or _b == null:
		set_process(false)
		return
	add_to_group(&"agnello_beve")
	bersaglio = WaterHitbox.new()
	bersaglio.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
	bersaglio.name = "Lana"
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.24
	c.height = 1.05
	cs.shape = c
	cs.position.y = 0.6
	bersaglio.add_child(cs)
	CodaSala.dopo(self, _b.add_child.bind(bersaglio))


func _process(delta: float) -> void:
	var f := _b.get_node_or_null(^"Firma") as FirmaLuce
	if bersaglio == null or f == null:
		return
	if _b.is_visible_in_tree() and bersaglio.is_being_hit(0.12):
		_sorso += delta
		if _sorso >= LITRI_TEMPO and _resta <= 0.0:
			_resta = DURA
			_b.suona(&"risatina")
			ha_bevuto.emit(_b.global_position)
	else:
		_sorso = maxf(0.0, _sorso - delta)
	if _resta > 0.0 or f.forza > 1.001:
		_resta = maxf(0.0, _resta - delta)
		var k := smoothstep(0.0, 1.5, _resta)
		f.forza = move_toward(f.forza, 1.0 + k, delta * 2.5)
		f.imposta(&"bozzi", 0.0 if _b.e_rivelato else 0.015 + 0.045 * (f.forza - 1.0))
