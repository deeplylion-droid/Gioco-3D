extends CompositorEffect
class_name SciaCamera
var rd: RenderingDevice
var sh: RID
var pipe: RID
var samp: RID
var detto := false
var otturatore := 0.5
var _prima := Projection()
var _ho_prima := false
func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	needs_motion_vectors = false
	access_resolved_depth = true
	access_resolved_color = true
	enabled = true
	RenderingServer.call_on_render_thread(_prep)
func _prep() -> void:
	rd = RenderingServer.get_rendering_device()
	var f := RDShaderSource.new()
	f.source_compute = FileAccess.get_file_as_string("res://scia_camera.glsl").replace("#[compute]\n", "")
	var sp := rd.shader_compile_spirv_from_source(f)
	if sp.compile_error_compute != "": print("ERR ", sp.compile_error_compute)
	sh = rd.shader_create_from_spirv(sp); pipe = rd.compute_pipeline_create(sh)
	var ss := RDSamplerState.new(); ss.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; ss.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	samp = rd.sampler_create(ss)
func _render_callback(_t: int, dati: RenderData) -> void:
	if not pipe.is_valid(): return
	var b := dati.get_render_scene_buffers() as RenderSceneBuffersRD
	var dim := b.get_internal_size()
	if not b.has_texture(&"scia", &"copia"):
		b.create_texture(&"scia", &"copia", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT, RenderingDevice.TEXTURE_SAMPLES_1, dim, 1, 1, true, false)
	var col := b.get_color_layer(0, false); var vel := b.get_depth_layer(0, false); var cop := b.get_texture_slice(&"scia", &"copia", 0, 0, 1, 1)
	if not detto:
		detto = true
		print("profondita valida: ", vel.is_valid(), " formato colore ", rd.texture_get_format(col).format, " dim ", dim)
	var sd := dati.get_render_scene_data()
	var vp := sd.get_cam_projection() * Projection(sd.get_cam_transform().affine_inverse())
	var m := _prima * vp.inverse()
	_passo(col, vel, cop, dim, otturatore if _ho_prima else 0.0, m)
	_passo(cop, vel, col, dim, 0.0, m)
	_prima = vp
	_ho_prima = true

func _passo(da: RID, vel: RID, a: RID, dim: Vector2i, ott: float, m: Projection) -> void:
	var u := []
	for x in [[0, da], [1, vel]]:
		var un := RDUniform.new(); un.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; un.binding = x[0]; un.add_id(samp); un.add_id(x[1]); u.append(un)
	var ui := RDUniform.new(); ui.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; ui.binding = 2; ui.add_id(a); u.append(ui)
	var us := UniformSetCacheRD.get_cache(sh, 0, u)
	var pc := PackedFloat32Array()
	for c in 4:
		for r in 4: pc.append(m[c][r])
	pc.append_array([dim.x, dim.y, ott, 0.05 / 0.9])
	var cl := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(cl, pipe); rd.compute_list_bind_uniform_set(cl, us, 0)
	rd.compute_list_set_push_constant(cl, pc.to_byte_array(), pc.size() * 4); rd.compute_list_dispatch(cl, (dim.x + 7) / 8, (dim.y + 7) / 8, 1); rd.compute_list_end()
