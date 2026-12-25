extends "res://tests/apertura/scatti_interni.gd"
## Le scarpe viste da chi entra negli spogliatoi, e quando le tue non ci sono più.


func _ready() -> void:
	viste["entra"] = [Vector3(7.3, 1.6, -3.3), Vector3(8.7, 0.6, -6.6)]
	viste["dentro"] = [Vector3(7.5, 1.6, -4.6), Vector3(9.06, 0.2, -7.05)]
	super()
