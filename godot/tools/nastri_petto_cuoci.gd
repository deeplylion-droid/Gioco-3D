extends Node
## Cuoce i quattro nastri che coprono sempre il petto di lei (DECISIONI 38) in res://assets/models/medusa/nastri_petto.res: sono
## vertici veri dei suoi tentacoli grossi, piegati lungo una strada sul busto e legati alle ossa del busto (i pesi li prendono dal
## punto di pelle più vicino). Li monta NastriPetto (scripts/serpentone/nastri_petto.gd).
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tools/nastri_petto_cuoci.gd

const DOVE := "res://assets/models/medusa/scartati/nastri_petto.res"
## [tentacolo, mezza larghezza (m), spessore, strada (spazio fermo del modello)]
const NASTRI := [
	[5, 0.120, 0.28, [Vector3(-0.050, 2.450, -0.050), Vector3(-0.180, 2.780, -0.220), Vector3(-0.250, 3.080, -0.120), Vector3(-0.245, 3.160, 0.080), Vector3(-0.150, 3.180, 0.250), Vector3(0.000, 3.185, 0.280), Vector3(0.150, 3.180, 0.250), Vector3(0.245, 3.160, 0.080), Vector3(0.250, 3.080, -0.120), Vector3(0.100, 2.850, -0.280), Vector3(0.180, 2.450, -0.500)]],
	[2, 0.110, 0.28, [Vector3(0.050, 2.450, -0.050), Vector3(0.180, 2.780, -0.220), Vector3(0.250, 2.920, -0.120), Vector3(0.245, 3.000, 0.080), Vector3(0.150, 3.020, 0.235), Vector3(0.000, 3.025, 0.265), Vector3(-0.150, 3.020, 0.235), Vector3(-0.245, 3.000, 0.080), Vector3(-0.250, 2.920, -0.120), Vector3(-0.100, 2.850, -0.270), Vector3(-0.180, 2.450, -0.500)]],
	[3, 0.085, 0.30, [Vector3(0.05, 2.45, 0.0), Vector3(0.24, 2.76, 0.17), Vector3(0.14, 2.94, 0.275), Vector3(0.0, 3.09, 0.31), Vector3(-0.12, 3.26, 0.275),
		Vector3(-0.17, 3.40, 0.12), Vector3(-0.17, 3.44, -0.04), Vector3(-0.12, 3.25, -0.20), Vector3(0.0, 2.92, -0.27), Vector3(0.10, 2.60, -0.42), Vector3(0.20, 2.20, -0.65)]],
	[4, 0.085, 0.30, [Vector3(-0.05, 2.45, 0.0), Vector3(-0.24, 2.76, 0.17), Vector3(-0.14, 2.94, 0.295), Vector3(0.0, 3.09, 0.34), Vector3(0.12, 3.26, 0.295),
		Vector3(0.17, 3.40, 0.13), Vector3(0.17, 3.45, -0.04), Vector3(0.12, 3.25, -0.22), Vector3(0.0, 2.92, -0.30), Vector3(-0.10, 2.60, -0.45), Vector3(-0.20, 2.20, -0.67)]],
]


func _ready() -> void:
	var lei := MedusaAffacciata.new()
	lei.model = LeiOblo.MODELLO
	lei.material_map = LeiOblo.MATERIALI.duplicate()
	lei.animazioni_inseguimento = true
	add_child(lei)
	await get_tree().process_frame
	var sk := lei.find_child("Skeleton3D", true, false) as Skeleton3D
	var st := StrozzaTubo.new()
	sk.add_child(st)
	if not st._prepara():
		get_tree().quit(1)
		return
	var tent := lei.find_child("Medusa_Tentacoli", true, false) as MeshInstance3D
	var busto := lei.find_child("Medusa", true, false) as MeshInstance3D
	var a := tent.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var tri: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var q := w.size() / v.size()
	var osso := func(m: MeshInstance3D, k: int) -> int:
		var o := m.skin.get_bind_bone(k)
		return o if o >= 0 else sk.find_bone(m.skin.get_bind_name(k))
	# la pelle del busto (niente braccia, testa, campana) da cui si copiano i pesi
	var pb := busto.mesh.surface_get_arrays(0)
	var pv: PackedVector3Array = pb[Mesh.ARRAY_VERTEX]
	var pbo: PackedInt32Array = pb[Mesh.ARRAY_BONES]
	var pw: PackedFloat32Array = pb[Mesh.ARRAY_WEIGHTS]
	var pq := pw.size() / pv.size()
	var pelle: Array = []
	for i in pv.size():
		var ok := pv[i].y > 2.55 and pv[i].y < 3.5
		for j in pq:
			if pw[i * pq + j] > 0.02 and not st._nome[osso.call(busto, pbo[i * pq + j])] in ["colonna_1", "colonna_2", "petto", "collo", "campana", "radice"]:
				ok = false
		if ok:
			pelle.append(i)
	print("pelle del busto: ", pelle.size(), " vertici; formato dei pesi ", q, "/", pq, " formato ", tent.mesh.surface_get_format(0))
	var fuori: Array = []
	fuori.resize(Mesh.ARRAY_MAX)
	var nuovi: Array[PackedInt32Array] = []     # vertici di partenza per nastro
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var tan := PackedFloat32Array()
	var idx := PackedInt32Array()
	var da := PackedInt32Array()
	for n: Array in NASTRI:
		var ossa := PackedInt32Array()
		for c in st._catene:
			if c[0] == n[0]:
				ossa = c[1]
		var seg: Array[float] = []
		for k in ossa.size():
			seg.append(st._bind[ossa[k]].origin.distance_to(st._bind[ossa[k + 1]].origin) if k + 1 < ossa.size() else seg[-1])
		var curva := Curve3D.new()
		curva.bake_interval = 0.01
		var ps: Array = n[3]
		for k in ps.size():
			var t: Vector3 = (ps[mini(k + 1, ps.size() - 1)] - ps[maxi(k - 1, 0)]) / 6.0
			curva.add_point(ps[k], -t, t)
		var ra := st._bind[ossa[0]].origin
		var mappa := {}
		var par := {}
		for i in v.size():
			var u := 0.0
			var x := 0.0
			var z := 0.0
			var nx := Vector3.ZERO
			var tot := 0.0
			for j in q:
				var peso := w[i * q + j]
				var k := ossa.find(osso.call(tent, b[i * q + j])) if peso > 0.001 else -1
				if k < 0:
					continue
				var bi := st._bind[ossa[k]]
				var y0 := bi.basis.y.normalized()
				var rag := Vector3(ra.x, 0.0, ra.z).normalized()
				rag = (rag - y0 * rag.dot(y0)).normalized()
				var la := y0.cross(rag)
				var d := v[i] - bi.origin
				u += peso * (k + d.dot(y0) / seg[k])
				x += peso * d.dot(la)
				z += peso * d.dot(rag)
				nx += peso * Vector3(nn[i].dot(la), nn[i].dot(y0), nn[i].dot(rag))
				tot += peso
			if tot > 0.5:
				par[i] = [clampf(u / tot / ossa.size(), 0.0, 1.0), x / tot, z / tot, nx.normalized()]
		# il tentacolo a riposo è storto e più o meno largo: qui si raddrizza e prende la larghezza chiesta
		for i: int in par:
			var p: Array = par[i]
			var lim := [INF, -INF, INF, -INF]
			for h: int in par:
				if absf(par[h][0] - p[0]) < 0.03:
					lim = [minf(lim[0], par[h][1]), maxf(lim[1], par[h][1]), minf(lim[2], par[h][2]), maxf(lim[3], par[h][2])]
			var punta := 1.0 - smoothstep(0.85, 1.0, p[0]) * 0.8
			p.append((p[1] - (lim[0] + lim[1]) * 0.5) / maxf((lim[1] - lim[0]) * 0.5, 0.01) * float(n[1]) * punta)
			p.append((p[2] - (lim[2] + lim[3]) * 0.5) * float(n[2]))
		for i: int in par:
			var p: Array = par[i]
			var s: float = p[0] * curva.get_baked_length()
			var c := curva.sample_baked(s, true)
			var df := (curva.sample_baked(minf(s + 0.02, curva.get_baked_length()), true) - curva.sample_baked(maxf(s - 0.02, 0.0), true)).normalized()
			var su := c - Vector3(0.0, 3.12, 0.02)
			su.y *= smoothstep(3.30, 3.42, c.y)
			su = (su - df * su.dot(df)).normalized()
			var lato := df.cross(su)
			mappa[i] = pos.size()
			pos.append(c + lato * p[4] + su * p[5])
			var no: Vector3 = lato * (p[3] as Vector3).x + df * (p[3] as Vector3).y + su * (p[3] as Vector3).z / float(n[2])
			nor.append(no.normalized())
			tan.append_array([df.x, df.y, df.z, 1.0])
			da.append(i)
		for i in range(0, tri.size(), 3):
			if mappa.has(tri[i]) and mappa.has(tri[i + 1]) and mappa.has(tri[i + 2]):
				idx.append_array([mappa[tri[i]], mappa[tri[i + 1]], mappa[tri[i + 2]]])
		print("nastro ", n[0], ": ", mappa.size(), " vertici, strada ", snappedf(curva.get_baked_length(), 0.01), " m")
	# niente dentro la pelle davanti: se un vertice affonda lo si porta fuori di 6 mm
	var spinti := 0
	var bo := PackedInt32Array()
	var pe := PackedFloat32Array()
	for i in pos.size():
		var meglio := -1
		var m := INF
		for j: int in pelle:
			var d := pos[i].distance_squared_to(pv[j])
			if d < m:
				m = d
				meglio = j
		for j in q:
			bo.append(pbo[meglio * pq + j] if j < pq else 0)
			pe.append(pw[meglio * pq + j] if j < pq else 0.0)
		var pn: Vector3 = pb[Mesh.ARRAY_NORMAL][meglio]
		var alt := (pos[i] - pv[meglio]).dot(pn)
		if pos[i].y > 2.8 and alt < 0.006 and pos[i].distance_to(pv[meglio]) < 0.09:
			pos[i] += pn * (0.006 - alt)
			spinti += 1
	print("vertici riportati fuori dalla pelle: ", spinti, " di ", pos.size())
	# quanta pelle del petto resta scoperta: raggi dai vertici davanti (y 2,97-3,36) verso chi guarda, da nove direzioni
	var facce := PackedVector3Array()
	for k in idx:
		facce.append(pos[k])
	var forma := TriangleMesh.new()
	forma.create_from_faces(facce)
	var visti := 0
	var scoperti := {}
	for j: int in pelle:
		var pn: Vector3 = pb[Mesh.ARRAY_NORMAL][j]
		if pv[j].y < 2.97 or pv[j].y > 3.36 or pv[j].z < 0.05 or pn.z < 0.2 or absf(pv[j].x) > 0.2:
			continue
		for gy in [-35.0, 0.0, 35.0]:
			for gx in [-50.0, -20.0, 15.0]:
				var dir := Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(gx)).rotated(Vector3.UP, deg_to_rad(gy))
				if pn.dot(dir) < 0.15:
					continue
				visti += 1
				if forma.intersect_ray(pv[j] - pn * 0.002, dir).is_empty():
					scoperti[j] = scoperti.get(j, 0) + 1
	var tot := 0
	for j in scoperti:
		tot += scoperti[j]
	print("petto scoperto: ", tot, " raggi su ", visti, "; punti: ", scoperti.keys().map(func(j): return pv[j].snapped(Vector3.ONE * 0.01)).slice(0, 14))
	fuori[Mesh.ARRAY_VERTEX] = pos
	fuori[Mesh.ARRAY_NORMAL] = nor
	fuori[Mesh.ARRAY_TANGENT] = tan
	fuori[Mesh.ARRAY_INDEX] = idx
	fuori[Mesh.ARRAY_BONES] = bo
	fuori[Mesh.ARRAY_WEIGHTS] = pe
	for tipo in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
		if a[tipo] == null:
			continue
		var per: int = a[tipo].size() / v.size()
		var o: Variant = a[tipo].duplicate()
		o.resize(pos.size() * per)
		for i in da.size():
			for j in per:
				o[i * per + j] = a[tipo][da[i] * per + j]
		fuori[tipo] = o
	var mesh := ArrayMesh.new()
	var formato: int = tent.mesh.surface_get_format(0)
	var tieni := 0
	for c in 4:
		tieni |= formato & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS))
	tieni |= formato & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fuori, [], {}, tieni)
	mesh.resource_name = "nastri_petto"
	print("salvo: ", error_string(ResourceSaver.save(mesh, DOVE, ResourceSaver.FLAG_COMPRESS)), " ", mesh.get_aabb(), " ", FileAccess.get_file_as_bytes(DOVE).size() / 1024, " KB, ", idx.size() / 3, " triangoli")
	get_tree().quit()
