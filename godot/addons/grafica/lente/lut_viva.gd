class_name LutViva
extends RefCounted
## Vuota. Le gradazioni per zona non ci sono più: tutto il gioco ha «Notte fredda» (Grafica), com'era nella 0.6.1.
## Resta finché RapideGioco e Percezione non tolgono le loro chiamate; poi il file si cancella.

static var attiva: LutViva
var nome: StringName = &""


static func grado(_quale: StringName, _secondi := 0.0) -> void:
	pass


static func lei(_quanto: float) -> void:
	pass


static func viola(_quanto: float) -> void:
	pass
