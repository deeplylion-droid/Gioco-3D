class_name MaterialiUsati
## Tutti i materiali che un nodo e i suoi discendenti possono disegnare, uno per shader (la chiave di RisorseNodi):
## mesh, particelle (anche la loro simulazione), MultiMesh, nebbia, cielo, elementi 2D. Serve al riscaldamento e al
## controllo che non manchi niente (tests/squadre/tecnica/test_mai_uno_scatto.gd).


## chiave dello shader -> un materiale che lo usa.
static func di(radice: Node) -> Dictionary:
	var out := {}
	aggiungi(radice, out)
	return out


static func aggiungi(radice: Node, out: Dictionary, dove := {}) -> void:
	var nodi: Array[Node] = [radice]
	nodi.append_array(radice.find_children("*", "", true, false))
	for n in nodi:
		for m in _del_nodo(n):
			_metti(m, out, dove, n)


static func _metti(m: Material, out: Dictionary, dove: Dictionary, n: Node) -> void:
	while m:
		var k := chiave(m)
		if k != "" and not out.has(k):
			out[k] = m
			dove[k] = n
		m = m.next_pass


## Come RisorseNodi.chiave_shader, più i materiali che non sono di una superficie.
static func chiave(m: Material) -> String:
	if m is ParticleProcessMaterial or m is FogMaterial or m is CanvasItemMaterial:
		return ""   # (li compila il motore all'avvio, o sono varianti senza un nome: non si possono confrontare)
	return RisorseNodi.chiave_shader(m)


static func _del_nodo(n: Node) -> Array[Material]:
	var out: Array[Material] = []
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		out.append(g.material_override)
		out.append(g.material_overlay)
		if g is MeshInstance3D and (g as MeshInstance3D).mesh:
			for i in (g as MeshInstance3D).mesh.get_surface_count():
				out.append((g as MeshInstance3D).get_active_material(i))
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			_della_mesh((g as MultiMeshInstance3D).multimesh.mesh, out)
		elif g is GPUParticles3D:
			out.append((g as GPUParticles3D).process_material)
			for i in (g as GPUParticles3D).draw_passes:
				_della_mesh((g as GPUParticles3D).get_draw_pass_mesh(i), out)
		elif g is CPUParticles3D:
			_della_mesh((g as CPUParticles3D).mesh, out)
	elif n is FogVolume:
		out.append((n as FogVolume).material)
	elif n is CanvasItem:
		out.append((n as CanvasItem).material)
	elif n is WorldEnvironment and (n as WorldEnvironment).environment:
		var c := (n as WorldEnvironment).environment.sky
		if c:
			out.append(c.sky_material)
	var veri: Array[Material] = []
	veri.assign(out.filter(func(m): return m != null))
	return veri


static func _della_mesh(mesh: Mesh, out: Array[Material]) -> void:
	if mesh:
		for i in mesh.get_surface_count():
			out.append(mesh.surface_get_material(i))
