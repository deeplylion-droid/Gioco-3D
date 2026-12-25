class_name SciaCamera
extends CompositorEffect
## La scia della sola camera: le pareti del tubo si sciolgono ai lati, il fondo sta fermo. Dalla profondità e dalla matrice
## del fotogramma prima: niente vettori di movimento, quindi niente pipeline nuove a metà corsa. La lancia resta nitida.
## Non si usa da sola: RegiaCamera.scia(1.0, 0.5). Solo nei tubi, nella presa e nella caduta.

const FILE := "res://addons/grafica/lente/scia_camera.glsl"
const CONTESTO := &"scia_camera"

## 0-1, e quante letture (dal preset: 4 al medio, 8 all'alto, 12 all'ultra).
var quanto := 0.0
var letture := 8

var _rd: RenderingDevice
var _shader: RID
var _pipe: RID
var _campiona: RID
var _prima := Projection()
var _ho_prima := false


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true
	access_resolved_depth = true
	enabled = false
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return
	var f: RDShaderFile = load(FILE)
	if f:
		RenderingServer.call_on_render_thread(_prepara.bind(f.get_spirv()))


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_PREDELETE and _rd:
		# (la pipeline se ne va con lo shader)
		for r in [_shader, _campiona]:
			if (r as RID).is_valid():
				RenderingServer.free_rid(r)


func _prepara(spirv: RDShaderSPIRV) -> void:
	_shader = _rd.shader_create_from_spirv(spirv)
	if _shader.is_valid():
		_pipe = _rd.compute_pipeline_create(_shader)
	var s := RDSamplerState.new()
	s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_campiona = _rd.sampler_create(s)


func spegni() -> void:
	enabled = false
	_ho_prima = false


func _render_callback(_tipo: int, dati: RenderData) -> void:
	if not _pipe.is_valid():
		return
	var b := dati.get_render_scene_buffers() as RenderSceneBuffersRD
	var sd := dati.get_render_scene_data()
	if b == null or sd == null:
		return
	var dim := b.get_internal_size()
	if dim.x == 0 or dim.y == 0:
		return
	if not b.has_texture(CONTESTO, &"copia"):
		b.create_texture(CONTESTO, &"copia", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT,
				RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT,
				RenderingDevice.TEXTURE_SAMPLES_1, dim, 1, 1, true, false)
	var vp := sd.get_cam_projection() * Projection(sd.get_cam_transform().affine_inverse())
	var m := _prima * vp.inverse()
	var colore := b.get_color_layer(0, false)
	var profondita := b.get_depth_layer(0, false)
	var copia := b.get_texture_slice(CONTESTO, &"copia", 0, 0, 1, 1)
	if _ho_prima:
		_passo(colore, profondita, copia, dim, 0.5 * quanto, m)
		_passo(copia, profondita, colore, dim, 0.0, m)
	_prima = vp
	_ho_prima = true


func _passo(da: RID, profondita: RID, a: RID, dim: Vector2i, forza: float, m: Projection) -> void:
	var u: Array[RDUniform] = []
	for x: Array in [[0, da], [1, profondita]]:
		var t := RDUniform.new()
		t.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
		t.binding = x[0]
		t.add_id(_campiona)
		t.add_id(x[1])
		u.append(t)
	var ui := RDUniform.new()
	ui.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	ui.binding = 2
	ui.add_id(a)
	u.append(ui)
	var insieme := UniformSetCacheRD.get_cache(_shader, 0, u)
	var pc := PackedFloat32Array()
	for c in 4:
		for r in 4:
			pc.append(m[c][r])
	pc.append_array([dim.x, dim.y, forza, letture])
	var cl := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(cl, _pipe)
	_rd.compute_list_bind_uniform_set(cl, insieme, 0)
	_rd.compute_list_set_push_constant(cl, pc.to_byte_array(), pc.size() * 4)
	@warning_ignore("integer_division")
	_rd.compute_list_dispatch(cl, (dim.x + 7) / 8, (dim.y + 7) / 8, 1)
	_rd.compute_list_end()
