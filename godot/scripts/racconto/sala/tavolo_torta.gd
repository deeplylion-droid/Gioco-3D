extends Node3D
## La torta di sale nella sala (innesto): un tavolino basso da bambini, tondo, contro il muro sud, fuori dalla strada. Senza sedie: niente
## posti in più.

const DOVE := Vector3(-9.0, 0.0, 19.0)


func _ready() -> void:
	global_position = DOVE
	rotation.y = 0.4
	var piano: Material = Superfici.materiale("vernice", "sala", {"tinta": Color(0.42, 0.30, 0.08), "usura": 0.03, "proiezione": 1})
	var ferro: Material = Superfici.materiale("zinco", "sala", {"tinta": Color(0.42, 0.42, 0.40), "proiezione": 1})
	_tondo(0.46, 0.035, 0.4825, piano)
	_tondo(0.445, 0.05, 0.44, ferro)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var c := CylinderMesh.new()
		c.top_radius = 0.018
		c.bottom_radius = 0.016
		c.height = 0.44
		var g := MeshInstance3D.new()
		g.mesh = c
		g.position = Vector3(cos(a) * 0.36, 0.22, sin(a) * 0.36)
		g.material_override = ferro
		add_child(g)
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := CylinderShape3D.new()
	f.radius = 0.46
	f.height = 0.72
	cs.shape = f
	cs.position.y = 0.36
	b.add_child(cs)
	add_child(b)
	var t := TortaDiSale.nuova()
	t.position = Vector3(-0.08, 0.5, 0.0)
	add_child(t)


func _tondo(r: float, h: float, y: float, m: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 40
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.position.y = y
	mi.material_override = m
	add_child(mi)
