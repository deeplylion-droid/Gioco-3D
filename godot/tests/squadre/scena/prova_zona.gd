extends Node3D
## Una zona di scena montata da sola e subito, per il controllo di posizionamento (che vuole una scena): il deposito dei premi e il retro
## della giostra, che nel gioco nascono da codice e a richiesta.
## ... --script res://tests/run.gd -- res://tests/controllo_posizionamento.gd res://tests/squadre/scena/prova_deposito.tscn

@export_enum("deposito", "labirinto") var quale := "deposito"


func _ready() -> void:
	GameState.save_to_disk = false
	if quale == "deposito":
		var d := DepositoPremi.new()
		d.name = "DepositoPremi"
		add_child(d)
	else:
		var l := LabirintoCieli.new()
		l.name = "Labirinto"
		add_child(l)
		l.costruisci()
		# (il controllo cammina dai checkpoint: qui la partenza è dove si sale dalla scala)
		var via := Checkpoint.new()
		via.name = "Partenza"
		via.position = LabirintoCieli.centro("C1")
		add_child(via)
		# (nel gioco sta nel capannone del fiume, tutto dentro la sua ala nord: qui il pavimento e il soffitto a cui si appoggia)
		for y: float in [-0.05, LabirintoCieli.SOFFITTO + 0.05]:
			var m := MeshInstance3D.new()
			m.name = "Pavimento" if y < 1.0 else "Soffitto"
			var b := BoxMesh.new()
			b.size = Vector3(14.0, 0.1, 32.0)
			m.mesh = b
			m.position = Vector3(LabirintoCieli.X0 + 5.2, y, -13.0)
			add_child(m)
