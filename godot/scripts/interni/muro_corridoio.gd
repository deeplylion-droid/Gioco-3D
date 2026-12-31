extends Node
## Il muro fra il corridoio nuovo e le stanze di prima, per le luci. Quando chi guarda è di là, negli spogliatoi, nel lava-piedi o nello
## stanzino:
## - gli oblò e la conchiglia tengono l'ombra anche da lontano ([method KitInterni.ombra_da_vicino] la toglie): senza, i loro fasci passano
##   il muro e fanno due macchie blu sul pavimento degli spogliatoi. E non accendono più la nebbia, né rimbalzano: la nebbia volumetrica è
##   a fette spesse, quella accesa di là traspariva attraverso il muro e tingeva di blu lo zoccolo degli spogliatoi;
## - torna la rossa 02 della 0.6.1. Stava sul muro del corridoio, non faceva ombra e filtrava sul soffitto e sul pavimento degli spogliatoi:
##   nel corridoio nuovo quella lampada non c'è, e la stanza era un po' meno rossa di allora.

## Il muro è a z -2,6 / -2,8 (spazio degli interni). La rossa sale mentre si passa la porta, in un metro.
const DI_LA := 2.4
const SALE := Vector2(2.3, 3.3)
const ROSSA := Vector3(10.8, 2.31, -2.379)
const ENERGIA := 2.8
const LONTANO := 40.0

var _interni: Node3D
var _rossa: OmniLight3D
var _lampade: Array = []     # [lampada, fin dove fa ombra quando chi guarda è nel corridoio, quanto rimbalza, quanto accende la nebbia]
var _di_la := false
var _k := 0.0                # quanto chi guarda è di là (0-1)


func prepara(interni: Node3D) -> void:
	_interni = interni
	_rossa = OmniLight3D.new()
	_rossa.name = "RossaCheFiltra"
	_rossa.light_color = Color(1.0, 0.05, 0.03)
	_rossa.omni_range = 4.2
	_rossa.omni_attenuation = 1.8
	_rossa.light_specular = 0.5
	_rossa.light_volumetric_fog_energy = 0.4
	_rossa.light_energy = 0.0
	_rossa.visible = false
	interni.add_child(_rossa)
	_rossa.position = ROSSA
	for n in interni.find_children("*", "Light3D", true, false):
		if n is LuceConchiglia or n.get_parent() is ObloMare:
			var l := n as Light3D
			_lampade.append([l, l.distance_fade_shadow, l.light_indirect_energy, l.light_volumetric_fog_energy])


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _interni == null:
		return
	guarda_da(-_interni.to_local(cam.global_position).z)


## [param z]: quanto chi guarda sta a nord del muro sud del corridoio (m).
func guarda_da(z: float) -> void:
	var k := smoothstep(SALE.x, SALE.y, z)
	if k > 0.0 or _k > 0.0:
		# (a ogni fotogramma, finché si è di là: alla fine della scena dello squalo LuciDiPrima rimette i fasci com'erano)
		_k = k
		_rossa.light_energy = ENERGIA * k
		_rossa.visible = k > 0.0
		for l: Array in _lampade:
			if is_instance_valid(l[0]):
				(l[0] as Light3D).light_indirect_energy = float(l[2]) * (1.0 - k)
				(l[0] as Light3D).light_volumetric_fog_energy = float(l[3]) * (1.0 - k)
	if (z > DI_LA) == _di_la:
		return
	_di_la = z > DI_LA
	for l: Array in _lampade:
		if is_instance_valid(l[0]):
			(l[0] as Light3D).distance_fade_shadow = LONTANO if _di_la else float(l[1])
