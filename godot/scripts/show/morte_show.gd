class_name MorteShow
extends Node
## Morire in scena, «il bis»: lei ti solleva nel cono di luce e ti gira verso la platea, come si presenta un ospite.
## Settantasette facce tutte per te, la guancia fredda contro la tua, il suo occhio a mezzo schermo. Stringe, e la gomma
## stride: il suono del gommone, e tu sai come finisce. Nero un attimo prima. 3,4 s la prima volta, 1,1 poi.
## Passa da RegiaCamera; il nero di DeathSequence aspetta che la scena finisca. Ripartenza e salto restano suoi.

const PRIMA := 3.4
const POI := 1.1

var zona: Node3D
var attiva := false
var t := 0.0
var durata := PRIMA
static var gia_vista := false

var _da := Transform3D.IDENTITY
var _lei: Node3D
var _finita := false


func _ready() -> void:
	process_priority = 500


## Da AcquaDiLei.presa: [param lei] è il corpo che prende.
func comincia(lei: Node3D) -> void:
	var p := GameState.player
	if p == null or lei == null or not is_instance_valid(lei):
		return
	attiva = true
	_finita = false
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
	SuoniVasca.suona("gomma_stride", _da.origin, -2.0, 3.5 / maxf(durata, 1.8))


func _process(delta: float) -> void:
	if not attiva:
		return
	var p := GameState.player
	if p == null or not is_instance_valid(p) or not is_instance_valid(_lei) or not GameState.is_dying:
		attiva = false
		return
	t += delta
	var k := smoothstep(0.0, durata * 0.36, t)
	var occhio: Vector3 = _lei.call(&"get_eye_position")
	# (il centro della testa: l'occhio si sposta quando si volta)
	var viso := Vector3(_lei.global_position.x, occhio.y, _lei.global_position.z)
	var platea := zona.to_global(Vector3(0.0, 1.6, 19.5))
	var avanti := (platea - viso).normalized()
	var lato := avanti.cross(Vector3.UP).normalized()
	zona.luci.punto = zona.to_local(viso)
	# presentato l'ospite, si volta: tu guardi la platea, lei guarda te
	var volta := smoothstep(durata * 0.30, durata * 0.62, t)
	var piano := Vector3(avanti.x, 0, avanti.z).normalized()
	var verso := piano.slerp((lato * 0.80 - piano * 0.60).normalized(), volta)
	_lei.look_at(_lei.global_position + verso, Vector3.UP, true)
	# accanto alla sua guancia, un palmo davanti: la platea al centro, l'occhio che entra di lato
	var stringe := smoothstep(durata * 0.55, durata, t)
	var arrivo := viso + lato * lerpf(0.72, 0.50, stringe) - avanti * lerpf(0.95, 0.62, stringe) + Vector3.UP * 0.02
	var pos := _da.origin.lerp(arrivo, k) + Vector3.UP * 0.7 * sin(PI * k)
	var mira := Basis.looking_at((platea - arrivo).normalized(), Vector3.UP)
	var b := Basis(_da.basis.get_rotation_quaternion().slerp(mira.get_rotation_quaternion(), smoothstep(durata * 0.12, durata * 0.42, t)))
	RegiaCamera.scena(&"bis", Transform3D(b, pos))
	# DeathSequence aspetta (il suo orologio resta fermo all'inizio) finché la scena non è finita; poi riprende da dove
	# si chiudono gli occhi: nero, palpebre, lei che canta e ripartenza sono i suoi
	var ds: Node = GameState._death_sequence
	if ds and is_instance_valid(ds) and not ds.get(&"_done"):
		if t < durata:
			ds.set(&"elapsed", minf(float(ds.get(&"elapsed")), 0.25))
		elif not _finita:
			_finita = true
			ds.set(&"elapsed", 1.0 if ds.get(&"breve") else 1.1)
