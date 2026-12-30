extends Node
## Quanto ci mette il gioco ad accendersi: motore, autoload e tutto quello che gli autoload si portano dietro (niente di questo script: non
## nomina nessuna classe del gioco). Poi il menu, e gli script letti fin lì. Uso: prova.sh <squadra> accensione 60 misura_accensione.gd

func _ready() -> void:
	print("ACCENSIONE: autoload pronti a %d ms" % Time.get_ticks_msec())
	var t := Time.get_ticks_msec()
	var ps := load("res://scenes/ui/menu_principale.tscn") as PackedScene
	print("ACCENSIONE: menu letto in %d ms" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	var m := ps.instantiate()
	add_child(m)
	print("ACCENSIONE: menu in scena in %d ms" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	load("res://scenes/ui/caricamento.tscn")
	print("ACCENSIONE: schermata di caricamento letta in %d ms" % (Time.get_ticks_msec() - t))
	get_tree().quit()
