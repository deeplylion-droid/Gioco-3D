class_name OndaSala
extends Node3D
## Quello che fa la grande onda nella sala: la piscina scavalca il bordo dalla parte del giocatore, una lama d'acqua gli
## corre addosso, gli bagna i piedi e si ritira; mentre il mare passa sopra la cupola il suo verde scivola sul pavimento; gli sdrai strisciano di un palmo e tornano. Non fa mai male.

## La piscina in pianta (la sala, m).
const PISCINA := Rect2(-7.0, -13.0, 14.0, 18.0)
const CORSA := 6.0
const MISURE := Vector2(8.0, 6.5)
const STRISCIA := 0.15
## La luce del mare che passa: da un lato all'altro della sala (m), appena sotto la cupola.
const VERDE_CORSA := 15.0
const VERDE_ALTA := Vector2(11.0, -2.0)   # (y, z)
const VERDE_FORZA := 26.0

var sala: Node3D
## Quanto è arrivata la lama l'ultima volta (m), per i test.
var arrivata := 0.0

var _lama: MeshInstance3D
var _mat: ShaderMaterial
var _t := -1.0
var _verde: SpotLight3D


func _ready() -> void:
	name = "OndaSala"
	Nave.onda.connect(_su_onda)
	var pm := PlaneMesh.new()
	pm.size = MISURE
	pm.subdivide_width = 40
	pm.subdivide_depth = 32
	pm.center_offset = Vector3(0, 0, MISURE.y * 0.5)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://addons/grafica/nave/lama_onda.gdshader")
	_mat.set_shader_parameter("misure", MISURE)
	_lama = MeshInstance3D.new()
	_lama.mesh = pm
	_lama.material_override = _mat
	_lama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lama.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_lama.visible = false
	add_child(_lama)
	_verde = SpotLight3D.new()
	_verde.name = "VerdeCheScivola"
	_verde.light_color = Color(0.16, 0.95, 0.72)
	_verde.spot_range = 28.0
	_verde.spot_angle = 56.0
	_verde.spot_angle_attenuation = 1.2
	_verde.spot_attenuation = 0.6
	_verde.light_bake_mode = Light3D.BAKE_DISABLED
	_verde.light_volumetric_fog_energy = 0.4
	_verde.light_specular = 0.6
	_verde.rotation.x = -PI * 0.5
	_verde.visible = false
	add_child(_verde)


func _su_onda(fase: StringName, _tra: float) -> void:
	if fase != &"colpo" or Nave.zona == null or Nave.zona.id != &"sala":
		return
	_sdrai()
	var p := GameState.player
	if p and is_instance_valid(p):
		lancia(p.global_position)


## La lama parte dal bordo della piscina più vicino a [param verso]. Falso se è dentro la piscina o troppo lontano.
func lancia(verso: Vector3) -> bool:
	var q := Vector2(verso.x, verso.z)
	if PISCINA.has_point(q) or absf(verso.y) > 0.6:
		return false
	var b := q.clamp(PISCINA.position, PISCINA.end)
	if b.distance_to(q) > CORSA + 1.5:
		return false
	# Dritta fuori dal lato (all'angolo, dal lato da cui si è più lontani).
	var d := q - b
	var fuori := Vector2(signf(d.x), 0.0) if absf(d.x) >= absf(d.y) else Vector2(0.0, signf(d.y))
	_lama.position = Vector3(b.x, 0.012, b.y)
	_lama.rotation.y = atan2(fuori.x, fuori.y)
	_mat.set_shader_parameter("mano_dove", Vector2(0.55 if q.x > 0.0 else -0.55, 2.2))
	_t = 0.0
	arrivata = 0.0
	_lama.visible = true
	return true


## Il verde corre sul pavimento insieme all'onda sul vetro: così si sente che è passata sopra di noi.
func _scivola() -> void:
	var k := Nave.onda_sopra()
	_verde.visible = k >= 0.0 and Nave.zona != null and Nave.zona.id == &"sala"
	if _verde.visible:
		_verde.position = Vector3(Nave.onda_lato() * lerpf(VERDE_CORSA, -VERDE_CORSA, k), VERDE_ALTA.x, VERDE_ALTA.y)
		_verde.light_energy = VERDE_FORZA * smoothstep(0.0, 0.18, k) * (1.0 - smoothstep(0.82, 1.0, k))


func _process(delta: float) -> void:
	_scivola()
	if _t < 0.0:
		return
	_t += delta * Nave.ritmo
	# 0,3 s per scavalcare, 1,5 a correre, 0,5 ferma, 3 a tornare indietro; poi resta lucido un minuto
	var fronte := 0.0
	if _t < 2.3:
		var k := clampf((_t - 0.3) / 1.5, 0.0, 1.0)
		fronte = CORSA * (1.0 - pow(1.0 - k, 2.2))
	else:
		fronte = CORSA * (1.0 - smoothstep(2.3, 5.6, _t))
	arrivata = maxf(arrivata, fronte)
	_mat.set_shader_parameter("fronte", fronte)
	_mat.set_shader_parameter("massimo", arrivata)
	_mat.set_shader_parameter("bagnato", smoothstep(0.3, 1.0, _t) * (1.0 - smoothstep(20.0, 60.0, _t)))
	_mat.set_shader_parameter("mano", smoothstep(3.0, 3.4, _t) * (1.0 - smoothstep(4.0, 4.5, _t)))
	if _t > 60.0:
		_t = -1.0
		_lama.visible = false


## Gli sdrai vicini strisciano di un palmo dalla parte del colpo, e tornano al loro posto mentre la nave si raddrizza.
func _sdrai() -> void:
	var cam := get_viewport().get_camera_3d()
	if sala == null or cam == null:
		return
	for n in sala.find_children("ogg_lettino_plastica*", "MeshInstance3D", true, false):
		var s := n as Node3D
		var dista := s.global_position.distance_to(cam.global_position)
		if dista < 2.2 or dista > 16.0 or s.get_parent() is MeshInstance3D:
			continue
		var casa := s.global_position
		var via := Vector3(-signf(Nave.gradi) * STRISCIA * randf_range(0.6, 1.0), 0.0, 0.0)
		var tw := create_tween()
		tw.tween_property(s, "global_position", casa + via, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_interval(0.8)
		tw.tween_property(s, "global_position", casa, 2.6).set_trans(Tween.TRANS_SINE)
