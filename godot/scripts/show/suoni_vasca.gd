class_name SuoniVasca
extends RefCounted
## I suoni della vasca dello show (assets_src/show/genera_show.py), fuori dal catalogo comune: un lettore 3D che si libera da
## solo, sul bus degli effetti, col riverbero già dentro il file.

const CARTELLA := "res://assets/show/suoni/"


static func suona(nome: String, dove: Vector3, volume_db := 0.0, tono := 1.0) -> AudioStreamPlayer3D:
	var albero := Engine.get_main_loop() as SceneTree
	var f := CARTELLA + nome + ".ogg"
	if albero == null or albero.current_scene == null or not ResourceLoader.exists(f):
		if not ResourceLoader.exists(f):
			push_warning("SuoniVasca: manca " + nome)
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = load(f)
	p.volume_db = volume_db + Audio.ALZA_COSE
	p.pitch_scale = tono
	p.unit_size = 10.0
	p.max_distance = 70.0
	p.bus = &"Effetti" if AudioServer.get_bus_index(&"Effetti") >= 0 else &"Master"
	p.finished.connect(p.queue_free)
	albero.current_scene.add_child(p)
	p.global_position = dove
	p.play()
	return p
