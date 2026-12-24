class_name QuinteShow
extends Node3D
## Camerini, tana, teatro d'ombre e fossa (docs/visione/reparti/show_quinte.md). L'origine del nodo è il centro del bordo
## del palco: nel mondo [constant ORIGINE]. Si costruisce un passo per fotogramma con [member costruzione_a_pezzi].

const ORIGINE := Vector3(-53.5, 0.0, 30.0)
## Gli ordini dei checkpoint (fra le pozze, 148, e la serranda, 160).
const ORDINI := {"porta": 151, "tana": 152, "segno_a": 153, "segno_c": 154, "palco": 155}

@export var costruzione_a_pezzi := false
## Falso: niente spettacolo, si parte dal segno A.
@export var spettacolo := true
var costruita := false
var teatro: TeatroOmbre
var regola: OmbraEsca


func _ready() -> void:
	if not costruzione_a_pezzi:
		_costruisci()


func costruisci_a_pezzi() -> void:
	if not costruita:
		await _costruisci()


func _pausa() -> void:
	if costruzione_a_pezzi:
		if not is_inside_tree():
			await tree_entered
		await get_tree().process_frame


func _costruisci() -> void:
	teatro = TeatroOmbre.new()
	teatro.name = "Teatro"
	add_child(teatro)
	teatro.costruisci()
	await _pausa()
	regola = OmbraEsca.new()
	regola.name = "Regola"
	add_child(regola)
	regola.prepara(teatro)
	await _pausa()
	_aria()
	_checkpoint()
	costruita = true


## L'aria del teatro: buio vero. Una sonda interna toglie il cielo della sala dalla luce d'ambiente.
func _aria() -> void:
	var s := ReflectionProbe.new()
	s.name = "AriaTeatro"
	s.interior = true
	s.box_projection = true
	s.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	s.ambient_color = Color(0.30, 0.28, 0.45)
	s.ambient_color_energy = 0.035
	s.intensity = 0.5
	s.size = Vector3(TeatroOmbre.X * 2.0 + 0.5, TeatroOmbre.ALTA - TeatroOmbre.FONDO + 0.4, TeatroOmbre.Z1 - TeatroOmbre.Z0 + 0.5)
	s.position = Vector3(0, (TeatroOmbre.ALTA + TeatroOmbre.FONDO) * 0.5, (TeatroOmbre.Z1 + TeatroOmbre.Z0) * 0.5)
	s.origin_offset = Vector3(0, 0.4, 3.0)
	s.max_distance = 30.0
	s.update_mode = ReflectionProbe.UPDATE_ONCE
	s.cull_mask = 0xFFFFF & ~WaterBody.WATER_LAYER
	add_child(s)


func _checkpoint() -> void:
	_un_checkpoint("SegnoA", ORDINI["segno_a"], TeatroOmbre.passerella(OmbraEsca.SEGNI[0]), Vector3(1.6, 2.2, 1.6), PI * 0.0)
	_un_checkpoint("SegnoC", ORDINI["segno_c"], TeatroOmbre.passerella(OmbraEsca.SEGNI[2]), Vector3(1.8, 2.2, 1.8), 0.0)
	_un_checkpoint("Palco", ORDINI["palco"], Vector3(-3.0, 0, -1.2), Vector3(7.0, 2.2, 2.2), 0.0)


func _un_checkpoint(nome: String, ordine: int, p: Vector3, misure: Vector3, giro: float) -> Checkpoint:
	var c := Checkpoint.new()
	c.name = "Checkpoint" + nome
	c.order = ordine
	c.solo_al_buio = true
	c.position = p + Vector3(0, 1.1, 0)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = misure
	f.shape = b
	c.add_child(f)
	var m := Marker3D.new()
	m.name = "Ripartenza"
	m.position = Vector3(0, -1.08, 0)
	m.rotation.y = giro
	c.add_child(m)
	c.spawn_point = m
	add_child(c)
	return c
