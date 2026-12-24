class_name ImpattiGetto
extends Node
## Che cosa succede dove arriva l'acqua, materia per materia: il suono dell'attacco, e la forma del ventaglio (la legge
## GettoPotente). Una tabella sola. Il nodo è figlio di WaterPack e ascolta jet_hit: suona quando il getto arriva
## su una cosa nuova (o ci torna dopo una pausa), non a ogni goccia; il colpo suona più forte del filo.

## suono, ogni quanto al più (s), poi il ventaglio: quanti schizzi, larghezza (gradi), rivoli, nebbia, gocce che restano.
const TABELLA := {
	&"metallo": {"suono": &"getto_su_metallo", "ogni": 0.9, "schizzi": 1.25, "apre": 82.0, "rivoli": 1.0, "nebbia": 1.2},
	&"grata": {"suono": &"getto_su_grata", "ogni": 0.6, "schizzi": 0.6, "apre": 45.0, "rivoli": 0.2, "nebbia": 0.7},
	&"vetro": {"suono": &"getto_su_vetro", "ogni": 0.7, "schizzi": 0.55, "apre": 86.0, "rivoli": 2.0, "nebbia": 0.5},
	&"piastrella": {"suono": &"getto_su_piastrella", "ogni": 0.5, "schizzi": 1.0, "apre": 75.0, "rivoli": 1.0, "nebbia": 1.0},
	&"cemento": {"suono": &"getto_su_piastrella", "ogni": 0.6, "schizzi": 0.8, "apre": 65.0, "rivoli": 0.6, "nebbia": 1.0, "tono": 0.72},
	&"legno": {"suono": &"getto_su_tessuto", "ogni": 0.5, "schizzi": 0.8, "apre": 60.0, "rivoli": 0.6, "nebbia": 0.8, "tono": 1.35},
	&"gomma": {"suono": &"getto_su_gomma", "ogni": 0.45, "schizzi": 1.1, "apre": 55.0, "rivoli": 0.7, "nebbia": 0.8},
	&"scivolo": {"suono": &"getto_su_gomma", "ogni": 0.6, "schizzi": 0.9, "apre": 70.0, "rivoli": 0.8, "nebbia": 0.8, "tono": 0.7},
	&"tessuto": {"suono": &"getto_su_tessuto", "ogni": 0.4, "schizzi": 0.3, "apre": 40.0, "rivoli": 0.7, "nebbia": 0.35},
	&"lei": {"suono": &"getto_su_lei", "ogni": 0.7, "schizzi": 1.2, "apre": 70.0, "rivoli": 1.0, "nebbia": 1.4, "rosa": 0.65},
	&"acqua": {"suono": &"", "ogni": 1.0, "schizzi": 1.0, "apre": 60.0, "rivoli": 0.0, "nebbia": 1.0},
}
const ALTRO := &"piastrella"
## Se l'acqua manca da qui per tanto (s), tornando suona di nuovo.
const PAUSA := 0.35

## La materia colpita adesso, per la grafica.
var materia := ALTRO

var _pack: WaterPack
var _cosa := 0
var _t := 0.0
var _ultimo := -10.0
var _suonato := {}


func _init(p: WaterPack) -> void:
	name = "ImpattiGetto"
	_pack = p
	p.jet_hit.connect(_su_colpo)


func _physics_process(delta: float) -> void:
	_t += delta


static func riga(m: StringName) -> Dictionary:
	return TABELLA.get(m, TABELLA[ALTRO])


func _su_colpo(cosa: Object, punto: Vector3, normale: Vector3) -> void:
	var m := Superfici.di(cosa, normale)
	materia = m if TABELLA.has(m) else ALTRO
	var id := cosa.get_instance_id() if cosa else 0
	var nuova := id != _cosa or _t - _ultimo > PAUSA
	_cosa = id
	_ultimo = _t
	if not nuova:
		return
	var r := riga(materia)
	if r.suono == &"" or _t - float(_suonato.get(materia, -10.0)) < float(r.ogni):
		return
	_suonato[materia] = _t
	var forte := 0.0 if _pack.colpo_recente() else -7.0
	Audio.suona(r.suono, punto, forte, float(r.get("tono", 1.0)))
