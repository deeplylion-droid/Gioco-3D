class_name ArganoShow
extends Node3D
## L'argano dell'isola: si gira con le mani per tre secondi (E, restando lì) e apre il sipario d'acqua.

signal girato

const SECONDI := 3.0

var fatto := false
var avanti := 0.0
var _gira := false
var _ruota: Node3D
var _uso: Interactable


func _ready() -> void:
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color(0.72, 0.5, 0.08)
	ferro.metallic = 0.45
	ferro.roughness = 0.45
	var scuro := StandardMaterial3D.new()
	scuro.albedo_color = Color(0.2, 0.2, 0.22)
	scuro.metallic = 0.7
	scuro.roughness = 0.5
	var corpo := StaticBody3D.new()
	corpo.name = "Corpo"
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	add_child(corpo)
	Graybox.box_shape(corpo, Vector3(0.36, 0.9, 0.36), Vector3(0, 0.45, 0))
	PezziVasca.cylinder(self, 0.17, 0.05, Vector3(0, 0.025, 0), scuro, "Base")
	PezziVasca.cylinder(self, 0.075, 0.85, Vector3(0, 0.45, 0), scuro, "Colonna")
	PezziVasca.cylinder(self, 0.14, 0.18, Vector3(0, 0.62, 0), ferro, "Tamburo")
	_ruota = Node3D.new()
	_ruota.name = "Ruota"
	_ruota.position = Vector3(0, 0.90, 0)
	add_child(_ruota)
	PezziVasca.cylinder(_ruota, 0.06, 0.08, Vector3.ZERO, ferro, "Mozzo")
	for i in 4:
		var a := TAU * i / 4.0
		var b := PezziVasca.cylinder(_ruota, 0.018, 0.30, Vector3(cos(a), 0, sin(a)) * 0.17, ferro, "Razza")
		b.basis = Basis(Vector3.UP, -a) * Basis(Vector3.BACK, PI * 0.5)
		PezziVasca.cylinder(_ruota, 0.024, 0.16, Vector3(cos(a), 0, sin(a)) * 0.31 + Vector3.UP * 0.05, scuro, "Pomolo")
	PezziVasca.unisci(_ruota)
	PezziVasca.unisci(self, ["Base", "Colonna", "Tamburo"])
	_uso = Interactable.new()
	_uso.name = "Uso"
	_uso.add_to_group(Interactor.LARGHE)
	_uso.prompt = "Gira l'argano"
	Graybox.box_shape(_uso, Vector3(0.75, 0.55, 0.75), Vector3(0, 0.85, 0))
	add_child(_uso)
	_uso.interacted.connect(func(_b: Node): _gira = true)


func imposta(su: bool) -> void:
	fatto = su
	avanti = SECONDI if su else 0.0
	_gira = false
	_uso.enabled = not su


func _physics_process(delta: float) -> void:
	if not _gira or fatto:
		return
	var p := GameState.player
	if p == null or p.global_position.distance_to(global_position) > 1.9:
		_gira = false
		return
	avanti += delta
	_ruota.rotation.y -= delta * 2.4
	if int(avanti * 5.0) != int((avanti - delta) * 5.0):
		Audio.suona(&"disco_lamiera_colpo", global_position, -16.0, 1.9)
	if avanti >= SECONDI:
		fatto = true
		_uso.enabled = false
		girato.emit()
