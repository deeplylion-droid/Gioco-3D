class_name AloneDiLei
extends MeshInstance3D
## L'alone: l'aria accesa attorno a una luce. CE L'HA SOLO LEI (la sua luce, il suo occhio, la sua acqua nella tua tanica).
## Se una lampada qualsiasi ha l'alone, il giocatore non può più imparare a riconoscerla. Il bagliore generale resta spento.
##
##   AloneDiLei.su(luce)                       sulla sua OmniLight3D: segue da sé l'energia, il colore e la visibilità
##   AloneDiLei.su(occhio, 0.35, 0.8)          su un Node3D qualsiasi: raggio in metri e forza; poi [member forza] a mano
##
## Un quadrato additivo rivolto a chi guarda, che sparisce dietro le cose (nove letture della profondità). Lo sporco della
## lente si accende solo qui dentro. Un nodo solo per sorgente: chiamarla due volte non ne fa due.
## Ritorno: AloneDiLei.accesi = false.

const SHADER := preload("res://addons/grafica/lente/alone_di_lei.gdshader")
const SPORCO := preload("res://addons/grafica/lente/sporco_lente.png")
const NOME := "AloneDiLei"
## L'energia della sua luce sott'acqua (AcquaDiLei.LUCE_SOTTO): a questa l'alone è pieno.
const ENERGIA_PIENA := 2.6

static var accesi := true

## Quanto è forte (con una luce sotto si moltiplica per quanto è accesa).
var forza := 0.55
var raggio := 1.1:
	set(v):
		raggio = v
		_mat.set_shader_parameter(&"raggio", v)
var colore := Color(1.0, 0.35, 0.62):
	set(v):
		colore = v
		_mat.set_shader_parameter(&"colore", v)

var _mat := ShaderMaterial.new()


static func su(sorgente: Node3D, raggio_m := 1.1, quanto := 0.55) -> AloneDiLei:
	var a := sorgente.get_node_or_null(NodePath(NOME)) as AloneDiLei
	if a == null:
		a = AloneDiLei.new()
		sorgente.add_child(a)
	a.raggio = raggio_m
	a.forza = quanto
	return a


func _init() -> void:
	name = NOME
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	mesh = q
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"sporco", SPORCO)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	extra_cull_margin = 4.0


func _process(_delta: float) -> void:
	var f := forza if accesi else 0.0
	var luce := get_parent() as Light3D
	if luce:
		f *= clampf(luce.light_energy / ENERGIA_PIENA, 0.0, 1.5) if luce.is_visible_in_tree() else 0.0
	visible = f > 0.004
	_mat.set_shader_parameter(&"forza", f)
