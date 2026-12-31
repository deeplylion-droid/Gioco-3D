extends "res://tests/regole_guarda.gd"
## Il film di una partita che si gioca da sola, come regole_guarda.gd, ma col disegno vero: entro [member vicino] metri dalla camera
## materiali, luci, ombre e nebbia sono quelli del gioco; il resto non si disegna (e le sue pipeline non si compilano: la memoria del
## renderer software non basta per tutto). Tre cose in più, anche senza schermo:
##   l'orologio parte quando si gioca (il caricamento non conta), così da= e a= dividono il film sempre negli stessi punti;
##   la spia: ogni cosa che compare o sparisce mentre è inquadrata, con distanza e misura (righe COMPARE e SPARISCE);
##   il nero: quando lo schermo è coperto e per quanto (righe NERO).

var vicino := 34.0
var scala := 0.6
var spia := true
## Vero: tutto disegnato svelto, come regole_guarda.gd (la partita intera coi materiali veri non sta nella memoria di quelle macchine).
var svelto := false
## Vero (con svelto): i materiali restano semplici, ma l'aria è quella del gioco (nebbia, riflessi, occlusione, alone).
var aria := false
## Dove si scatta più fitto: [da, a, ogni] in secondi.
var fitto: Array = []
## Si comincia a contare subito (le ripartenze guardano anche la fine del caricamento).
var da_subito := false

var _via := false
var _semplificate := {}
var _nero_da := -1.0
var _nero_chi := ""
var _t_nero := 0.0
var _viste := {}


func _enter_tree() -> void:
	super._enter_tree()
	if modo == "foto":
		get_viewport().scaling_3d_scale = scala
	get_tree().node_added.connect(_foto_vera)
	if spia:
		get_tree().node_added.connect(_spia_nodo)
		for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
			_spia_nodo(n)


func _secondi() -> float:
	return _tempo


func _si_gioca() -> bool:
	var c := get_tree().current_scene
	return _g() != null and not GameState.is_restoring() and c != null and c.scene_file_path.contains("sala_principale") \
			and get_tree().root.get_node_or_null(^"SogliaCaricamento") == null


## La foto ricordo si scatta in un mondo suo: finché c'è, il disegno resta acceso (lo schermo no), se no viene fuori della spazzatura.
func _foto_vera(n: Node) -> void:
	if modo == "foto" and n is SubViewport and String(n.name).begins_with("FotoRicordo"):
		print("  [%.1f s] la foto ricordo si scatta: disegno acceso" % _tempo)
		RenderingServer.render_loop_enabled = true
		n.tree_exiting.connect(func() -> void:
			if not _occupato:
				RenderingServer.render_loop_enabled = false)


var _t_visore := 0.0


## Le foto a schermo mettono in pausa finché non si preme un tasto: la strada automatica non lo preme, qui si chiudono dopo tre secondi.
func _chiudi_il_visore(delta: float) -> void:
	for n in get_tree().root.get_children():
		if n is CanvasLayer and n.get_script() and String((n.get_script() as Script).resource_path).ends_with("photo_viewer.gd"):
			_t_visore += delta
			if _t_visore > 3.0:
				_t_visore = 0.0
				print("  [%.1f s] la foto a schermo si chiude" % _tempo)
				n.call(&"chiudi")
			return
	_t_visore = 0.0


func _process(delta: float) -> void:
	if not _via:
		_via = da_subito or _si_gioca()
		if not _via:
			return
		print("  [via: %.0f s di orologio]" % ((Time.get_ticks_msec() - _t0) / 1000.0))
	_tempo += delta
	_t += delta
	_t_nero += delta
	_chiudi_il_visore(delta)
	if _t_nero >= 0.1:
		_t_nero = 0.0
		_guarda_il_nero()
	_tv += delta
	if _tv >= 0.5:
		_tv = 0.0
		var v := _vicini()
		if v != _vicini_prima:
			_vicini_prima = v
			_righe.append("%.1f\tVICINI\t%s\t%s" % [_secondi(), tappa, v])
	if modo == "foto":
		if _tempo > a + 1.0 and not _occupato:
			_occupato = true
			finisci()
			print("RISULTATO: %d scatti, 0 falliti" % _n)
			get_tree().quit(0)
			return
		var passo := ogni
		for f: Array in fitto:
			if _tempo >= float(f[0]) and _tempo < float(f[1]):
				passo = float(f[2])
		if _t >= passo and not _occupato:
			_t = 0.0
			if _tempo >= da and _tempo < a:
				_scatta("")
	elif _t >= ogni:
		_t = 0.0
		_righe.append(_stato())


# --- Il disegno vero, solo da vicino -------------------------------------------------------------------------------------------

func _svelto() -> void:
	if svelto:
		super._svelto()
		# (il fiato e la polvere vicino alla camera sono quadrati larghi un metro che lo shader rimpicciolisce: col materiale svelto
		# coprono tutta la vista)
		for n in get_tree().root.find_children("AriaVicina", "", true, false):
			for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
				RenderingServer.instance_set_visible(g.get_instance(), false)
		if aria:
			Grafica.aggiorna_environment()
			for v: FogVolume in get_tree().root.find_children("*", "FogVolume", true, false):
				RenderingServer.instance_set_visible(v.get_instance(), v.is_visible_in_tree())
			var c := get_viewport().get_camera_3d()
			var e := PassaggioAria._che_si_vede(c) if c else null
			if e:
				e.volumetric_fog_temporal_reprojection_enabled = false
			print("aria: ", "nessuna" if e == null else "nebbia %s %.3f, riflessi %s, occlusione %s, alone %s, tonalità %d, esposizione %.2f, sfondo %d" % [
				e.volumetric_fog_enabled, e.volumetric_fog_density, e.ssr_enabled, e.ssao_enabled, e.glow_enabled, e.tonemap_mode, e.tonemap_exposure, e.background_mode])
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var qui := cam.global_position
	for w: WorldEnvironment in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		if w.environment:
			w.environment.volumetric_fog_temporal_reprojection_enabled = false      # (fra uno scatto e l'altro passano due secondi)
	if cam.environment:
		cam.environment.volumetric_fog_temporal_reprojection_enabled = false
	var g := _g()
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var o := n as GeometryInstance3D
		if g and (g == n or g.is_ancestor_of(n)) or _e_lei(n):
			continue
		var si := o.is_visible_in_tree()
		if si:
			si = (o.global_transform * o.get_aabb()).grow(vicino).has_point(qui)
		var k := o.get_instance_id()
		if si and _semplificate.has(k):
			_ripristina(o)
			_semplificate.erase(k)
		elif not si and not _semplificate.has(k):
			_semplifica(o)
			_semplificate[k] = true
		RenderingServer.instance_set_visible(o.get_instance(), si)


func _semplifica(o: GeometryInstance3D) -> void:
	var i := o.get_instance()
	if o is GPUParticles3D or o is CPUParticles3D or o is Label3D:
		return
	if o is MeshInstance3D and (o as MeshInstance3D).mesh:
		var m := (o as MeshInstance3D).mesh
		RenderingServer.instance_geometry_set_material_override(i, RID())
		RenderingServer.instance_geometry_set_material_overlay(i, RID())
		for k in m.get_surface_count():
			RenderingServer.instance_set_surface_override_material(i, k, _semplice(null).get_rid())
	else:
		RenderingServer.instance_geometry_set_material_override(i, _semplice(null).get_rid())


func _ripristina(o: GeometryInstance3D) -> void:
	var i := o.get_instance()
	if o is GPUParticles3D or o is CPUParticles3D or o is Label3D:
		return
	RenderingServer.instance_geometry_set_material_override(i, o.material_override.get_rid() if o.material_override else RID())
	RenderingServer.instance_geometry_set_material_overlay(i, o.material_overlay.get_rid() if o.material_overlay else RID())
	if o is MeshInstance3D and (o as MeshInstance3D).mesh:
		for k in (o as MeshInstance3D).mesh.get_surface_count():
			var m := (o as MeshInstance3D).get_surface_override_material(k)
			RenderingServer.instance_set_surface_override_material(i, k, m.get_rid() if m else RID())


# --- La spia -------------------------------------------------------------------------------------------------------------------

func _spia_nodo(n: Node) -> void:
	if not n is GeometryInstance3D or n is GPUParticles3D or n is CPUParticles3D or n is Label3D:
		return
	var o := n as GeometryInstance3D
	if o.visibility_changed.is_connected(_cambia.bind(o.get_instance_id())):
		return
	o.visibility_changed.connect(_cambia.bind(o.get_instance_id()))
	o.tree_exiting.connect(_esce.bind(o.get_instance_id()))
	if _via:
		_cambia.call_deferred(o.get_instance_id())


func _cambia(k: int) -> void:
	var o := instance_from_id(k) as GeometryInstance3D
	if o and o.is_inside_tree():
		_annota(o, "COMPARE" if o.is_visible_in_tree() else "SPARISCE")


func _esce(k: int) -> void:
	var o := instance_from_id(k) as GeometryInstance3D
	if o and o.is_inside_tree() and o.is_visible_in_tree():
		_annota(o, "SPARISCE")


func _annota(o: GeometryInstance3D, che: String) -> void:
	if not is_inside_tree() or get_viewport() == null:
		return
	if not _via or _nero_da >= 0.0 or GameState.is_dying or GameState.is_restoring() or o.transparency > 0.95:
		return
	var g := _g()
	var cam := get_viewport().get_camera_3d()
	if g == null or cam == null or g.is_ancestor_of(o) or _e_lei(o):
		return
	var b := (o.global_transform * o.get_aabb()).abs()
	var d := cam.global_position.clamp(b.position, b.end).distance_to(cam.global_position)
	var misura := b.size.length()
	if d > 45.0 or misura / maxf(d, 0.5) < 0.03 or b.has_volume() == false and misura < 0.05:
		return
	if not Vista.vede_scatola(b, o, 0.0):
		return
	var via := String(o.get_path()).trim_prefix("/root/")
	_righe.append("%.2f\t%s\t%s\t%s\ta %.1f m\tlarga %.2f m\tin %s\tocchi %s" % [_tempo, tappa, che, via, d, misura, b.get_center().snappedf(0.1), cam.global_position.snappedf(0.1)])
	var c := "%s %s" % [che, via.get_base_dir()]
	_viste[c] = int(_viste.get(c, 0)) + 1
	if int(_viste[c]) <= 3:
		print("  %s %.1f s  %s  a %.1f m, larga %.2f m" % [che, _tempo, via, d, misura])


# --- Il nero -------------------------------------------------------------------------------------------------------------------

## Chi copre lo schermo adesso ("" nessuno): il velo delle dissolvenze, la morte, un rettangolo nero intero.
func _coperto() -> String:
	var s := get_tree().root.get_node_or_null(^"SogliaCaricamento")
	if s:
		return "schermata di caricamento"
	var c := get_tree().current_scene
	if c and c.scene_file_path.contains("caricamento"):
		return "schermata di caricamento"
	if not Dissolvenza.schermo_libero(get_tree()) and Dissolvenza.di(get_tree()).opacita() > 0.9:
		return "velo"
	for r: ColorRect in get_tree().root.find_children("*", "ColorRect", true, false):
		if not r.is_visible_in_tree() or r.color.v > 0.08 or r.material != null or r.get_viewport() != get_tree().root:
			continue
		if r.color.a * _alfa(r) > 0.9 and r.size.x > get_viewport().get_visible_rect().size.x * 0.9 and r.size.y > get_viewport().get_visible_rect().size.y * 0.9:
			return String(r.get_path()).trim_prefix("/root/")
	return ""


func _guarda_il_nero() -> void:
	var chi := _coperto()
	if chi != _nero_chi:
		if _nero_chi != "":
			_righe.append("%.2f\t%s\tNERO\t%s\tdurato %.1f s" % [_tempo, tappa, _nero_chi, _tempo - _nero_da])
			print("  NERO %s: %.1f s (fino a %.1f)" % [_nero_chi, _tempo - _nero_da, _tempo])
		_nero_da = _tempo if chi != "" else -1.0
		_nero_chi = chi


func finisci() -> void:
	for c: String in _viste:
		_righe.append("CONTO\t%d\t%s" % [_viste[c], c])
	super.finisci()
