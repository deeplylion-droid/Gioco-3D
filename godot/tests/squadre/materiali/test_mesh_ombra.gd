extends Node
## CI: {"nome": "Pelle: la mesh di profondita' combacia (preset basso)"}
## Col preset basso (niente SSR, SSAO, luce indiretta) la profondita' si disegna con `shadow_mesh`: se le sue posizioni non sono
## identiche a quelle della mesh vera, pavimenti e soffitti spariscono (successo negli interni della 0.7.0).
##   godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/materiali/test_mesh_ombra.gd

func _ready() -> void:
	var male := 0
	var viste := 0
	for f in _modelli("res://assets"):
		var gia := viste
		var r := (load(f) as PackedScene).instantiate()
		for n in r.find_children("*", "MeshInstance3D", true, false):
			var m := (n as MeshInstance3D).mesh as ArrayMesh
			if m == null or m.shadow_mesh == null:
				continue
			var vere: Array = m.get("_surfaces")
			var ombre: Array = m.shadow_mesh.get("_surfaces")
			for s in vere.size():
				viste += 1
				var perche := "manca" if s >= ombre.size() else _diverse(vere[s], ombre[s])
				if perche != "":
					male += 1
					print("NO  %s %s %s: %s" % [f.get_file(), n.name, m.surface_get_name(s), perche])
		print("    %s: %d superfici" % [f.trim_prefix("res://assets/"), viste - gia])
		r.free()
	print("mesh d'ombra: %d superfici, %d che non combaciano" % [viste, male])
	get_tree().quit(1 if male or viste == 0 else 0)


## Senza schermo gli array non si rileggono: si guardano i dati grezzi. Compresse, le posizioni dipendono dalla scatola; intere, da sole.
func _diverse(vera: Dictionary, ombra: Dictionary) -> String:
	var c: int = Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
	if (int(vera["format"]) ^ int(ombra["format"])) & c:
		return "una compressa e l'altra no"
	if int(vera["format"]) & c:
		return "" if vera["aabb"] == ombra["aabb"] else "scatole diverse"
	var punti := {}
	for p in (vera["vertex_data"] as PackedByteArray).slice(0, int(vera["vertex_count"]) * 12).to_vector3_array():
		punti[p] = true
	for p in (ombra["vertex_data"] as PackedByteArray).slice(0, int(ombra["vertex_count"]) * 12).to_vector3_array():
		if not punti.has(p):
			return "posizioni diverse"
	return ""


## Tutti i modelli che passano da uno script d'importazione nostro: interni, tecnici, sala, torre.
func _modelli(dove: String) -> Array[String]:
	var out: Array[String] = []
	for d in DirAccess.get_directories_at(dove):
		out.append_array(_modelli(dove.path_join(d)))
	for f in DirAccess.get_files_at(dove):
		if f.ends_with(".import") and FileAccess.get_file_as_string(dove.path_join(f)).contains("import_script/path=\"res://"):
			out.append(dove.path_join(f.trim_suffix(".import")))
	return out
