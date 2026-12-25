extends Node
## Rifà il campione del riscaldamento delle orme bagnate (il materiale nasce da codice: aggiorna_campioni.gd non lo vede).
const Risalita := preload("res://tests/aggiorna_risorse_risalita.gd")


func _ready() -> void:
	print("orma_bagnata: ", error_string(ResourceSaver.save(Risalita.campione(OrmeBagnate._materiale("sx")), RiscaldamentoShader.CAMPIONI + "apertura/orma_bagnata.tres")))
	get_tree().quit()
