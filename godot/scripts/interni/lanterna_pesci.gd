class_name LanternaPesci
extends Node3D
## La lanterna della tana: il barattolo bucato gira piano attorno alla lampadina e sui muri nuotano ombre di pesci. Il carillon
## suona la sigla e si ferma prima dell'ultima nota. La prima cosa calda del gioco (docs/visione/reparti/interni.md, 8).

const GIRI := 0.055        # al secondo

var barattolo: Node3D
var luce: OmniLight3D
## Per gli scatti: ferma.
var ferma := false


func prepara(ambienti: Node3D) -> void:
	barattolo = ambienti.find_child("lanterna", true, false) as Node3D
	if barattolo == null:
		return
	luce = OmniLight3D.new()
	luce.name = "LuceLanterna"
	luce.light_color = Color(1.0, 0.64, 0.30)
	luce.light_energy = 20.0
	luce.omni_range = 6.0
	luce.omni_attenuation = 0.65
	luce.light_size = 0.0
	luce.shadow_enabled = true
	luce.light_volumetric_fog_energy = 0.25
	luce.light_specular = 0.3
	# i pesci sono nel proiettore della luce: con le ombre vere della latta, a sette centimetri dalla lampadina, la mappa
	# delle ombre li faceva a gradini. La luce gira col barattolo.
	luce.light_projector = load("res://assets/interni/texture/lanterna_pesci.png")
	luce.set_meta(&"grafica_priorita_ombra", 0)
	add_child(luce)
	luce.global_position = barattolo.global_position + Vector3(0, 0.075, 0)
	(barattolo as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# la base e la lampadina non devono farle ombra
	var base := ambienti.find_child("lanterna_base", true, false) as GeometryInstance3D
	if base:
		base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := Audio.crea_loop(&"carillon_lanterna_loop", barattolo)
	if l:
		l.volume = 0.55


func _process(delta: float) -> void:
	if barattolo and not ferma:
		barattolo.rotate_y(TAU * GIRI * delta)
		luce.rotate_y(TAU * GIRI * delta)
