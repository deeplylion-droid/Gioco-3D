class_name RollioInterni
extends RefCounted
## Il rollio della nave per gli interni, in un punto solo. Quando c'è [code]NaveViva[/code] (squadra atmosfera) si legge
## da lei; fino ad allora un segnaposto con la stessa forma: angolo in gradi, periodo circa 9 s, con le onde grosse che
## arrivano a gruppi. Positivo = la nave pende verso est (x della zona cresce verso il basso).

const PERIODO := 9.0
const AMPIEZZA := 3.0

## Per le prove e gli scatti: se non è NAN, l'angolo è fermo a questo valore.
static var fermo := NAN


static func _nave() -> Node:
	var albero := Engine.get_main_loop() as SceneTree
	return albero.root.get_node_or_null(^"NaveViva") if albero else null


## L'angolo di adesso, in gradi.
static func angolo() -> float:
	if not is_nan(fermo):
		return fermo
	var n := _nave()
	if n:
		if n.has_method(&"rollio"):
			return float(n.call(&"rollio"))
		if &"rollio" in n:
			return float(n.get(&"rollio"))
	return a_tempo(Time.get_ticks_msec() / 1000.0)


## Il segnaposto all'istante [param t] (secondi).
static func a_tempo(t: float) -> float:
	var gruppo := 0.72 + 0.28 * sin(t * TAU / 47.0)
	return AMPIEZZA * gruppo * (sin(t * TAU / PERIODO) + 0.18 * sin(t * TAU / (PERIODO * 0.47) + 1.3))
