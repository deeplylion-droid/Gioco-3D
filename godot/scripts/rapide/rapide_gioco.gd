class_name RapideGioco
extends Node3D
## Le rapide, il tramonto finto (GDD, build delle due ore): la zona intera, costruita dal codice in coordinate R. Dalla porta del
## pianerottolo L1 al balcone del pianerottolo T. Documento: docs/visione/reparti/rapide.md.

signal pronta

var guscio: GuscioRapide
var sole: SoleFinto


func _ready() -> void:
	guscio = GuscioRapide.new()
	guscio.name = "Guscio"
	add_child(guscio)
	add_child(LuciRapide.zona())
	RegiaLuce.imposta_stato(&"rapide", &"viva", 0.0)
	guscio._materiali()
	guscio._roccia()
	guscio._tela()
	guscio._acqua()
	guscio._pedana()
	guscio._soffitto()
	await get_tree().physics_frame
	await get_tree().physics_frame
	guscio._torce()
	guscio._giungla()
	sole = SoleFinto.new()
	sole.name = "Sole"
	sole.materiali = guscio.materiali_cielo()
	add_child(sole)
	pronta.emit()


## Il tramonto vuole colori pieni: l'AgX li spegne. Finché non c'è il grado «tramonto» della post-camera, qui la saturazione sale.
const SATURAZIONE := 1.55
var _env: Environment


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or sole == null:
		return
	var env := cam.environment if cam.environment else cam.get_world_3d().environment
	if env == null:
		return
	var dentro := RegiaLuce.zona == &"rapide"
	if not dentro and _env == null:
		return
	var base := float(Grafica.valore("saturazione"))
	var k := (1.0 - 0.6 * sole.notte) if dentro else 0.0
	var ora := move_toward(env.adjustment_saturation, base * lerpf(1.0, SATURAZIONE, k), delta * 1.2)
	env.adjustment_saturation = ora
	_env = env if dentro or not is_equal_approx(ora, base) else null


func _exit_tree() -> void:
	if _env:
		_env.adjustment_saturation = float(Grafica.valore("saturazione"))
