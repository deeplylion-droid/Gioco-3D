class_name RiscaldamentoDopo
extends Node
## I materiali campione rimasti quando la schermata di caricamento non poteva più aspettare (RiscaldamentoShader, il tetto): si preparano a
## gioco avviato, uno ogni tanto. Non si disegna niente: la sfera sta in un mondo suo che nessuna camera guarda, il motore la conta e ne
## mette in coda le pipeline nei suoi thread. Finito, se ne va; al titolo pure.

## Ogni quanto uno nuovo (s), e quanto resta la sfera (s).
const OGNI := 0.25
const RESTA := 2.0

var _coda: Array[Material] = []
var _mondo: SubViewport
var _sfera: SphereMesh
var _vive: Array = []
var _t := 0.0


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
	while not _vive.is_empty() and _t - float(_vive[0][1]) > RESTA:
		(_vive.pop_front()[0] as Node).queue_free()
	var s := get_tree().current_scene
	if s and s.scene_file_path.ends_with("menu_principale.tscn"):
		queue_free()
		return
	if _coda.is_empty():
		if _vive.is_empty():
			queue_free()
		return
	if not _vive.is_empty() and _t - float(_vive[-1][1]) < OGNI:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _sfera
	mi.material_override = _coda.pop_front()
	_mondo.add_child(mi)
	_vive.append([mi, _t])
