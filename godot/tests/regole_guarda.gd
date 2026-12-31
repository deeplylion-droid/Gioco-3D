extends Node
## Chi guarda e ascolta una partita che si gioca da sola (regole_atto1.gd, regole_strada_guardata.gd). Gira uguale sulla 0.6.1 e adesso.
##   modo=foto     uno scatto ogni [member ogni] secondi di gioco, disegnato svelto: ogni materiale diventa uno StandardMaterial3D con la
##                 sua texture, il suo colore e la sua luce (sul renderer software la sala vera vuole mezz'ora a fotogramma). La lancia, il
##                 getto, lei e l'HUD restano quelli veri. Accanto, una riga: tappa, posto, comandi, lancia, scritte.
##   modo=suoni    in tempo vero, senza schermo: registra i bus e chi suona, e alla fine li misura (regole_suoni.py).
##   modo=righe    solo le righe, senza disegnare: due volte al secondo.

var modo := "foto"
var cartella := ""
var ogni := 2.5
var disegni := 2
var da := 0.0          # si scatta solo fra questi due secondi di gioco (per dividere il film in più righe)
var a := 1e9
var veri := false      # vero: materiali, luci e nebbia veri (più lento), falso: disegno svelto
var vivi := 0          # fotogrammi disegnati col gioco che va, prima di fermarlo per lo scatto (le onde dell'acqua, i riflessi)
var quando := PackedFloat64Array()   # invece di uno ogni tanto: solo in questi secondi
var prepara := PackedFloat64Array()  # in questi secondi, senza scattare, si finiscono le sonde dei riflessi vicine: come nel gioco vero, dove si disegna sempre
var succhi := PackedInt32Array()     # uno scatto dopo 25 fotogrammi di aspirazione, solo alla prima, alla seconda... volta che si aspira
var acque := PackedInt32Array()      # uno scatto quando si guarda un'acqua da vicino (il centro dello sguardo cade sul pelo a meno di 3,5 m), la prima, la seconda... volta
var _acqua_n := 0
var _acqua_da := 0
var _acqua_no := 0
var _acqua_peli := []
var _succhio := 0
var _da_quanto := 0
var con_luci := false  # scrive accanto a ogni scatto le luci che contano di più nel punto che si guarda
var tappa := "caricamento"

var _t := 0.0
var _tempo := 0.0
var _n := 0
var _occupato := false
var _righe: Array[String] = []
var _semplici := {}
var _bus := {}
var _suona: Array[WeakRef] = []
var _t0 := 0


func _init() -> void:
	name = "Guarda"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000000


func _enter_tree() -> void:
	DirAccess.make_dir_recursive_absolute(cartella)
	_t0 = Time.get_ticks_msec()
	if modo == "foto":
		_disegna(false)
		if not veri:
			get_viewport().scaling_3d_scale = 0.4
	elif modo == "suoni":
		# (senza una scheda audio il gioco non fa partire i suoni: qui sì)
		AudioLoop.forza_riproduzione(true)
		Engine.max_fps = 60
		get_tree().node_added.connect(_nuovo)
		for n in get_tree().root.find_children("*", "", true, false):
			_nuovo(n)


## La tappa in cui si è adesso: dà il nome alle righe, agli scatti e ai livelli.
func vai(nome: String) -> void:
	tappa = nome
	_righe.append("%.1f\t%s\tINIZIA" % [_secondi(), nome])
	print("  [%.1f s] %s" % [_secondi(), nome])


func _secondi() -> float:
	return (Time.get_ticks_msec() - _t0) / 1000.0 if modo == "suoni" else _tempo


func _process(delta: float) -> void:
	_tempo += delta
	_t += delta
	var g := _g()
	var z: Node = g.get(&"water_pack") if g else null
	if z and bool(z.get(&"is_sucking")) and not get_tree().paused:
		_da_quanto += 1
		if _da_quanto == 25:
			_succhio += 1
			print("SUCCHIO %d a %.1f s: %s, in %s" % [_succhio, _tempo, tappa, (g as Node3D).global_position.snapped(Vector3.ONE * 0.1)])
			if modo == "righe":
				_strane()
				var tutti_i_peli := []
				for b: Node in get_tree().root.find_children("*", "", true, false):
					if b.has_method(&"get_surface") and b.call(&"get_surface"):
						tutti_i_peli.append(b.call(&"get_surface"))
				for q: MeshInstance3D in _peli_vicini(tutti_i_peli):
					print("  PELO %s ruvido %s onde %s" % [q.get_path(), (q.get_active_material(0) as ShaderMaterial).get_shader_parameter(&"roughness"), (q.get_active_material(0) as ShaderMaterial).get_shader_parameter(&"onde_forza")])
					for l: Light3D in _luci_sul_pelo(q):
						print("     ", _dice_luce(l))
				var wm := get_node_or_null(^"/root/WaterManager")
				if wm and &"_glows" in wm:
					for q2: Node3D in wm.get(&"_glows"):
						print("  BAGLIORE %s a %s, a %.1f m" % [q2.get_path(), q2.global_position.snapped(Vector3.ONE * 0.01), q2.global_position.distance_to((g as Node3D).global_position)])
			if modo == "foto" and _succhio in succhi and not _occupato:
				_scatta("_s%d" % _succhio)
	elif not get_tree().paused:
		_da_quanto = 0
	if g and not get_tree().paused:
		_guarda_acqua(g as Node3D)
	match modo:
		"foto":
			if _tempo > a + 1.0 and not _occupato:
				_occupato = true
				finisci()
				print("RISULTATO: %d scatti, 0 falliti" % _n)
				get_tree().quit(0)
				return
			_tv += delta
			if _tv >= 0.5:
				_tv = 0.0
				var v := _vicini()
				if v != _vicini_prima:
					_vicini_prima = v
					_righe.append("%.1f\tVICINI\t%s\t%s" % [_secondi(), tappa, v])
			if not prepara.is_empty() and _tempo >= prepara[0] and not _occupato:
				prepara.remove_at(0)
				_prepara()
				return
			if not quando.is_empty():
				if _tempo >= quando[0] and not _occupato:
					quando.remove_at(0)
					_scatta("")
					if quando.is_empty():
						a = _tempo
			elif _t >= ogni and not _occupato:
				_t = 0.0
				if _tempo >= da and _tempo < a:
					_scatta("")
		"suoni":
			if _bus.is_empty():
				_registra()
			if _t >= 0.25:
				_t = 0.0
				_chi_suona()
		"righe":
			if not quando.is_empty() and _tempo >= quando[0]:
				quando.remove_at(0)
				_chi_qui()
			if _t >= 0.5:
				_t = 0.0
				_righe.append(_stato())
				if con_luci and _tempo >= da and _tempo < a:
					_tv += 0.5
					if _tv >= ogni:
						_tv = 0.0
						luci_qui("%.1f s, %s, luci %d" % [_tempo, tappa, int(GameState.luci)], 14)


func _g() -> Node:
	var g: Variant = GameState.get(&"player")
	return g if g != null and is_instance_valid(g) and (g as Node).is_inside_tree() else null


## Una riga: tempo, tappa, posto, comandi, morto, lancia (in mano, via, senza), seduto, scritte a schermo.
func _stato() -> String:
	var g := _g()
	var lancia := "-"
	var posto := Vector3.ZERO
	var comandi := false
	var seduto := false
	if g:
		posto = (g as Node3D).global_position
		comandi = bool(g.get(&"input_enabled"))
		seduto = bool(g.get(&"seduto")) if &"seduto" in g else false
		var z: Node = g.get(&"water_pack")
		if z and bool(z.get(&"equipped")):
			var v: Node3D = z.get(&"view_model")
			lancia = "in mano" if v and v.is_visible_in_tree() else "via"
		else:
			lancia = "senza"
	return "\t".join(["%.1f" % _secondi(), tappa, str(posto.snapped(Vector3.ONE * 0.1)), "comandi" if comandi else "fermo",
			"morto" if bool(GameState.get(&"is_dying")) else "", lancia, "seduto" if seduto else "", " / ".join(_scritte())])


## Le scritte che si leggono a schermo adesso.
func _scritte() -> Array:
	var out := []
	for l: Label in get_tree().root.find_children("*", "Label", true, false):
		# (non quelle disegnate su un monitor o su un cartello del mondo)
		if l.is_visible_in_tree() and l.get_viewport() == get_tree().root and l.text.strip_edges() != "" and _alfa(l) > 0.3:
			out.append(l.atr(l.text).strip_edges().replace("\n", " · "))
	for l: RichTextLabel in get_tree().root.find_children("*", "RichTextLabel", true, false):
		if l.is_visible_in_tree() and l.get_viewport() == get_tree().root and l.get_parsed_text().strip_edges() != "" and _alfa(l) > 0.3:
			out.append(l.get_parsed_text().strip_edges().replace("\n", " · "))
	return out


func _alfa(c: CanvasItem) -> float:
	var a := c.self_modulate.a
	var n: Node = c
	while n is CanvasItem:
		a *= (n as CanvasItem).modulate.a
		n = n.get_parent()
	return a


var _tv := 0.0
var _vicini_prima := ""


## Che cosa si vede a meno di 40 cm dagli occhi, che non sia la lancia: niente corpo, niente mani, niente roba addosso alla camera.
func _vicini() -> String:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not cam.is_inside_tree():
		return ""
	var g := _g()
	var c := cam.global_position
	var out := {}
	for id in RenderingServer.instances_cull_aabb(AABB(c - Vector3.ONE * 0.4, Vector3.ONE * 0.8), cam.get_world_3d().scenario):
		var n := instance_from_id(id) as GeometryInstance3D
		if n == null or not n.is_visible_in_tree() or (n.layers & cam.cull_mask) == 0 or n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if (g and g.is_ancestor_of(n)) or n is GPUParticles3D or n is CPUParticles3D:
			continue
		var b := n.global_transform * n.get_aabb()
		if b.size[b.size.max_axis_index()] > 3.0:
			continue      # (la stanza, i pezzi grandi)
		var q := n.get_parent()
		out["%s/%s" % [q.name if q else "", n.name]] = true
	var k := out.keys()
	k.sort()
	return ", ".join(k)


## Le luci che contano di più nel punto che si guarda: [luce che arriva, energia, portata, distanza, ombre, nome]. Scritte accanto a ogni scatto.
func luci_qui(nota: String, quante := 12) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var da := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(da, da - cam.global_basis.z * 12.0)
	var u := cam.get_world_3d().direct_space_state.intersect_ray(q)
	var punto: Vector3 = u.position + u.normal * 0.05 if not u.is_empty() else da - cam.global_basis.z * 3.0
	var v := []
	for n in get_tree().root.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if not l.is_visible_in_tree() or l.light_energy <= 0.0:
			continue
		var d := l.global_position.distance_to(punto)
		var forza := 0.0
		var portata := 0.0
		if l is DirectionalLight3D:
			forza = l.light_energy
		else:
			portata = (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
			var cade := (l as OmniLight3D).omni_attenuation if l is OmniLight3D else (l as SpotLight3D).spot_attenuation
			var nd := pow(d / maxf(portata, 0.001), 4.0)
			forza = l.light_energy * pow(maxf(1.0 - nd, 0.0), 2.0) * pow(maxf(d, 0.05), -cade)
			if l is SpotLight3D and rad_to_deg((-l.global_basis.z).angle_to(punto - l.global_position)) > (l as SpotLight3D).spot_angle:
				forza = 0.0
		if forza > 0.01:
			v.append([forza, l.light_energy, portata, d, "ombre" if l.shadow_enabled else "senza ombre", str(l.get_path()).trim_prefix("/root/")])
	v.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	print("LUCI %s, punto %s: %d arrivano" % [nota, punto.snapped(Vector3.ONE * 0.1), v.size()])
	for x in v.slice(0, quante):
		print("LUCI    %.2f  energia %.2f portata %.1f a %.1f m, %s  %s" % x)


# --- Foto ------------------------------------------------------------------------------------------------------------------

## Spegnere solo il ciclo del disegno non basta: ogni fotogramma d'attesa costa come uno disegnato. Si spegne anche la vista (come scatti_inizio.gd).
func _disegna(si: bool) -> void:
	RenderingServer.render_loop_enabled = si
	RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), si)


func _scatta(coda: String) -> void:
	_occupato = true
	var fermo := get_tree().paused
	if spie:
		_onde_vere("prima_%d" % (_n + 1))
	if veri:
		if vivi > 0:
			_disegna(true)
			for i in vivi:
				await RenderingServer.frame_post_draw
			fermo = get_tree().paused
		# (la nebbia e l'antialiasing si assestano a gioco fermo)
		get_tree().paused = true
		Grafica.aggiorna_environment()
	else:
		_svelto()
	_disegna(true)
	var sonde := get_tree().root.find_children("*", "ReflectionProbe", true, false).filter(func(l: Node) -> bool: return sonde_finite and (l as ReflectionProbe).update_mode == ReflectionProbe.UPDATE_ONCE)
	for l: ReflectionProbe in sonde:
		l.update_mode = ReflectionProbe.UPDATE_ALWAYS
	for i in disegni:
		await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	for l: ReflectionProbe in sonde:
		l.update_mode = ReflectionProbe.UPDATE_ONCE
	_n += 1
	var nome := "%03d_%s%s" % [_n, tappa.replace(" ", "_").replace("/", "-"), coda]
	im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	im.save_jpg(cartella.path_join(nome + ".jpg"), 0.85)
	if spie:
		_onde_vere("dopo_%d" % _n)
	if varianti:
		await _varianti(nome)
	_disegna(false)
	get_tree().paused = fermo
	_righe.append(_stato() + "\t" + nome)
	print("SCATTO %s in %.0f s" % [nome, (Time.get_ticks_msec() - _t0) / 1000.0])
	if con_luci:
		luci_qui(nome)
	_occupato = false


var varianti := false
var spie := false              # legge la simulazione delle increspature delle acque vicine, prima di disegnare e dopo lo scatto
var solo_prove := PackedStringArray()
var sonde_finite := false      # prima di ogni scatto le sonde dei riflessi si finiscono, come giocando davvero


## Lo stesso fotogramma, a gioco fermo, togliendo una cosa per volta: per capire da che cosa viene un difetto nell'acqua.
func _varianti(nome: String) -> void:
	var peli := []
	for n: MeshInstance3D in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var m := n.get_active_material(0) if n.mesh and n.mesh.get_surface_count() > 0 else null
		if m is ShaderMaterial and (m as ShaderMaterial).shader and (m as ShaderMaterial).shader.resource_path.contains("water_surface"):
			peli.append(n)
	var luci := get_tree().root.find_children("*", "Light3D", true, false).filter(func(l: Node) -> bool: return (l as Light3D).shadow_enabled)
	var sonde := get_tree().root.find_children("*", "ReflectionProbe", true, false)
	var mat := []
	for p: MeshInstance3D in peli:
		mat.append(p.get_active_material(0))
	var prove := {
		"senza_pelo": [func() -> void: peli.map(func(p): RenderingServer.instance_set_visible(p.get_instance(), false)),
				func() -> void: peli.map(func(p): RenderingServer.instance_set_visible(p.get_instance(), p.is_visible_in_tree()))],
		"senza_ombre": [func() -> void: luci.map(func(l): RenderingServer.light_set_shadow(l.get_base(), false)),
				func() -> void: luci.map(func(l): RenderingServer.light_set_shadow(l.get_base(), true))],
		"senza_sonde": [func() -> void: sonde.map(func(l): RenderingServer.instance_set_visible(l.get_instance(), false)),
				func() -> void: sonde.map(func(l): RenderingServer.instance_set_visible(l.get_instance(), l.is_visible_in_tree()))],
		# (il motore finisce una sonda dei riflessi in una cinquantina di fotogrammi, una per volta fra tutte: disegnandone quattro ogni tanto non finiscono
		# mai, e intanto si legge memoria sporca. Con UPDATE_ALWAYS ognuna si fa intera in un fotogramma, come dopo dieci secondi di gioco)
		"sonde_finite": [func() -> void: sonde.map(func(l): (l as ReflectionProbe).update_mode = ReflectionProbe.UPDATE_ALWAYS),
				func() -> void: sonde.map(func(l): (l as ReflectionProbe).update_mode = ReflectionProbe.UPDATE_ONCE)],
		"senza_onde_vive": [func() -> void: mat.map(func(m): RenderingServer.material_set_param(m.get_rid(), &"onde_forza", 0.0)),
				func() -> void: mat.map(func(m): RenderingServer.material_set_param(m.get_rid(), &"onde_forza", m.get_shader_parameter(&"onde_forza") if m.get_shader_parameter(&"onde_forza") != null else 0.9))],
		"senza_riflesso": [func() -> void: mat.map(func(m): RenderingServer.material_set_param(m.get_rid(), &"reflection_strength", 0.0)),
				func() -> void: mat.map(func(m): RenderingServer.material_set_param(m.get_rid(), &"reflection_strength", m.get_shader_parameter(&"reflection_strength") if m.get_shader_parameter(&"reflection_strength") != null else 1.0))],
		"senza_rifrazione": [func() -> void: mat.map(func(m): RenderingServer.material_set_param(m.get_rid(), &"refraction_strength", 0.0)),
				func() -> void: mat.map(func(m): RenderingServer.material_set_param(m.get_rid(), &"refraction_strength", m.get_shader_parameter(&"refraction_strength") if m.get_shader_parameter(&"refraction_strength") != null else 0.3))],
	}
	prove["senza_increspature"] = [func() -> void: mat.map(func(m): RenderingServer.material_set_param(m.get_rid(), &"ripple_rect", Vector4.ZERO)),
			func() -> void: mat.map(func(m): RenderingServer.material_set_param(m.get_rid(), &"ripple_rect", m.get_shader_parameter(&"ripple_rect")))]
	var sfere: Array[Node3D] = []
	prove["sfere"] = [func() -> void: sfere.assign(_sfere()), func() -> void: sfere.map(func(q: Node3D) -> void: q.free())]
	print("ACQUE %d peli, %d luci con ombre, %d sonde" % [peli.size(), luci.size(), sonde.size()])
	for k in prove:
		if not solo_prove.is_empty() and not k in solo_prove:
			continue
		(prove[k][0] as Callable).call()
		for i in disegni:
			await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		im.save_jpg(cartella.path_join("%s_%s.jpg" % [nome, k]), 0.85)
		print("SCATTO %s_%s in %.0f s" % [nome, k, (Time.get_ticks_msec() - _t0) / 1000.0])
		(prove[k][1] as Callable).call()
	if "cubo" in solo_prove:
		await _cubi(peli)
	if "luci" in solo_prove:
		await _cerca_luce(nome, peli)
	if "mostra" in solo_prove:
		await _mostra(nome, peli)
	if "sonde_pronte" in solo_prove:
		await _finisci_sonde()
		for k in ["sonde_pronte", "sonde_pronte_sfere"]:
			if k == "sonde_pronte_sfere":
				(prove["sfere"][0] as Callable).call()
			for i in disegni:
				await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
			im.save_jpg(cartella.path_join("%s_%s.jpg" % [nome, k]), 0.85)
			print("SCATTO %s_%s in %.0f s" % [nome, k, (Time.get_ticks_msec() - _t0) / 1000.0])
		(prove["sfere"][1] as Callable).call()


## Quattro sfere cromate davanti agli occhi, dalla più liscia alla più ruvida: fanno vedere che cosa c'è davvero dentro le sonde dei riflessi.
func _sfere() -> Array[Node3D]:
	var out: Array[Node3D] = []
	var cam := get_viewport().get_camera_3d()
	for i in 4:
		var n := MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = 0.13
		m.height = 0.26
		n.mesh = m
		var mat := StandardMaterial3D.new()
		mat.metallic = 1.0
		mat.roughness = [0.0, 0.15, 0.4, 0.8][i]
		n.material_override = mat
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		get_tree().current_scene.add_child(n)
		n.global_position = cam.global_transform * Vector3(-0.54 + 0.36 * i, 0.32, -1.3)
		out.append(n)
	return out


## Le sonde dei riflessi vicine (quelle la cui stanza è a meno di 9 m dagli occhi), finite come le finisce il gioco vero: si disegnano fotogrammi
## piccoli finché il motore non le ha fatte tutte, un passo per fotogramma (sei facce, poi sette livelli di ruvidità). Le lontane si spengono.
func _finisci_sonde() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var n := 0
	var nomi := []
	for s: ReflectionProbe in get_tree().root.find_children("*", "ReflectionProbe", true, false):
		if s.get_viewport().find_world_3d() != cam.get_world_3d():
			continue
		var q := s.global_transform.affine_inverse() * cam.global_position
		var fuori := ((q - s.origin_offset * 0.0).abs() - s.size * 0.5).max(Vector3.ZERO).length()
		var si := s.is_visible_in_tree() and fuori < 9.0
		RenderingServer.instance_set_visible(s.get_instance(), si)
		if si:
			n += 1
			nomi.append("%s %.1f m" % [s.name, fuori])
	var w := get_viewport()
	var scala := w.scaling_3d_scale
	w.scaling_3d_scale = 0.1
	var amb := w.find_world_3d().environment
	var nebbia := amb != null and amb.volumetric_fog_enabled
	if nebbia:
		amb.volumetric_fog_enabled = false
	for i in 9 * n + 9:
		await RenderingServer.frame_post_draw
	if nebbia:
		amb.volumetric_fog_enabled = true
	w.scaling_3d_scale = scala
	print("SONDE finite %d in %d fotogrammi, %.0f s: %s" % [n, 9 * n + 9, (Time.get_ticks_msec() - _t0) / 1000.0, ", ".join(nomi)])


## Senza scattare: le acque vicine rifanno la fotografia della stanza che usano come riflesso (WaterEnvCapture), con la vista accesa. Nel film la vista
## principale è spenta quasi sempre, e una vista figlia di una spenta non si disegna mai: l'acqua leggeva una texture mai scritta.
func _prepara() -> void:
	_occupato = true
	var fermo := get_tree().paused
	get_tree().paused = true
	_disegna(true)
	await RenderingServer.frame_post_draw
	var g := _g() as Node3D
	for b: Node in get_tree().root.find_children("*", "", true, false):
		if g == null or not b.has_method(&"get_rect") or b.get(&"_env_capture") == null or not (b as Node3D).is_visible_in_tree():
			continue
		var r: Rect2 = b.call(&"get_rect")
		var q := Vector2(g.global_position.x, g.global_position.z)
		if q.distance_to(q.clamp(r.position, r.end)) > 14.0 or absf(float(b.get(&"level")) - g.global_position.y) > 5.0:
			continue
		await (b.get(&"_env_capture") as Node).call(&"capture", b)
		var cm := (b.get(&"material") as ShaderMaterial).get_shader_parameter(&"env_cubemap") as Cubemap
		var forti := []
		for f in 6:
			var im := cm.get_layer_data(f)
			var m := 0.0
			for y in range(4, im.get_height(), 8):
				for x in range(4, im.get_width(), 8):
					var c := im.get_pixel(x, y)
					m = maxf(m, maxf(c.r, maxf(c.g, c.b))) if is_finite(c.r + c.g + c.b) else 1e9
			forti.append(snappedf(m, 0.001))
		print("FOTO %s/%s rifatta a %.1f s: massimi delle sei facce %s" % [b.get_parent().name, b.name, _tempo, forti])
	_disegna(false)
	get_tree().paused = fermo
	_occupato = false


## Prima di ogni scatto: chi non è della lancia o di lei si disegna semplice. Solo nel server del disegno: i nodi non se ne accorgono.
func _svelto() -> void:
	var g := _g()
	for w: WorldEnvironment in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		if w.environment:
			for q in [&"volumetric_fog_enabled", &"ssr_enabled", &"ssao_enabled", &"ssil_enabled", &"sdfgi_enabled", &"glow_enabled"]:
				w.environment.set(q, false)
	var cam := get_viewport().get_camera_3d()
	if cam and cam.environment:
		for q in [&"volumetric_fog_enabled", &"ssr_enabled", &"ssao_enabled", &"ssil_enabled", &"sdfgi_enabled", &"glow_enabled"]:
			cam.environment.set(q, false)
	# niente ombre, riflessi, luce rimbalzata, decalcomanie: sul renderer software sono quasi tutto il tempo
	for n in get_tree().root.find_children("*", "VisualInstance3D", true, false):
		if n is Light3D:
			RenderingServer.light_set_shadow((n as Light3D).get_base(), false)
		elif n is ReflectionProbe or n is VoxelGI or n is LightmapGI or n is FogVolume or n is Decal:
			RenderingServer.instance_set_visible((n as VisualInstance3D).get_instance(), false)
	for v: SubViewport in get_tree().root.find_children("*", "SubViewport", true, false):
		RenderingServer.viewport_set_update_mode(v.get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_DISABLED)
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var o := n as GeometryInstance3D
		if g and (g == n or g.is_ancestor_of(n)):
			continue
		if _e_lei(n):
			continue
		var i := o.get_instance()
		if o is GPUParticles3D or o is CPUParticles3D or o is Label3D:
			if not o is Label3D:
				RenderingServer.instance_set_visible(i, false)
			continue
		if o is MeshInstance3D and (o as MeshInstance3D).mesh:
			var m := (o as MeshInstance3D).mesh
			RenderingServer.instance_geometry_set_material_override(i, RID())
			RenderingServer.instance_geometry_set_material_overlay(i, RID())
			for k in m.get_surface_count():
				RenderingServer.instance_set_surface_override_material(i, k, _semplice((o as MeshInstance3D).get_active_material(k)).get_rid())
			continue
		var mat := o.material_override
		if mat == null and o is MultiMeshInstance3D and (o as MultiMeshInstance3D).multimesh and (o as MultiMeshInstance3D).multimesh.mesh:
			mat = (o as MultiMeshInstance3D).multimesh.mesh.surface_get_material(0)
		RenderingServer.instance_geometry_set_material_override(i, _semplice(mat).get_rid())


var _lei_nota := {}


func _e_lei(n: Node) -> bool:
	var p := n.get_parent()
	for k in 8:
		if p == null:
			return false
		var s: Script = p.get_script()
		if s and String(s.resource_path).contains("medusa_"):
			return true
		p = p.get_parent()
	return false


func _semplice(m: Material) -> StandardMaterial3D:
	var k := m.get_instance_id() if m else 0
	var o: StandardMaterial3D = _semplici.get(k)
	if o == null:
		o = StandardMaterial3D.new()
		o.roughness = 0.75
		o.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		o.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
		o.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		o.disable_receive_shadows = true
		_semplici[k] = o
		if m is BaseMaterial3D:
			var b := m as BaseMaterial3D
			o.albedo_texture = b.albedo_texture
			o.uv1_scale = b.uv1_scale
			o.uv1_offset = b.uv1_offset
			o.uv1_triplanar = b.uv1_triplanar
			o.uv1_world_triplanar = b.uv1_world_triplanar
			o.vertex_color_use_as_albedo = b.vertex_color_use_as_albedo
			o.cull_mode = b.cull_mode
			o.billboard_mode = b.billboard_mode
			if b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				o.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else BaseMaterial3D.TRANSPARENCY_ALPHA
			if b.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			if b.emission_enabled:
				o.emission_enabled = true
				o.emission_texture = b.emission_texture
		elif m is ShaderMaterial and (m as ShaderMaterial).shader:
			_da_shader(m as ShaderMaterial, o)
	# (quello che cambia giocando: i neon che muoiono, i colori)
	if m is BaseMaterial3D:
		o.albedo_color = (m as BaseMaterial3D).albedo_color
		if o.emission_enabled:
			o.emission = (m as BaseMaterial3D).emission
			o.emission_energy_multiplier = (m as BaseMaterial3D).emission_energy_multiplier
	return o


func _da_shader(m: ShaderMaterial, o: StandardMaterial3D) -> void:
	var codice := m.shader.code
	o.cull_mode = BaseMaterial3D.CULL_DISABLED if codice.contains("cull_disabled") else BaseMaterial3D.CULL_BACK
	if codice.contains("unshaded"):
		o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var tinta := Color(0.5, 0.52, 0.55)
	var tex: Texture2D = null
	for u in m.shader.get_shader_uniform_list():
		var n := String(u.name).to_lower()
		var v: Variant = m.get_shader_parameter(u.name)
		if v is Texture2D and tex == null and not (n.contains("nrm") or n.contains("normal") or n.contains("orm") or n.contains("orh") or n.contains("rough") \
				or n.contains("noise") or n.contains("mask") or n.contains("masch") or n.contains("onde") or n.contains("rumore")):
			tex = v
		elif v is Color and (n.contains("albedo") or n.contains("tint") or n.contains("colore") or n == "color"):
			tinta = v
		elif v is float and (n == "uv_scale" or n == "scala"):
			o.uv1_scale = Vector3.ONE * float(v)
	o.albedo_texture = tex
	o.albedo_color = Color(tinta, 1.0)
	var acqua := m.shader.resource_path.contains("acqua") or m.shader.resource_path.contains("water")
	if codice.contains("blend_add") or codice.contains("ALPHA") or acqua:
		o.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		o.albedo_color.a = 0.55 if acqua else 0.25
		if codice.contains("blend_add"):
			o.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			o.albedo_color.a = 0.08
	if acqua and tex == null:
		o.albedo_color = Color(0.03, 0.10, 0.12, 0.7)
		o.roughness = 0.15


# --- Suoni -----------------------------------------------------------------------------------------------------------------

func _nuovo(n: Node) -> void:
	if n is AudioStreamPlayer or n is AudioStreamPlayer3D or n is AudioStreamPlayer2D:
		_suona.append(weakref(n))


var _orologio: AudioStreamPlayer


func _registra() -> void:
	for i in AudioServer.bus_count:
		var r := AudioEffectRecord.new()
		r.format = AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(i, r)
		r.set_recording_active(true)
		_bus[AudioServer.get_bus_name(i)] = r
	_righe.append("%.2f\tREGISTRA\t%s" % [_secondi(), ", ".join(_bus.keys())])
	_t0 = Time.get_ticks_msec()      # (da qui il tempo delle righe è quello delle registrazioni)
	# (la scheda finta del suono va un po' più piano dell'orologio vero, e nei caricamenti si ferma anche il gioco: un suono muto fa da
	# orologio delle registrazioni, e il conto dei livelli mette ogni tappa dove è davvero)
	var muto := AudioStreamWAV.new()
	muto.format = AudioStreamWAV.FORMAT_8_BITS
	muto.mix_rate = 1000
	var zeri := PackedByteArray()
	zeri.resize(1000 * 1800)
	muto.data = zeri
	_orologio = AudioStreamPlayer.new()
	_orologio.name = "OrologioDelleRegistrazioni"
	_orologio.stream = muto
	_orologio.volume_db = -80.0
	add_child(_orologio)
	_orologio.play()


## Chi suona adesso: file, bus, volume, distanza dalle orecchie.
func _chi_suona() -> void:
	var cam := get_viewport().get_camera_3d()
	var qui: Vector3 = cam.global_position if cam else Vector3.ZERO
	var v: Array[WeakRef] = []
	var out := []
	for w in _suona:
		var n: Node = w.get_ref()
		if n == null or n == _orologio:
			continue
		v.append(w)
		if not n.is_inside_tree() or not bool(n.get(&"playing")) or bool(n.get(&"stream_paused")):
			continue
		var st: AudioStream = n.get(&"stream")
		var f := st.resource_path.get_file().get_basename() if st and st.resource_path != "" else ("mixato" if st else "?")
		var d := (n as Node3D).global_position.distance_to(qui) if n is Node3D else -1.0
		var lontano := float(n.get(&"max_distance")) if n is AudioStreamPlayer3D else 0.0
		if lontano > 0.0 and d > lontano:
			continue
		out.append("%s|%s|%.1f|%.1f" % [f, n.get(&"bus"), float(n.get(&"volume_db")), d])
	_suona = v
	_righe.append(_stato() + "\tSUONA\t" + ";".join(out))
	_righe.append("%.2f\tOROLOGIO\t%.3f" % [_secondi(), _orologio.get_playback_position()])


func finisci() -> void:
	if modo == "suoni":
		var dove := "/tmp/regole_suoni" if OS.get_environment("REGOLE_WAV") == "" else OS.get_environment("REGOLE_WAV")
		DirAccess.make_dir_recursive_absolute(dove)
		for b in _bus:
			var r := _bus[b] as AudioEffectRecord
			r.set_recording_active(false)
			var w := r.get_recording()
			if w:
				w.save_to_wav(dove.path_join(String(b).to_lower() + ".wav"))
			_righe.append("BUS\t%s\t%.2f" % [b, AudioServer.get_bus_volume_db(AudioServer.get_bus_index(b))])
	var f := FileAccess.open(cartella.path_join("righe.tsv"), FileAccess.WRITE)
	f.store_string("\n".join(_righe) + "\n")
	f.close()
	if modo == "suoni":
		var esce := []
		OS.execute("python3", ["-m", "pip", "install", "--quiet", "numpy", "scipy"], esce, true)
		OS.execute("python3", [ProjectSettings.globalize_path(String((get_script() as Script).resource_path).get_base_dir().path_join("regole_suoni.py")), OS.get_environment("REGOLE_WAV") if OS.get_environment("REGOLE_WAV") != "" else "/tmp/regole_suoni", cartella], esce, true)
		print("\n".join(esce))


## Tutto quello che si disegna a filo dell'acqua vicina: due cose sullo stesso piano si contendono i punti a strisce.
func _chi_qui() -> void:
	var g := _g() as Node3D
	if g == null:
		return
	for b: Node3D in get_tree().root.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Node3D and n.has_method(&"get_surface")):
		var s := b.call(&"get_surface") as MeshInstance3D
		if s == null or not s.is_inside_tree():
			continue
		var r := s.global_transform * s.get_aabb()
		var d := (g.global_position - r.position.clamp(g.global_position, g.global_position)).length()
		var q := g.global_position.clamp(r.position, r.end)
		d = Vector2(q.x - g.global_position.x, q.z - g.global_position.z).length()
		if d > 3.0 or absf(q.y - g.global_position.y) > 3.0:
			continue
		print("PELO %.1f s: %s, visibile %s, quota %.3f, da %s a %s, a %.1f m, livello %.3f fondo %.3f, strati %d" % [_tempo, s.get_path(), s.is_visible_in_tree(), s.global_position.y, r.position.snapped(Vector3.ONE * 0.01),
				r.end.snapped(Vector3.ONE * 0.01), d, float(b.get(&"level")), float(b.get(&"bottom")), s.layers])
		var zona := AABB(Vector3(r.position.x, s.global_position.y - 0.15, r.position.z), Vector3(r.size.x, 0.3, r.size.z)).grow(0.02)
		for n: Node in get_tree().root.find_children("*", "VisualInstance3D", true, false):
			var v := n as VisualInstance3D
			if v == s or not v.is_visible_in_tree() or v is Light3D or v is ReflectionProbe:
				continue
			var a := v.global_transform * v.get_aabb()
			if not a.intersects(zona) or a.size.y > 6.0:
				continue
			var m: Material = null
			if v is MeshInstance3D and (v as MeshInstance3D).mesh and (v as MeshInstance3D).mesh.get_surface_count() > 0:
				m = (v as MeshInstance3D).get_active_material(0)
			elif v is GeometryInstance3D:
				m = (v as GeometryInstance3D).material_override
			var che := ""
			if m is ShaderMaterial and (m as ShaderMaterial).shader:
				che = (m as ShaderMaterial).shader.resource_path.get_file()
			elif m is BaseMaterial3D:
				che = "standard trasp %d" % (m as BaseMaterial3D).transparency
			print("   %s [%s] y %.3f..%.3f  x %.2f..%.2f z %.2f..%.2f strati %d %s" % [v.get_path(), v.get_class(), a.position.y, a.end.y, a.position.x, a.end.x, a.position.z, a.end.z, v.layers, che])


## Che cosa c'è dentro i conti dello shader dell'acqua, uno per scatto, solo per i peli vicini: magenta forte = valore non valido.
const DENTRO := """
		if (mostra > 0) {
			vec3 q = vec3(0.0);
			if (mostra == 1) { q = refr; }
			else if (mostra == 2) { q = tr; }
			else if (mostra == 3) { q = vec3(path * 0.5, path0 * 0.5, path > 5.0 ? 1.0 : 0.0); }
			else if (mostra == 4) { q = vec3(fres, kt, n_dot_v); }
			else if (mostra == 5) { q = n_world * 0.5 + 0.5; }
			else if (mostra == 6) { q = vec3(abs(s), 0.0) * 0.5; }
			else if (mostra == 7) { q = vec3(rip.w, foam, cover); }
			else if (mostra == 8) { q = refl; }
			else if (mostra == 9) { q = glow; }
			else if (mostra == 10) { q = textureLod(screen_tex, SCREEN_UV, 0.0).rgb; }
			else if (mostra == 11) { q = vec3(raw0 * 20.0, raw1 * 20.0, abs(raw0 - raw1) * 200.0); }
			else if (mostra == 12) { q = refr * tr; }
			else if (mostra == 13) { q = vec3(textureLod(ripple_tex, (wp.xz - ripple_rect.xy) / max(ripple_rect.zw, vec2(0.001)), 0.0).rgb * vec3(4.0, 4.0, 1.0)) + vec3(0.5, 0.5, 0.0); }
			else if (mostra == 14) { q = vec3(abs(onda_viva.xy), onda_viva.a); }
			else if (mostra == 15) { q = vec3(abs(refr_uv - SCREEN_UV) * 20.0, 0.0); }
			else if (mostra == 16) { q = env_lookup(wp, rdir_w, ruvida); }
			bool male = any(isnan(q)) || any(isinf(q));
			EMISSION = male ? vec3(4.0, 0.0, 4.0) : clamp(q, vec3(0.0), vec3(4.0));
			ALBEDO = vec3(0.0);
			RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
			SPECULAR = 0.0;
			ROUGHNESS = 1.0;
			METALLIC = 0.0;
			ALPHA = 1.0;
		}
"""


func _mostra(nome: String, peli: Array) -> void:
	var cam := get_viewport().get_camera_3d()
	var vicini := []
	for p: MeshInstance3D in peli:
		var r := p.global_transform * p.get_aabb()
		if p.is_visible_in_tree() and cam.global_position.distance_to(cam.global_position.clamp(r.position, r.end)) < 4.0:
			vicini.append(p)
	for p: MeshInstance3D in vicini:
		var m := p.get_active_material(0) as ShaderMaterial
		print("PELO %s strati %d" % [p.get_path(), p.layers])
		for q in m.shader.get_shader_uniform_list():
			var v: Variant = m.get_shader_parameter(q.name)
			print("   %s = %s" % [q.name, v if not v is Resource else "%s %s" % [(v as Resource).get_class(), (v as Resource).resource_path]])
	for q in ["water_lei", "water_lei_stato", "water_lei_velo", "water_quality", "nave_giu", "water_body_count", "water_glow_count", "water_mappa_box", "water_ripple_rect"]:
		print("GLOBALE %s = %s" % [q, RenderingServer.global_shader_parameter_get(q)])
	var prima := vicini.map(func(p: MeshInstance3D) -> Shader: return (p.get_active_material(0) as ShaderMaterial).shader)
	var sh := Shader.new()
	var codice := (prima[0] as Shader).code if not prima.is_empty() else ""
	var segno := "	} else {\n		// --- vista da sott'acqua ---"
	if not segno in codice:
		print("MOSTRA: non trovo il punto nello shader")
		return
	sh.code = codice.replace(segno, DENTRO + segno).replace("void vertex() {", "uniform int mostra = 0;\n\nvoid vertex() {")
	for p: MeshInstance3D in vicini:
		(p.get_active_material(0) as ShaderMaterial).shader = sh
	for k in 16:
		for p: MeshInstance3D in vicini:
			(p.get_active_material(0) as ShaderMaterial).set_shader_parameter(&"mostra", k + 1)
		for i in 2:
			await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		im.save_jpg(cartella.path_join("%s_mostra%02d.jpg" % [nome, k + 1]), 0.85)
		print("SCATTO %s_mostra%02d in %.0f s" % [nome, k + 1, (Time.get_ticks_msec() - _t0) / 1000.0])
	for i in vicini.size():
		(vicini[i].get_active_material(0) as ShaderMaterial).shader = prima[i]


func _peli_vicini(peli: Array, quanto := 4.0) -> Array:
	var cam := get_viewport().get_camera_3d()
	return peli.filter(func(p: MeshInstance3D) -> bool:
		var r := p.global_transform * p.get_aabb()
		return p.is_visible_in_tree() and cam.global_position.distance_to(cam.global_position.clamp(r.position, r.end)) < quanto)


## Una riga per una luce: che cos'è, quanto è forte, fin dove arriva, a chi.
func _dice_luce(l: Light3D) -> String:
	var portata := -1.0
	for q in [&"omni_range", &"spot_range", &"area_range"]:
		if q in l:
			portata = float(l.get(q))
	return "%s [%s] energia %s colore %s portata %.2f strati %d ombre %s grandezza %.3f speculare %.2f negativa %s sfuma %s a %s" % [l.get_path(), l.get_class(), l.light_energy, l.light_color, portata, l.light_cull_mask,
			l.shadow_enabled, l.light_size, l.light_specular, l.light_negative, l.distance_fade_enabled, l.global_position.snapped(Vector3.ONE * 0.01)]


func _luci_sul_pelo(p: MeshInstance3D) -> Array:
	var r := (p.global_transform * p.get_aabb()).grow(0.05)
	return get_tree().root.find_children("*", "Light3D", true, false).filter(func(l: Node) -> bool:
		var q := l as Light3D
		return q.is_visible_in_tree() and not q is DirectionalLight3D and (q.light_cull_mask & p.layers) != 0 and (q.global_transform * q.get_aabb()).intersects(r))


## Quanto l'acqua è rovinata in questo fotogramma: quota di punti neri e salto medio di colore fra vicini, su una griglia di punti del pelo.
func _misura_pelo(im: Image, p: MeshInstance3D) -> String:
	var cam := get_viewport().get_camera_3d()
	var r := p.global_transform * p.get_aabb()
	var q := 1e9
	var neri := 0
	var tutti := 0
	var salto := 0.0
	var luce := 0.0
	var scala := Vector2(im.get_size()) / get_viewport().get_visible_rect().size
	for i in 70:
		var prima := Color(-1, 0, 0)
		for j in 70:
			var w := Vector3(lerpf(r.position.x, r.end.x, (i + 0.5) / 70.0), p.global_position.y, lerpf(r.position.z, r.end.z, (j + 0.5) / 70.0))
			if cam.is_position_behind(w):
				continue
			var s := cam.unproject_position(w) * scala
			if s.x < 0 or s.y < 0 or s.x >= im.get_width() or s.y >= im.get_height():
				continue
			var c := im.get_pixelv(Vector2i(s))
			tutti += 1
			luce += (c.r + c.g + c.b) / 3.0
			if maxf(c.r, maxf(c.g, c.b)) < 0.035:
				neri += 1
			if prima.r >= 0.0:
				salto += (absf(c.r - prima.r) + absf(c.g - prima.g) + absf(c.b - prima.b)) / 3.0
			prima = c
	return "punti %d, neri %.1f%%, luce %.4f, salto %.4f" % [tutti, 100.0 * neri / maxf(tutti, 1), luce / maxf(tutti, 1), salto / maxf(tutti, 1)]


## Una luce spenta per volta: chi è che rovina l'acqua.
func _cerca_luce(nome: String, peli: Array) -> void:
	var vicini := _peli_vicini(peli)
	if vicini.is_empty():
		print("LUCI: nessuna acqua vicina")
		return
	var p := vicini[0] as MeshInstance3D
	var luci := _luci_sul_pelo(p)
	print("LUCI %s: %d luci sull'acqua %s" % [nome, luci.size(), p.get_path()])
	for l: Light3D in luci:
		print("   ", _dice_luce(l))
	var spegni := func(quali: Array, si: bool) -> void:
		for l: Light3D in quali:
			RenderingServer.instance_set_visible(l.get_instance(), not si)
	var prova := func(come: String, quali: Array, salva: bool) -> void:
		spegni.call(quali, true)
		for i in 2:
			await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		print("LUCI %s: %s" % [come, _misura_pelo(im, p)])
		if salva:
			im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
			im.save_jpg(cartella.path_join("%s_%s.jpg" % [nome, come]), 0.85)
		spegni.call(quali, false)
	await prova.call("luci_tutte", [], true)
	await prova.call("luci_nessuna", luci, true)
	var decal := get_tree().root.find_children("*", "Decal", true, false).filter(func(d: Node) -> bool: return (d as Decal).is_visible_in_tree())
	for i in luci.size():
		await prova.call("senza_%02d_%s" % [i, luci[i].name], [luci[i]], false)
	for d: Decal in decal:
		RenderingServer.instance_set_visible(d.get_instance(), false)
	await prova.call("senza_decalcomanie", [], true)
	for d: Decal in decal:
		RenderingServer.instance_set_visible(d.get_instance(), true)
	await prova.call("luci_tutte_dopo", [], false)


func _guarda_acqua(g: Node3D) -> void:
	if _acqua_peli.is_empty() or Engine.get_process_frames() % 60 == 0:
		_acqua_peli = get_tree().root.find_children("*", "", true, false).filter(func(b: Node) -> bool: return b.has_method(&"get_surface") and b.call(&"get_surface") != null).map(func(b: Node) -> Variant: return b.call(&"get_surface"))
	var cam := get_viewport().get_camera_3d()
	if cam == null or not cam.is_inside_tree():
		return
	var da := cam.global_position
	var v := -cam.global_basis.z
	var trovata: MeshInstance3D = null
	for s in _acqua_peli:
		if not is_instance_valid(s) or not (s as MeshInstance3D).is_inside_tree() or not (s as MeshInstance3D).is_visible_in_tree() or v.y > -0.05:
			continue
		var r := (s as MeshInstance3D).global_transform * (s as MeshInstance3D).get_aabb()
		var k := ((s as MeshInstance3D).global_position.y - da.y) / v.y
		var q := da + v * k
		if k > 0.0 and k < 3.5 and q.x > r.position.x and q.x < r.end.x and q.z > r.position.z and q.z < r.end.z:
			trovata = s
	if trovata == null:
		_acqua_no += 1
		if _acqua_no > 20:
			_acqua_da = 0
		return
	_acqua_no = 0
	_acqua_da += 1
	if _acqua_da == 12:
		_acqua_n += 1
		print("ACQUA %d a %.1f s: %s, in %s, %s" % [_acqua_n, _tempo, tappa, g.global_position.snapped(Vector3.ONE * 0.1), trovata.get_path()])
		if modo == "foto" and _acqua_n in acque and not _occupato:
			_scatta("_a%d" % _acqua_n)


## Luci, nebbie, decalcomanie e sonde coi numeri che non stanno in piedi: posizioni non valide, portate a zero, basi schiacciate.
func _strane() -> void:
	var n := 0
	for v: VisualInstance3D in get_tree().root.find_children("*", "VisualInstance3D", true, false):
		if not v.is_visible_in_tree():
			continue
		var male := []
		var x := v.global_transform
		if not x.is_finite():
			male.append("posizione %s" % x)
		elif v is Light3D or v is Decal or v is ReflectionProbe or v is FogVolume:
			if absf(x.basis.determinant()) < 1e-6:
				male.append("base schiacciata %s" % x.basis)
		if v is Light3D:
			n += 1
			var l := v as Light3D
			if not is_finite(l.light_energy) or absf(l.light_energy) > 500.0:
				male.append("energia %s" % l.light_energy)
			if not (is_finite(l.light_color.r) and is_finite(l.light_color.g) and is_finite(l.light_color.b)):
				male.append("colore %s" % l.light_color)
			for q in [&"omni_range", &"spot_range", &"area_range"]:
				if q in l and (not is_finite(float(l.get(q))) or float(l.get(q)) <= 0.01):
					male.append("%s %s" % [q, l.get(q)])
			for q in [&"omni_attenuation", &"spot_attenuation", &"spot_angle", &"spot_angle_attenuation", &"light_size", &"light_specular", &"light_indirect_energy", &"light_volumetric_fog_energy", &"shadow_blur", &"shadow_bias", &"shadow_normal_bias"]:
				if q in l and (not is_finite(float(l.get(q))) or float(l.get(q)) < 0.0 or float(l.get(q)) > 90.0):
					male.append("%s %s" % [q, l.get(q)])
		if not male.is_empty():
			print("  STRANA %s [%s]: %s" % [v.get_path(), v.get_class(), "; ".join(male)])
	print("  STRANE: guardate %d luci accese" % n)


## La simulazione delle increspature letta dalla scheda: altezza, valori non validi, salto fra vicini, schiuma, rosa; e l'immagine.
func _onde_vere(nome: String) -> void:
	var g := _g() as Node3D
	var rd := RenderingServer.get_rendering_device()
	if g == null or rd == null:
		return
	for b: Node in get_tree().root.find_children("*", "", true, false):
		if not (&"ripple_sim" in b) or b.get(&"ripple_sim") == null or not b.has_method(&"get_rect"):
			continue
		var r: Rect2 = b.call(&"get_rect")
		var q := Vector2(g.global_position.x, g.global_position.z)
		if q.distance_to(q.clamp(r.position, r.end)) > 4.0 or absf(float(b.get(&"level")) - g.global_position.y) > 4.0:
			continue
		var s: Object = b.get(&"ripple_sim")
		var lato: Vector2i = s.get(&"size")
		for i in 2:
			var t: RID = (s.get(&"_tex") as Array)[i]
			if not t.is_valid():
				continue
			var d := rd.texture_get_data(t, 0).to_float32_array()
			if d.size() < lato.x * lato.y * 4:
				print("ONDE %s %s: non si legge (%d)" % [nome, b.name, d.size()])
				continue
			var lo := 1e9
			var hi := -1e9
			var male := 0
			var salto := 0.0
			var schiuma := 0.0
			var rosa := 0.0
			var im := Image.create_empty(lato.x, lato.y, false, Image.FORMAT_RGB8)
			for y in lato.y:
				for x in lato.x:
					var k := (y * lato.x + x) * 4
					var h := d[k]
					if not is_finite(h) or not is_finite(d[k + 1]) or not is_finite(d[k + 2]) or not is_finite(d[k + 3]):
						male += 1
						im.set_pixel(x, y, Color(1, 0, 1))
						continue
					lo = minf(lo, h)
					hi = maxf(hi, h)
					schiuma = maxf(schiuma, d[k + 2])
					rosa = maxf(rosa, d[k + 3])
					if x > 0 and is_finite(d[k - 4]):
						salto = maxf(salto, absf(h - d[k - 4]))
					im.set_pixel(x, y, Color(clampf(h * 8.0 + 0.5, 0, 1), clampf(d[k + 2], 0, 1), clampf(d[k + 3], 0, 1)))
			print("ONDE %s %s_%s tex%d%s (%dx%d): altezza %.4f..%.4f m, non validi %d, salto %.4f, schiuma %.2f, rosa %.3f" % [nome, b.get_parent().name, b.name, i, " (quella in vista)" if (s.get(&"texture") as Texture2DRD).texture_rd_rid == t else "",
					lato.x, lato.y, lo, hi, male, salto, schiuma, rosa])
			im.resize(im.get_width() * (4 if lato.x < 200 else 1), im.get_height() * (4 if lato.x < 200 else 1), Image.INTERPOLATE_NEAREST)
			im.save_png(cartella.path_join("onde_%s_%s_tex%d.png" % [nome, b.name, i]))


var _cubo_nota := ""


## Una faccia della fotografia che l'acqua usa per i riflessi, appena letta: quanti valori non validi, quanto è forte, e l'immagine.
func _faccia(b: Node, faccia: int, im: Image) -> void:
	var male := 0
	var enormi := 0
	var negativi := 0
	var forte := 0.0
	var somma := 0.0
	var salto := 0.0
	var w := im.get_width()
	var fuori := Image.create_empty(w, im.get_height(), false, Image.FORMAT_RGB8)
	var prima := 0.0
	for y in im.get_height():
		for x in w:
			var c := im.get_pixel(x, y)
			if not (is_finite(c.r) and is_finite(c.g) and is_finite(c.b)):
				male += 1
				fuori.set_pixel(x, y, Color(1, 0, 1))
				continue
			var m := maxf(c.r, maxf(c.g, c.b))
			if minf(c.r, minf(c.g, c.b)) < -0.001:
				negativi += 1
			if m > 1000.0:
				enormi += 1
			forte = maxf(forte, m)
			somma += minf(m, 100.0)
			if x > 0:
				salto += minf(absf(m - prima), 100.0)
			prima = m
			fuori.set_pixel(x, y, Color(clampf(c.r * 4.0, 0, 1), clampf(c.g * 4.0, 0, 1), clampf(c.b * 4.0, 0, 1)))
	var n := float(w * im.get_height())
	print("FACCIA %s%s/%s %d a %.1f s, fotogramma disegnato %d: non validi %d, enormi %d, negativi %d, massimo %.3f, media %.4f, salto %.4f" % [_cubo_nota, b.get_parent().name if b.get_parent() else "", b.name, faccia, _tempo, Engine.get_frames_drawn(),
			male, enormi, negativi, forte, somma / n, salto / n])
	if male > 0 or salto / n > 0.2 or _cubo_nota != "" or String(b.name).contains("Lavapiedi"):
		fuori.save_png(cartella.path_join("faccia_%s%s_%d_f%d.png" % [_cubo_nota, b.name, faccia, Engine.get_frames_drawn()]))


## La stessa fotografia rifatta adesso, a gioco fermo, cambiando una cosa per volta.
func _cubi(peli: Array) -> void:
	var c := load("res://addons/acqua/scripts/water_env_capture.gd") as Script
	for p: MeshInstance3D in _peli_vicini(peli):
		var b := p.get_parent()
		var cat: Node = b.get(&"_env_capture")
		if cat == null:
			print("CUBO: %s non ha la fotografia" % b.name)
			continue
		for k in [["uguale", true, 2, true], ["senza_nebbia", false, 2, true], ["sfondo_nero", true, 2, false], ["attesa_5", true, 5, true]]:
			_cubo_nota = k[0] + "_"
			c.set(&"prova_nebbia", k[1])
			c.set(&"prova_attesa", k[2])
			c.set(&"prova_sfondo", k[3])
			await cat.call(&"capture", b)
			for i in 2:
				await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
			im.save_jpg(cartella.path_join("cubo_%s.jpg" % k[0]), 0.85)
			print("CUBO %s in %.0f s" % [k[0], (Time.get_ticks_msec() - _t0) / 1000.0])
		_cubo_nota = ""
		c.set(&"prova_nebbia", true)
		c.set(&"prova_attesa", 2)
		c.set(&"prova_sfondo", true)


## Disegna [param n] fotogrammi col gioco che va, come succede davvero appena si entra, poi torna a non disegnare.
func disegna_per(n: int) -> void:
	_occupato = true
	_disegna(true)
	for i in n:
		await RenderingServer.frame_post_draw
	_disegna(false)
	_occupato = false
	print("DISEGNATI %d fotogrammi, fino a %.1f s, in %.0f s" % [n, _tempo, (Time.get_ticks_msec() - _t0) / 1000.0])
