class_name BaracchinoFoto
extends Node3D
## Il baracchino della foto ricordo, in fondo al bacino vicino alla scaletta (torre_inseguimento.md, sezione 4): un mobiletto a
## strisce col televisore storto che ronza. Quando lei se n'è andata fa clac e sputa una Polaroid bagnata: sei tu.
## Il +Z del nodo guarda il giocatore; l'origine è a terra.

signal guardata

const LARGO := 0.66
const ALTO := 1.02
const FONDO := 0.44
const VIEWER := preload("res://scripts/ui/photo_viewer.gd")

var foto: FotoRicordo
var uscita := false
var _carta: MeshInstance3D
var _presa: Interactable
var _luce: OmniLight3D
var _schermo: MeshInstance3D
var _m_schermo: ShaderMaterial
var _t := 0.0


func costruisci() -> void:
	name = "BaracchinoFoto"
	# il mobiletto: fasce a strisce di caramella, spigoli di metallo, il ripiano
	var strisce := StandardMaterial3D.new()
	strisce.albedo_texture = load("res://assets/ambiente/inseguimento/inseguimento_struttura_caramella_col.png")
	strisce.albedo_color = Color(0.92, 0.88, 0.80)
	strisce.uv1_triplanar = true
	strisce.uv1_scale = Vector3.ONE * 1.6
	strisce.roughness = 0.5
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color(0.26, 0.24, 0.22)
	ferro.metallic = 0.6
	ferro.roughness = 0.5
	_scatola(Vector3(LARGO, ALTO, FONDO), Vector3(0, ALTO * 0.5, 0), strisce)
	_scatola(Vector3(LARGO + 0.07, 0.035, FONDO + 0.07), Vector3(0, ALTO + 0.017, 0), ferro)
	_scatola(Vector3(LARGO + 0.03, 0.09, FONDO + 0.03), Vector3(0, 0.045, 0), ferro)
	# la fessura della foto, con la sua bocca di metallo e il lumino
	_scatola(Vector3(0.20, 0.085, 0.03), Vector3(0, 0.88, FONDO * 0.5 + 0.012), ferro)
	var nero := StandardMaterial3D.new()
	nero.albedo_color = Color(0.01, 0.01, 0.01)
	_scatola(Vector3(0.12, 0.016, 0.006), Vector3(0, 0.88, FONDO * 0.5 + 0.0285), nero)
	var corpo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(LARGO, ALTO + 0.4, FONDO)
	cs.shape = bx
	corpo.add_child(cs)
	corpo.position.y = (ALTO + 0.4) * 0.5
	add_child(corpo)
	_luce = OmniLight3D.new()
	_luce.name = "LuceBaracchino"
	_luce.light_color = Color(1.0, 0.72, 0.42)
	_luce.light_energy = 0.0
	_luce.omni_range = 2.6
	_luce.set_meta(&"risveglio_ignora", true)
	add_child(_luce)
	_luce.position = Vector3(0, 1.25, 0.75)


func _scatola(s: Vector3, p: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = s
	b.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = b
	add_child(mi)
	mi.position = p
	return mi


## Lo schermo del televisore (storto, appoggiato sul ripiano): [param t] il centro del vetro, Z in fuori.
func schermo(t: Transform3D, misura: Vector2) -> void:
	_m_schermo = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D foto : source_color, filter_linear_mipmap;
uniform float c_e = 0.0;
uniform float acceso = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 q = UV - 0.5;
	q *= 1.0 + 0.10 * dot(q, q);
	float salto = step(0.985, h(vec2(floor(TIME * 9.0), 1.0))) * 0.05;
	vec2 u = q + 0.5 + vec2(salto + 0.004 * sin(UV.y * 60.0 + TIME * 7.0), 0.0);
	float neve = h(floor(u * vec2(150.0, 110.0)) + floor(TIME * 24.0));
	// la foto (il riquadro dentro la cornice della stampa), in bianco e nero caldo da televisore
	vec3 f = texture(foto, vec2(0.0586, 0.053) + clamp(u, 0.0, 1.0) * vec2(0.883, 0.726)).rgb;
	vec3 col = mix(vec3(neve * 0.35), mix(vec3(dot(f, vec3(0.3, 0.55, 0.15))) * vec3(1.0, 0.82, 0.72), f, 0.45) + (neve - 0.5) * 0.14, c_e);
	col *= 0.78 + 0.22 * sin(UV.y * 420.0);
	col *= smoothstep(0.56, 0.44, max(abs(q.x), abs(q.y)));
	ALBEDO = col * acceso * 1.3;
}
"""
	_m_schermo.shader = sh
	var q := QuadMesh.new()
	q.size = misura
	_schermo = MeshInstance3D.new()
	_schermo.name = "SchermoFoto"
	_schermo.mesh = q
	_schermo.material_override = _m_schermo
	_schermo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_schermo)
	_schermo.transform = t


func _process(delta: float) -> void:
	_t += delta
	if _luce.light_energy > 0.0:
		_luce.light_energy = 1.5 * (0.88 + 0.12 * sin(_t * 23.0) * sin(_t * 7.0))


## Il televisore si accende (lei è alla grata): neve.
func accendi() -> void:
	if _m_schermo:
		create_tween().tween_method(func(k: float): _m_schermo.set_shader_parameter(&"acceso", k), 0.0, 1.0, 0.5)


## Clac: la foto compare sullo schermo ed esce dalla fessura.
func stampa() -> void:
	if uscita or foto == null or foto.texture == null:
		return
	uscita = true
	Audio.suona(&"torcia_accesa", global_position + Vector3.UP, 4.0, 0.7)
	_luce.light_energy = 1.5
	if _m_schermo:
		_m_schermo.set_shader_parameter(&"foto", foto.texture)
		_m_schermo.set_shader_parameter(&"acceso", 1.0)
		_m_schermo.set_shader_parameter(&"c_e", 1.0)
	var q := BoxMesh.new()
	q.size = Vector3(0.088, 0.107, 0.0012)
	var m := StandardMaterial3D.new()
	m.albedo_texture = foto.texture
	m.roughness = 0.25
	# (le facce di una scatola stanno in un atlante 3 x 2: la foto riempie quella davanti)
	m.uv1_scale = Vector3(3, 2, 1)
	_carta = MeshInstance3D.new()
	_carta.name = "FotoStampata"
	_carta.mesh = q
	_carta.material_override = m
	add_child(_carta)
	var giu := Basis(Vector3.RIGHT, -0.95)
	_carta.transform = Transform3D(giu, Vector3(0, 0.885, FONDO * 0.5 - 0.03))
	var tw := create_tween()
	tw.tween_property(_carta, "position", Vector3(0, 0.852, FONDO * 0.5 + 0.070), 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		_presa = Interactable.new()
		_presa.name = "PrendiFoto"
		_presa.prompt = "Raccogli"
		_presa.one_shot = true
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.34, 0.34, 0.22)
		cs.shape = bx
		_presa.add_child(cs)
		add_child(_presa)
		_presa.position = _carta.position
		_presa.interacted.connect(func(_chi): _guarda()))


func _guarda() -> void:
	_carta.visible = false
	Audio.suona(&"polaroid_raccolta", global_position + Vector3.UP, 0.0, 1.0)
	var v := VIEWER.new()
	v.texture = foto.texture
	v.tree_exited.connect(func():
		if is_inside_tree():
			guardata.emit())
	get_tree().root.add_child(v)
