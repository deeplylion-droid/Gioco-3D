class_name ZonaLuce
extends Node3D
## Non fa più niente: le schede di luce per zona non ci sono più (RegiaLuce non tocca l'ambiente). Resta finché le zone nuove
## (quinte, spettacolo, deposito, stazione, rapide) non tolgono la riga che la crea; poi il file si cancella.

var zona: StringName = &""
var priorita := 0
var schede: Dictionary[StringName, SchedaLuce] = {}
var scatole: Array[AABB] = []


static func nuova(nome: StringName, _scatola: AABB, _prio := 0) -> ZonaLuce:
	var z := ZonaLuce.new()
	z.zona = nome
	return z
