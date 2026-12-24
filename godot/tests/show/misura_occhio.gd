extends Node
## Quanto l'occhio di lei si gira nell'orbita (gradi dalla sua posa nella testa) e quanto si sposta, nelle pose dello show.
const PROVA := preload("res://tests/show/prova_show.gd")

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var v := PROVA.crea(self, true, &"palco")
	await get_tree().physics_frame
	v.set_physics_process(false)
	v.regia.ferma()
	var l := v.lei
	var sk := l.sk
	var io := sk.find_bone("occhio")
	var it := sk.get_bone_parent(io)
	for caso in [["dirige", 1.0], ["dirige", 0.0], ["riverenza", 0.0], ["ascolta", 1.0], ["applaude", 1.0], ["mento", 1.0], ["inseguimento/incombe", 1.0]]:
		v.rete.pos = ReteShow.NODI["pozzo"]
		v.regia._alza(4)
		l.sguardo = caso[1]
		l.clip(caso[0], 0.0, true)
		l.subito()
		GameState.player.teleport(v.to_global(VascaShow.POSTO_NOTE), PI)
		var letto := {}
		var f := func():
			var rel := sk.get_bone_global_pose(it).affine_inverse() * sk.get_bone_global_pose(io)
			letto["r"] = rel
		sk.skeleton_updated.connect(f)
		var riga := ""
		for q in [6, 24, 60]:
			for i in q:
				await get_tree().process_frame
			var rip := sk.get_bone_rest(io)
			var r: Transform3D = letto["r"]
			riga += "  %.0f° (y %.0f°) %.3f m" % [rad_to_deg(r.basis.get_rotation_quaternion().angle_to(rip.basis.get_rotation_quaternion())),
					rad_to_deg(r.basis.y.angle_to(rip.basis.y)), r.origin.distance_to(rip.origin)]
		sk.skeleton_updated.disconnect(f)
		print("%s testa %.0f:%s" % [caso[0], caso[1], riga])
	get_tree().quit()
