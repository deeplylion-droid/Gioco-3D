extends Node
## La settima sedia: mai alla prima partita, mai se lei non ti ha ancora preso; poi sempre. I due video durano uguale.


func _ready() -> void:
	SecondaVolta.file = "user://apertura_prova.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SecondaVolta.file))
	var guai := 0
	guai += _se(SecondaVolta.spot("A") != "A", "prima partita")
	guai += _se(SecondaVolta.spot("A") != "A", "seconda partita, mai preso")
	SecondaVolta.preso()
	guai += _se(SecondaVolta.spot("A") != SecondaVolta.VIDEO_B, "preso: la sedia dev'essere occupata")
	SecondaVolta.settima_sedia = false
	guai += _se(SecondaVolta.spot("A") != "A", "interruttore")
	SecondaVolta.settima_sedia = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SecondaVolta.file))
	SecondaVolta.preso()
	guai += _se(SecondaVolta.spot("A") != "A", "preso senza aver mai visto lo spot (Continua)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SecondaVolta.file))
	print("TEST SECONDA VOLTA: %s" % ("OK" if guai == 0 else "%d ERRORI" % guai))
	get_tree().quit(1 if guai else 0)


func _se(male: bool, che: String) -> int:
	if male:
		printerr("ERRORE ", che)
	return 1 if male else 0
