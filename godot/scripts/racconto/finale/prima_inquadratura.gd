class_name PrimaInquadratura
extends Node3D
## La prima inquadratura del gioco, che è anche l'ultima: nel nero, la sinistra nuda con una Polaroid nera. La usano l'apertura e
## il finale, così combaciano da sole. Se le mani vere non ci sono, restano la foto e due pollici.

const CAMPO := 46.0
## La foto nello spazio della camera: in basso a sinistra, un po' girata.
const FOTO := Vector3(-0.050, -0.030, -0.30)
const FOTO_GIRO := Vector3(-14.0, 9.0, 5.0)

## Nel finale le mani che tengono sono due, e una sola è di lana.
var due_mani := false
var foto: Node3D
var _luce: SpotLight3D


static func nuova() -> PrimaInquadratura:
	return PrimaInquadratura.new()


func _ready() -> void:
	foto = FotoNera.oggetto()
	foto.position = FOTO
	foto.rotation_degrees = FOTO_GIRO
	add_child(foto)
	# la foto che esce è nuova: è nera
	var nera := ShaderMaterial.new()
	nera.shader = FotoNera.SHADER
	nera.set_shader_parameter(&"sviluppo", 0.0)
	(foto.get_node(^"Immagine") as MeshInstance3D).material_override = nera
	_luce = SpotLight3D.new()
	_luce.position = Vector3(-0.34, 0.20, -0.06)
	_luce.spot_range = 1.4
	_luce.spot_angle = 34.0
	_luce.light_energy = 0.0
	_luce.light_specular = 1.4
	add_child(_luce)
	_luce.look_at_from_position(to_global(_luce.position), to_global(FOTO + Vector3(0.0, -0.01, 0)))


func camera() -> Transform3D:
	return global_transform


func lumino(colore: Color, forza: float, secondi: float) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(_luce, "light_color", colore, secondi)
	t.tween_property(_luce, "light_energy", forza, secondi)


## Il polso della sinistra (nello spazio della camera) che tiene la foto messa in [param f]: le dita dietro, il pollice sul bordo in basso.
static func polso(f: Transform3D) -> Transform3D:
	var b := Corpo.base_mano((f.basis * Vector3(0.30, 1.0, 0.0)).normalized(), (f.basis * Vector3(0.0, 0.0, -1.0)).normalized())
	return Transform3D(b, f * Vector3(-0.040, -0.148, -0.022))


## Le mani in scena: la tua che tiene la foto; nel finale anche quella di lana, che ti tiene il polso.
func prendi(pl: Player, lana: AttoreFinale = null) -> void:
	var c := Corpo.di(pl)
	if c:
		c.lancia(Corpo.Lancia.APPESA)
		c.mano(Corpo.SINISTRA).vai(polso(foto.transform), &"foglio", 0.05, true)
	if due_mani and lana:
		# sta alla tua destra, fuori campo, e arriva con tutte e due le zampe sul bordo della foto
		lana.visible = true
		lana.global_position = to_global(Vector3(0.30, -1.00, -0.06))
		lana.global_rotation.y = global_rotation.y - PI / 2.0
		var p := to_global(FOTO + Vector3(0.062, -0.075, 0.015))
		lana.mani(p, p, 1.0)


## La seconda mano che ti tiene non è di lana: è il segno al polso, che si riaccende da solo e stringe.
func arriva_lei(pl: Player, secondi: float) -> void:
	var c := Corpo.di(pl)
	if c:
		c.segno_vai(1.1, secondi)
		c.mano(Corpo.SINISTRA).vai(polso(foto.transform.translated(Vector3(-0.004, 0.006, 0.006))), &"foglio", secondi, true)


func lascia(pl: Player) -> void:
	var c := Corpo.di(pl)
	if c:
		c.mano(Corpo.SINISTRA).lascia(0.1)
		c.segno_riposo()
