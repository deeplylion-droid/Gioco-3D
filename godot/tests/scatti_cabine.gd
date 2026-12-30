extends "res://tests/scatti_veri.gd"
## Come scatti_veri.gd, con le cabine già al loro posto (nel gioco nascono quando si apre la porta stagna).


func _ready() -> void:
	Engine.set_meta(&"cabine_subito", true)
	super._ready()
