extends Node
## La vignettatura (l'autore, 30 dicembre: «tutte e due»): leggera sempre, e il nero viene avanti dai bordi quando lei è
## vicina, a tempo col suo cuore. È un parametro del passaggio finale (post_processing.gdshader): non costa niente in più.
## Si spegne con l'opzione «Vignettatura». La crea Grafica.

## Quanto scurisce gli angoli a riposo; dove c'è la nebbia viola, che ha già la sua, meno.
const FORZA := 0.45
const FORZA_VIOLA := 0.30
## Sotto questa vicinanza di lei (LuceDiLei, 0..1) non si muove niente.
const DA := 0.12

var mat: ShaderMaterial
## Quanto è stretta adesso, 0..1 (per i test e gli scatti).
var stretta := 0.0
var _scritta := Vector2(-1.0, -1.0)


func _process(_delta: float) -> void:
	var v := smoothstep(DA, 1.0, LuceDiLei.vicinanza)
	var polso := 0.0 if Grafica.valore("riduci_lampi") else 0.10 * LuceDiLei.battito
	stretta = v * (0.90 + polso)
	var viola := Grafica.nebbia_viola.quanto if Grafica.nebbia_viola else 0.0
	var ora := Vector2(stretta, lerpf(FORZA, FORZA_VIOLA, viola))
	if ora.distance_squared_to(_scritta) < 0.000004:
		return
	_scritta = ora
	mat.set_shader_parameter(&"stretta", ora.x)
	mat.set_shader_parameter(&"forza_vignetta", ora.y)
