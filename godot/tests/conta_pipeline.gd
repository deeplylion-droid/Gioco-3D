extends Node
## Quante versioni di shader prepara il motore per una scena: ogni coppia diversa (shader, forma dei vertici) sono 8 pipeline, 3 di colore e 5
## di profondità, e sono il grosso del primo caricamento. Senza schermo: conta le coppie, dice da quali oggetti vengono, e per i materiali
## di Godot che cosa hanno di diverso l'uno dall'altro. Si leggono così le coppie fatte per un oggetto solo.
## Uso: prova.sh <squadra> <nome> 240 conta_pipeline.gd <scena.tscn> <file.json> [buio]

const FORMA := Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TEX_UV2 \
		| Mesh.ARRAY_FORMAT_CUSTOM0 | Mesh.ARRAY_FORMAT_CUSTOM1 | Mesh.ARRAY_FORMAT_CUSTOM2 | Mesh.ARRAY_FORMAT_CUSTOM3 | Mesh.ARRAY_FORMAT_BONES \
		| Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES

var coppie := {}      # chiave -> {shader, forma, superfici, chi, materiali}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	seed(1)
	Grafica.applica_preset("alto")
	var s := (load(a[1]) as PackedScene).instantiate()
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	for i in 200:
		await get_tree().process_frame
	if a.has("buio"):
		GameState.imposta_luci(GameState.Luci.BLACKOUT)
		for i in 60:
			await get_tree().process_frame
	for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		_di(g, s)
	var out := coppie.values()
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.superfici < y.superfici)
	var f := FileAccess.open(a[2], FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t", false))
	f.close()
	var shader := {}
	for c: Dictionary in out:
		shader[c.shader] = int(shader.get(c.shader, 0)) + 1
	print("PIPELINE %s: %d coppie, %d shader, %d coppie per meno di 3 superfici" % [a[1].get_file(), out.size(), shader.size(),
			out.filter(func(c: Dictionary) -> bool: return c.superfici < 3).size()])
	get_tree().quit()


func _di(g: GeometryInstance3D, s: Node) -> void:
	var mesh: Mesh = null
	if g is MeshInstance3D:
		mesh = (g as MeshInstance3D).mesh
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
		mesh = (g as MultiMeshInstance3D).multimesh.mesh
	elif g is GPUParticles3D:
		mesh = (g as GPUParticles3D).draw_pass_1
	elif g is CPUParticles3D:
		mesh = (g as CPUParticles3D).mesh
	if mesh == null:
		return
	for i in mesh.get_surface_count():
		var m: Material = g.material_override
		if m == null and g is MeshInstance3D:
			m = (g as MeshInstance3D).get_surface_override_material(i)
		if m == null:
			m = mesh.surface_get_material(i)
		while m:
			_conta(g, mesh, i, m, s)
			m = m.next_pass
		if g.material_overlay:
			_conta(g, mesh, i, g.material_overlay, s)


func _conta(g: GeometryInstance3D, mesh: Mesh, i: int, m: Material, s: Node) -> void:
	var forma := 0
	if mesh is ArrayMesh:
		forma = (mesh as ArrayMesh).surface_get_format(i) & FORMA
	elif mesh is PrimitiveMesh:
		forma = Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_TEX_UV | (Mesh.ARRAY_FORMAT_TEX_UV2 if (mesh as PrimitiveMesh).add_uv2 else 0)
	var pelle: bool = g is MeshInstance3D and ((g as MeshInstance3D).skin != null or (mesh is ArrayMesh and (mesh as ArrayMesh).get_blend_shape_count() > 0))
	var nome := ""
	var tipo := ""
	if m is ShaderMaterial:
		var sh := (m as ShaderMaterial).shader
		nome = sh.resource_path if sh and sh.resource_path else "codice %d" % (sh.code.hash() if sh else 0)
		tipo = nome
	elif m is BaseMaterial3D:
		tipo = "std %d" % (m as BaseMaterial3D).get_shader_rid().get_id()
		nome = _descrivi(m as BaseMaterial3D)
	else:
		return
	var primitiva := (mesh as ArrayMesh).surface_get_primitive_type(i) if mesh is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES
	var k := "%s|%d|%s|%d" % [tipo, forma, pelle, primitiva]
	if not coppie.has(k):
		coppie[k] = {"shader": nome, "forma": _forma(forma), "pelle": pelle, "superfici": 0, "chi": [], "materiali": {}}
	var c: Dictionary = coppie[k]
	c.superfici += 1
	if (c.chi as Array).size() < 6:
		(c.chi as Array).append(String(s.get_path_to(g)) if s.is_ancestor_of(g) else String(g.get_path()))
	var mm := m.resource_path.get_file() if m.resource_path else m.resource_name
	if (c.materiali as Dictionary).size() < 8:
		(c.materiali as Dictionary)[mm] = int((c.materiali as Dictionary).get(mm, 0)) + 1


static func _forma(f: int) -> String:
	var out := PackedStringArray()
	for v: Array in [[Mesh.ARRAY_FORMAT_NORMAL, "n"], [Mesh.ARRAY_FORMAT_TANGENT, "t"], [Mesh.ARRAY_FORMAT_COLOR, "colore"], [Mesh.ARRAY_FORMAT_TEX_UV, "uv"],
			[Mesh.ARRAY_FORMAT_TEX_UV2, "uv2"], [Mesh.ARRAY_FORMAT_CUSTOM0, "c0"], [Mesh.ARRAY_FORMAT_CUSTOM1, "c1"], [Mesh.ARRAY_FORMAT_CUSTOM2, "c2"],
			[Mesh.ARRAY_FORMAT_CUSTOM3, "c3"], [Mesh.ARRAY_FORMAT_BONES, "ossa"], [Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES, "compressa"]]:
		if f & int(v[0]):
			out.append(v[1])
	return " ".join(out)


## Le cose che cambiano lo shader di un materiale di Godot, solo quelle diverse dal valore di serie.
static func _descrivi(m: BaseMaterial3D) -> String:
	var serie := StandardMaterial3D.new()
	var out := PackedStringArray()
	for p: Dictionary in m.get_property_list():
		if not (int(p.usage) & PROPERTY_USAGE_STORAGE):
			continue
		var n := String(p.name)
		var v: Variant = m.get(n)
		if p.type == TYPE_OBJECT and n.contains("texture") or n.ends_with("_texture"):
			if v != null:
				out.append(n.trim_suffix("_texture") + "*")
		elif p.type == TYPE_BOOL or (p.type == TYPE_INT and int(p.hint) == PROPERTY_HINT_ENUM):
			if v != serie.get(n):
				out.append("%s=%s" % [n, v])
	return "Standard: " + " ".join(out)
