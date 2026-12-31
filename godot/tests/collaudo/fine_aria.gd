extends "res://tests/collaudo/fine_ripartenze.gd"
## Che aria ha la camera (esposizione, nebbia, cielo) dopo «Continua» e dopo ogni morte: deve essere la stessa nello stesso posto. Stessi
## argomenti di fine_ripartenze.gd; senza schermo basta modo=righe.

var _viste := {}


## Con occhio=1, senza schermo: nell'albero c'è già la camera nascosta del caricamento (OcchioVuoto, che senza schermo non nasce), col suo
## mondo e il suo ambiente. Come nel gioco vero se ne va dopo che la sala si vede.
func _run() -> void:
	if a.get("occhio", "0") == "1":
		var v := SubViewport.new()
		v.name = "OcchioVuoto"
		v.own_world_3d = true
		get_tree().root.add_child(v)
		var we := WorldEnvironment.new()
		we.environment = RiscaldamentoShader.ambiente()
		v.add_child(we)
	await super()


func _guarda(nome: String, secondi: float) -> void:
	_scrivi(nome + " (appena arrivati)")
	await super(nome, secondi)
	var v := get_tree().root.get_node_or_null(^"OcchioVuoto")
	if v and a.get("occhio", "0") == "1":
		v.free()
	_scrivi(nome)
	var cam := get_viewport().get_camera_3d()
	check(cam != null and PassaggioAria._che_si_vede(cam) != null, "%s: il mondo ha un ambiente (cielo, nebbia, esposizione)" % nome)


func _scrivi(nome: String) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		check(false, "%s: c'è una camera" % nome)
		return
	var mondo := cam.get_world_3d().environment
	print("ARIA %s in %s; albero in pausa %s, sala ancora in costruzione %s" % [nome, cam.global_position.snappedf(0.1), get_tree().paused, CodaSala.attiva])
	print("   della camera: ", _dice(cam.environment))
	print("   del mondo:    ", _dice(mondo))
	print("   occhio della camera: ", _occhio(cam.attributes), "; del mondo: ", _occhio(cam.get_world_3d().camera_attributes))
	for w: WorldEnvironment in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		print("   ambiente nell'albero: %s, stesso mondo %s: %s" % [w.get_path(), w.get_viewport().find_world_3d() == cam.get_world_3d(), _dice(w.environment)])
	for n in get_tree().root.find_children("*", "", true, false):
		var s := n.get_script() as Script
		if s and (s.resource_path.ends_with("look_interni.gd") or s.resource_path.ends_with("look_tecnici.gd")):
			print("   %s: dentro %s, prima %s" % [n.get_path(), n.get("_dentro"), _dice(n.get("_cam_env_prima"))])
			if n.get("_zone") is Array:
				for z: AABB in n.get("_zone"):
					if z.has_point(cam.global_position):
						print("      sta nella zona ", z)
			elif n.get("_zona") is AABB:
				print("      zona ", n.get("_zona"), " ci sta ", (n.get("_zona") as AABB).has_point(cam.global_position))
	var ora := _dice(PassaggioAria._che_si_vede(cam))
	var dove := str(cam.global_position.snappedf(0.5))
	check(not _viste.has(dove) or _viste[dove] == ora, "%s: la stessa aria di prima" % nome)
	_viste[dove] = ora


func _occhio(c: CameraAttributes) -> String:
	return "nessuno" if c == null else "moltiplica %.2f automatico %s %s" % [c.exposure_multiplier, c.auto_exposure_enabled, c.resource_path.get_file()]


func _dice(e: Environment) -> String:
	if e == null:
		return "nessuna (quella del mondo)"
	return "sfondo %d energia %.2f esposizione %.2f ambiente %.2f nebbia %.3f lunga %.0f %s" % [e.background_mode, e.background_energy_multiplier,
		e.tonemap_exposure, e.ambient_light_energy, e.volumetric_fog_density, e.volumetric_fog_length, e.resource_path.get_file()]
