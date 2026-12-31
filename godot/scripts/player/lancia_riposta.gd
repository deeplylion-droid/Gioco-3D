class_name LanciaRiposta
extends Node
## Mentre sei seduto, sdraiato o davanti a una scena, la lancia non sta in mezzo: scende sotto il bordo e sparisce, col gesto della
## 0.6.1 con cui la prendi fatto al contrario (WaterPack._equip_t). Se spruzzi o aspiri torna su da sola, e si riabbassa poco dopo.
## Vive solo finché qualcuno la tiene giù: LanciaRiposta.metti(p, &"nanna") e poi LanciaRiposta.togli(p, &"nanna").

## Secondi con la lancia in mano dopo l'ultimo spruzzo, prima che scenda di nuovo.
const IN_MANO := 2.5
const SCENDE := 0.45
const SALE := 0.6

var _zaino: WaterPack
var _chi: Array[StringName] = []
var _su := 1.0            # 1 = in mano, 0 = sotto il bordo e nascosta
var _in_mano := 0.0


static func metti(p: Player, chi: StringName) -> void:
	if p == null or not is_instance_valid(p) or p.water_pack == null or p.water_pack.view_model == null:
		return
	var l := p.get_node_or_null(^"LanciaRiposta") as LanciaRiposta
	if l == null:
		l = LanciaRiposta.new()
		l.name = "LanciaRiposta"
		l._zaino = p.water_pack
		l._su = p.water_pack._equip_t
		l.process_priority = p.water_pack.process_priority - 1      # (prima dello zaino, che muove la lancia)
		p.add_child(l)
	if not l._chi.has(chi):
		l._chi.append(chi)


static func togli(p: Player, chi: StringName) -> void:
	if p == null or not is_instance_valid(p):
		return
	var l := p.get_node_or_null(^"LanciaRiposta") as LanciaRiposta
	if l:
		l._chi.erase(chi)


## Vero se adesso la lancia è via (per i test).
static func via(p: Player) -> bool:
	var l := p.get_node_or_null(^"LanciaRiposta") as LanciaRiposta
	return l != null and l._su <= 0.0


func _process(delta: float) -> void:
	if not is_instance_valid(_zaino) or not _zaino.equipped:
		queue_free()
		return
	_in_mano = maxf(_in_mano - delta, 0.0)
	if _zaino.is_spraying or _zaino.is_sucking or (_zaino.player.input_enabled and (Input.is_action_pressed(&"spray") or Input.is_action_pressed(&"suck"))):
		_in_mano = IN_MANO
	var giu := not _chi.is_empty() and _in_mano <= 0.0
	_su = move_toward(_su, 0.0 if giu else 1.0, delta / (SCENDE if giu else SALE))
	_zaino.view_model.visible = _su > 0.0
	if _su >= 1.0 and _chi.is_empty():
		queue_free()
		return
	_zaino._equip_t = _su - delta / 0.6       # (lo zaino aggiunge delta / 0,6 subito dopo)
