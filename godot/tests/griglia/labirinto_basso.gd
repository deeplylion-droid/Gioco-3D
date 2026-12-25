extends "res://tests/squadre/racconto/scatto_labirinto.gd"
## Gli scatti del labirinto al preset basso.


func _ready() -> void:
	Grafica.salva_su_disco = false
	Grafica.applica_preset("basso")
	super()
