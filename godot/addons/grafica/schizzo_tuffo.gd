class_name SchizzoTuffo
extends Node3D
## Lo schizzo di lei che si tuffa di testa nella fossa (tappa 8, tuffo A del 22 ottobre): fatto su misura per
## una creatura di 4,5 m, perché lo schizzo generico dell'acqua (WaterSplash) è fatto per il giocatore.
## - una corona d'acqua che sale (fino a circa 1,5 m con forza 1) con altezze diverse lungo il giro e si apre
##   subito in fili verticali (intera resta solo in basso), poi ricade: acqua bianca e trasparente, più chiara
##   di taglio e dove fa schiuma, con la luce rosa di lei solo vicino alla base (ritocco del 22 ottobre:
##   "sembra plastica rosa o gelatina");
## - gocce grosse che partono dall'anello verso l'alto e in fuori (chiare, lucide e un po' trasparenti), e uno
##   spruzzo fine più veloce;
## - il rimbalzo: un getto stretto che sale dal centro poco dopo;
## - la schiuma bianca sull'acqua, a chiazze, che si allarga e sparisce in 3 secondi.
## Shader, mesh e materiali sono gli stessi per tutti gli schizzi (statici): niente compilazioni al primo
## tuffo dopo PreparaEffetti. Uso: schizza(punto sul pelo dell'acqua, forza); forza 0,4-0,5 per i tentacoli.

const RUMORE := preload("res://assets/geyser/rumore_schiuma.png")
const DURATA := 3.0

static var _risorse := {}

var forza := 1.0
var _t := -1.0
var _corona: MeshInstance3D
var _corona_mat: ShaderMaterial
var _schiuma: MeshInstance3D
var _schiuma_mat: ShaderMaterial
var _gocce: GPUParticles3D
var _spruzzo: GPUParticles3D
var _rimbalzo: GPUParticles3D


func _ready() -> void:
	_corona_mat = ShaderMaterial.new()
	_corona_mat.shader = _shader("corona", CORONA)
	_corona_mat.set_shader_parameter(&"rumore", RUMORE)
	_corona = MeshInstance3D.new()
	_corona.name = "Corona"
	_corona.mesh = _cilindro()
	_corona.material_override = _corona_mat
	_corona.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_corona.visible = false
	add_child(_corona)
	_schiuma_mat = ShaderMaterial.new()
	_schiuma_mat.shader = _shader("schiuma", SCHIUMA)
	_schiuma_mat.set_shader_parameter(&"rumore", RUMORE)
	_schiuma_mat.set_shader_parameter(&"pizzo", PIZZO)
	_schiuma = MeshInstance3D.new()
	_schiuma.name = "Schiuma"
	_schiuma.mesh = _piano()
	_schiuma.material_override = _schiuma_mat
	_schiuma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_schiuma.position = Vector3(0.0, 0.015, 0.0)
	_schiuma.visible = false
	add_child(_schiuma)
	_gocce = _particelle("Gocce", 260, 1.4, _goccia(0.022, 0.09), 0.95)
	_spruzzo = _particelle("Spruzzo", 420, 0.9, _goccia(0.009, 0.07), 0.97)
	_rimbalzo = _particelle("Rimbalzo", 70, 1.1, _goccia(0.018, 0.1), 0.6)
	set_process(false)


## Fa partire lo schizzo nel punto [param pelo] (sul pelo dell'acqua).
## [param con_schiuma]: falso dove la schiuma la fa già l'acqua (WaterBody con la simulazione).
func schizza(pelo: Vector3, f := 1.0, con_schiuma := true) -> void:
	forza = f
	global_position = pelo
	_t = 0.0
	scale = Vector3.ONE
	var k := forza
	var pm := _gocce.process_material as ParticleProcessMaterial
	pm.emission_ring_radius = 0.55 * sqrt(k)
	pm.emission_ring_inner_radius = 0.35 * sqrt(k)
	pm.initial_velocity_min = 3.0 * sqrt(k)
	pm.initial_velocity_max = 6.0 * sqrt(k)
	pm.radial_velocity_min = 0.6 * k
	pm.radial_velocity_max = 1.6 * k
	var ps := _spruzzo.process_material as ParticleProcessMaterial
	ps.emission_ring_radius = 0.6 * sqrt(k)
	ps.emission_ring_inner_radius = 0.3 * sqrt(k)
	ps.initial_velocity_min = 4.0 * sqrt(k)
	ps.initial_velocity_max = 8.0 * sqrt(k)
	ps.radial_velocity_min = 1.0 * k
	ps.radial_velocity_max = 2.5 * k
	var pr := _rimbalzo.process_material as ParticleProcessMaterial
	pr.initial_velocity_min = 2.5 * sqrt(k)
	pr.initial_velocity_max = 4.5 * sqrt(k)
	for p in [_gocce, _spruzzo]:
		(p as GPUParticles3D).amount_ratio = clampf(k, 0.25, 1.0)
		(p as GPUParticles3D).restart()
		(p as GPUParticles3D).emitting = true
	_rimbalzo.amount_ratio = clampf(k, 0.25, 1.0)
	_rimbalzo.emitting = false
	_corona.visible = true
	_schiuma.visible = con_schiuma
	_aggiorna()
	set_process(true)


## Per PreparaEffetti: tutto acceso subito, anche il rimbalzo.
func prepara() -> void:
	_rimbalzo.restart()
	_rimbalzo.emitting = true


func in_corso() -> bool:
	return _t >= 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= 0.32 and not _rimbalzo.emitting and _t < 0.4:
		_rimbalzo.restart()
		_rimbalzo.emitting = true
	_aggiorna()
	if _t > DURATA:
		_t = -1.0
		_corona.visible = false
		_schiuma.visible = false
		set_process(false)


func _aggiorna() -> void:
	var k := forza
	# la corona: sale in 0,25 s, poi si rompe e ricade entro 1 s
	var sale := 1.0 - pow(1.0 - clampf(_t / 0.25, 0.0, 1.0), 3.0)
	var vita := clampf((_t - 0.08) / 0.75, 0.0, 1.0)
	var alta := 1.5 * sqrt(k) * sale * (1.0 - 0.5 * vita * vita)
	var larga := sqrt(k) * (1.0 + 0.5 * sale + 0.6 * vita)
	_corona.visible = _t < 1.0 and alta > 0.02
	_corona.scale = Vector3(larga, maxf(alta, 0.01), larga)
	_corona.position = Vector3(0.0, maxf(alta, 0.01) * 0.5, 0.0)
	_corona_mat.set_shader_parameter(&"vita", vita)
	# la schiuma: si allarga e sparisce
	var s := clampf(_t / DURATA, 0.0, 1.0)
	_schiuma.scale = Vector3.ONE * sqrt(k) * (0.7 + 1.1 * sqrt(s))
	_schiuma_mat.set_shader_parameter(&"vita", s)


# --- risorse condivise -------------------------------------------------------------------------------------

static func _shader(chiave: String, codice: String) -> Shader:
	if not _risorse.has(chiave):
		var sh := Shader.new()
		sh.code = codice
		_risorse[chiave] = sh
	return _risorse[chiave]


static func _cilindro() -> Mesh:
	if not _risorse.has("cilindro"):
		var c := CylinderMesh.new()
		c.top_radius = 0.75
		c.bottom_radius = 0.55
		c.height = 1.0
		c.radial_segments = 40
		c.rings = 6
		c.cap_top = false
		c.cap_bottom = false
		_risorse["cilindro"] = c
	return _risorse["cilindro"]


static func _piano() -> Mesh:
	if not _risorse.has("piano"):
		var p := PlaneMesh.new()
		p.size = Vector2(3.0, 3.0)
		_risorse["piano"] = p
	return _risorse["piano"]


const GOCCIA := preload("res://addons/acqua/shaders/water_droplet.gdshader")
const PIZZO := preload("res://addons/acqua/textures/foam.png")


## Una goccia: un quadrato verso la camera che rifrange quello che c'è dietro e prende il riflesso delle lampade, tirato
## lungo il moto. Prima erano capsule grigie, che al buio sembravano strisce di carta (dicembre).
static func _goccia(raggio: float, lungo: float) -> Mesh:
	var chiave := "goccia_%s_%s" % [raggio, lungo]
	if not _risorse.has(chiave):
		var q := QuadMesh.new()
		q.size = Vector2(raggio * 2.0, maxf(lungo, raggio * 2.2))
		var m := ShaderMaterial.new()
		m.shader = GOCCIA
		m.set_shader_parameter(&"opacity", 0.9)
		m.set_shader_parameter(&"refraction", 0.03)
		m.set_shader_parameter(&"rim_light", 0.8)
		q.material = m
		_risorse[chiave] = q
	return _risorse[chiave]


func _particelle(nome: String, quante: int, vita: float, mesh: Mesh, esplosivo: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = nome
	p.amount = quante
	p.lifetime = vita
	p.one_shot = true
	p.explosiveness = esplosivo
	p.emitting = false
	p.draw_pass_1 = mesh
	p.visibility_aabb = AABB(Vector3(-5, -2, -5), Vector3(10, 8, 10))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.gravity = Vector3(0, -9.8, 0)
	pm.particle_flag_align_y = true
	pm.direction = Vector3.UP
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	if nome == "Rimbalzo":
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.12
		pm.spread = 8.0
	else:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pm.emission_ring_axis = Vector3.UP
		pm.emission_ring_height = 0.05
		pm.spread = 22.0
	p.process_material = pm
	add_child(p)
	return p


## L'acqua bianca prende la luce della stanza ma non il suo colore (la luce rosa di lei la tingerebbe tutta: "sembra
## gelatina", 22 ottobre), e al buio resta buia.
const LUCE_BIANCA := """
void light() {
	float l = dot(LIGHT_COLOR, vec3(0.3, 0.59, 0.11));
	float avvolge = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0);
	DIFFUSE_LIGHT += mix(vec3(l), LIGHT_COLOR, 0.3) * avvolge * ATTENUATION / PI;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * pow(max(dot(NORMAL, h), 0.0), 90.0) * 1.5;
}
"""

const CORONA := """
shader_type spatial;
// La corona d'acqua del tuffo: una lamina di vetro che rifrange, bianca solo dove si rompe. Le altezze cambiano lungo il
// giro e la lamina si apre subito in fili verticali (vita da 0 a 1): intera resta solo in basso.
render_mode cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform float vita = 0.0;
varying float alt;
varying float giro;
void vertex() {
	alt = VERTEX.y + 0.5;
	giro = UV.x;
	float h = 0.35 + 1.1 * textureLod(rumore, vec2(UV.x * 5.0, 0.37), 0.0).r;
	VERTEX.y = alt * h - 0.5;
	VERTEX.xz *= 1.0 + alt * alt * (0.7 + 0.9 * vita);
}
void fragment() {
	float n = texture(rumore, vec2(giro * 6.0, alt * 0.9 - vita * 0.6)).r;
	float fili = texture(rumore, vec2(giro * 23.0 + 0.37, alt * 0.22 + vita * 0.25)).r;
	float resto = fili - (0.2 + 0.5 * vita + 0.38 * alt);
	if (resto < 0.0) {
		discard;
	}
	float orlo = 1.0 - smoothstep(0.0, 0.09, resto);
	vec2 pend = vec2(texture(rumore, vec2(giro * 6.0 + 0.04, alt * 0.9 - vita * 0.6)).r - n, texture(rumore, vec2(giro * 6.0, alt * 0.9 + 0.05 - vita * 0.6)).r - n);
	NORMAL = normalize(NORMAL + vec3(pend * 2.5, 0.0));
	float taglio = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	float schiuma = clamp(smoothstep(0.55, 0.85, n) * 0.6 + orlo * 0.7 + alt * 0.25, 0.0, 1.0);
	vec3 dietro = textureLod(schermo, clamp(SCREEN_UV + pend * 0.09 + NORMAL.xy * 0.018, vec2(0.001), vec2(0.999)), 0.8).rgb;
	ALBEDO = vec3(0.82, 0.88, 0.9) * mix(0.05, 0.75, schiuma);
	EMISSION = dietro * (1.0 - schiuma * 0.75) * (0.9 + 0.5 * taglio);
	ALPHA = clamp(0.75 + 0.25 * orlo, 0.0, 1.0) * (1.0 - smoothstep(0.75, 1.0, vita));
}
""" + LUCE_BIANCA

const SCHIUMA := """
shader_type spatial;
// La schiuma sull'acqua dopo il tuffo: un pizzo che si allarga, si buca e si scioglie (vita da 0 a 1).
render_mode cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform sampler2D pizzo : filter_linear_mipmap, repeat_enable;
uniform float vita = 0.0;
void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c) * 2.0;
	float n = texture(rumore, UV * 1.7 + vec2(vita * 0.2, 0.0)).r;
	float celle = texture(pizzo, UV * 1.6 + (n - 0.5) * 0.25).r;
	float anello = smoothstep(0.12, 0.45, r + (n - 0.5) * 0.3) * (1.0 - smoothstep(0.55, 1.0, r + (n - 0.5) * 0.35));
	float quanta = anello * (1.0 - vita) * (1.0 - vita);
	float k = smoothstep(1.0 - quanta, 1.0 - quanta + 0.25, celle * 0.75 + n * 0.35);
	NORMAL = normalize(NORMAL + vec3((n - 0.5) * 0.5, (celle - 0.5) * 0.4, 0.0));
	ALBEDO = vec3(0.8, 0.85, 0.86);
	ROUGHNESS = 0.8;
	ALPHA = k * 0.85;
}
""" + LUCE_BIANCA
