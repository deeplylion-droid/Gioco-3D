class_name MaterialiTecnici
extends Node3D
## La pelle nuova dei tecnici (addons/superfici), montata come innesto (innesti/tecnici/10_materiali_pelle.tscn): non tocca tecnici.gd.
## Ogni ambiente ha la sua memoria (colature, riga delle mani; nel raccordo anche la riga alta) e i suoi pavimenti.

## ambiente -> [zona, quote dei pavimenti nello spazio dei tecnici]
const AMBIENTI := {
	^"Ambienti/CameraOnde": ["tecnici/camera_onde", [0.0]],
	^"Ambienti/SalaPompe": ["tecnici/sala_pompe", [0.0]],
	^"Ambienti/Raccordo": ["tecnici/raccordo", [0.0, 3.625, 7.25, 9.05]],
}


func _ready() -> void:
	if not Superfici.NUOVE:
		return
	var tecnici := get_parent() as Node3D
	for p in AMBIENTI:
		var a := tecnici.get_node_or_null(p) as Node3D
		if a == null:
			continue
		var zona: String = AMBIENTI[p][0]
		Superfici.memoria_di(zona, tecnici.global_transform)
		var quote: Array = AMBIENTI[p][1].map(func(q: float) -> float: return q + tecnici.global_position.y)
		Superfici.applica(a, zona, quote)
		Superfici.converti(a, zona)
	# lei: qualche treccia scura dal bordo della vasca di raccolta; dopo la leva, quando non guardi, arriva ai muri
	var dove: Array[AABB] = [tecnici.global_transform * AABB(Vector3(28.0, -0.4, -8.4), Vector3(18.8, 6.2, 12.4))]
	var cresce := CrescitaDiLei.nuova(self, "tecnici/sala_pompe", 0.10, dove)
	var risveglio := tecnici.get_node_or_null(^"Logica/SalaPompe/Risveglio")
	if risveglio and risveglio.has_signal(&"risveglio_finito"):
		risveglio.connect(&"risveglio_finito", cresce.fino_a.bind(0.30))
	# le macchie messe a mano dove capitava: ora la ruggine ha la sua causa
	for d in tecnici.find_children("*", "Decal", true, false):
		var t := (d as Decal).texture_albedo
		if t and (t.resource_path.ends_with("decal_ruggine.png") or t.resource_path.ends_with("decal_macchia.png")):
			d.queue_free()
