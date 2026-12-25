extends SceneTree
## Comprime in BC7 gli strati fatti da assets_src/superfici/genera_biblioteca.py e li salva in addons/superfici/strati/.
## Un file per strato: chi cambia uno strato cambia un file solo. Serve il renderer ACCESO (in --headless BC7 esce vuoto):
##   xvfb-run -a godot --path godot --rendering-driver vulkan --script res://addons/superfici/comprimi_biblioteca.gd -- <cartella> [indici]

func _initialize() -> void:
	_fai.call_deferred()


func _fai() -> void:
	var a := OS.get_cmdline_user_args()
	var solo := a.slice(1)
	var errori := 0
	for i in Superfici.STRATI.size():
		if not solo.is_empty() and not str(i) in solo:
			continue
		for q in ["a", "b"]:
			errori += _uno("%s/%s_%02d.png" % [a[0], q.to_upper(), i], "%s_%02d" % [q, i], Image.COMPRESS_BPTC, q == "b")
	if solo.is_empty() or "maschere" in solo:
		for m in ["colature", "rumore", "fili"]:
			errori += _uno("%s/M_%s.png" % [a[0], m], m, Image.COMPRESS_BPTC, false, m != "fili")
	print("biblioteca: errori ", errori)
	quit(1 if errori else 0)


func _uno(da: String, nome: String, modo: Image.CompressMode, normali: bool, maschera := false) -> int:
	var im := Image.load_from_file(da)
	if im == null:
		printerr("manca ", da)
		return 1
	if maschera:
		im.convert(Image.FORMAT_L8)
		im.generate_mipmaps()
	else:
		im.generate_mipmaps(false)
		if im.compress(modo, Image.COMPRESS_SOURCE_GENERIC if normali else Image.COMPRESS_SOURCE_SRGB) != OK or im.get_data_size() < 1000000:
			printerr("compressione fallita: ", da)
			return 1
	return 0 if ResourceSaver.save(im, "res://addons/superfici/strati/%s.res" % nome, ResourceSaver.FLAG_COMPRESS) == OK else 1
