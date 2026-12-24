class_name CrescitaDiLei
extends Node
## Le trecce di lei crescono solo quando nessuno guarda. Un nodo per zona:
##   var c := CrescitaDiLei.nuova(self, "tecnici/sala_pompe", 0.10, [AABB(...)])   # dove sono le trecce, nel mondo
##   c.fino_a(0.30)     # d'ora in poi cresce, un pezzetto ogni volta che ti volti
## Li guardi e stanno fermi. Ti volti, torni a guardare: sono arrivati alla maniglia.

## Quanto puo' crescere in una volta sola che non guardi, e in un secondo.
const PEZZO := 0.06
const AL_SECONDO := 0.03

var zona := ""
var valore := 0.0
var scatole: Array[AABB] = []
var _meta := 0.0
var _di_questa_volta := 0.0
var _attesa := 0.0


static func nuova(genitore: Node, zona_: String, quanto: float, dove: Array[AABB]) -> CrescitaDiLei:
	var c := CrescitaDiLei.new()
	c.name = "CrescitaDiLei"
	c.zona = zona_
	c.valore = quanto
	c._meta = quanto
	c.scatole = dove
	genitore.add_child(c)
	Superfici.presenza(zona_, quanto)
	c.set_process(false)
	return c


func fino_a(quanto: float) -> void:
	_meta = maxf(_meta, quanto)
	set_process(valore < _meta)


func _process(delta: float) -> void:
	_attesa += delta
	if _attesa < 0.25:           # quattro volte al secondo bastano
		return
	var passato := _attesa
	_attesa = 0.0
	if _la_vede():
		_di_questa_volta = 0.0
		return
	if _di_questa_volta >= PEZZO:
		return
	var p := minf(AL_SECONDO * passato, minf(PEZZO - _di_questa_volta, _meta - valore))
	_di_questa_volta += p
	valore += p
	Superfici.presenza(zona, valore)
	if valore >= _meta - 0.0001:
		set_process(false)


func _la_vede() -> bool:
	for s in scatole:
		if Vista.vede_scatola(s):
			return true
	return false
