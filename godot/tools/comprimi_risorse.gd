extends SceneTree
## Riscrive compressi (zstd, senza perdita) i .res dati: il pacchetto di Godot non comprime niente da solo, e la luce cotta
## salvata senza FLAG_COMPRESS pesava 41 MB in piu'. Prima di scrivere sopra rilegge la copia e confronta ogni proprieta'.
## Serve il renderer vero: con --headless i dati della luce si rileggono vuoti e si salverebbe un file vuoto.
##   xvfb-run -a godot --path godot --rendering-driver vulkan --script res://tools/comprimi_risorse.gd -- res://scenes/sala/gi/sala.res [altri]

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("serve il renderer: vedi in cima al file")
		quit(2)
		return
	var male := 0
	for f in OS.get_cmdline_user_args():
		var r := ResourceLoader.load(f, "", ResourceLoader.CACHE_MODE_IGNORE)
		var copia := f.get_basename() + "_prova_compressa.res"
		var prima := FileAccess.get_file_as_bytes(f).size()
		if r == null or ResourceSaver.save(r, copia, ResourceSaver.FLAG_COMPRESS) != OK:
			male += 1
			printerr("NO  ", f, " non si legge o non si scrive")
			continue
		var c := ResourceLoader.load(copia, "", ResourceLoader.CACHE_MODE_IGNORE)
		var uguali := c != null and c.get_class() == r.get_class()
		var quante := 0
		for p in r.get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE and not p["name"] in ["resource_path", "resource_local_to_scene", "script"]:
				quante += 1
				uguali = uguali and var_to_bytes(r.get(p["name"])) == var_to_bytes(c.get(p["name"]))
		var uid := ResourceLoader.get_resource_uid(f)
		var dopo := FileAccess.get_file_as_bytes(copia)
		DirAccess.remove_absolute(copia)
		if not uguali or quante == 0:
			male += 1
			printerr("NO  ", f, " riletto non e' uguale: resta com'era")
			continue
		if dopo.size() < prima:
			var w := FileAccess.open(f, FileAccess.WRITE)
			w.store_buffer(dopo)
			w.close()
			if uid != ResourceUID.INVALID_ID:
				ResourceSaver.set_uid(f, uid)
		print("ok  %s: %.1f -> %.1f MB, %d proprieta' uguali, uid %s" % [f, prima / 1e6, FileAccess.get_file_as_bytes(f).size() / 1e6, quante,
				"tenuto" if ResourceLoader.get_resource_uid(f) == uid else "CAMBIATO"])
	quit(1 if male else 0)
