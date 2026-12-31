extends Node3D
## Il muro delle notti nella camera delle onde (innesto dei tecnici): quindici metri del muro sud, liberi da terra a 1,3 m (misurato coi
## raggi), e una luce sola che lo prende di striscio dal fondo. Le tacche sono NottiVere.quante().

const LARGO := 15.0
const ALTO := 1.3

var _taglio: SpotLight3D


func _ready() -> void:
	var camera := get_parent().get_node_or_null(^"Ambienti/CameraOnde") as Node3D
	if camera == null:
		return
	# (il muro sud della camera è il piano z = 2,2 nelle sue coordinate; libero da x 0 a x 17)
	var m := MuroNotti.nuovo(LARGO, ALTO)
	m.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(8.5, 0.0, 2.2))
	var qui := Node3D.new()
	qui.name = "MuroDelleNotti"
	add_child(qui)
	qui.global_transform = camera.global_transform
	qui.add_child(m)
	m.set_meta(&"posa_voluta", "tacche graffiate nel muro")
	var l := SpotLight3D.new()
	l.name = "LuceDiTaglio"
	# (fredda e bassa: a 10, calda, era lei a riempire di luce e di nebbia tutta la camera, prima e dopo il blackout)
	l.light_color = LuciBuio.FREDDO
	l.light_energy = 0.45
	l.light_volumetric_fog_energy = 0.2
	l.spot_range = 17.0
	l.spot_angle = 26.0
	l.spot_attenuation = 0.35
	l.distance_fade_enabled = true
	l.distance_fade_begin = 24.0
	l.distance_fade_length = 6.0
	l.position = Vector3(17.2, 1.55, 1.15)
	l.rotation = Vector3(-0.055, PI / 2.0 + 0.115, 0.0)
	qui.add_child(l)
	_taglio = l
	_su_luci(GameState.luci)
	GameState.luci_cambiate.connect(_su_luci)


## Al blackout la luce di taglio muore con le altre: restano le rosse. (I tecnici si liberano un nodo per volta: può non esserci già più.)
func _su_luci(fase: int) -> void:
	if is_instance_valid(_taglio):
		_taglio.visible = fase != GameState.Luci.BLACKOUT
