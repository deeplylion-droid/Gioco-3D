extends Node
## Su cosa appoggiano gli oggetti piccoli della storia nelle zone di ambienti-2 (D3 e D4 coi loro pastelli), e a che
## distanza: per ognuno, dal centro e dagli angoli del lato che appoggia, la distanza lungo la normale dalla prima faccia
## di un'altra mesh (il muro per i fogli, il pavimento per i pastelli). Senza schermo.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/collaudo/misura_appoggi_storia.gd

const VOCI := [
	["res://scenes/sala/torre/sala_torre.tscn", "StoriaD4"],
	["res://scenes/sala_principale.tscn", "StoriaD3"],
]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for v in VOCI:
		var s := (load(String(v[0])) as PackedScene).instantiate()
		add_child(s)
		for i in 30:
			await get_tree().process_frame
		var d := s.find_child(String(v[1]), true, false) as Node3D
		if d == null:
			print("%s: non trovato in %s" % [v[1], v[0]])
		else:
			var foglio: MeshInstance3D = null
			for c in d.find_children("*", "MeshInstance3D", true, false):
				if foglio == null and not d.get_path_to(c).get_concatenated_names().contains("Pastello") and not String(c.name).begins_with("Nastro"):
					foglio = c
			# il foglio: il retro verso il muro (-Z del disegno)
			if foglio:
				_misura(s, d, String(v[1]) + " foglio", foglio, -d.global_basis.z.normalized())
			var pa := d.find_child("Pastello", true, false) as Node3D
			if pa:
				var mp := pa.find_children("*", "MeshInstance3D", true, false)
				if not mp.is_empty():
					_misura(s, d, String(v[1]) + " pastello", mp[0], Vector3.DOWN)
		remove_child(s)
		s.free()
		await get_tree().process_frame
	get_tree().quit()


## Dal centro e dai quattro angoli della faccia di [param m] che guarda verso [param verso], la distanza lungo
## [param verso] dalla prima faccia di un'altra mesh della scena (fuori da [param escludi]).
func _misura(s: Node, escludi: Node3D, nome: String, m: MeshInstance3D, verso: Vector3) -> void:
	var ab := m.global_transform * m.get_aabb()
	var c := ab.get_center()
	var e := ab.size * 0.5
	# i punti del lato che appoggia (sull'AABB, il lato verso [verso])
	var asse := 0
	for k in 3:
		if absf(verso[k]) > absf(verso[asse]):
			asse = k
	var punti: Array[Vector3] = []
	var base := c
	base[asse] += e[asse] * signf(verso[asse])
	punti.append(base)
	var a1 := (asse + 1) % 3
	var a2 := (asse + 2) % 3
	for s1 in [-0.8, 0.8]:
		for s2 in [-0.8, 0.8]:
			var q := base
			q[a1] += e[a1] * s1
			q[a2] += e[a2] * s2
			punti.append(q)
	var tri: Array = []
	var box := ab.grow(0.3)
	var chi: Array = []
	for mi in s.find_children("*", "MeshInstance3D", true, false):
		var o := mi as MeshInstance3D
		if o.mesh == null or not o.is_visible_in_tree() or escludi.is_ancestor_of(o):
			continue
		if not (o.global_transform * o.get_aabb()).intersects(box):
			continue
		var f := o.mesh.get_faces()
		var tr := o.global_transform
		for k in range(0, f.size(), 3):
			var a := tr * f[k]
			var b := tr * f[k + 1]
			var cc := tr * f[k + 2]
			var tb := AABB(a, Vector3.ZERO).expand(b).expand(cc)
			if tb.intersects(box):
				tri.append([a, b, cc, s.get_path_to(o)])
	var righe: Array = []
	var su := {}
	for p in punti:
		var best := INF
		var dove := ""
		for t in tri:
			var q: Variant = Geometry3D.ray_intersects_triangle(p - verso * 0.02, verso, t[0], t[1], t[2])
			if q != null:
				var dist := ((q as Vector3) - p).dot(verso)
				if dist < best:
					best = dist
					dove = String(t[3])
		righe.append("%.1f" % (best * 100.0) if best < INF else "vuoto")
		if dove != "":
			su[dove] = true
	print("%s: distanza dall'appoggio al centro e ai 4 angoli (cm): %s; appoggia su %s" % [nome, ", ".join(righe), su.keys()])
