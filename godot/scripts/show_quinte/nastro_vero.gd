class_name NastroVero
extends Node3D
## Fra centoquaranta nastri appesi, uno non è un nastro. Quando sei a metà corsia scivola giù dalla sbarra, senza fretta, e
## si infila nel tombino. Una volta sola; non prende mai. Interruttore: [member nastro_vero]. Coordinate dei camerini.

@export var nastro_vero := true
const DA := Vector3(-37.02, 2.188, 45.52)
const LUNGO := 1.75
var _m: MeshInstance3D
var _luce: OmniLight3D
var _t := -1.0


func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 26
	for i in n:
		for k in 8:
			for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var u := (i + d.y) / float(n)
				var a := TAU * (k + d.x) / 8.0
				var r := lerpf(0.034, 0.007, u)
				var c := Vector3(0.035 * sin(u * 8.0), -u * LUNGO, 0.03 * sin(u * 6.0 + 1.0))
				st.set_normal(Vector3(cos(a), 0, sin(a) * 1.0))
				st.set_uv(Vector2(float(k + d.x) / 8.0, u * 4.0))
				st.add_vertex(c + Vector3(cos(a) * r * 1.5, 0, sin(a) * r * 0.55))
	st.index()
	st.generate_tangents()
	_m = MeshInstance3D.new()
	_m.name = "NastroVero"
	_m.mesh = st.commit()
	_m.material_override = LeiOblo.MATERIALI["M_tentacoli"]
	_m.position = DA
	add_child(_m)
	var g := Node3D.new()
	g.name = "jilly_luci"
	add_child(g)
	_luce = OmniLight3D.new()
	_luce.light_color = LeiOmbra.ROSA
	_luce.omni_range = 0.9
	_luce.light_energy = 0.0
	_luce.visible = false
	_luce.position = Vector3(DA.x, 0.12, DA.z)
	_luce.set_meta(&"risveglio_ignora", true)
	g.add_child(_luce)
	_m.visible = nastro_vero


func _process(delta: float) -> void:
	if not nastro_vero:
		return
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		return
	if _t < 0.0:
		var l := to_local(p.global_position)
		# (a metà corsia, col tombino davanti a sinistra, prima di passarci accanto)
		if l.x < DA.x + 1.9 and l.x > DA.x - 0.5 and l.z > 44.9 and l.z < 47.8 and absf(l.y) < 1.5:
			_t = 0.0
		return
	_t += delta
	if _t > 4.5:
		_m.visible = false
		_luce.visible = false
		set_process(false)
		return
	# si stacca, aspetta un attimo, scende
	var giu := pow(clampf((_t - 0.5) / 3.1, 0.0, 1.0), 1.7)
	_m.position = DA + Vector3(0.03 * sin(_t * 5.0) * (1.0 - giu), -giu * (DA.y + 0.1), 0.02 * sin(_t * 3.7))
	_m.rotation.y = giu * 2.6
	_luce.visible = true
	_luce.light_energy = 0.7 * smoothstep(1.2, 2.6, _t) * (1.0 - smoothstep(3.4, 4.3, _t))
	if _t > 3.5 and _t - delta <= 3.5:
		Audio.suona(&"atterraggio_acqua", to_global(Vector3(DA.x, -0.4, DA.z)), -14.0, 1.7)
