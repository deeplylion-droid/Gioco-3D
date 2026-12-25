class_name PosaAlternativa
extends Node
## Le altre pose possibili di un oggetto che c'è già: la sedia girata verso la porta, l'orsacchiotto sullo sdraio. Si
## mette come figlia dell'oggetto; le pose sono Marker3D figli (dove e come deve stare l'oggetto), oppure dal codice:
##
##   var pa := PosaAlternativa.new()
##   pa.pose = [Transform3D(Basis(Vector3.UP, PI), sedia.position)]     # nello spazio del genitore dell'oggetto
##   sedia.add_child(pa)
##
## Cambia solo quando il giocatore non vede né l'oggetto dov'è né il posto dove va (Vista.vede). La posa 0 è quella di
## partenza. Resta dopo un checkpoint. Una posa alternativa passa il controllo di posizionamento come tutte: appoggiata,
## mai sulla strada, mai davanti a porte e pulsanti; e i corpi solidi dell'oggetto si muovono con lui, quindi si sceglie un
## posto dove non chiudono un passaggio.

signal cambiata(indice: int)

## L'oggetto (vuoto: il genitore).
@export var oggetto: NodePath
## In più dei Marker3D figli.
@export var pose: Array[Transform3D] = []
## Il giocatore non deve essere più vicino di così (m), nemmeno di spalle.
@export var distanza_minima := 2.0

var indice := 0
var _tutte: Array[Transform3D] = []


func _ready() -> void:
	add_to_group(&"posa_alternativa")
	add_to_group(&"persist")
	var o := nodo()
	if o == null:
		push_warning("PosaAlternativa senza oggetto: %s" % get_path())
		return
	_tutte = [o.transform]
	_tutte.append_array(pose)
	for f in get_children():
		if f is Marker3D:
			# (figlio di un Node senza posizione: la sua trasformazione vale nello spazio del genitore dell'oggetto)
			_tutte.append((f as Marker3D).transform)


func nodo() -> Node3D:
	return (get_node_or_null(oggetto) if not oggetto.is_empty() else get_parent()) as Node3D


func quante() -> int:
	return _tutte.size()


## Vero se adesso può passare alla posa [param i] (di serie la prossima) senza che nessuno se ne accorga.
func si_puo(i := indice + 1) -> bool:
	var o := nodo()
	if o == null or not o.is_inside_tree() or i < 0 or i >= _tutte.size() or i == indice:
		return false
	var qui := Vista.ingombro(o)
	var la := _nel_mondo(i) * o.global_transform.affine_inverse() * qui
	var g := GameState.player
	if g and is_instance_valid(g):
		for s: AABB in [qui, la]:
			if _distanza(s, g.global_position) < distanza_minima:
				return false
	return not Vista.vede_scatola(qui, o) and not Vista.vede_scatola(la, o)


## Passa alla posa [param i] se si può; altrimenti non fa niente e risponde falso.
func cambia(i := indice + 1) -> bool:
	if not si_puo(i):
		return false
	metti(i)
	return true


## Mette la posa senza controllare chi guarda: ripartenze, prove, controllo di posizionamento.
func metti(i: int) -> void:
	var o := nodo()
	if o == null or i < 0 or i >= _tutte.size():
		return
	indice = i
	o.transform = _tutte[i]
	cambiata.emit(i)


func save_state() -> Dictionary:
	return {"posa": indice}


func load_state(data: Dictionary) -> void:
	metti(int(data.get("posa", 0)))


func _nel_mondo(i: int) -> Transform3D:
	var p := nodo().get_parent() as Node3D
	return p.global_transform * _tutte[i] if p else _tutte[i]


static func _distanza(s: AABB, p: Vector3) -> float:
	return p.distance_to(p.clamp(s.position, s.end))
