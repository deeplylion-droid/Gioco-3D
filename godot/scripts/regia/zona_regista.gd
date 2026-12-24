class_name ZonaRegista
extends Area3D
## Dice al Regista dove siamo e quanta tensione ci vuole. Una per zona (o per stanza con un tono suo); se il giocatore è
## dentro a due, vale la più piccola. Nella scena con una CollisionShape3D figlia, oppure dal codice:
##
##   var z := ZonaRegista.crea(&"rapide", Vector3(30, 2, 60), Vector3(24, 8, 40))   # tensione: da curva.json
##   z.famiglie = [&"posa", &"suono", &"acqua"]
##   add_child(z)                                  # centro e misure nello spazio del genitore
##
## Ogni zona nuova consegna: una ZonaRegista, almeno 6 PuntoRegista, le lampade sacrificabili, i suoi
## Regista.progresso(), una cartolina e un angolo di riposo ([member riposo], una ZonaRegista piccola).

## Il nome della zona, quello di assets/regia/curva.json. È anche il primo pezzo degli id dei suoi eventi.
@export var id: StringName
## Tensione voluta entrando, da 0 (riposo) a 10 (vertice), e quella a cui arriva in [member durata] secondi.
@export_range(0.0, 10.0, 0.5) var tensione := 4.0
@export_range(0.0, 10.0, 0.5) var tensione_fine := -1.0
@export var durata := 180.0
## Il colpo della zona (uno solo), o vuoto.
@export var colpo: StringName
## Le famiglie d'eventi ammesse: posa, suono, luce, sagoma, acqua, porta. Vuoto: tutte.
@export var famiglie: Array[StringName] = []
## Un angolo dove non succede mai niente.
@export var riposo := false
## Alla prima entrata 6 secondi senza un suono, per guardare.
@export var cartolina := false
## Le lampade che il Regista può spegnere o far esitare. Mai quelle della strada o degli enigmi.
@export var lampade_sacrificabili: Array[NodePath] = []


static func crea(nome: StringName, centro: Vector3, misure: Vector3, tensione_voluta := -1.0) -> ZonaRegista:
	var z := ZonaRegista.new()
	z.id = nome
	z.name = "ZonaRegista_" + String(nome)
	var c: Dictionary = Regista.curva.get("zone", {}).get(String(nome), {})
	if tensione_voluta >= 0.0:
		z.tensione = tensione_voluta
	elif not c.is_empty():
		z.tensione = c["tensione"][0]
		z.tensione_fine = c["tensione"][1]
		z.durata = (float(c["minuti"][1]) - float(c["minuti"][0])) * 60.0
		z.colpo = StringName(c["colpo"])
		z.riposo = c["riposo"]
	z.position = centro
	var forma := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = misure
	forma.shape = b
	z.add_child(forma)
	return z


func _init() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	monitorable = false


func _ready() -> void:
	add_to_group(&"zona_regista")
	body_entered.connect(func(c: Node3D): if c is Player: Regista.entra_in_zona(self))
	body_exited.connect(func(c: Node3D): if c is Player: Regista.esce_da_zona(self))


func _exit_tree() -> void:
	Regista.esce_da_zona(self)


## La tensione voluta dopo [param secondi] dall'entrata.
func voluta(secondi: float) -> float:
	if tensione_fine < 0.0:
		return tensione
	return lerpf(tensione, tensione_fine, clampf(secondi / maxf(durata, 1.0), 0.0, 1.0))


## Per scegliere la più piccola fra quelle sovrapposte.
func volume() -> float:
	for f in get_children():
		if f is CollisionShape3D and (f as CollisionShape3D).shape is BoxShape3D:
			var s := ((f as CollisionShape3D).shape as BoxShape3D).size
			return s.x * s.y * s.z
	return INF
