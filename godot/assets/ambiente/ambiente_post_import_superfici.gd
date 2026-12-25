@tool
extends "res://assets/ambiente/ambiente_post_import.gd"
## Come ambiente_post_import.gd, e in piu' la pelle nuova (addons/superfici): le texture delle superfici con una ricetta escono dal
## modello (era una copia da 2048 per ogni GLB) e il modello si porta dentro VestiSuperfici, che lo veste quando entra in scena.
## Per tornare indietro: rimettere ambiente_post_import.gd in import_script/path dei GLB della sala.

const POST_SUPERFICI := preload("res://addons/superfici/post_import_superfici.gd")


func _post_import(scene: Node) -> Object:
	super(scene)
	POST_SUPERFICI.vesti(scene)
	var v := VestiSuperfici.new()
	v.name = "VestiSuperfici"
	scene.add_child(v)
	v.owner = scene
	return scene
