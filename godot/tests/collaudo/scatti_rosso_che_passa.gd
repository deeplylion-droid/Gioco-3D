extends "res://tests/collaudo/scatti_corridoio_fiume.gd"
## Il rosso che passa (risalita_fiume.md, 12): sei fotogrammi di un giro nel corridoio verso il fiume, dagli occhi del
## giocatore in fondo alla scala. Uso: come scatti_corridoio_fiume.gd, con «veloce» dopo la cartella.

func _scatto(nome: String, occhio: Vector3, punto: Vector3) -> void:
	if not nome.begins_with("1_") and not nome.begins_with("2_"):
		return
	_guarda(occhio, punto)
	var giri := get_tree().current_scene.find_children("*", "RossoChePassa", true, false)
	DirAccess.make_dir_recursive_absolute(_cartella)
	for k in (6 if nome.begins_with("1_") else 2):
		for g: RossoChePassa in giri:
			g.set_process(false)
			g.metti(fposmod(k / 6.0 + 0.04 + g.fase, 1.0))
		await _frames(8)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(_cartella.path_join("%s_%d.jpg" % [nome.substr(0, 1), k]), 0.9)
		print("scatto nero ", nome, k)
