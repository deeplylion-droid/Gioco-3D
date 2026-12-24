class_name SorgenteBava
extends Node
## La bava rosa a terra si beve: un litro di acqua viva al metro, e il nastro si ritira dal capo più vicino a dove
## aspiri. Lo mette SciaViva sotto ogni BavaRosa. Per lasciarne una intoccabile: bava.set_meta(&"non_si_beve", true).

const LITRI_AL_METRO := 1.0
const VICINO := 0.45

var mix := WaterMix.pura(WaterMix.VIVA)
var _b: BavaRosa
var _bevuti := 0.0
var _dove := Vector3.ZERO


func _ready() -> void:
	name = "SorgenteBava"
	_b = get_parent() as BavaRosa
	add_to_group(&"water_sources")


func can_give_water() -> bool:
	return LanternaViva.acqua_viva and _b != null and _b.punti.size() >= 2 and _b.is_visible_in_tree() and not _b.has_meta(&"non_si_beve")


## La frazione del segmento a→b dove passa più vicino al nastro, o -1.
func suction_hit_fraction(a: Vector3, b: Vector3) -> float:
	if not can_give_water():
		return -1.0
	var meglio := VICINO
	var f := -1.0
	for i in _b.punti.size() - 1:
		var c := Geometry3D.get_closest_points_between_segments(a, b, _b.punti[i], _b.punti[i + 1])
		var d := c[0].distance_to(c[1])
		if d < meglio:
			meglio = d
			# (un palmo prima del pavimento: se no vince lui)
			f = maxf(0.0, a.distance_to(c[0]) - 0.35) / maxf(a.distance_to(b), 0.001)
			_dove = c[1]
	return f


func suction_visual_point(_p: Vector3) -> Vector3:
	return _dove


func take_water(litri: float) -> float:
	if not can_give_water():
		return 0.0
	_bevuti += litri
	if _bevuti >= LITRI_AL_METRO * 0.2:
		_accorcia(_bevuti / LITRI_AL_METRO)
		_bevuti = 0.0
	return litri


func _accorcia(metri: float) -> void:
	var p := _b.punti
	var dal_fondo := p[p.size() - 1].distance_to(_dove) < p[0].distance_to(_dove)
	if dal_fondo:
		p.reverse()
	while metri > 0.0 and p.size() >= 2:
		var d := p[0].distance_to(p[1])
		if d <= metri:
			metri -= d
			p.remove_at(0)
		else:
			p[0] = p[0].move_toward(p[1], metri)
			metri = 0.0
	if dal_fondo:
		p.reverse()
	_b.punti = p
	if p.size() >= 2:
		_b.costruisci()
	else:
		_b.visible = false
