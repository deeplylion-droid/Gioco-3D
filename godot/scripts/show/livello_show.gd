class_name LivelloShow
extends Node3D
## La vasca dello show come livello a sé (partenza F9 «Vasca dello show», prove e collaudo): l'ambiente della zona e la zona
## nel suo posto del mondo. Il giocatore è nella scena; dove riparte lo dice l'istantanea.


func _ready() -> void:
	var we := WorldEnvironment.new()
	we.name = "Ambiente"
	we.environment = ambiente()
	add_child(we)
	move_child(we, 0)
	# (chi apre la scena da sola, senza istantanea: la notte del capitolo, col blackout)
	await get_tree().process_frame
	await get_tree().process_frame
	if GameState.luci != GameState.Luci.BLACKOUT:
		GameState.imposta_luci(GameState.Luci.BLACKOUT)


## L'ambiente della zona: quello della sala senza cielo, coi neri che si leggono appena e la foschia dei fari.
static func ambiente() -> Environment:
	var e := (load("res://assets/env/sala_environment.tres") as Environment).duplicate() as Environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0)
	e.sky = null
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.16, 0.24, 0.42)
	e.ambient_light_energy = 0.10
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.volumetric_fog_density = 0.012
	return e
