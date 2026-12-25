class_name PortaDiCamera
extends PortaStagna
## La porta stagna di sempre (scripts/risalita/porta_stagna.gd), che sa anche chiudersi: per la camera stagna.

signal chiusa

const CHIUDE_IN := 0.9

var _chiude := -1.0
var _ruote: Array[Node3D] = []


func _ready() -> void:
	super()
	# il volantino di una faccia è fatto di quattro pezzi: si legano a un perno, così gira
	for faccia: float in [1.0, -1.0]:
		var perno := Node3D.new()
		perno.name = "Volantino"
		var pezzi: Array[MeshInstance3D] = []
		for c in _battente.get_children():
			var m := c as MeshInstance3D
			if m == null:
				continue
			var ruota := m.mesh is TorusMesh or m.mesh is BoxMesh and is_equal_approx((m.mesh as BoxMesh).size.x, 0.33)
			if ruota and signf(m.position.z + 0.035) == faccia:
				pezzi.append(m)
		_battente.add_child(perno)
		if pezzi.is_empty():
			continue
		perno.position = pezzi[0].position
		for m in pezzi:
			m.reparent(perno)
		_ruote.append(perno)


## Il volantino della faccia che guarda la stanza (+Z): lì vanno le mani.
func ruota_davanti() -> Node3D:
	if _ruote.is_empty():
		return null
	_ruote[0].set_meta(&"raggio", 0.165)
	return _ruote[0]


## Il volantino a [param k] (0-1) del suo giro.
func gira_volantino(k: float) -> void:
	for r in _ruote:
		r.rotation.z = -deg_to_rad(270.0) * smoothstep(0.0, 1.0, k)


## Si chiude alle spalle di chi è entrato: 0,9 s e un tonfo. Con [param subito], è già chiusa.
func chiudi(subito := false) -> void:
	if not e_aperta:
		return
	e_aperta = false
	_t = -1.0
	_vetro.material_override = _mat_rosso
	_luce.light_color = Color(1.0, 0.15, 0.1)
	if subito:
		_cardine.rotation.y = 0.0
		chiusa.emit()
		return
	_chiude = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if _chiude < 0.0:
		return
	_chiude = minf(_chiude + delta / CHIUDE_IN, 1.0)
	# (è pesante: parte piano e arriva di colpo)
	_cardine.rotation.y = deg_to_rad(APERTURA) * (1.0 - _chiude * _chiude * (1.6 - 0.6 * _chiude))
	if _chiude >= 1.0:
		_chiude = -1.0
		_cardine.rotation.y = 0.0
		Audio.suona(&"porta_chiusa", _battente, 4.0, 0.72)
		Vibrazione.vibra(0.4, 0.7, 0.18, "porta stagna")
		chiusa.emit()
