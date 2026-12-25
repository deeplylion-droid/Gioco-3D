extends "res://tests/collaudo/scatti_fiume_stupore.gd"
## Il bagnino negli arrivi del fiume, nel fiume vero e da seduti sulla ciambella: la mano sul bordo, le tre figure prima del bivio 3 nella
## luce della lucina, le unghie in cima alla chiusa calata. Uso come scatti_fiume_stupore.gd, coi nomi: mano, spalle, fronte, braccia, unghie.


func _nomi_extra() -> Dictionary:
	SqualoFiume.unghie_alla_chiusa = true
	return {"mano": _mano, "spalle": _davanti.bind(0), "fronte": _davanti.bind(1), "braccia": _davanti.bind(2), "unghie": _unghie, "bagnino": _fila, "sedia": _sedia}


func _fila(nome: String) -> void:
	var t := _fiume.global_transform * BagninoInFila.posto()
	var ind := t.basis.z
	var dx := -t.basis.x          # (la destra di chi arriva)
	await _in_piedi(nome + "_lontano", t.origin - ind * 7.5 + dx * 0.2 + Vector3.UP * 1.6, t.origin + Vector3.UP * 1.2, 6.0)
	await _in_piedi(nome + "_vicino", t.origin - ind * 2.8 - dx * 1.1 + Vector3.UP * 1.6, t.origin + Vector3.UP * 1.3, 14.0)
	await _in_piedi(nome + "_accanto", t.origin - ind * 0.3 - dx * 1.15 + Vector3.UP * 1.6, t.origin + ind * 0.5 + Vector3.UP * 1.35, 14.0)
	_p.visible = false
	await _in_piedi(nome + "_coda", t.origin - ind * 1.7 - dx * 1.2 + Vector3.UP * 1.9, t.origin - ind * 0.4 - dx * 0.4 + Vector3.UP * 0.7, 14.0)
	await _in_piedi(nome + "_mano", t.origin + ind * 1.0 - dx * 1.7 + Vector3.UP * 1.5, t.origin - dx * 0.4 + Vector3.UP * 0.7, 14.0)
	_p.visible = true
	await _in_piedi(nome + "_dopo", t.origin + ind * 5.0 - dx * 1.1 + Vector3.UP * 1.6, t.origin + Vector3.UP * 1.2, 14.0)


func _sedia(nome: String) -> void:
	var bag := _fiume.find_children("*", "BagninoInFila", true, false)[0] as BagninoInFila
	bag.squalo.free()
	bag._lascia_la_sedia()
	bag.sedia._t = 0.45
	var dove := bag.sedia.global_position
	var molo := (_fiume.get_node(^"Marker/Imbarco") as Node3D).global_position
	await _in_piedi(nome + "_dal_molo", molo + Vector3.UP * 1.6, dove + Vector3.UP * 1.2, 4.0)
	await _in_piedi(nome + "_a_meta", molo.lerp(dove, 0.5) + Vector3.UP * 1.6, dove + Vector3.UP * 1.2, 4.0)


func _arrivi() -> FiumeArrivi:
	return _fiume.giostra.arrivi


func _guarda(dove: Vector3) -> void:
	_p.look_at_point(dove)
	_fl._porta_giocatore()


func _mano(nome: String) -> void:
	await _seduto(nome + "_senza", "Giusto1", 16.0, -60.0, -30.0, 3.0, 4)
	var ar := _arrivi()
	ar._lato = _fl.tratto.direzione(_fl.s).cross(Vector3.UP).normalized()
	_fl.squalo.arriva(FiumeArrivi.Arrivo.MANO, Transform3D(Basis.looking_at(-ar._lato, Vector3.UP), ar.bordo()))
	_fl.squalo._posa_t = 1.0
	_guarda(ar.bordo())
	await _scatta(nome, 8)


func _davanti(nome: String, i: int) -> void:
	var l: Array = FiumeArrivi.LAMPI[i]
	var lungo: float = (_fl.get_node(^"Giusto2") as TrattoFiume).lunghezza()
	await _seduto(nome + "_senza", "Giusto2", lungo - l[0], 0.0, 0.0, l[0], 4)
	var t := _arrivi().posto_davanti(l[2])
	_fl.squalo.posa(l[1], t)
	_guarda(t.origin + Vector3.UP * 0.7)
	await _scatta(nome, 8)
	_fl.squalo.posa(&"")


func _unghie(nome: String) -> void:
	var lungo: float = (_fl.get_node(^"Giusto2") as TrattoFiume).lunghezza()
	(_fl.get_node(^"Paratia3") as ParatiaFiume).a_destra = false
	await _seduto(nome + "_senza", "Giusto2", lungo - 1.0, 0.0, 0.0, 3.0, 40)
	var t := _arrivi().dietro_la_chiusa()
	_fl.squalo.posa(&"unghie_chiusa", t)
	_guarda(t.origin + Vector3.UP * 1.5)
	await _scatta(nome, 8)
