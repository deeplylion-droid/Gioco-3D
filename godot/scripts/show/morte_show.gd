class_name MorteShow
extends Node
## Morire in scena, «il bis»: lei ti solleva nel cono di luce e ti gira verso la platea, come si presenta un ospite.
## Settantasette facce tutte per te, la guancia fredda contro la tua, il suo occhio a mezzo schermo. Stringe, e la gomma
## stride: il suono del gommone, e tu sai come finisce. Nero un attimo prima. 3,4 s la prima volta, 1,1 poi.
## Gira dopo DeathSequence e ne riscrive camera e nero finché dura; il resto (ripartenza, salto) resta suo.

const PRIMA := 3.4
const POI := 1.1

var zona: Node3D
var attiva := false
var t := 0.0
var durata := PRIMA
static var gia_vista := false

var _da := Transform3D.IDENTITY
var _lei: Node3D


func _ready() -> void:
	process_priority = 50000


## Da AcquaDiLei.presa: [param lei] è il corpo che prende.
func comincia(lei: Node3D) -> void:
	var p := GameState.player
	if p == null or lei == null or not is_instance_valid(lei):
		return
	attiva = true
	t = 0.0
	durata = POI if gia_vista else PRIMA
	gia_vista = true
	_lei = lei
	_da = p.camera.global_transform
	# si volta con te verso la platea; tutti si sono già girati
	var platea := zona.to_global(Vector3(0, 0, 20))
	platea.y = _lei.global_position.y
	_lei.look_at(platea, Vector3.UP, true)
	zona.pubblico.volta(zona.rete.giocatore)
	zona.luci.faro = 1.0
	zona.luci.segue = "punto"
	SuoniShow.suona("gomma_stride", _da.origin, -2.0, 3.5 / maxf(durata, 1.8))


func _process(delta: float) -> void:
	if not attiva:
		return
	var p := GameState.player
	if p == null or not is_instance_valid(p) or not is_instance_valid(_lei) or not GameState.is_dying:
		attiva = false
		return
	t += delta
	var k := smoothstep(0.0, durata * 0.36, t)
	var viso: Vector3 = _lei.call(&"get_eye_position")
	var platea := zona.to_global(Vector3(0.0, 1.6, 19.5))
	var avanti := (platea - viso).normalized()
	var lato := avanti.cross(Vector3.UP).normalized()
	zona.luci.punto = zona.to_local(viso)
	# accanto alla sua guancia, un palmo davanti: la platea al centro, l'occhio che entra di lato
	var stringe := smoothstep(durata * 0.55, durata, t)
	var arrivo := viso + lato * lerpf(0.95, 0.72, stringe) - avanti * lerpf(0.55, 0.38, stringe) + Vector3.UP * 0.02
	var pos := _da.origin.lerp(arrivo, k) + Vector3.UP * 0.7 * sin(PI * k)
	var trema := Vector3(sin(t * 53.0), sin(t * 47.0 + 1.3), 0.0) * 0.012 * stringe
	var mira := Basis.looking_at((platea - arrivo).normalized(), Vector3.UP)
	var b := Basis(_da.basis.get_rotation_quaternion().slerp(mira.get_rotation_quaternion(), smoothstep(durata * 0.12, durata * 0.42, t)))
	p.camera.global_transform = Transform3D(b, pos + trema)
	var ds: Node = GameState._death_sequence
	if ds and is_instance_valid(ds) and not ds.get(&"_done"):
		(ds.get(&"_flash") as ColorRect).color.a = 0.0
		(ds.get(&"_title") as Control).modulate.a = 0.0
		(ds.get(&"_black") as ColorRect).color.a = 1.0 if t >= durata else 0.0
		ds.set(&"duration", durata + 0.5)
