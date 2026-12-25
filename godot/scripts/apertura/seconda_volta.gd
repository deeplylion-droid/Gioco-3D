class_name SecondaVolta
extends RefCounted
## La settima sedia (docs/visione/reparti/apertura.md, sezione 4): dalla seconda «Nuova partita», se lei ti ha già preso almeno
## una volta, nello spot la sedia vuota è occupata. Nessuno lo annuncia. Il conto sta in user://apertura.cfg.
## Ritorno: SecondaVolta.settima_sedia = false.

static var settima_sedia := true
static var file := "user://apertura.cfg"

const VIDEO_B := "res://assets/spot/spot_b.ogv"


static func _leggi() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(file)
	return c


## Lo spot da mostrare adesso ([param solito] di regola). [param conta]: è una partita nuova che comincia.
static func spot(solito: String, conta := true) -> String:
	var c := _leggi()
	var visti := int(c.get_value("spot", "visti", 0))
	var preso := bool(c.get_value("spot", "preso", false))
	if conta:
		c.set_value("spot", "visti", visti + 1)
		c.save(file)
	return VIDEO_B if settima_sedia and visti >= 1 and preso and ResourceLoader.exists(VIDEO_B) else solito


## Lei ti ha preso (si scrive una volta sola).
static func preso() -> void:
	var c := _leggi()
	if not bool(c.get_value("spot", "preso", false)):
		c.set_value("spot", "preso", true)
		c.save(file)
