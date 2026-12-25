class_name GiuntiTralicci
extends MultiMeshInstance3D
## I collari dove le travi dei tralicci entrano nelle colonne (collaudo del 25 dicembre: senza, da vicino l'incastro sembrava un
## tubo tagliato di netto accanto alla colonna). I posti sono misurati sul modello: torre_giunti.json (tools/torre_giunti.py).

const POSTI := "res://assets/ambiente/torre/torre_giunti.json"
const LUNGO := 0.10
const SPORGE := 0.028


static func crea(torre: Node3D) -> GiuntiTralicci:
	var g := GiuntiTralicci.new()
	g.name = "GiuntiTralicci"
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 1.0
	c.radial_segments = 12
	c.rings = 0
	var righe: Array = (JSON.parse_string(FileAccess.get_file_as_string(POSTI)) as Dictionary)["giunti"]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = c
	mm.instance_count = righe.size()
	var posti: Array[Transform3D] = []
	for i in righe.size():
		var r: Array = righe[i]
		var asse := Vector3(r[3], 0.0, r[4])
		var raggio: float = float(r[5]) + SPORGE
		var t := Transform3D(Basis(Vector3.UP * raggio, asse * LUNGO, Vector3.UP.cross(asse) * raggio), Vector3(r[0], r[1], r[2]))
		posti.append(t)
		mm.set_instance_transform(i, t)
	g.multimesh = mm
	g.set_meta(&"trasformazioni", posti)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var a := torre.find_child("torre_A", true, false) as MeshInstance3D
	if a and a.mesh:
		for s in a.mesh.get_surface_count():
			var m := a.mesh.surface_get_material(s)
			if m and m.resource_name == "M_amb_metallo_grigio":
				g.material_override = m
	torre.add_child(g)
	return g
