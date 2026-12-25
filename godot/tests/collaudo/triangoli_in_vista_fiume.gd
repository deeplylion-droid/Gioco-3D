extends Node
## Quanti triangoli ha davanti il giocatore lungo tutto il giro del fiume: ogni PASSO metri, avanti, a sinistra e a destra, somma le
## mesh accese che toccano il campo della camera (coi livelli di dettaglio, senza occlusione né ombre; PIENO=1: senza livelli). Stampa i punti più
## pesanti e, per il peggiore, chi pesa. Il tetto deciso dal coordinatore è 1,5 milioni.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/triangoli_in_vista_fiume.gd

const PASSO := 5.0
const TETTO := 1500000
var _tri := {}


func _ready() -> void:
	_run.call_deferred()


## I triangoli di una mesh vista da [param dist] m, col livello di dettaglio che sceglie il motore: il più leggero che sbaglia meno di
## un pixel a 1080 righe (mesh_lod_threshold 1). Con PIENO=1 conta sempre il livello pieno.
func _triangoli(m: Mesh, dist: float) -> int:
	if m == null:
		return 0
	if not _tri.has(m):
		var liv := []
		for i in m.get_surface_count():
			var a := m.surface_get_arrays(i)
			var idx: Variant = a[Mesh.ARRAY_INDEX]
			var pieno: int = (idx as PackedInt32Array).size() if idx != null and idx.size() > 0 else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var l := [[0.0, pieno / 3]]
			var d := RenderingServer.mesh_get_surface(m.get_rid(), i)
			for q: Dictionary in d.get("lods", []):
				l.append([float(q["edge_length"]), (q["index_data"] as PackedByteArray).size() / (2 if int(d["vertex_count"]) <= 65536 else 4) / 3])
			liv.append(l)
		_tri[m] = liv
	var n := 0
	var pixel := 540.0 / tan(deg_to_rad(40.0)) / maxf(dist, 0.1)
	for l: Array in _tri[m]:
		var scelto: int = l[0][1]
		if not OS.has_environment("PIENO"):
			for q: Array in l:
				if q[0] * pixel <= 1.0:
					scelto = mini(scelto, q[1])
		n += scelto
	return n


func _run() -> void:
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	get_tree().change_scene_to_file("res://tests/scene/fiume_gioco_prova.tscn")
	for i in 90:
		await get_tree().process_frame
	var casa := get_tree().current_scene.get_node(^"Fiume") as Node3D
	var fl: FiumeLento = casa.get(&"fiume")
	var p := GameState.player
	fl.squalo_attivo = false
	fl.sali(p)
	fl.set_physics_process(false)
	var cam := Camera3D.new()
	cam.fov = 80.0
	cam.far = 200.0
	add_child(cam)
	var righe := []
	for nome: String in ["Imbarco", "Giusto1", "Giusto2", "Uscita", "Sbagliato1", "Sbagliato2", "Sbagliato3"]:
		var t := fl.get_node(nome) as TrattoFiume
		var s := 0.0
		while s < t.lunghezza():
			fl.tratto = t
			fl.s = s
			fl._porta_giocatore()
			casa.get(&"giostra").call(&"_aggiorna_settori")
			await get_tree().process_frame
			var d := t.direzione(s)
			for giro: float in [0.0, 70.0, -70.0]:
				cam.look_at_from_position(t.punto(s) + Vector3.UP * 0.85, t.punto(s) + Vector3.UP * 0.85 + d.rotated(Vector3.UP, deg_to_rad(giro)))
				var c := _conta(casa, cam)
				righe.append([c[0], "%s %d m, %+d gradi" % [nome, int(s), int(giro)], c[1]])
			s += PASSO
	righe.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in mini(10, righe.size()):
		print("  VISTA %.2f M  %s" % [righe[i][0] / 1e6, righe[i][1]])
	print("  VISTA sopra il tetto: %d su %d, mediana %.2f M" % [righe.filter(func(r: Array) -> bool: return r[0] > TETTO).size(), righe.size(), righe[righe.size() / 2][0] / 1e6])
	# chi pesa nella vista peggiore, per famiglia (roccia_parete12 -> roccia_parete)
	var senza := RegEx.create_from_string("[0-9]+$")
	var famiglie := {}
	for c: Array in righe[0][2]:
		var nome := senza.sub(String(c[1]).get_slice("/", 0), "")
		if nome in ["FiumeLento", "Giostra", "Galleria"]:
			nome = String(c[1]).get_slice("/", 0) + "/" + String(c[1]).get_slice("/", 1)
		famiglie[nome] = [int(famiglie.get(nome, [0, 0])[0]) + int(c[0]), int(famiglie.get(nome, [0, 0])[1]) + 1]
	var chi := famiglie.keys()
	chi.sort_custom(func(x: String, y: String) -> bool: return famiglie[x][0] > famiglie[y][0])
	for i in mini(16, chi.size()):
		print("    PESA %.3f M  %s (%d)" % [famiglie[chi[i]][0] / 1e6, chi[i], famiglie[chi[i]][1]])
	get_tree().quit()


func _conta(casa: Node3D, cam: Camera3D) -> Array:
	# (i piani fatti a mano, coi versi in fuori: senza schermo get_frustum non segue la camera)
	var o := cam.global_position
	var bb := cam.global_basis
	var mv := deg_to_rad(cam.fov * 0.5)
	var mo := atan(tan(mv) * 16.0 / 9.0)
	var piani: Array[Plane] = []
	for q: Array in [[bb.x, mo], [-bb.x, mo], [bb.y, mv], [-bb.y, mv]]:
		var nn: Vector3 = ((q[0] as Vector3) * cos(q[1]) + bb.z * sin(q[1])).normalized()
		piani.append(Plane(nn, o))
	var tot := 0
	var chi := []
	for g: GeometryInstance3D in casa.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		var b := g.global_transform * g.get_aabb()
		if g.visibility_range_end > 0.0 and b.get_center().distance_to(cam.global_position) > g.visibility_range_end + g.visibility_range_end_margin:
			continue
		var fuori := false
		for pl: Plane in piani:
			# (il vertice della scatola più dentro rispetto al piano, che guarda in fuori)
			var v := Vector3(b.position.x if pl.normal.x > 0 else b.end.x, b.position.y if pl.normal.y > 0 else b.end.y, b.position.z if pl.normal.z > 0 else b.end.z)
			if pl.is_point_over(v):
				fuori = true
				break
		if fuori:
			continue
		var n := 0
		var dist := cam.global_position.distance_to(cam.global_position.clamp(b.position, b.end)) / maxf(g.global_basis.get_scale().x, 0.01) / maxf(g.lod_bias, 0.01)
		if g is MeshInstance3D:
			n = _triangoli((g as MeshInstance3D).mesh, dist)
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			var mm := (g as MultiMeshInstance3D).multimesh
			n = _triangoli(mm.mesh, dist) * (mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count)
		tot += n
		chi.append([n, String(casa.get_path_to(g))])
	return [tot, chi]
