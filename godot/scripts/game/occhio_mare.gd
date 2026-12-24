class_name OcchioMare
extends MeshInstance3D
## L'occhio nel mare: quarantasei metri, rosa come quello di lei. Uno solo per tutto il gioco (DECISIONI, 30): lo spiraglio
## dall'anello delle condotte (torre, mezzo secondo), la cupola che si stringe (sala), la galleria dell'abisso (tunnel).
## Mai una bocca, mai un corpo, mai un verso, mai una spiegazione. Non accende luci: chi lo mette ci pensa lui.
##
##   var o := OcchioMare.nuovo(46.0, 23.0)      larghezza e altezza della calotta (m)
##   add_child(o); o.metti(centro, verso_chi_guarda)
##   o.apri(1.0, 1.6)                           quanto (0-1), in quanti secondi
##   o.guarda(punto_nel_mondo, 0.5)             segue: chiamalo quando il punto cambia
##   o.stringi(0.20, 0.35)                      la pupilla: 0.18 ti ha trovato, 0.42 larga
##   o.chiudi(0.9)
##   await o.lampo(0.5)                         solo per la semina: si apre, ti trova, si chiude in tanti secondi
##   o.nel_mare = false                         senza il mare davanti (vicino, dentro la cupola)
## Costa 576 triangoli e un materiale; invisibile quando è chiuso, se [member sparisce_chiuso].

const SHADER := preload("res://shaders/mare/occhio_mare.gdshader")

var sparisce_chiuso := true
var nel_mare := true:
	set(v):
		nel_mare = v
		_mat.set_shader_parameter(&"velo", 1.0 if v else 0.0)
var aperto := 0.0:
	set(v):
		aperto = v
		_mat.set_shader_parameter(&"apre", v)
		visible = v > 0.001 or not sparisce_chiuso
var pupilla := 0.36:
	set(v):
		pupilla = v
		_mat.set_shader_parameter(&"pupilla", v)
var _mat := ShaderMaterial.new()
var _sguardo := Vector2.ZERO
var _tw := {}
var _alto := 23.0


static func nuovo(largo := 46.0, alto := 23.0) -> OcchioMare:
	var o := OcchioMare.new()
	o._mat.shader = SHADER
	o._mat.set_shader_parameter(&"forma", largo / alto)
	o._alto = alto
	o.name = "OcchioMare"
	o.mesh = _calotta(largo, alto)
	o.material_override = o._mat
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	o.set_meta(&"voluto", "l'occhio nel mare")
	o.visible = false
	return o


## La calotta si piega verso chi guarda ai lati, così gira attorno: davanti è +Z.
static func _calotta(largo: float, alto: float) -> ArrayMesh:
	var nx := 24
	var ny := 12
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in ny + 1:
		for i in nx + 1:
			var x := float(i) / nx * 2.0 - 1.0
			var y := 1.0 - float(j) / ny * 2.0
			v.append(Vector3(x * largo * 0.5, y * alto * 0.5, (x * x * 0.9 + y * y * 0.35) * largo * 0.15))
			n.append(Vector3.BACK)
			uv.append(Vector2(float(i) / nx, float(j) / ny))
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			idx.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func metti(centro: Vector3, verso: Vector3) -> void:
	global_transform = Transform3D(Basis.looking_at(-verso.normalized(), Vector3.UP), centro)


func parametro(nome: StringName, v: Variant) -> void:
	_mat.set_shader_parameter(nome, v)


func apri(quanto := 1.0, secondi := 1.6) -> Tween:
	return _va(&"aperto", quanto, secondi, Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)


func chiudi(secondi := 0.9) -> Tween:
	return _va(&"aperto", 0.0, secondi, Tween.TRANS_QUAD, Tween.EASE_IN)


func stringi(quanto := 0.20, secondi := 0.35) -> Tween:
	return _va(&"pupilla", quanto, secondi, Tween.TRANS_BACK, Tween.EASE_OUT)


func guarda(punto: Vector3, secondi := 0.4) -> void:
	var l := global_transform.affine_inverse() * punto
	var d := Vector2(l.x, l.y) / maxf(absf(l.z), 1.0)
	var meta := (d * 0.55).limit_length(0.30)
	if secondi <= 0.0 or not is_inside_tree():
		_sguardo = meta
		_mat.set_shader_parameter(&"sguardo", meta)
		return
	var tw := _nuovo(&"sguardo")
	tw.tween_method(func(v: Vector2) -> void:
		_sguardo = v
		_mat.set_shader_parameter(&"sguardo", v), _sguardo, meta, secondi).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## La semina: in [param secondi] si apre, ti trova e si richiude.
func lampo(secondi := 0.5) -> void:
	pupilla = 0.40
	apri(0.9, secondi * 0.35)
	await get_tree().create_timer(secondi * 0.42, false).timeout
	stringi(0.20, secondi * 0.2)
	await get_tree().create_timer(secondi * 0.25, false).timeout
	await chiudi(secondi * 0.33).finished


func _va(cosa: StringName, v: float, secondi: float, tr: Tween.TransitionType, es: Tween.EaseType) -> Tween:
	var tw := _nuovo(cosa)
	tw.tween_property(self, NodePath(cosa), v, maxf(secondi, 0.01)).set_trans(tr).set_ease(es)
	return tw


func _nuovo(cosa: StringName) -> Tween:
	if _tw.has(cosa) and _tw[cosa] and (_tw[cosa] as Tween).is_valid():
		(_tw[cosa] as Tween).kill()
	_tw[cosa] = create_tween()
	return _tw[cosa]
