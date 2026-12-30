class_name ObloMare
extends Node3D
## Gli oblò del corridoio: il mare dietro i vetri (addons/grafica/interni/oblo_mare.gdshader) e i fasci blu che entrano.
## Il pelo dell'acqua segue il rollio (RollioInterni). Quando la nave pende da quel lato i vetri vanno sotto, tutti
## insieme: i fasci diventano verdi e scendono a un terzo. Ogni tanto, quando l'onda si ritira, sul vetro resta un nastro
## magenta che scivola via.

const BLU := Color(0.36, 0.62, 1.0)
const VERDE := Color(0.16, 0.78, 0.56)

## (a 9 il muro di fronte all'oblò era la macchia più chiara del corridoio)
@export var energia := 4.5
@export var portata := 6.5
@export var apertura := 24.0
## Una volta su quante immersioni passa il nastro.
@export var nastro_ogni := 3

var vetro: ShaderMaterial
var fari: Array[SpotLight3D] = []
## Per gli scatti: se non è NAN, il livello è fermo.
var livello_fermo := NAN
## Quanto entra il mare (0-1): la usa la scena dello squalo (il buio e i lampi, risveglio_squalo.gd); di serie 1.
var fattore := 1.0:
	set(v):
		if vetro:
			if _luce_vetro < 0.0:
				_luce_vetro = float(vetro.get_shader_parameter(&"luce"))
			vetro.set_shader_parameter(&"luce", _luce_vetro * v)
		fattore = v
var _luce_vetro := -1.0
## La nebbia nei fasci.
const NEBBIA := 5.0
## Nella scena dello squalo all'inizio gli oblò alle sue spalle sono un controluce sottile che ne disegna il bordo, non un faro: i fasci
## scendono, e nella nebbia densa della scena quasi non si vedono. La accende risveglio_squalo.gd.
var controluce := false:
	set(v):
		controluce = v
		for f in fari:
			f.light_volumetric_fog_energy = NEBBIA * (0.3 if v else 1.0)
var _immersioni := 0
var _sotto := false
var _nastro := 0.0
var _lampo := 0.0
var _prossimo_lampo := 5.0


## Un oblò: il centro del vetro e dove guarda il fascio (nello spazio di questo nodo).
func aggiungi(centro: Vector3, mira: Vector3) -> void:
	var f := SpotLight3D.new()
	f.name = "FaroOblo%d" % (fari.size() + 1)
	f.light_color = BLU
	f.light_energy = energia
	f.spot_range = portata
	f.spot_angle = apertura
	f.spot_angle_attenuation = 0.7
	f.spot_attenuation = 0.8
	f.light_size = 0.1
	f.shadow_enabled = true
	f.light_volumetric_fog_energy = NEBBIA
	add_child(f)
	f.position = centro
	f.look_at(to_global(mira))
	fari.append(f)


## Il pelo dell'acqua sul vetro (-1 fondo, 1 cima, oltre 1 tutto sotto) per un angolo di rollio.
static func livello_da(gradi: float) -> float:
	return -0.9 + gradi * 1.05


func _process(delta: float) -> void:
	var g := RollioInterni.angolo()
	var livello := livello_da(g) if is_nan(livello_fermo) else livello_fermo
	var sotto := livello > 1.0
	if sotto and not _sotto:
		_immersioni += 1
	if _sotto and not sotto and nastro_ogni > 0 and _immersioni % nastro_ogni == 0:
		_nastro = 0.01
	_sotto = sotto
	if _nastro > 0.0:
		_nastro += delta / 2.6
		if _nastro >= 1.0:
			_nastro = 0.0
	_prossimo_lampo -= delta
	if _prossimo_lampo <= 0.0:
		_prossimo_lampo = randf_range(6.0, 15.0)
		_lampo = 1.0
	_lampo = maxf(0.0, _lampo - delta * 2.4)
	var lampo := _lampo * (0.6 + 0.4 * sin(_lampo * 40.0))
	var k := smoothstep(0.2, 1.1, livello)
	if vetro:
		vetro.set_shader_parameter(&"livello", livello)
		vetro.set_shader_parameter(&"pendenza", deg_to_rad(g))
		vetro.set_shader_parameter(&"lampo", lampo)
		vetro.set_shader_parameter(&"nastro", _nastro)
	for f in fari:
		f.light_color = BLU.lerp(VERDE, k)
		f.light_energy = energia * lerpf(1.0, 0.36, k) * (1.0 + lampo * 2.2) * fattore * (0.65 if controluce else 1.0)
