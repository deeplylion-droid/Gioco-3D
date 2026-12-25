extends Node
## Cuoce il VoxelGI di ogni stanza degli interni e lo salva in scenes/interni/gi/ (LookInterni).
## Va rilanciato quando cambiano i modelli o le luci fisse degli interni. Serve un vero renderer:
##   xvfb-run -a godot --path godot --rendering-driver vulkan --script res://tests/run.gd -- res://tests/cuoci_gi_interni.gd


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.imposta("gi", 1)  # VoxelGI visibile: nascosto non raccoglie la geometria
	get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
	for i in 20:
		await get_tree().process_frame
	var look := get_tree().current_scene.get_node(^"LuciInterni")
	# (VoxelGI legge gli ShaderMaterial come bianchi: si cuoce coi colori medi veri)
	var tolti := Superfici.per_cottura(get_tree().current_scene)
	tolti.append_array(_pelli_nude(get_tree().current_scene))
	# il neon degli spogliatoi è quasi sempre spento (0.7.0): il rimbalzo si cuoce senza
	for n in get_tree().current_scene.find_children("neon_spogliatoi_*", "", true, false):
		if n.has_method(&"spegni"):
			n.call(&"spegni", false)
	# la roba che compare dopo non deve lasciare la sua ombra nel rimbalzo
	for m in get_tree().current_scene.find_children("Telo*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).visible = false
	look.call(&"cuoci_gi")
	Superfici.fine_cottura(tolti)
	get_tree().quit()


## Anche le pelli del kit (ferro, carta, legno, stoffa, moquette) sono ShaderMaterial: per la cottura diventano tinte unite.
const TINTE := {"pelle_ferro": Color(0.40, 0.42, 0.36), "pelle_carta": Color(0.44, 0.33, 0.19), "pelle_legno": Color(0.16, 0.05, 0.03),
	"pelle_stoffa": Color(0.66, 0.645, 0.60), "pelle_moquette": Color(0.13, 0.04, 0.03), "vetrocemento": Color(0.45, 0.55, 0.52)}


func _pelli_nude(radice: Node) -> Array:
	var tolti := []
	var nudi := {}
	for x in radice.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		for i in mi.mesh.get_surface_count() if mi.mesh else 0:
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m == null or m.shader == null:
				continue
			var nome := m.shader.resource_path.get_file().get_basename()
			if not TINTE.has(nome):
				continue
			if not nudi.has(m):
				var c: Color = TINTE[nome]
				for u in [&"vernice", &"colore"]:
					if m.get_shader_parameter(u) is Color:
						c = m.get_shader_parameter(u)
				var n := StandardMaterial3D.new()
				n.albedo_color = c
				n.roughness = 0.9
				nudi[m] = n
			tolti.append([mi, i, m])
			mi.set_surface_override_material(i, nudi[m])
	print("pelli nude: ", tolti.size())
	return tolti
