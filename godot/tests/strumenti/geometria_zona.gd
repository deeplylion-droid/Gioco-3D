extends Node
## Strumento (non è un test della CI): apre una zona del gioco come il controllo di posizionamento
## (tests/controllo_posizionamento.gd: le stanze della Risalita caricate subito, 20 fotogrammi di fisica) e scrive
## tutta la sua geometria in coordinate di mondo, per guardare nel gioco montato i pezzi staccati trovati nei modelli
## (tools/blender/controllo_isole.py, poi tools/ci/isole_nel_gioco.py):
##   <uscita>.bin   triangoli, float32 x 9 ciascuno (tre vertici);
##   <uscita>.json  per ogni nodo il suo intervallo di triangoli (mesh visibili, forme di collisione, CSG, multimesh),
##                  le istanze dei modelli glTF/GLB (file e trasformazione di mondo), i checkpoint e i loro punti di
##                  ripartenza (per la distanza dalla strada del giocatore).
## Uso (sotto il lock): godot --headless --path godot --script res://tests/run.gd -- \
##     res://tests/strumenti/geometria_zona.gd res://scenes/sala_principale.tscn /percorso/uscita

## I kit di pezzi che il gioco copia nodo per nodo (duplicate, non istanze della scena): le loro mesh si riconoscono
## dalla risorsa Mesh, e l'istanza è la trasformazione che porta il file del kit nel mondo.
const KIT := ["res://assets/ambiente/dettagli/gltf/detriti.gltf", "res://assets/ambiente/dettagli/gltf/lampade.gltf",
	"res://assets/ambiente/dettagli/gltf/elettrico.gltf", "res://assets/ambiente/dettagli/gltf/cavi.gltf",
	"res://assets/ambiente/dettagli/gltf/tubi.gltf", "res://assets/ambiente/dettagli/gltf/cartelli.gltf",
	"res://assets/ambiente/dettagli/gltf/catene_corde.gltf", "res://assets/ambiente/dettagli/gltf/organico.gltf"]

var _tri := PackedFloat32Array()
var _nodi: Array = []


func _ready() -> void:
	_run.call_deferred()


func _aggiungi(nodo: Node, tipo: String, facce: PackedVector3Array, xf: Transform3D) -> void:
	if facce.is_empty():
		return
	var da := _tri.size() / 9
	var base := _tri.size()
	_tri.resize(base + facce.size() * 3)
	for i in facce.size():
		var v := xf * facce[i]
		_tri[base + i * 3] = v.x
		_tri[base + i * 3 + 1] = v.y
		_tri[base + i * 3 + 2] = v.z
	_nodi.append({"nodo": str(nodo.get_path()), "tipo": tipo, "da": da, "a": _tri.size() / 9})


static func _xf(t: Transform3D) -> Array:
	var b := t.basis
	return [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z, t.origin.x, t.origin.y, t.origin.z]


func _run() -> void:
	seed(20261022)
	Engine.set_meta(&"risalita_subito", true)
	var a := OS.get_cmdline_user_args()
	var scena: String = a[1]
	var uscita: String = a[2]
	var radice := (load(scena) as PackedScene).instantiate()
	get_tree().root.add_child(radice)
	for i in 20:
		await get_tree().physics_frame
	# (il tunnel e le parti a pezzi: si aspetta che non cambi più il numero di mesh, al più 60 s)
	var prima := -1
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		var n := radice.find_children("*", "MeshInstance3D", true, false).size()
		if n == prima:
			break
		prima = n
		for i in 30:
			await get_tree().process_frame
	radice.process_mode = Node.PROCESS_MODE_DISABLED
	var istanze: Array = []
	# mesh dei kit -> [file, nodo radice nel kit, trasformazione della mesh nel file]
	var mesh_kit := {}
	for k in KIT:
		if not ResourceLoader.exists(k):
			continue
		var kit := (load(k) as PackedScene).instantiate() as Node3D
		get_tree().root.add_child(kit)
		for mi in kit.find_children("*", "MeshInstance3D", true, false):
			var r: Node = mi
			while r.get_parent() != kit:
				r = r.get_parent()
			if (mi as MeshInstance3D).mesh:
				mesh_kit[(mi as MeshInstance3D).mesh] = [k.trim_prefix("res://"), String(r.name), (mi as MeshInstance3D).global_transform]
		kit.free()
	for n in [radice] + radice.find_children("*", "Node", true, false):
		if n is Node3D and String(n.scene_file_path).get_extension() in ["gltf", "glb"]:
			istanze.append({"file": String(n.scene_file_path).trim_prefix("res://"), "nodo": str(n.get_path()),
					"xf": _xf((n as Node3D).global_transform)})
		if n is MeshInstance3D and mesh_kit.has((n as MeshInstance3D).mesh):
			var q: Array = mesh_kit[(n as MeshInstance3D).mesh]
			istanze.append({"file": q[0], "radice": q[1], "nodo": str(n.get_path()),
					"xf": _xf((n as MeshInstance3D).global_transform * (q[2] as Transform3D).affine_inverse())})
		# (anche le mesh nascoste: le stanze della Risalita restano nascoste col giocatore lontano)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			_aggiungi(n, "mesh" if (n as MeshInstance3D).is_visible_in_tree() else "mesh_nascosta", (n as MeshInstance3D).mesh.get_faces(), (n as MeshInstance3D).global_transform)
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
			var mm := (n as MultiMeshInstance3D).multimesh
			if mm.mesh and mm.transform_format == MultiMesh.TRANSFORM_3D:
				var f := mm.mesh.get_faces()
				# (senza schermo il MultiMesh non conserva le trasformazioni: DettagliSala le tiene anche nel meta)
				var tr: Array = n.get_meta(&"trasformazioni", [])
				var quanti := tr.size() if not tr.is_empty() else (mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count)
				for k in quanti:
					var xi: Transform3D = (n as Node3D).global_transform * (tr[k] if not tr.is_empty() else mm.get_instance_transform(k))
					_aggiungi(n, "multimesh", f, xi)
					if mesh_kit.has(mm.mesh):
						var q: Array = mesh_kit[mm.mesh]
						istanze.append({"file": q[0], "radice": q[1], "nodo": str(n.get_path()) + ":%d" % k,
								"xf": _xf(xi * (q[2] as Transform3D).affine_inverse())})
		elif n is CollisionShape3D and not (n as CollisionShape3D).disabled and (n as CollisionShape3D).shape:
			var dm := (n as CollisionShape3D).shape.get_debug_mesh()
			if dm:
				_aggiungi(n, "collisione", dm.get_faces(), (n as CollisionShape3D).global_transform)
		elif n is CSGShape3D and (n as CSGShape3D).is_root_shape() and (n as CSGShape3D).is_visible_in_tree():
			var m = (n as CSGShape3D).get_meshes()
			if m.size() == 2 and m[1]:
				_aggiungi(n, "csg", (m[1] as Mesh).get_faces(), (n as CSGShape3D).global_transform * (m[0] as Transform3D))
	var semi: Array = []
	for cp in radice.find_children("*", "Checkpoint", true, false):
		semi.append({"nodo": str(cp.get_path()), "p": [(cp as Node3D).global_position.x, (cp as Node3D).global_position.y, (cp as Node3D).global_position.z]})
		var sp = cp.get(&"spawn_point")
		if sp is Node3D:
			semi.append({"nodo": str(sp.get_path()), "p": [sp.global_position.x, sp.global_position.y, sp.global_position.z]})
	var f := FileAccess.open(uscita + ".bin", FileAccess.WRITE)
	f.store_buffer(_tri.to_byte_array())
	f.close()
	var j := FileAccess.open(uscita + ".json", FileAccess.WRITE)
	j.store_string(JSON.stringify({"scena": scena, "nodi": _nodi, "istanze": istanze, "checkpoint": semi}))
	j.close()
	print("GEOMETRIA: %d triangoli, %d nodi, %d istanze di modelli, %d checkpoint -> %s" % [_tri.size() / 9, _nodi.size(), istanze.size(), semi.size(), uscita])
	get_tree().quit(0)
