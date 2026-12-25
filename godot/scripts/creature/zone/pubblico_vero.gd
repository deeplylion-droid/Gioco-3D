class_name PubblicoVero
extends Node3D
## I quattro veri in mezzo al pubblico di cartone (vasca dello show, 7): rosso, verde, viola e blu, seduti, dondolano a tempo con la sigla.
## Quando la musica smette si fermano tutti nello stesso istante, storti com'erano. Poi, appena non li guardi, hanno la testa verso di te. Non fanno
## altro e non si alzano mai. I posti li dà la zona ([method metti]): l'origine è il piano del sedile, la faccia verso +Z.

const CHI: Array[StringName] = [&"rosso", &"verde", &"viola", &"blu"]
## Quattro battiti ogni 2,5 s: la sigla rovinata, 96 al minuto (seduto_dondola).
const BPM := 96.0

var quattro: Array[Bambino] = []
var suona := false
var _guarda := false


## [param posti]: fino a quattro Transform3D (locali). Rimettibile.
func metti(posti: Array) -> void:
	for b in quattro:
		b.queue_free()
	quattro.clear()
	for i in mini(posti.size(), CHI.size()):
		quattro.append(Presenze.crea(self, CHI[i], &"seduto_dondola", posti[i]))
	musica(suona)


## La sigla va (a [param bpm]) o si è fermata.
func musica(va: bool, bpm := BPM) -> void:
	suona = va
	for b in quattro:
		for ap in b._player_anim:
			ap.speed_scale = bpm / BPM if va else 0.0
		if va:
			b.fissa(Vector3.INF)
	_guarda = false


func _process(_delta: float) -> void:
	if suona or _guarda or quattro.is_empty():
		return
	var cam := Vista.camera()
	if cam == null:
		return
	for b in quattro:
		if Vista.scatola_inquadrata(cam, AABB(b.global_position - Vector3(0.5, 0.4, 0.5), Vector3(1.0, 1.6, 1.0)), 6.0):
			return
	_guarda = true
	for b in quattro:
		b.fissa(cam.global_position)
