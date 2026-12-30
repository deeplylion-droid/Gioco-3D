extends Node
## Cuoce gli occlusori di una zona: i rettangoli pieni di muri, pavimenti e soffitti dietro cui il motore non disegna niente
## (scripts/rendering/occlusori.gd). Li ricava dai modelli veri, così non possono nascondere quello che si vede:
## - prende i triangoli delle superfici opache e ferme della zona (niente porte, grate, vetri, cose che si muovono) e li mette
##   insieme per piano;
## - su ogni piano fa una griglia di 10 cm: una cella è piena se lo sono tutti e nove i suoi punti, e se dietro c'è anche una
##   collisione ferma (dove si passa non c'è);
## - toglie una cornice di 20 cm attorno a ogni buco, perché gli oggetti che spuntano dallo stipite di una porta si disegnino;
## - della parte piena tiene i rettangoli più grandi, 2 cm dentro il muro.
## Uso: prova.sh <squadra> <nome> 240 cuoci_occlusori.gd <zona> [cartella]   (le zone: vedi ZONE)
## Scrive res://scenes/occlusori/<zona>.res (o in [cartella], con l'elenco dei rettangoli). Va rifatto se cambia l'architettura; una zona che apre un vano nuovo in un muro
## vecchio chiama Occlusori.apri (la prova test_occlusori.gd si accorge se qualcuno se ne dimentica).

const PASSO := 0.1
const CORNICE := 2          # celle
const AREA := 1.2           # m²
const LATO := 0.5           # m
const DENTRO := 0.02
const OPACHI := ["parete.gdshader", "piastrelle.gdshader", "wet_surface.gdshader"]
const MOBILI := ["porta", "anta", "serranda", "portone", "cancell", "guscio", "portello", "sportell", "paratia", "grata", "grigli", "vetr", "oblo", "acqua",
	"tornello", "saracinesca", "telo", "tenda", "maniglia", "chiavistello", "botola", "coperchio", "lamelle", "insegna", "ringhiera", "scala", "gradin"]

## zona -> [scena, dove si cercano le mesh (percorsi dalla radice)]
const ZONE := {
	"interni": ["res://scenes/interni/interni.tscn", ["Ambienti"]],
	"tecnici": ["res://scenes/tecnici/tecnici.tscn", ["Ambienti"]],
	"sala": ["res://scenes/sala_principale.tscn", ["Sala"]],
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var zona := a[1]
	var cartella := a[2] if a.size() > 2 else "res://scenes/occlusori"
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"precarica_torre_spento", true)
	var q: Array = ZONE[zona]
	var livello := (load(q[0]) as PackedScene).instantiate() as Node3D
	get_tree().root.add_child(livello)
	get_tree().current_scene = livello
	for i in 40:
		await get_tree().process_frame
	await get_tree().physics_frame
	var radici: Array[Node] = []
	for p: String in q[1]:
		radici.append(livello.get_node(NodePath(p)))
	var r := rettangoli(radici, livello)
	var occ := ArrayOccluder3D.new()
	var v := PackedVector3Array()
	var ind := PackedInt32Array()
	for t: Array in r:
		var b := v.size()
		v.append_array(PackedVector3Array(t[0]))
		ind.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))
	occ.set_arrays(v, ind)
	DirAccess.make_dir_recursive_absolute(cartella)
	var err := ResourceSaver.save(occ, cartella.path_join("%s.res" % zona))
	if a.size() > 2:
		var f := FileAccess.open(cartella.path_join("%s.json" % zona), FileAccess.WRITE)
		f.store_string(JSON.stringify(r.map(func(t: Array) -> Array: return [t[2], t[1], (t[0] as Array).map(func(p: Vector3) -> Array: return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)])])))
		f.close()
	print("OCCLUSORI %s: %d rettangoli, salvato %d" % [zona, r.size(), err])
	get_tree().quit()


## I rettangoli pieni sotto [param radici], nelle coordinate di [param zona]: [[quattro angoli], area, nome del piano].
static func rettangoli(radici: Array[Node], zona: Node3D) -> Array:
	var piani := {}
	for radice in radici:
		for mi: MeshInstance3D in radice.find_children("*", "MeshInstance3D", true, false):
			if ferma_e_opaca(mi, radice):
				_triangoli(mi, piani)
	var spazio := zona.get_world_3d().direct_space_state
	var fuori := []
	var inv := zona.global_transform.affine_inverse()
	for k: String in piani:
		for t: Array in _piano(k, piani[k], spazio):
			var a: Array = t[0]
			fuori.append([a.map(func(x: Vector3) -> Vector3: return inv * x), t[1], k])
	fuori.sort_custom(func(x: Array, y: Array) -> bool: return x[1] > y[1])
	return fuori


static func ferma_e_opaca(mi: MeshInstance3D, radice: Node) -> bool:
	if mi.mesh == null or not mi.is_visible_in_tree():
		return false
	var n: Node = mi
	while n and n != radice:
		var nome := String(n.name).to_lower()
		for m: String in MOBILI:
			if nome.contains(m):
				return false
		if n is AnimatableBody3D or n is RigidBody3D or n is CharacterBody3D or n is Skeleton3D:
			return false
		n = n.get_parent()
	return true


static func _opaca(m: Material) -> bool:
	if m is BaseMaterial3D:
		var b := m as BaseMaterial3D
		return b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not b.no_depth_test and b.cull_mode != BaseMaterial3D.CULL_FRONT and not b.grow
	if m is ShaderMaterial and (m as ShaderMaterial).shader:
		return (m as ShaderMaterial).shader.resource_path.get_file() in OPACHI
	return false


## I triangoli dritti (sugli assi del mondo) di [param mi], per piano: "asse|verso|quota in cm" -> [[a, b, c] in 2D, ...]
static func _triangoli(mi: MeshInstance3D, piani: Dictionary) -> void:
	var xf := mi.global_transform
	for s in mi.mesh.get_surface_count():
		if not _opaca(mi.get_active_material(s)) or mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var a := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for k in range(0, ix.size(), 3):
			var p := v[ix[k]]
			var q := v[ix[k + 1]]
			var r := v[ix[k + 2]]
			var n := (r - p).cross(q - p)
			var l := n.length()
			if l < 0.002:
				continue
			n /= l
			var asse := n.abs().max_axis_index()
			if absf(n[asse]) < 0.9995:
				continue
			var quota := (p[asse] + q[asse] + r[asse]) / 3.0
			var c := "%d|%d|%d" % [asse, int(signf(n[asse])), roundi(quota * 50.0)]
			if not piani.has(c):
				piani[c] = []
			var u := (asse + 1) % 3
			var w := (asse + 2) % 3
			(piani[c] as Array).append([Vector2(p[u], p[w]), Vector2(q[u], q[w]), Vector2(r[u], r[w]), quota])


## La griglia di un piano: le celle piene, con la cornice tolta, in rettangoli.
static func _piano(chiave: String, tri: Array, spazio: PhysicsDirectSpaceState3D) -> Array:
	var asse := int(chiave.get_slice("|", 0))
	var verso := float(chiave.get_slice("|", 1))
	var quota: float = tri[0][3]
	var lo := Vector2(INF, INF)
	var hi := -lo
	var area := 0.0
	for t: Array in tri:
		for i in 3:
			lo = lo.min(t[i])
			hi = hi.max(t[i])
		area += absf((t[1] - t[0]).cross(t[2] - t[0])) * 0.5
	if area < AREA:
		return []
	# tre punti per lato di ogni cella: si riempiono i punti, poi le celle
	var fine := PASSO / 2.0
	lo = (lo / PASSO).floor() * PASSO
	var nx := int(ceil((hi.x - lo.x) / PASSO)) + 1
	var ny := int(ceil((hi.y - lo.y) / PASSO)) + 1
	var px := nx * 2 + 1
	var py := ny * 2 + 1
	var punti := PackedByteArray()
	punti.resize(px * py)
	for t: Array in tri:
		var a: Vector2 = t[0]
		var b: Vector2 = t[1]
		var c: Vector2 = t[2]
		var m := ((a.min(b).min(c) - lo) / fine).floor()
		var n := ((a.max(b).max(c) - lo) / fine).ceil()
		var d := (b - a).cross(c - a)
		if absf(d) < 1e-9:
			continue
		for y in range(maxi(int(m.y), 0), mini(int(n.y), py - 1) + 1):
			for x in range(maxi(int(m.x), 0), mini(int(n.x), px - 1) + 1):
				var p := lo + Vector2(x, y) * fine - a
				var u := p.cross(c - a) / d
				var w := (b - a).cross(p) / d
				if u >= -1e-4 and w >= -1e-4 and u + w <= 1.0001:
					punti[y * px + x] = 1
	var piena := PackedByteArray()
	piena.resize(nx * ny)
	var ua := (asse + 1) % 3
	var wa := (asse + 2) % 3
	var normale := Vector3.ZERO
	normale[asse] = verso
	for y in ny:
		for x in nx:
			var si := true
			for j in 3:
				for i in 3:
					si = si and punti[(y * 2 + j) * px + x * 2 + i] == 1
			if si:
				# dove si passa non c'è una collisione ferma: niente occlusore
				var c := Vector3.ZERO
				c[asse] = quota
				c[ua] = lo.x + (x + 0.5) * PASSO
				c[wa] = lo.y + (y + 0.5) * PASSO
				var r := PhysicsRayQueryParameters3D.create(c + normale * 0.25, c - normale * 0.35, 1)
				r.hit_back_faces = true
				r.hit_from_inside = true
				var h := spazio.intersect_ray(r)
				si = not h.is_empty() and h["collider"] is StaticBody3D and not h["collider"] is AnimatableBody3D
			piena[y * nx + x] = int(si)
	# via la cornice attorno ai buchi e ai bordi
	for giro in CORNICE:
		var prima := piena.duplicate()
		for y in ny:
			for x in nx:
				if prima[y * nx + x] == 1 and (x == 0 or y == 0 or x == nx - 1 or y == ny - 1 or prima[y * nx + x - 1] == 0 or prima[y * nx + x + 1] == 0
						or prima[(y - 1) * nx + x] == 0 or prima[(y + 1) * nx + x] == 0):
					piena[y * nx + x] = 0
	var out := []
	while true:
		var m := _massimo(piena, nx, ny)
		if m.w * m.z * PASSO * PASSO < AREA:
			break
		for y in range(m.y, m.y + m.w):
			for x in range(m.x, m.x + m.z):
				piena[y * nx + x] = 0
		if minf(m.z, m.w) * PASSO < LATO:
			continue
		var angoli := []
		for e: Vector2 in [Vector2(0, 0), Vector2(m.z, 0), Vector2(m.z, m.w), Vector2(0, m.w)]:
			var c := Vector3.ZERO
			c[asse] = quota - verso * DENTRO
			c[ua] = lo.x + (m.x + e.x) * PASSO
			c[wa] = lo.y + (m.y + e.y) * PASSO
			angoli.append(c)
		out.append([angoli, m.z * m.w * PASSO * PASSO])
		if out.size() >= 60:
			break
	return out


## Il rettangolo pieno più grande della griglia: (x, y, larghezza, altezza).
static func _massimo(g: PackedByteArray, nx: int, ny: int) -> Vector4i:
	var alto := PackedInt32Array()
	alto.resize(nx + 1)
	var meglio := Vector4i.ZERO
	var area := 0
	for y in ny:
		for x in nx:
			alto[x] = alto[x] + 1 if g[y * nx + x] == 1 else 0
		var pila := PackedInt32Array()
		var x := 0
		while x <= nx:
			var h := alto[x] if x < nx else 0
			if pila.is_empty() or alto[pila[-1]] <= h:
				if x < nx:
					pila.append(x)
				x += 1
				if x > nx:
					break
				continue
			var i := pila[-1]
			pila.remove_at(pila.size() - 1)
			var l := (x - pila[-1] - 1) if not pila.is_empty() else x
			if alto[i] * l > area:
				area = alto[i] * l
				meglio = Vector4i(x - l, y - alto[i] + 1, l, alto[i])
	return meglio
