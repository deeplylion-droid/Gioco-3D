class_name Fascio
extends MeshInstance3D
## Il cono di luce nell'aria sotto una lampada, che segue la sua energia: se la lampada trema, trema; se pende
## ([method Nave.appendi]), pende con lei.
##
##   Fascio.metti(lampada)                      SpotLight3D: cono e verso sono i suoi
##   Fascio.metti(lampada, 2.4, 0.9, 0.3)       lunghezza e raggio in fondo (m), forza; per una OmniLight3D va in giù

static var _coni := {}

var luce: Light3D
var forza := 0.25
var _mat: ShaderMaterial


static func metti(lampada: Light3D, lungo := -1.0, raggio := -1.0, quanta := 0.25) -> Fascio:
	var spot := lampada as SpotLight3D
	if lungo < 0.0:
		lungo = minf(spot.spot_range * 0.6, 4.0) if spot else 2.4
	if raggio < 0.0:
		raggio = lungo * tan(deg_to_rad(minf(spot.spot_angle, 60.0))) * 0.8 if spot else lungo * 0.4
	var f := Fascio.new()
	f.name = "Fascio"
	f.luce = lampada
	f.forza = quanta
	f.mesh = cono(snappedf(lungo, 0.1), snappedf(raggio, 0.05))
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if spot:
		f.rotation.x = PI * 0.5   # il cono scende lungo -Y, lo spot guarda verso -Z
	lampada.add_child(f)
	return f


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://addons/grafica/nave/fascio.gdshader")
	material_override = _mat


func _process(_delta: float) -> void:
	if luce and _mat:
		var e := luce.light_energy if luce.visible else 0.0
		visible = e > 0.01
		_mat.set_shader_parameter("colore", luce.light_color)
		_mat.set_shader_parameter("forza", forza * minf(e / 3.0, 1.5))


## Un cono aperto, dalla punta (0) in giù, con le normali lisce.
static func cono(lungo: float, raggio: float) -> ArrayMesh:
	var k := Vector2(lungo, raggio)
	if _coni.has(k):
		return _coni[k]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lati := 20
	var stretto := raggio * 0.12
	for i in lati + 1:
		var a := TAU * i / lati
		var d := Vector3(cos(a), 0.0, sin(a))
		var n := (d * lungo + Vector3.UP * (raggio - stretto)).normalized()
		for j in 2:
			st.set_normal(n)
			st.set_uv(Vector2(float(i) / lati, j))
			st.add_vertex(d * (raggio if j else stretto) + Vector3.DOWN * lungo * j)
	for i in lati:
		for v in [0, 1, 2, 2, 1, 3]:
			st.add_index(i * 2 + v)
	_coni[k] = st.commit()
	return _coni[k]
