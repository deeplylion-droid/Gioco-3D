extends Node
## Il lavapiedi con una luce sola dietro il tornello, che muore insieme alla lampada di VaschettaLuce.
## CI: {"nome": "Lavapiedi: una luce sola, e muore col tic"}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	var male := 0
	var i := (load("res://scenes/interni/interni.tscn") as PackedScene).instantiate() as Node3D
	get_tree().root.add_child(i)
	get_tree().current_scene = i
	for k in 90:
		await get_tree().process_frame
	var luce := i.find_child("OltreIlTornello", true, false) as SpotLight3D
	var neon := i.get_node_or_null(^"LampadaTornelli")
	var v := i.find_children("*", "VaschettaLuce", true, false)
	for q in [["la luce c'è, accesa e con l'ombra", luce != null and luce.visible and luce.shadow_enabled],
			["il neon al centro è morto", neon != null and int(neon.get(&"modalita")) == Neon.Modalita.SPENTO],
			["sta dietro il tornello", luce != null and absf(i.to_local(luce.global_position).z - (22.9 - 40.9)) < 0.01],
			["la vaschetta c'è", v.size() == 1]]:
		print(("  ok  " if q[1] else "  MALE  ") + q[0])
		male += 0 if q[1] else 1
	if male == 0:
		v[0].call(&"spegni", true)
		for k in 5:
			await get_tree().process_frame
		print(("  ok  " if not luce.visible else "  MALE  ") + "muore con la vaschetta")
		male += 1 if luce.visible else 0
	print("LAVAPIEDI: %s" % ("tutto bene" if male == 0 else "%d controlli falliti" % male))
	Game.esci(1 if male else 0)
