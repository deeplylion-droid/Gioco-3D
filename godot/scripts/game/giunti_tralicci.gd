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
	var c := _collare()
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


## Il collare: fascia tonda e, verso la trave, uno smusso che le muore addosso come una saldatura (prima era un cilindro a dodici
## lati tagliato di netto, e da vicino si leggeva come un poligono). Raggio 1, lungo 1: il raggio vero lo dà l'istanza.
static func _collare() -> ArrayMesh:
	const LATI := 16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# (y, raggio, normale lungo la trave)
	var giri := [[-0.5, 1.0, 0.0], [0.12, 1.0, 0.25], [0.5, 0.66, 0.8]]
	for g: Array in giri:
		for i in LATI + 1:
			var a := TAU * i / LATI
			var fuori := Vector3(cos(a), 0.0, sin(a))
			st.set_uv(Vector2(2.0 * i / LATI, float(g[0]) * 0.5))
			st.set_normal((fuori + Vector3.UP * float(g[2])).normalized())
			st.add_vertex(fuori * float(g[1]) + Vector3.UP * float(g[0]))
	for g in giri.size() - 1:
		for i in LATI:
			var a := g * (LATI + 1) + i
			var b := a + LATI + 1
			for k in [a, a + 1, b, a + 1, b + 1, b]:
				st.add_index(k)
	st.generate_tangents()
	return st.commit()
