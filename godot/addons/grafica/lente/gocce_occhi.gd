class_name GocceOcchi
extends Control
## Vuota. Niente gocce sullo schermo (l'autore, 26 dicembre). Resta finché chi la chiama non toglie la sua riga (menu, risveglio,
## Percezione, serpentone, finale); poi il file si cancella.

static var attive: GocceOcchi
var tiro := 0.0
var fermo := 0.0
var punto := Vector2.ZERO


static func bagna(_quante: int, _grandezza := 1.0) -> void:
	pass


static func schizza(_da: Vector2, _forza := 0.9) -> void:
	pass


static func asciuga() -> void:
	pass


static func quante() -> int:
	return 99
