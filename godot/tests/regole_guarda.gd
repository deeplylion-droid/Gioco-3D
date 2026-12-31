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
