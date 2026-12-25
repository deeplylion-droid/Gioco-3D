extends Node
## Cuoce in una mesh ferma il giocatore seduto (CorpoOmbra), per la settima sedia dello spot: il set della 0.6.1 non ha il corpo.
## Uso: run.gd -- res://tests/apertura/cuoci_seduto.gd <file .res>


func _ready() -> void:
	var o := CorpoOmbra.new()
	o.solo_ombra = false
	add_child(o)
	o.posa(&"seduto")
	for i in 3:
		await get_tree().process_frame
	var m := o._mi.bake_mesh_from_current_skeleton_pose()
	var rel := o.global_transform.affine_inverse() * o._mi.global_transform
	var st := SurfaceTool.new()
	for s in m.get_surface_count():
		st.append_from(m, s, rel)
	var f := st.commit()
	print("SEDUTO ", f.get_aabb(), " ", o._mi.material_override, " ", ResourceSaver.save(f, OS.get_cmdline_user_args()[1]))
	var mat := o._mi.material_override
	if mat is BaseMaterial3D and mat.albedo_texture:
		print("SEDUTO tex ", mat.albedo_texture.resource_path, " ", mat.vertex_color_use_as_albedo, mat.albedo_color)
	get_tree().quit()
