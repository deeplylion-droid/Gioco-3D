extends Node3D
## L'aria del corridoio del risveglio (l'autore, 30 dicembre: «nebbia e vapore»). Due cose, e nessuna accende niente:
## - una nebbia bassa e scura che striscia sul pavimento: si vede solo dove la luce di una lampada ci passa dentro;
## - il vapore che scappa dai giunti delle due valvole sul muro, a sbuffi, verso il basso, e si scioglie prima di arrivare a chi
##   passa.
## La nebbia c'è solo con la nebbia volumetrica (preset medio e alto); il vapore segue le particelle. La crea LookInterni.

## Falso: il corridoio senza nebbia e vapore.
static var accesa := true

const TERRA := preload("res://addons/grafica/interni/nebbia_a_terra.gdshader")
## Il pavimento del corridoio (spazio di Interni): x 0-22, z -2,6-0.
const PAVIMENTO := AABB(Vector3(0.1, -0.05, -2.6), Vector3(21.8, 0.70, 2.6))
## [dove esce (sotto la valvola), verso dove, ogni quanti secondi, quanto dura]
const BOCCHE := [[Vector3(15.9, 2.36, -2.28), Vector3(-0.15, -1.0, 0.45), 5.3, 1.7], [Vector3(4.9, 2.36, -2.28), Vector3(0.2, -1.0, 0.40), 7.9, 2.3]]

var _bocche: Array[GPUParticles3D] = []
var _t := 0.0


func _ready() -> void:
	if not accesa:
		return
	var f := FogVolume.new()
	f.name = "NebbiaATerra"
	f.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	f.size = PAVIMENTO.size
	f.position = PAVIMENTO.get_center()
	var m := ShaderMaterial.new()
	m.shader = TERRA
	var r := FastNoiseLite.new()
	r.seed = 11
	r.frequency = 0.09
	r.fractal_octaves = 3
	var t := NoiseTexture3D.new()
	t.width = 48
	t.height = 48
	t.depth = 48
	t.seamless = true
	t.noise = r
	m.set_shader_parameter(&"rumore", t)
	f.material = m
	add_child(f)
	for b: Array in BOCCHE:
		_bocche.append(_sbuffo(b[0], b[1]))


func _process(delta: float) -> void:
	_t += delta * Nave.ritmo
	var quante: float = [0.3, 0.6, 1.0][clampi(int(Grafica.valore("particelle")), 0, 2)]
	for i in _bocche.size():
		# parte di colpo, cala piano: la pressione che si sfoga
		var ora := fposmod(_t + i * 2.6, float(BOCCHE[i][2])) / float(BOCCHE[i][3])
		_bocche[i].amount_ratio = quante * (pow(1.0 - ora, 1.4) if ora < 1.0 else 0.0)
		_bocche[i].speed_scale = maxf(Nave.ritmo, 0.001)


func _sbuffo(da: Vector3, verso: Vector3) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.name = "Sbuffo%d" % _bocche.size()
	g.amount = 34
	g.lifetime = 1.9
	g.visibility_aabb = AABB(Vector3(-1.2, -1.8, -0.6), Vector3(2.4, 2.4, 2.2))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.03
	p.direction = verso
	p.spread = 8.0
	p.initial_velocity_min = 1.7
	p.initial_velocity_max = 2.5
	p.damping_min = 1.9
	p.damping_max = 2.5
	p.gravity = Vector3(0, 0.45, 0)      # (frenato, il caldo lo riporta su)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -25.0
	p.angular_velocity_max = 25.0
	p.scale_curve = _curva([Vector2(0, 0.12), Vector2(0.35, 0.65), Vector2(1, 1.0)])
	p.alpha_curve = _curva([Vector2(0, 0.9), Vector2(0.3, 0.6), Vector2(1, 0)])
	g.process_material = p
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 0.75)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.78, 0.82, 0.86, 0.10)
	m.albedo_texture = PunteggioMorbido.texture()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.backlight_enabled = true
	m.backlight = Color(0.5, 0.5, 0.5)
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 0.4
	q.material = m
	g.draw_pass_1 = q
	g.position = da
	add_child(g)
	return g


static func _curva(punti: Array) -> CurveTexture:
	var c := Curve.new()
	for x: Vector2 in punti:
		c.add_point(x)
	var t := CurveTexture.new()
	t.curve = c
	return t
