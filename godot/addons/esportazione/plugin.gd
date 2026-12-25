@tool
extends EditorPlugin
## Registra EsportaSenzaDoppioni (vedi esporta_senza_doppioni.gd) e le texture condivise fra i modelli (texture_comuni.gd).

var _esporta: EditorExportPlugin
var _comuni: EditorScenePostImportPlugin


func _enter_tree() -> void:
	_esporta = preload("res://addons/esportazione/esporta_senza_doppioni.gd").new()
	add_export_plugin(_esporta)
	_comuni = preload("res://addons/esportazione/texture_comuni.gd").new()
	add_scene_post_import_plugin(_comuni)


func _exit_tree() -> void:
	remove_export_plugin(_esporta)
	remove_scene_post_import_plugin(_comuni)
	_esporta = null
	_comuni = null
