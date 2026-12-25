extends Node
## I campioni delle rapide per il riscaldamento che non sono un materiale solo: i lapilli (particelle) e le scaglie (MultiMesh coi colori).
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/rapide_riscalda.gd
func _ready() -> void:
	(func() -> void:
		var z := (load("res://scenes/rapide/rapide.tscn") as PackedScene).instantiate() as RapideGioco
		add_child(z)
		await z.pronta
		var r := Node3D.new()
		r.name = "CampioniRapide"
		var l := z.giro._lapilli.duplicate() as GPUParticles3D
		l.position = Vector3.ZERO
		l.amount = 8
		l.emitting = true
		var m := MultiMeshInstance3D.new()
		m.name = "Scaglie"
		m.material_override = z.scaglie.material_override
		m.multimesh = MultiMesh.new()
		m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		m.multimesh.use_colors = true
		m.multimesh.mesh = z.scaglie.multimesh.mesh
		m.multimesh.instance_count = 1
		m.multimesh.set_instance_color(0, Color.WHITE)
		for n in [l, m]:
			r.add_child(n)
			n.owner = r
		var p := PackedScene.new()
		p.pack(r)
		DirAccess.make_dir_recursive_absolute("res://riscaldamento/rapide")
		print("campioni rapide: ", error_string(ResourceSaver.save(p, "res://riscaldamento/rapide/lapilli_scaglie.tscn")))
		get_tree().quit()).call_deferred()
