class_name PassaggioAria
extends RefCounted
## L'aria di una stanza è l'ambiente della camera: esposizione, nebbia, luce ambiente, cielo. Passando da una stanza all'altra cambiava di
## colpo davanti agli occhi; qui ci mette [constant DURA] secondi, come gli occhi che si abituano. Se invece è la camera che salta (un'altra
## camera, un teletrasporto) cambia subito. La tiene chi dà l'aria a una zona:
##   var _aria := PassaggioAria.new()
##   _aria.segui(cam)                        # a ogni fotogramma, prima di decidere se si è dentro
##   _aria.passa(cam, ambiente)              # entrando; uscendo, quello che c'era prima (nullo: quello del mondo)
## Per sapere che aria ha davvero la camera, anche a metà strada, si chiede [method vera], non cam.environment.
## A metà strada la camera ha una copia tutta sua: gli ambienti delle stanze non si toccano.

const DURA := 0.9
## Oltre questi metri in un fotogramma è la camera che è saltata.
const SALTO := 1.5
## Le cose che sfumano. Gli effetti accesi o spenti e il rimbalzo sono subito quelli nuovi.
const SFUMA := ["tonemap_", "ambient_light_", "background_", "volumetric_fog_", "fog_", "ssao_", "ssil_"]
const VERA := &"aria_vera"

var _chi := 0
var _dove := Vector3.INF
var _saltata := true


func segui(cam: Camera3D) -> void:
	_saltata = cam.get_instance_id() != _chi or cam.global_position.distance_to(_dove) > SALTO
	_chi = cam.get_instance_id()
	_dove = cam.global_position


func passa(cam: Camera3D, verso: Environment) -> void:
	var da := _che_si_vede(cam)
	cam.environment = verso
	if is_instance_valid(Grafica):
		Grafica.aggiorna_environment()
	var a := _che_si_vede(cam)
	if _saltata or da == null or a == null or da == a:
		return
	# (il cielo, se ce l'ha uno solo dei due, sfuma da nero o a nero)
	var misto := (a if a.background_mode == Environment.BG_SKY or da.background_mode != Environment.BG_SKY else da).duplicate() as Environment
	misto.set_meta(VERA, [verso])
	var cambia: Array = []
	for q in misto.get_property_list():
		var nome: String = q["name"]
		if not q["type"] in [TYPE_FLOAT, TYPE_COLOR] or not SFUMA.any(func(i: String) -> bool: return nome.begins_with(i)):
			continue
		var x: Variant = _cielo(da) if nome == "background_energy_multiplier" else da.get(nome)
		var y: Variant = _cielo(a) if nome == "background_energy_multiplier" else a.get(nome)
		if x != y:
			cambia.append([nome, x, y])
	_mischia(0.0, misto, cambia)
	cam.environment = misto
	var t := cam.create_tween()
	t.tween_method(_mischia.bind(misto, cambia), 0.0, 1.0, DURA)
	t.tween_callback(func() -> void:
		if cam.environment == misto:
			cam.environment = verso)


## L'ambiente che [param cam] ha, o che sta per avere (nullo: quello del mondo).
static func vera(cam: Camera3D) -> Environment:
	var e := cam.environment
	return (e.get_meta(VERA) as Array)[0] if e and e.has_meta(VERA) else e


static func _mischia(k: float, misto: Environment, cambia: Array) -> void:
	for c: Array in cambia:
		misto.set(c[0], lerp(c[1], c[2], smoothstep(0.0, 1.0, k)))


static func _che_si_vede(cam: Camera3D) -> Environment:
	return cam.environment if cam.environment else cam.get_world_3d().environment


static func _cielo(e: Environment) -> float:
	return e.background_energy_multiplier if e.background_mode == Environment.BG_SKY else 0.0
