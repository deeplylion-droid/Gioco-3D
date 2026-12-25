extends Node3D
## Le orme bagnate piccole nelle zone degli altri (innesto): lo stesso piede di chi gioca, a 19 cm. Vanno sempre dove va lui.
## Coordinate del mondo, sul pavimento misurato con tests/squadre/racconto/sonda_strade.gd. [da, a, finiscono a piedi uniti]
const STRADE := {
	# in cima alla scala di servizio, accanto alla strada, e poi dietro l'angolo
	&"fiume": [[Vector3(-28.28, 0.0, 32.7), Vector3(-28.28, 0.0, 37.9), false], [Vector3(-27.7, 0.0, 38.72), Vector3(-21.6, 0.0, 38.72), false]],
	# in fondo alla torre: fin sotto il disegno della riga. Anche lui si è fatto misurare
	&"torre": [[Vector3(39.6, -20.0, -4.55), Vector3(36.95, -20.0, -4.55), true]],
}

@export var zona := &"fiume"


func _ready() -> void:
	global_transform = Transform3D.IDENTITY
	for s: Array in STRADE[zona]:
		Contrassegni.orme(self, s[0], s[1], true, bool(s[2]))
