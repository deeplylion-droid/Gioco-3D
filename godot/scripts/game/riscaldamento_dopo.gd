class_name RiscaldamentoDopo
extends Node
## I materiali campione rimasti quando la schermata di caricamento non poteva più aspettare (RiscaldamentoShader, il tetto): si preparano a
## gioco avviato, uno per volta. Non si disegna niente: la sfera sta in un mondo suo che nessuna camera guarda, il motore la conta e ne
## mette in coda le pipeline nei suoi thread. Finito, se ne va; al titolo pure.
## Due regole, perché le pipeline nei thread passano davanti a tutto: finché c'è la schermata di caricamento si sta fermi (la sala si legge
## coi soli thread rimasti), e il prossimo parte solo quando i thread hanno finito con quello di prima.

## Ogni quanto uno nuovo, al più presto (s), e quanto resta la sfera (s).
const OGNI := 0.25
const RESTA := 2.0
const CARICAMENTO := "res://scenes/ui/caricamento.tscn"

var _coda: Array[Material] = []
var _mondo: SubViewport
var _sfera: SphereMesh
var _vive: Array = []
var _t := 0.0
## L'ultimo materiale non ha ancora il suo segno; i fotogrammi da quando è comparso; il segno nella fila dei thread (-1: nessuno).
var _da_segnare := false
var _fotogrammi := 0
var _segno := -1


static func prosegui(albero: SceneTree, resto: Array[Material]) -> void:
	var d := albero.root.get_node_or_null(^"RiscaldamentoDopo") as RiscaldamentoDopo
	if d == null:
		d = RiscaldamentoDopo.new()
		d.name = "RiscaldamentoDopo"
		albero.root.add_child.call_deferred(d)
	d._coda.append_array(resto)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mondo = SubViewport.new()
	_mondo.size = Vector2i(2, 2)
	_mondo.own_world_3d = true
	_mondo.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_mondo)
	_sfera = SphereMesh.new()
	_sfera.radial_segments = 8
	_sfera.rings = 4


func _process(delta: float) -> void:
	_t += delta
	_fotogrammi += 1
	while not _vive.is_empty() and _t - float(_vive[0][1]) > RESTA:
		(_vive.pop_front()[0] as Node).queue_free()
	var s := get_tree().current_scene
	var dove := s.scene_file_path if s else CARICAMENTO
	if dove.ends_with("menu_principale.tscn"):
		queue_free()
		return
	var libero := _libero()
	if _coda.is_empty():
		if _vive.is_empty() and libero:
			queue_free()
		return
	if dove == CARICAMENTO or not libero or (not _vive.is_empty() and _t - float(_vive[-1][1]) < OGNI):
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _sfera
	mi.material_override = _coda.pop_front()
	_mondo.add_child(mi)
	_vive.append([mi, _t])
	_da_segnare = true
	_fotogrammi = 0


## I thread hanno finito con l'ultimo materiale. Il motore lo mette in coda disegnando il fotogramma dopo; poi va un segno in fondo alla
## stessa fila, e quando il segno passa si può andare avanti.
func _libero() -> bool:
	if _da_segnare and _fotogrammi >= 2:
		_da_segnare = false
		_segno = WorkerThreadPool.add_task(_niente, true, "RiscaldamentoDopo: segno")
	if _segno >= 0 and WorkerThreadPool.is_task_completed(_segno):
		WorkerThreadPool.wait_for_task_completion(_segno)
		_segno = -1
	return not _da_segnare and _segno < 0


func _exit_tree() -> void:
	if _segno >= 0 and WorkerThreadPool.is_task_completed(_segno):
		WorkerThreadPool.wait_for_task_completion(_segno)
		_segno = -1


static func _niente() -> void:
	pass
