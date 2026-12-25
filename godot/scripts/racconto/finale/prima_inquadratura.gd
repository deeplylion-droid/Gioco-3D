class_name PrimaInquadratura
extends Node3D
## La prima inquadratura del gioco, che è anche l'ultima: nel nero, la sinistra nuda con una Polaroid nera. La usano l'apertura e
## il finale, così combaciano da sole. Se le mani vere non ci sono, restano la foto e due pollici.

const CAMPO := 46.0
## La foto nello spazio della camera: in basso a sinistra, un po' girata.
const FOTO := Vector3(-0.050, -0.030, -0.30)
const FOTO_GIRO := Vector3(-14.0, 9.0, 5.0)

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
	FotoNera.in_mano(foto)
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


## La mano dell'apertura (prologo_foto.gd), nello spazio della camera: la prima inquadratura e l'ultima devono combaciare.
const POLSO := Vector3(-0.127, -0.160, -0.352)
const DITA := Vector3(0.60, 0.78, -0.20)
const DORSO := Vector3(-0.60, 0.50, -0.60)


## Il polso della sinistra che tiene la foto messa in [param f] (spazio della camera): la stessa presa, dovunque sia la foto.
static func polso(f: Transform3D) -> Transform3D:
	var qui := Transform3D(Basis.from_euler(FOTO_GIRO * PI / 180.0), FOTO)
	return f * (qui.affine_inverse() * Transform3D(Corpo.base_mano(DITA.normalized(), DORSO.normalized()), POLSO))


## La mano in scena: la tua, che tiene la foto.
func prendi(pl: Player) -> void:
	var c := Corpo.di(pl)
	if c:
		c.lancia(Corpo.Lancia.APPESA)
		c.mano(Corpo.SINISTRA).vai(polso(foto.transform), &"foglio", 0.05, true)


## Chi ti tiene non si vede: è il segno al polso, che si riaccende da solo e stringe.
func arriva_lei(pl: Player, secondi: float) -> void:
	var c := Corpo.di(pl)
	if c:
		c.segno_vai(1.1, secondi)


func lascia(pl: Player) -> void:
	var c := Corpo.di(pl)
	if c:
		c.mano(Corpo.SINISTRA).lascia(0.1)
		c.segno_riposo()
