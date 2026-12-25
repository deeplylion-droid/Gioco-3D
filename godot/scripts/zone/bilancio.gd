class_name Bilancio
## Quanto pesa una zona: triangoli, disegni, luci, memoria delle texture e del rimbalzo, shader diversi. Conta quello che la
## zona tiene acceso, tutta intera, non solo quello che si vede da un punto: per confrontarla con sé stessa e coi suoi tetti.
## La usa tests/squadre/tecnica/test_conti.gd (che si può copiare su una versione vecchia: non dipende da altre classi).

const VOCI := ["triangoli", "disegni", "particelle", "luci", "ombre", "luci_nel_rimbalzo", "texture_mb", "rimbalzo_mb", "shader"]

## Quanto pesa in memoria video un VoxelGI coi suoi dati, per griglia (misurato: docs/visione/reparti/tecnica.md, 3.1).
const RIMBALZO_MB := {VoxelGI.SUBDIV_64: 31, VoxelGI.SUBDIV_128: 126, VoxelGI.SUBDIV_256: 526, VoxelGI.SUBDIV_512: 2100}


## I conti di [param radice]. [param senza]: rami da non contare (zone dentro la zona, il giocatore). La radice conta come accesa
## anche se è nascosta.
static func misura(radice: Node, senza: Array[Node] = []) -> Dictionary:
	var c := {}
	for v: String in VOCI:
		c[v] = 0
	var texture := {}
	var shader := {}
	var luci: Array[Light3D] = []
	var griglie: Array[VoxelGI] = []
	_visita(radice, radice, senza, c, texture, shader, luci, griglie)
	var byte := 0
	for t: Texture in texture:
		byte += _peso(t)
	c["texture_mb"] = snappedf(byte / 1048576.0, 0.1)
	c["shader"] = shader.size()
	c["luci"] = luci.size()
	c["ombre"] = luci.filter(func(l: Light3D): return l.shadow_enabled).size()
	var gi := 0
	var peggio := 0
	for g in griglie:
		if g.data:
			gi += int(RIMBALZO_MB.get(g.subdiv, 526))
		var scatola := g.global_transform * AABB(-g.size * 0.5, g.size)
		# (nel rimbalzo entrano solo le luci dinamiche; il motore le ricalcola a ogni cambiamento: è il tetto delle 28 per volume)
		var dentro := luci.filter(func(l: Light3D): return l.light_bake_mode == Light3D.BAKE_DYNAMIC and scatola.intersects(_scatola(l))).size()
		peggio = maxi(peggio, dentro)
	c["rimbalzo_mb"] = gi
	c["luci_nel_rimbalzo"] = peggio
	return c


static func _visita(n: Node, radice: Node, senza: Array[Node], c: Dictionary, texture: Dictionary, shader: Dictionary,
		luci: Array[Light3D], griglie: Array[VoxelGI]) -> void:
	if n != radice and (senza.has(n) or (n is Node3D and not (n as Node3D).visible) or n is SubViewport):
		return
	if n is Light3D:
		luci.append(n)
	elif n is VoxelGI:
		griglie.append(n)
	elif n is GeometryInstance3D:
		_geometria(n, c, texture, shader)
	elif n is Decal:
		for i in 4:
			_nota((n as Decal).get_texture(i), texture)
	for f in n.get_children():
		_visita(f, radice, senza, c, texture, shader, luci, griglie)


static func _geometria(g: GeometryInstance3D, c: Dictionary, texture: Dictionary, shader: Dictionary) -> void:
	var mesh: Array[Mesh] = []
	var volte := 1
	if g is MeshInstance3D:
		mesh.append((g as MeshInstance3D).mesh)
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
		var mm := (g as MultiMeshInstance3D).multimesh
		mesh.append(mm.mesh)
		volte = mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
	elif g is GPUParticles3D:
		var p := g as GPUParticles3D
		volte = p.amount
		c["particelle"] += volte
		for i in p.draw_passes:
			mesh.append(p.get_draw_pass_mesh(i))
	for m in mesh:
		if m == null:
			continue
		for s in m.get_surface_count():
			c["disegni"] += 1
			c["triangoli"] += _triangoli(m, s) * volte
			var mat: Material = g.material_override
			if mat == null and g is MeshInstance3D:
				mat = (g as MeshInstance3D).get_active_material(s)
			elif mat == null:
				mat = m.surface_get_material(s)
			_materiale(mat, texture, shader)
	_materiale(g.material_overlay, texture, shader)


static var _tri := {}


static func _triangoli(m: Mesh, s: int) -> int:
	if m is ArrayMesh:
		var a := m as ArrayMesh
		if a.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return 0
		var i := a.surface_get_array_index_len(s)
		return (i if i > 0 else a.surface_get_array_len(s)) / 3
	# le forme semplici: contate una volta
	if not _tri.has(m):
		_tri[m] = m.get_faces().size() / 3
	return int(_tri[m]) if s == 0 else 0


static func _materiale(m: Material, texture: Dictionary, shader: Dictionary) -> void:
	while m:
		if m is ShaderMaterial and (m as ShaderMaterial).shader:
			var sh := (m as ShaderMaterial).shader
			shader[sh.resource_path if sh.resource_path != "" else str(sh.code.hash())] = true
			for u in sh.get_shader_uniform_list():
				var v: Variant = (m as ShaderMaterial).get_shader_parameter(u.name)
				if v is Texture:
					_nota(v, texture)
				elif v is Array:
					for x: Variant in v:
						if x is Texture:
							_nota(x, texture)
		elif m is BaseMaterial3D:
			shader[RisorseNodi.chiave_shader(m)] = true
			for i in BaseMaterial3D.TEXTURE_MAX:
				_nota((m as BaseMaterial3D).get_texture(i), texture)
		m = m.next_pass


static func _nota(t: Texture, texture: Dictionary) -> void:
	if t:
		texture[t] = true


## I byte in memoria video. Una texture compressa per la scheda pesa quanto il suo file importato; le altre quattro byte per
## pixel più le mipmap.
static func _peso(t: Texture) -> int:
	if t is CompressedTexture2D:
		var p := (t as CompressedTexture2D).load_path
		if p.contains(".s3tc.") or p.contains(".bptc."):
			var f := FileAccess.open(p, FileAccess.READ)
			return f.get_length() if f else 0
	# (fatta dal codice: può essere a un canale o compressa anche lei, come le maschere delle Superfici)
	if t is ImageTexture and (t as ImageTexture).get_image():
		return (t as ImageTexture).get_image().get_data_size()
	if t is Texture2D:
		return int((t as Texture2D).get_width() * (t as Texture2D).get_height() * 4 * 1.33)
	if t is TextureLayered:
		return int((t as TextureLayered).get_width() * (t as TextureLayered).get_height() * (t as TextureLayered).get_layers() * 1.33)
	if t is Texture3D:
		return (t as Texture3D).get_width() * (t as Texture3D).get_height() * (t as Texture3D).get_depth() * 4
	return 0


static func _scatola(l: Light3D) -> AABB:
	if l is DirectionalLight3D:
		return AABB(Vector3.ONE * -1e4, Vector3.ONE * 2e4)
	var r: float = l.get_param(Light3D.PARAM_RANGE)
	return AABB(l.global_position - Vector3.ONE * r, Vector3.ONE * r * 2.0)
