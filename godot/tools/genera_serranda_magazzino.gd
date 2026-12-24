extends SceneTree
## Ritaglia dal glTF del raccordo i pezzi che la sala vede sempre, anche senza il raccordo: le lamelle e la barra della
## serranda del magazzino e i bordi del suo vano (stipiti, architrave, guide, soglia). Li salva nelle coordinate della
## serranda in scenes/tecnici/serranda_magazzino.scn. Si rifà quando cambia raccordo.gltf.
## Uso: godot --headless --path godot --script res://tools/genera_serranda_magazzino.gd

const RACCORDO := "res://assets/ambienti_tecnici/raccordo.gltf"
const S := preload("res://scripts/tecnici/serranda_magazzino.gd")
## Da dentro Tecnici a dentro la serranda (tools/build_sala_principale.gd: SERRANDA_MAGAZZINO, +Z verso il magazzino).
var verso := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(18.99, 9.05, 15.0)).affine_inverse()
## I bordi del vano: tutto quello che dalla sala si vede attraverso il varco con la serranda chiusa (fin dietro le lamelle).
const BORDI := AABB(Vector3(18.4, 8.7, 13.8), Vector3(0.8, 3.2, 2.4))


func _initialize() -> void:
	var r := (load(RACCORDO) as PackedScene).instantiate() as Node3D
	var radice := Node3D.new()
	radice.name = "SerrandaMagazzino"
	var det := r.get_node(^"RACCORDO_dettagli") as MeshInstance3D
	var src := det.mesh as ArrayMesh
	var tagliata := S.ritaglia(src, S.RIQUADRO)
	for nome in tagliata[1]:
		var d: Array = tagliata[1][nome]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, S._sotto_mesh(src.surface_get_arrays(d[0]), d[1], verso))
		m.surface_set_material(0, _materiale(src.surface_get_material(d[0])))
		_metti(radice, radice, "Barra" if nome == "strisce_pericolo" else "Lamelle", m)
	var cornice := Node3D.new()
	cornice.name = "Cornice"
	radice.add_child(cornice)
	cornice.owner = radice
	for coppia in [["Struttura", r.get_node(^"RACCORDO_struttura").mesh], ["Dettagli", tagliata[0]]]:
		var da := coppia[1] as ArrayMesh
		var m := ArrayMesh.new()
		var tot := 0
		for s in da.get_surface_count():
			var arr := da.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var tri := PackedInt32Array()
			for t in range(0, idx.size(), 3):
				var b := AABB(v[idx[t]], Vector3.ZERO).expand(v[idx[t + 1]]).expand(v[idx[t + 2]])
				# (i muri sono quadrati grandi: si prende chi tocca il riquadro ma non arriva in fondo al magazzino)
				if b.grow(0.001).intersects(BORDI) and b.end.x < 19.2:
					tri.append_array([idx[t], idx[t + 1], idx[t + 2]])
			if tri.is_empty():
				continue
			tot += tri.size() / 3
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, S._sotto_mesh(arr, tri, verso))
			m.surface_set_material(m.get_surface_count() - 1, _materiale(da.surface_get_material(s)))
		print("cornice ", coppia[0], ": ", tot, " triangoli, ", m.get_aabb())
		if tot > 0:
			_metti(radice, cornice, coppia[0], m)
	# le collisioni degli stessi pezzi, dal glTF
	var corpo := StaticBody3D.new()
	corpo.name = "Collisione"
	cornice.add_child(corpo)
	corpo.owner = radice
	for nome in ["soglia_serranda_col", "serranda", "mag_muro_n_e_basso_col", "mag_muro_n_e_alto_col",
			"mag_muro_n_o_basso_col", "mag_muro_n_o_alto_col", "mag_muro_n_sopra_col"]:
		for f in r.find_children("*", "CollisionShape3D", true, false):
			var padre := f.get_parent() as Node3D
			if String(padre.name) != nome:
				continue
			var cs := CollisionShape3D.new()
			cs.name = nome
			cs.shape = (f as CollisionShape3D).shape.duplicate()
			cs.transform = verso * padre.transform * (f as CollisionShape3D).transform
			corpo.add_child(cs)
			cs.owner = radice
	print("collisioni: ", corpo.get_child_count())
	var ps := PackedScene.new()
	ps.pack(radice)
	print("salvata: ", ResourceSaver.save(ps, S.PEZZI, ResourceSaver.FLAG_COMPRESS))
	r.free()
	radice.free()
	quit()


func _metti(radice: Node3D, padre: Node3D, nome: String, m: ArrayMesh) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = m
	padre.add_child(mi)
	mi.owner = radice


## Una copia del materiale senza legame col glTF (le texture restano i file di sempre): se no la sala si tirerebbe
## dietro tutto il raccordo.
var _copie := {}


func _materiale(m: Material) -> Material:
	if m == null:
		return null
	if not _copie.has(m):
		_copie[m] = m.duplicate()
		(_copie[m] as Material).resource_name = m.resource_name
	return _copie[m]
