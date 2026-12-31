extends "res://tests/collaudo/memoria_video.gd"
## Solo per i giri: come memoria_video.gd, ma conta anche i figli interni (il modello di lei sta lì).


func _nodo(n: Node) -> void:
	super(n)
	var fuori := n.get_children()
	for c in n.get_children(true):
		if not c in fuori:
			_nodo(c)
