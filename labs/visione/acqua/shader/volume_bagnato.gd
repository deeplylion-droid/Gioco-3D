extends RefCounted
## 96 x 40 x 96 celle da 12,5 cm (12 x 5 x 12 m) che seguono il giocatore: due Texture3D rgba16f sulla GPU, un passo ogni 50 ms.
const N := Vector3i(96, 40, 96)
const CELLA := 0.125
var texture := Texture3DRD.new()
var origine := Vector3.ZERO
var _rd: RenderingDevice
var _sh: RID
var _pipe: RID
var _t: Array[RID] = [RID(), RID()]
var _s0: Array[RID] = [RID(), RID()]
var _s1: Array[RID] = [RID(), RID()]
var _buf: RID
var _sb: RID
var _cur := 0
var _colpi := PackedFloat32Array()
## Casa sua: il punto d'acqua verso cui torna (mondo) e l'altezza del pavimento.
var casa := Vector3.ZERO
var pavimento := 0.0
var pronto := false
var _n := 0

func prepara(spirv: RDShaderSPIRV) -> void:
	_rd = RenderingServer.get_rendering_device()
	_sh = _rd.shader_create_from_spirv(spirv); _pipe = _rd.compute_pipeline_create(_sh)
	var tf := RDTextureFormat.new(); tf.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT; tf.texture_type = RenderingDevice.TEXTURE_TYPE_3D
	tf.width = N.x; tf.height = N.y; tf.depth = N.z; tf.mipmaps = 1; tf.array_layers = 1
	tf.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	for i in 2:
		_t[i] = _rd.texture_create(tf, RDTextureView.new(), []); _rd.texture_clear(_t[i], Color(0, 0, 0, 0), 0, 1, 0, 1)
	for i in 2:
		_s0[i] = _set(_t[i], 0); _s1[i] = _set(_t[i], 1)
	var z := PackedFloat32Array(); z.resize(32 * 8); _buf = _rd.storage_buffer_create(z.size() * 4, z.to_byte_array())
	var u := RDUniform.new(); u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER; u.binding = 0; u.add_id(_buf); _sb = _rd.uniform_set_create([u], _sh, 2)
	pronto = true

func _set(t: RID, k: int) -> RID:
	var u := RDUniform.new(); u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; u.binding = 0; u.add_id(t); return _rd.uniform_set_create([u], _sh, k)

func colpo(p: Vector3, raggio: float, bagna: float, luce: float) -> void:
	var c := (p - origine) / CELLA
	if _colpi.size() < 32 * 8:
		_colpi.append_array([c.x, c.y, c.z, raggio / CELLA, bagna, luce, 0.0, 0.0])

func passo() -> void:
	if not pronto: return
	var n := _colpi.size() / 8
	RenderingServer.call_on_render_thread(_gpu.bind(_colpi.duplicate(), n)); _colpi.clear()
	_cur = 1 - _cur; texture.texture_rd_rid = _t[_cur]

var _g := 0
func _gpu(c: PackedFloat32Array, n: int) -> void:
	if n > 0: _rd.buffer_update(_buf, 0, c.size() * 4, c.to_byte_array())
	var h := (casa - origine) / CELLA
	_n += 1
	var pc := PackedFloat32Array([N.x, N.y, N.z, n, 0.0008, 0.0016, 0.35, 0.016, 0, 0, 0, _n, h.x, h.z, (pavimento - origine.y) / CELLA, 0.2])
	var cl := _rd.compute_list_begin(); _rd.compute_list_bind_compute_pipeline(cl, _pipe)
	_rd.compute_list_bind_uniform_set(cl, _s0[_g], 0); _rd.compute_list_bind_uniform_set(cl, _s1[1 - _g], 1); _rd.compute_list_bind_uniform_set(cl, _sb, 2)
	_rd.compute_list_set_push_constant(cl, pc.to_byte_array(), pc.size() * 4)
	_rd.compute_list_dispatch(cl, N.x / 4, N.y / 4, N.z / 4); _rd.compute_list_end(); _g = 1 - _g
