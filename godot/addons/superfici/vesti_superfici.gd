class_name VestiSuperfici
extends Node
## Figlio messo dagli script di importazione dentro i modelli che hanno perso le loro texture: quando il modello entra in scena gli
## mette addosso Superfici, chiunque lo usi (sala, spot, menu, infermeria). La zona e' quella della prima radice che ha la meta
## "superfici_zona" (per esempio "sala_spot", la nave nuova e pulita); se non c'e', [member zona].

@export var zona := "sala"


func _ready() -> void:
	var z := zona
	var n := get_parent()
	while n:
		if n.has_meta(&"superfici_zona"):
			z = n.get_meta(&"superfici_zona")
			break
		if n.scene_file_path.contains("/spot/"):
			z = "sala_spot"             # lo spot: la nave nuova e pulita
			break
		n = n.get_parent()
	Superfici.applica(get_parent(), z)
