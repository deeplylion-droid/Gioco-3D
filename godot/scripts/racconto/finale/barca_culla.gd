class_name BarcaCulla
extends Node3D
## La scialuppa del finale, appesa a due corde: è una culla. Origine a terra sotto il centro, prua verso -Z, cuscino a +Z.
## La muove la nave finché c'è mare; quando [member mani] sale resta il dondolio di chi la spinge: un grado e mezzo ogni 3,5 s.

const MODELLO := "res://assets/racconto/finale/scialuppa_culla.glb"
const SOFFITTO := 2.75
## Gli occhi di chi è sdraiato, sul cuscino.
const OCCHI := Vector3(0.0, 0.93, 0.86)
const LENZUOLO := 0.652
const GANCIO := Vector3(0.468, 1.318, 0.93)
const PERIODO := 3.5

## Quanto pende: 0 a piombo, 1 pieno. La nave e le mani si sommano.
var mare := 1.0
var mani := 0.0
## Il fondo cede sotto il peso (m).
var cede := 0.0
var _t := 0.0
var dentro: Node3D


static func materiali() -> Dictionary:
	return {
		"scafo": ["vernice", {"tinta": Color(0.62, 0.21, 0.035), "lucido": -0.10, "usura": 0.020, "proiezione": 1}],
		"bordo": ["vernice", {"tinta": Color(0.62, 0.55, 0.42), "lucido": -0.05, "usura": 0.022, "proiezione": 1}],
		"dentro": ["legno", {"tinta": Color(0.30, 0.19, 0.10), "proiezione": 1}],
		"corda": ["tela", {"tinta": Color(0.40, 0.32, 0.20), "proiezione": 1}],
		"ferro": ["zinco", {"tinta": Color(0.34, 0.34, 0.34), "proiezione": 1}],
		"materasso": ["tela", {"tinta": Color(0.60, 0.57, 0.50), "metri": 0.35, "proiezione": 1}],
		"cuscino": ["tela", {"tinta": Color(0.66, 0.63, 0.57), "metri": 0.30, "proiezione": 1}],
		"coperta": ["tela", {"tinta": Color(0.045, 0.095, 0.17), "metri": 0.25, "proiezione": 1}],
	}


func _ready() -> void:
	dentro = Node3D.new()
	dentro.name = "Dondola"
	dentro.position.y = SOFFITTO
	add_child(dentro)
	var m := (load(MODELLO) as PackedScene).instantiate() as Node3D
	m.position.y = -SOFFITTO
	dentro.add_child(m)
	var ric := materiali()
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var nome := mi.name.get_slice("_", 1)
		if ric.has(nome):
			var mat: Material = Superfici.materiale(ric[nome][0], "finale", ric[nome][1])
			if mat:
				mi.material_override = mat
	# sul lenzuolo, la stessa sagoma del risveglio: la testa sul cuscino
	var c := Contrassegni.contorno()
	c.rotation = Vector3(-PI / 2.0, PI / 2.0, 0.0)
	c.scale = Vector3(1.0, 0.98, 1.0)
	c.position = Vector3(0.0, -SOFFITTO + LENZUOLO + 0.012, 0.10)
	c.sorting_offset = 0.1
	dentro.add_child(c)
	# accanto al gancio, la balena
	var b := Contrassegni.segno(&"balena", 0.10)
	b.rotation.y = -PI / 2.0
	b.position = Vector3(GANCIO.x + 0.112, -SOFFITTO + 1.42, GANCIO.z)
	dentro.add_child(b)
	# i fianchi: non ci si passa attraverso
	var corpo := StaticBody3D.new()
	corpo.name = "Fianchi"
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(1.40, 1.2, 2.7)
	f.shape = s
	f.position = Vector3(0, 0.6, 0)
	corpo.add_child(f)
	add_child(corpo)


func _process(delta: float) -> void:
	_t += delta
	var n: float = Nave.u if Nave.attiva else 0.0
	dentro.rotation.z = deg_to_rad(4.0 * n * mare + 1.5 * mani * sin(TAU * _t / PERIODO))
	dentro.rotation.x = deg_to_rad(1.2 * sin(TAU * _t / 5.1) * mare)
	dentro.position.y = SOFFITTO - cede


## Un punto della barca (spazio suo, com'è a riposo) dov'è adesso, nel mondo.
func punto(p: Vector3) -> Vector3:
	return dentro.global_transform * (p + Vector3.DOWN * SOFFITTO)


func posa(p: Transform3D) -> Transform3D:
	return dentro.global_transform * Transform3D(p.basis, p.origin + Vector3.DOWN * SOFFITTO)
