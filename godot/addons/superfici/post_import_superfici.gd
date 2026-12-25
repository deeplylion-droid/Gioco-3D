@tool
extends EditorScenePostImport
## Da mettere in `import_script/path` degli ambienti che passano a Superfici. Per ogni superficie col nome di una ricetta:
## - gli spigoli in CUSTOM0 (Superfici.con_bordi);
## - il materiale importato diventa una tinta unita col colore medio della ricetta: le sue texture non si caricano piu'
##   (qui sta il risparmio di memoria) e la cottura della luce prende il colore giusto.
## Quello che si vede lo mette poi Superfici.applica() quando la scena parte. Per tornare indietro: togliere import_script.

func _post_import(scena: Node) -> Object:
	vesti(scena)
	return scena


static func vesti(scena: Node) -> void:
	var nudi := {}
	for x in scena.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		var am := mi.mesh as ArrayMesh
		if am == null:
			continue
		var tocca := false
		var spigoli := false
		for s in am.get_surface_count():
			var m := am.surface_get_material(s)
			var r := Superfici.ricetta(m.resource_name) if m else {}
			tocca = tocca or not r.is_empty()
			spigoli = spigoli or r.get("usura", 1.0) > 0.0 and not r.is_empty()
		if not tocca:
			continue
		if not spigoli:       # niente spigoli da consumare: la mesh resta com'e', coi suoi livelli di dettaglio
			for s in am.get_surface_count():
				var m := am.surface_get_material(s)
				if m and not Superfici.ricetta(m.resource_name).is_empty():
					if not nudi.has(m.resource_name):
						nudi[m.resource_name] = Superfici.nudo(m.resource_name)
					am.surface_set_material(s, nudi[m.resource_name])
			continue
		var nuova := ArrayMesh.new()
		nuova.resource_name = am.resource_name
		for s in am.get_surface_count():
			var m := am.surface_get_material(s)
			var nome := m.resource_name if m else ""
			if Superfici.ricetta(nome).is_empty():
				nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, am.surface_get_arrays(s))
				nuova.surface_set_material(s, m)
			else:
				nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Superfici.bordi(am.surface_get_arrays(s)), [], {},
						Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
				if not nudi.has(nome):
					nudi[nome] = Superfici.nudo(nome)
				nuova.surface_set_material(s, nudi[nome])
			nuova.surface_set_name(s, am.surface_get_name(s))
		# la mesh d'ombra va rifatta dagli stessi vertici: col preset basso la profondita' si disegna con lei, e quella
		# dell'importazione (compressa) non combacia piu': pavimenti e soffitti sparivano
		nuova.shadow_mesh = mesh_d_ombra(nuova)
		mi.mesh = nuova


## La mesh leggera per ombre e profondita': stessi triangoli nello stesso ordine, coi vertici uguali uniti. Le posizioni devono
## essere identiche al bit, se no la superficie vera non passa il confronto di profondita' e non si vede.
static func mesh_d_ombra(mesh: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx = a[Mesh.ARRAY_INDEX]
		var visti := {}
		var punti := PackedVector3Array()
		var giro := PackedInt32Array()
		for i in (idx.size() if idx else v.size()):
			var p := v[idx[i] if idx else i]
			if not visti.has(p):
				visti[p] = punti.size()
				punti.append(p)
			giro.append(visti[p])
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = punti
		b[Mesh.ARRAY_INDEX] = giro
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	return out
