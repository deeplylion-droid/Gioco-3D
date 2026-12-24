extends Node
## L'ingombro delle ossa di lei che nuota sul dorso, rispetto alla luce: serve a tenerla lontana dai vetri e dai muri.
const PROVA := preload("res://tests/show/prova_show.gd")

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var v := PROVA.crea(self, false, &"bordo")
	v.set_physics_process(false)
	v.regia.ferma()
	var l := v.lei
	l.modo = LeiShow.Modo.SOTTO
	l.dove = Vector3(0, -2, 0)
	l.guarda = Vector3(0, 0, 1)
	for c in ["supina", "fluttua"]:
		l.clip(c, 0.0)
		l.subito()
		var b := AABB()
		var primo := true
		var chi := {}
		for i in 40:
			await get_tree().process_frame
			for k in l.sk.get_bone_count():
				var q := v.to_local(l.sk.global_transform * l.sk.get_bone_global_pose(k).origin) - l.dove
				if primo:
					b = AABB(q, Vector3.ZERO)
					primo = false
				if absf(q.x) > absf(chi.get("x", [0.0, ""])[0]):
					chi["x"] = [q.x, l.sk.get_bone_name(k)]
				b = b.expand(q)
		print(c, " da ", b.position, " a ", b.end, " ", chi)
	get_tree().quit()
