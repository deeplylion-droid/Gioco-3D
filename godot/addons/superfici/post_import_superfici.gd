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
		nuova.shadow_mesh = am.shadow_mesh   # le ombre restano sulla mesh piccola
		mi.mesh = nuova
