extends Node
## Collaudo 0.5.0 (unione d7bad508): i disegni del bambino col cubo (DisegnoBambino: D1, D2, D3 nella sala, D4 nella
## sala dell'inseguimento, DF nel corridoio del fiume), senza schermo, sulle mesh vere (DM:). Per ognuno:
## - il foglio: 9 punti del retro, raggio verso il muro (le facce delle mesh vicine, non dei pezzi del disegno): quanto
##   sta staccato (o dentro);
## - i nastri: lo stesso dal retro di ogni nastro, ai due capi;
## - il pastello: i vertici più bassi (il 10 %), raggio in giù: quanto sta sopra il pavimento, se un vertice è dentro, se
##   sotto qualcuno non c'è pavimento entro 3 cm (un buco del grigliato);
## - le impronte: il pavimento sotto il centro di ogni decal, entro quanto proietta (3 cm sopra e sotto);
## - la Polaroid più vicina (per il pastello: non coprirla).
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/collaudo/disegni_misure.gd

const SALA := "res://scenes/sala_principale.tscn"
const INSEGUIMENTO := "res://scenes/sala/inseguimento/sala_inseguimento.tscn"
var difetti: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _difetto(s: String) -> void:
	difetti.append(s)
	print("DM: DIFETTO " + s)


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	get_tree().change_scene_to_file(SALA)
	await _frames(600)
	var sala := get_tree().current_scene
	var ris := sala.get_node_or_null(^"Risalita")
	if ris and ris.has_method(&"carica_subito"):
		ris.call(&"carica_subito")
		for i in 6000:
			await get_tree().process_frame
			if ris.find_child("StoriaDF", true, false):
				break
		await _frames(60)
	var radici: Array[Node] = [sala]
	if sala.find_child("StoriaD4", true, false) == null:
		var ins := (load(INSEGUIMENTO) as PackedScene).instantiate()
		get_tree().root.add_child(ins)
		await _frames(120)
		radici.append(ins)
		print("DM: la sala dell'inseguimento caricata da sola per D4")
	for r in radici:
		for d in r.find_children("Storia*", "DisegnoBambino", true, false):
			_misura(d as DisegnoBambino, r)
	print("DM: difetti %d" % difetti.size())
	for x in difetti:
		print("DM:   " + x)
	print("DM: finito")
	Game.esci(0)


## Le facce (nel mondo) delle mesh entro [param raggio] da [param c], tranne quelle sotto [param tranne].
func _facce(radice: Node, c: Vector3, raggio: float, tranne: Node) -> PackedVector3Array:
	var out := PackedVector3Array()
	for mi in radice.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree() or tranne.is_ancestor_of(m) or m == tranne:
			continue
		var box := m.global_transform * m.get_aabb()
		if not box.grow(raggio).has_point(c):
			continue
		var f := m.mesh.get_faces()
		var xf := m.global_transform
		for i in range(0, f.size(), 3):
			var a := xf * f[i]
			var b := xf * f[i + 1]
			var cc := xf * f[i + 2]
			# (il triangolo scartato solo se il suo AABB è lontano: i pavimenti grandi hanno i vertici lontani)
			var tb := AABB(a, Vector3.ZERO).expand(b).expand(cc)
			if not tb.grow(raggio).has_point(c):
				continue
			out.append(a)
			out.append(b)
			out.append(cc)
	for mmi in radice.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (mmi as MultiMeshInstance3D).multimesh
		if mm == null or mm.mesh == null or not (mmi as Node3D).is_visible_in_tree():
			continue
		var f := mm.mesh.get_faces()
		for j in mm.instance_count:
			var xf := (mmi as Node3D).global_transform * mm.get_instance_transform(j)
			if xf.origin.distance_to(c) > raggio + 2.0:
				continue
			for i in range(0, f.size(), 3):
				out.append(xf * f[i])
				out.append(xf * f[i + 1])
				out.append(xf * f[i + 2])
	return out


## La distanza lungo [param dir] dalla prima faccia (INF se nessuna entro [param lungo]), e se è colpita dal retro.
static func _raggio(facce: PackedVector3Array, da: Vector3, dir: Vector3, lungo: float) -> Array:
	var best := INF
	var retro := false
	for i in range(0, facce.size(), 3):
		var hit = Geometry3D.ray_intersects_triangle(da, dir, facce[i], facce[i + 1], facce[i + 2])
		if hit == null:
			continue
		var d := da.distance_to(hit)
		if d < best and d <= lungo:
			best = d
			retro = (facce[i + 1] - facce[i]).cross(facce[i + 2] - facce[i]).dot(dir) > 0.0
	return [best, retro]


func _misura(d: DisegnoBambino, radice: Node) -> void:
	var c := d.global_position
	var facce := _facce(radice, c, 2.5, d)
	var m := d.misura()
	var z := d.global_basis.z.normalized()
	var x := d.global_basis.x.normalized()
	var y := Vector3.UP
	print("DM: %s in %s, foglio %s, altezza %.2f, facce vicine %d" % [d.name, c.snappedf(0.001), m, d.altezza, facce.size() / 3])
	# il foglio: dal retro (z = 0) verso il muro (-z), partendo 1 cm davanti
	var stacchi: Array[String] = []
	var peggio := 0.0
	for fx in [-0.45, 0.0, 0.45]:
		for fy in [-0.45, 0.0, 0.45]:
			var q: Vector3 = c + x * (m.x * fx) + y * (m.y * fy)
			var r := _raggio(facce, q + z * 0.01, -z, 0.2)
			var gap: float = r[0] - 0.01 if r[0] < INF else INF
			stacchi.append("%+.1f" % (gap * 100.0) if gap < INF else "niente muro")
			if gap == INF or absf(gap) > absf(peggio):
				peggio = gap
	print("DM: %s foglio: distanza dal muro (cm) ai 9 punti %s" % [d.name, stacchi])
	if peggio == INF or peggio > 0.01 or peggio < -0.005:
		_difetto("%s: foglio staccato o dentro il muro (%s cm)" % [d.name, "niente muro" if peggio == INF else "%.1f" % (peggio * 100.0)])
	# i nastri: ai due capi (lungo x del nastro)
	for n in d.find_children("Nastro*", "MeshInstance3D", false, false):
		var nm := n as MeshInstance3D
		var capi: Array[String] = []
		for s in [-0.45, 0.45]:
			var q: Vector3 = nm.global_transform * Vector3(DisegnoBambino.NASTRO.x * s, 0, -DisegnoBambino.NASTRO.z * 0.5)
			var r := _raggio(facce, q + z * 0.01, -z, 0.2)
			var gap: float = r[0] - 0.01 if r[0] < INF else INF
			capi.append("%+.2f" % (gap * 100.0) if gap < INF else "niente")
			if gap == INF or gap > 0.003:
				_difetto("%s %s: nastro staccato (%s cm)" % [d.name, nm.name, "niente" if gap == INF else "%.2f" % (gap * 100.0)])
		print("DM: %s %s: retro ai capi dal muro (cm) %s (il foglio è spesso %.2f mm)" % [d.name, nm.name, capi, DisegnoBambino.SPESSORE * 1000.0])
	# il pastello
	var pa := d.get_node_or_null(^"Pastello") as Node3D
	if pa:
		var vs := PackedVector3Array()
		for mi in pa.find_children("*", "MeshInstance3D", true, false):
			var mm := mi as MeshInstance3D
			var f := mm.mesh.get_faces()
			for v in f:
				vs.append(mm.global_transform * v)
		var ys: Array[float] = []
		for v in vs:
			ys.append(v.y)
		ys.sort()
		var soglia := ys[int(ys.size() * 0.1)]
		var gaps: Array[float] = []
		var buchi := 0
		var dentro := 0
		var visti := {}
		for v in vs:
			if v.y > soglia:
				continue
			var k := v.snappedf(0.002)
			if visti.has(k):
				continue
			visti[k] = true
			var r := _raggio(facce, v + Vector3.UP * 0.05, Vector3.DOWN, 0.08)
			if r[0] == INF:
				buchi += 1
				continue
			var g: float = r[0] - 0.05
			gaps.append(g)
			if g < -0.002:
				dentro += 1
		gaps.sort()
		var pav := _raggio(facce, pa.global_position + Vector3.UP * 0.05, Vector3.DOWN, 0.5)
		var pol := _polaroid_vicina(radice, pa.global_position)
		print("DM: %s pastello in %s: vertici bassi %d; sopra il pavimento da %.1f a %.1f mm; dentro %d; senza pavimento entro 3 cm %d; pavimento sotto il centro a %.1f mm; dal muro %.3f m; Polaroid più vicina %s" % [d.name,
				pa.global_position.snappedf(0.001), visti.size(), (gaps[0] if not gaps.is_empty() else NAN) * 1000.0, (gaps[-1] if not gaps.is_empty() else NAN) * 1000.0,
				dentro, buchi, (pav[0] - 0.05) * 1000.0 if pav[0] < INF else INF, absf((pa.global_position - c).dot(z)), pol])
		if buchi > 0:
			_difetto("%s: sotto %d vertici bassi del pastello non c'è pavimento entro 3 cm (buco?)" % [d.name, buchi])
		if dentro > 0:
			_difetto("%s: %d vertici del pastello dentro il pavimento" % [d.name, dentro])
		if not gaps.is_empty() and gaps[0] > 0.005:
			_difetto("%s: il pastello non appoggia (il vertice più basso a %.1f mm)" % [d.name, gaps[0] * 1000.0])
	# le impronte
	var imp := d.find_children("Impronta*", "Decal", false, false)
	if not imp.is_empty():
		var fuori: Array[String] = []
		var dist: Array[String] = []
		for de in imp:
			var dc := de as Decal
			var r := _raggio(facce, dc.global_position + Vector3.UP * 0.1, Vector3.DOWN, 0.3)
			var g: float = r[0] - 0.1 if r[0] < INF else INF
			dist.append("%+.1f" % (g * 100.0) if g < INF else "niente")
			if g == INF or absf(g) > dc.size.y * 0.5:
				fuori.append(String(dc.name))
		print("DM: %s impronte %d: pavimento sotto il centro (cm, + sotto) %s" % [d.name, imp.size(), dist])
		if not fuori.is_empty():
			_difetto("%s: impronte senza pavimento entro quanto proiettano: %s" % [d.name, fuori])


func _polaroid_vicina(radice: Node, q: Vector3) -> String:
	var meglio := ""
	var dm := INF
	for n in radice.find_children("*Polaroid*", "Node3D", true, false):
		var nn := n as Node3D
		var dd := nn.global_position.distance_to(q)
		if dd < dm:
			dm = dd
			meglio = String(nn.name)
	return "%s a %.2f m" % [meglio, dm] if meglio != "" else "nessuna"
