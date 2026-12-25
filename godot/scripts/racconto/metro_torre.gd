extends Node3D
## Il metro delle altezze all'ingresso della torre (racconto.md, 9): un cartone inchiodato, sei file che crescono per tre anni e poi si fermano, e la
## balena con una tacca sola. Sul muro ovest, a sinistra di chi entra: posto misurato con sonda_metro.gd. Innesto: 34_racconto_metro.

const MURO := Vector3(20.24, 1.15, -18.75)


func _ready() -> void:
	position = MURO
	rotation.y = PI * 0.5
	var m := Contrassegni.metro()
	m.position.z = 0.003
	add_child(m)
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color(0.20, 0.13, 0.09)
	ferro.metallic = 0.7
	ferro.roughness = 0.6
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var c := CylinderMesh.new()
			c.top_radius = 0.0055
			c.bottom_radius = 0.0065
			c.height = 0.006
			c.radial_segments = 8
			var n := MeshInstance3D.new()
			n.name = "Chiodo"
			n.mesh = c
			n.material_override = ferro
			n.rotation.x = PI * 0.5
			n.position = Vector3(x * 0.27, y * 0.70, 0.004)
			add_child(n, true)
