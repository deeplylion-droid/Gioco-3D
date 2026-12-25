class_name FormeTenute
extends RefCounted
## Le forme di collisione costruite dalle mesh (create_trimesh_shape), tenute per tutta la partita: a ogni ripartenza la
## sala si ricarica, ma le sue mesh sono le stesse risorse (il PackedScene resta in cache) e la forma esce uguale. Rifarla
## costava 0,6 s per la struttura dell'area bimbi e 0,1 s per ogni statua della mascotte (ritocco "ripartenze"
## dell'utente del 4 novembre: niente lavoro che serve solo la prima volta). Una mesh nuova ha la sua forma nuova.

static var _forme := {}


## La forma a triangoli di [param mesh] (la stessa per la stessa mesh: non va cambiata da chi la usa). [param doppia]: ferma anche
## da dietro (bordi e testate sottili). La si chiede subito così: accesa dopo, il motore rifaceva la forma da capo (0,35 s).
static func trimesh(mesh: Mesh, doppia := false) -> ConcavePolygonShape3D:
	if mesh == null:
		return null
	var f: ConcavePolygonShape3D = _forme.get(mesh)
	if f == null:
		f = fai(mesh.get_faces(), doppia)
		_forme[mesh] = f
	elif doppia and not f.backface_collision:
		f.backface_collision = true
	return f


const LEGGERE := "res://assets/forme_sala/"
## Quanti triangoli al massimo in una forma: una grande si divide, e la fisica la ordina un pezzo alla volta.
const PEZZO := 16000


## La collisione di [param mesh] già pronta e semplificata (tools/genera_forme_sala.gd), se c'è ed è di questa mesh; se no quella intera.
static func leggera(nome: String, mesh: Mesh, doppia := false) -> ConcavePolygonShape3D:
	if mesh == null:
		return null
	if not _forme.has(mesh):
		var file := LEGGERE + nome + ".res"
		if ResourceLoader.exists(file):
			var f := load(file) as ConcavePolygonShape3D
			if f and int(f.get_meta(&"triangoli_mesh", 0)) == _triangoli(mesh):
				_forme[mesh] = f
			else:
				push_warning("FormeTenute: %s non è più della sua mesh, uso quella intera (tools/genera_forme_sala.gd)" % file)
	return trimesh(mesh, doppia)


static func _triangoli(mesh: Mesh) -> int:
	var n := 0
	for s in mesh.get_surface_count():
		if mesh is ArrayMesh:
			var i := (mesh as ArrayMesh).surface_get_array_index_len(s)
			n += (i if i > 0 else (mesh as ArrayMesh).surface_get_array_len(s)) / 3
	return n


## La stessa forma divisa in pezzi di al più [constant PEZZO] triangoli, vicini fra loro (tenuti anche loro).
static func pezzi(forma: ConcavePolygonShape3D) -> Array[ConcavePolygonShape3D]:
	if not _pezzi.has(forma):
		var out: Array[ConcavePolygonShape3D] = []
		for f in dividi(forma.get_faces(), PEZZO):
			out.append(fai(f, forma.backface_collision))
		_pezzi[forma] = out
	return _pezzi[forma]


static var _pezzi := {}


## [param facce] in gruppi di al più [param quanti] triangoli, tagliati a fette lungo il lato lungo (un triangolo sta in un gruppo solo).
static func dividi(facce: PackedVector3Array, quanti: int) -> Array[PackedVector3Array]:
	var n := facce.size() / 3
	if n <= quanti:
		return [facce]
	var b := AABB(facce[0], Vector3.ZERO)
	for v in facce:
		b = b.expand(v)
	var asse := b.get_longest_axis_index()
	var chiavi: Array[Vector2] = []
	chiavi.resize(n)
	for i in n:
		chiavi[i] = Vector2(facce[i * 3][asse] + facce[i * 3 + 1][asse] + facce[i * 3 + 2][asse], i)
	chiavi.sort()
	var parti := ceili(n / float(quanti))
	var out: Array[PackedVector3Array] = []
	for p in parti:
		var f := PackedVector3Array()
		for k in range(n * p / parti, n * (p + 1) / parti):
			var i := int(chiavi[k].y) * 3
			f.append(facce[i])
			f.append(facce[i + 1])
			f.append(facce[i + 2])
		out.append(f)
	return out


## La forma dalle facce, senza toccare la mesh: si può fare in un thread ([method tieni] la mette da parte).
static func fai(facce: PackedVector3Array, doppia := false) -> ConcavePolygonShape3D:
	var f := ConcavePolygonShape3D.new()
	f.backface_collision = doppia
	f.set_faces(facce)
	return f


static func tieni(mesh: Mesh, forma: ConcavePolygonShape3D) -> void:
	if not _forme.has(mesh):
		_forme[mesh] = forma


static func pronta(mesh: Mesh) -> bool:
	return _forme.has(mesh)
