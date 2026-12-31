extends Node3D
## La polvere nella luce (scelta dall'autore il 30 dicembre fra gli effetti da vedere): granelli lenti dentro la luce delle due
## lampade che contano di più nella vista. Non accende niente e non fa ombra; costa due chiamate di disegno e un giro delle
## lampade ogni 0,3 s. La crea AriaVicina.

## L'interruttore: falso finché l'autore non l'ha vista.
static var accesa := false

const SHADER := preload("res://addons/grafica/nave/polvere_luce.gdshader")
const GRANELLI := 260
const POSTI := 2
const OGNI := 0.3
const LONTANO := 13.0
## Quanto sfuma quando una lampada prende il posto di un'altra (al secondo).
const SFUMA := 0.9
## Un fascio conta così tanto più di una lampada tonda: la polvere si vede dove la luce ha un bordo.
const FASCI := 2.5
## Fuori, sotto la pioggia, la polvere non c'è.
const FUORI := [&"torre"]

class Posto:
	var mi: MultiMeshInstance3D
	var mat: ShaderMaterial
	var luce: Light3D
	var quanta := 0.0

var _posti: Array[Posto] = []
var _t := 0.0


func _ready() -> void:
	for i in POSTI:
		var p := Posto.new()
		var caso := RandomNumberGenerator.new()
		caso.seed = 21 + i
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = q
		mm.instance_count = GRANELLI
		for k in GRANELLI:
			mm.set_instance_transform(k, Transform3D.IDENTITY)
			mm.set_instance_custom_data(k, Color(caso.randf(), caso.randf(), caso.randf(), caso.randf()))
		p.mi = MultiMeshInstance3D.new()
		p.mi.multimesh = mm
		p.mat = ShaderMaterial.new()
		p.mat.shader = SHADER
		p.mi.material_override = p.mat
		p.mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		p.mi.visible = false
		# (senza la luce del lampo: granelli minuscoli e molto luminosi mandano in crisi il TAA, come il Pulviscolo)
		Strati.metti(p.mi, Tempesta.STRATO_NO_LAMPO)
		add_child(p.mi)
		_posti.append(p)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_t -= delta
	if _t <= 0.0:
		_t = OGNI
		_scegli(cam)
	for p in _posti:
		var viva := accesa and is_instance_valid(p.luce) and p.luce.is_visible_in_tree() and p.luce.has_meta(&"polvere_vista")
		p.quanta = move_toward(p.quanta, 1.0 if viva else 0.0, delta * SFUMA)
		p.mi.visible = p.quanta > 0.01 and is_instance_valid(p.luce)
		if p.mi.visible:
			_metti(p)
		elif not viva:
			p.luce = null


## Le due lampade che contano di più: accese, davanti, vicine, che già si vedono nell'aria.
func _scegli(cam: Camera3D) -> void:
	for p in _posti:
		if is_instance_valid(p.luce):
			p.luce.remove_meta(&"polvere_vista")
	if not accesa or int(Grafica.valore("particelle")) == 0 or (Nave.zona and Nave.zona.id in FUORI):
		return
	var da := cam.global_position
	var avanti := -cam.global_basis.z
	var voti: Array = []
	for l in LuciBianche.luci():
		if not is_instance_valid(l) or l is DirectionalLight3D or not l.is_visible_in_tree() or l.light_energy < 0.2 or l.light_volumetric_fog_energy <= 0.0:
			continue
		var d := l.global_position.distance_to(da)
		if d > LONTANO:
			continue
		var centro := l.global_position - l.global_basis.z * (1.5 if l is SpotLight3D else 0.0)
		var verso := (centro - da).normalized().dot(avanti)
		if d > 1.5 and verso < 0.35:
			continue
		voti.append([sqrt(l.light_energy * float(LuciBianche.call(&"_fattore_di", l))) * (FASCI if l is SpotLight3D else 1.0) * (0.4 + verso) / (1.0 + d * 0.35), l])
	voti.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var scelte: Array = voti.slice(0, POSTI).map(func(v: Array) -> Light3D: return v[1])
	for l: Light3D in scelte:
		l.set_meta(&"polvere_vista", true)
	# chi c'era resta al suo posto; le nuove prendono i posti liberi
	for l: Light3D in scelte:
		if _posti.any(func(p: Posto) -> bool: return p.luce == l):
			continue
		for p in _posti:
			if p.luce == null:
				p.luce = l
				break


func _metti(p: Posto) -> void:
	var l := p.luce
	var spot := l as SpotLight3D
	var lungo := minf(l.get_param(Light3D.PARAM_RANGE) * 0.65, 3.6 if spot else 1.5)
	p.mat.set_shader_parameter(&"lampada", l.global_transform.orthonormalized())
	p.mat.set_shader_parameter(&"lungo", lungo)
	p.mat.set_shader_parameter(&"apre", tan(deg_to_rad(minf(spot.spot_angle, 60.0))) * 0.85 if spot else 0.0)
	p.mat.set_shader_parameter(&"quanta", p.quanta)
	# (non cresce quanto la lampada: sotto una lampada bassa i granelli si devono ancora vedere, sotto una forte non devono bucare)
	var c := l.light_color.srgb_to_linear() * minf(1.6 * sqrt(l.light_energy * float(LuciBianche.call(&"_fattore_di", l))), 4.0)
	p.mat.set_shader_parameter(&"luce", Vector3(c.r, c.g, c.b))
	p.mi.global_position = l.global_position
	p.mi.custom_aabb = AABB(Vector3.ONE * -(lungo + 0.6), Vector3.ONE * (lungo + 0.6) * 2.0)
