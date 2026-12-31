extends Node
## Quanto costa ogni cosa in una vista, sul renderer software: a tempo fermo si cambia una cosa per volta (i materiali, le luci, la nebbia, le
## superfici trasparenti) e si leggono i tempi di ogni passata. Prima si decomprimono tutte le texture: llvmpipe legge le BC7 col processore,
## una scheda vera no. Per ogni prova anche quanto cambia l'immagine rispetto a quella intera.
## Uso, col renderer vero e settings/stdout/print_gpu_profile=true in override.cfg:
##   ... run.gd -- res://tests/costo_vista.gd <scena.tscn> <cartella> <x,y,z> <x,y,z guardato> [prova,prova,...] [--misura=640x360]
## Le prove: vedi [method _prove]. Senza, tutte.

const FERME := 3
var cartella := ""
var _cam: Camera3D
var _prima: Image
var _ris := {}
## Quanti fotogrammi si aspetta, al più, che le ombre si fermino.
var attesa_ombre := 24


func _ready() -> void:
	_run.call_deferred()


func _v(s: String) -> Vector3:
	var f := s.split_floats(",")
	return Vector3(f[0], f[1], f[2])


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[2]
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	seed(1)
	Grafica.applica_preset("alto")
	var quali: Array = []
	var misura := Vector2i(640, 360)
	for x in a.slice(5):
		if x.begins_with("--misura="):
			misura = Vector2i(int(x.get_slice("=", 1).get_slice("x", 0)), int(x.get_slice("x", 1)))
		else:
			quali = Array(x.split(","))
	get_window().size = misura
	get_tree().change_scene_to_file(a[1])
	for i in 60:
		await get_tree().process_frame
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_cam.near = 0.05
	get_tree().current_scene.add_child(_cam)
	_cam.look_at_from_position(_v(a[3]), _v(a[4]))
	_cam.make_current()
	for i in 20:
		await get_tree().process_frame
	Engine.time_scale = 0.0
	await _misura_prova("compressa")
	print("COSTO texture decompresse: %d" % _decomprimi())
	await _misura_prova("intera")
	_prima = await _scatta("intera")
	for p: Array in _prove():
		if not quali.is_empty() and not p[0] in quali:
			continue
		var indietro: Callable = p[1].call()
		if not indietro.is_valid():
			print("COSTO %-22s non c'è" % p[0])
			continue
		await _misura_prova(p[0])
		var im := await _scatta(p[0])
		var d := _diverse(_prima, im)
		_ris[p[0]]["immagine"] = d
		print("COSTO    immagine: media %.4f su 255, massima %d, il quadretto peggiore %.2f" % [d[0], d[1], d[2]])
		indietro.call()
	await _misura_prova("intera di nuovo")
	var f := FileAccess.open(cartella.path_join("costo.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(_ris, "\t", false))
	f.close()
	get_tree().quit()


func _misura_prova(nome: String) -> void:
	# (le versioni svelte degli shader si preparano in sottofondo: si aspetta che ci siano)
	var pipeline := -1
	var uguali := 0
	for i in 40:
		await RenderingServer.frame_post_draw
		var ora := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)
		uguali = uguali + 1 if ora == pipeline else 0
		pipeline = ora
		if uguali >= 5 and (_ombre() == 0 or i > attesa_ombre):
			break
	var rd := RenderingServer.get_rendering_device()
	var tot := {}
	var intero := 0.0
	for k in FERME:
		await RenderingServer.frame_post_draw
		var n := rd.get_captured_timestamps_count()
		for i in n - 1:
			var ms := (rd.get_captured_timestamp_gpu_time(i + 1) - rd.get_captured_timestamp_gpu_time(i)) / 1000000.0
			var chi := rd.get_captured_timestamp_name(i)
			tot[chi] = float(tot.get(chi, 0.0)) + ms / FERME
			intero += ms / FERME
	var righe := tot.keys()
	righe.sort_custom(func(x: String, y: String) -> bool: return tot[x] > tot[y])
	_ris[nome] = {"totale": intero, "passate": tot, "ombre": _ombre()}
	print("COSTO %-22s %7.0f ms, ombre %d | %s" % [nome, intero, _ombre(), " | ".join(righe.slice(0, 9).map(func(x: String) -> String: return "%s %.0f" % [x, tot[x]]))])


func _ombre() -> int:
	return RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW,
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)


func _scatta(nome: String) -> Image:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_png(cartella.path_join(nome + ".png"))
	return im


# ------------------------------------------------------------------------------------------------------------ le prove

## [nome, funzione che cambia e torna chi rimette com'era].
func _prove() -> Array:
	return [
		["nude", func() -> Callable: return _nude(func(m: ShaderMaterial) -> bool: return true)],
		["senza_superfici", func() -> Callable: return _nude(func(m: ShaderMaterial) -> bool: return m.shader.resource_path.contains("/superfici/"))],
		["senza_pelle", func() -> Callable: return _nude(func(m: ShaderMaterial) -> bool: return m.shader.resource_path.contains("/interni/pelle_"))],
		["aniso_0", func() -> Callable: return _aniso(0)],
		["aniso_4", func() -> Callable: return _aniso(2)],
		["rumore_senza_aniso", func() -> Callable: return _codice("/interni/pelle_", func(c: String) -> String:
			return _senza_aniso(c, ["rumore", "colature"]))],
		["pelle_senza_aniso", func() -> Callable: return _codice("/interni/pelle_", func(c: String) -> String:
			return c.replace("filter_linear_mipmap_anisotropic", "filter_linear_mipmap"))],
		["senza_trasparenti", func() -> Callable: return _nascondi(func(n: Node) -> bool: return n is GeometryInstance3D and _trasparente(n))],
		["senza_oblo", func() -> Callable: return _nascondi(func(n: Node) -> bool: return n is MeshInstance3D and String(n.name).to_lower().contains("oblo"))],
		["senza_nebbie", func() -> Callable: return _nascondi(func(n: Node) -> bool: return n is FogVolume)],
		["senza_particelle", func() -> Callable: return _nascondi(func(n: Node) -> bool: return n is GPUParticles3D or n is MultiMeshInstance3D)],
		["senza_decal", func() -> Callable: return _nascondi(func(n: Node) -> bool: return n is Decal)],
		["senza_sonde", func() -> Callable: return _nascondi(func(n: Node) -> bool: return n is ReflectionProbe)],
		["senza_gi", func() -> Callable: return _nascondi(func(n: Node) -> bool: return n is VoxelGI)],
		["senza_luci_senza_ombra", func() -> Callable: return _nascondi(func(n: Node) -> bool: return n is Light3D and not (n as Light3D).shadow_enabled)],
		["senza_luci", func() -> Callable: return _nascondi(func(n: Node) -> bool: return n is Light3D)],
		["senza_effetti", _senza_effetti],
	]


func _nascondi(quali: Callable) -> Callable:
	var l: Array = get_tree().root.find_children("*", "VisualInstance3D", true, false).filter(func(n: Node3D) -> bool: return n.is_visible_in_tree() and quali.call(n))
	if l.is_empty():
		return Callable()
	print("COSTO   nascosti %d: %s" % [l.size(), ", ".join(l.slice(0, 12).map(func(n: Node) -> String: return String(n.name)))])
	# (al motore soltanto: gli script non se ne accorgono)
	for n: VisualInstance3D in l:
		RenderingServer.instance_set_visible(n.get_instance(), false)
	return func() -> void:
		for n: VisualInstance3D in l:
			RenderingServer.instance_set_visible(n.get_instance(), true)


func _materiali_di(n: Node) -> Array:
	var l: Array = []
	if n is GeometryInstance3D and (n as GeometryInstance3D).material_override:
		l.append((n as GeometryInstance3D).material_override)
	elif n is MeshInstance3D and (n as MeshInstance3D).mesh:
		for i in (n as MeshInstance3D).mesh.get_surface_count():
			l.append((n as MeshInstance3D).get_active_material(i))
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh and (n as MultiMeshInstance3D).multimesh.mesh:
		for i in (n as MultiMeshInstance3D).multimesh.mesh.get_surface_count():
			l.append((n as MultiMeshInstance3D).multimesh.mesh.surface_get_material(i))
	return l.filter(func(m: Material) -> bool: return m != null)


func _tutti_i_materiali() -> Array:
	var d := {}
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		for m: Material in _materiali_di(n):
			while m:
				d[m] = true
				m = m.next_pass
	return d.keys()


func _trasparente(n: Node) -> bool:
	return _materiali_di(n).any(func(m: Material) -> bool:
		if m is BaseMaterial3D:
			return (m as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or (m as BaseMaterial3D).blend_mode != BaseMaterial3D.BLEND_MODE_MIX
		var c := (m as ShaderMaterial).shader.code if m is ShaderMaterial and (m as ShaderMaterial).shader else ""
		return (c.contains("ALPHA =") or c.contains("blend_add") or c.contains("hint_screen_texture")) and not c.contains("ALPHA_SCISSOR_THRESHOLD ="))


## I materiali con uno shader nostro, opachi, diventano grigi e lisci: resta il costo della geometria e delle luci.
func _nude(quali: Callable) -> Callable:
	var grigio := StandardMaterial3D.new()
	grigio.albedo_color = Color(0.3, 0.3, 0.3)
	grigio.roughness = 0.6
	var cambiati := []
	for n: MeshInstance3D in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or not n.is_visible_in_tree() or _trasparente(n) or n.material_override:
			continue
		for i in n.mesh.get_surface_count():
			var m := n.get_active_material(i) as ShaderMaterial
			if m and m.shader and quali.call(m):
				cambiati.append([n, i, n.get_surface_override_material(i)])
				n.set_surface_override_material(i, grigio)
	if cambiati.is_empty():
		return Callable()
	print("COSTO   superfici cambiate: %d" % cambiati.size())
	return func() -> void:
		for c: Array in cambiati:
			(c[0] as MeshInstance3D).set_surface_override_material(c[1], c[2])


## Il filtro anisotropo delle texture: 0 spento, 1 2x, 2 4x, 3 8x, 4 16x.
func _aniso(quanto: int) -> Callable:
	var v := get_viewport()
	var prima: int = v.get(&"anisotropic_filtering_level")
	v.set(&"anisotropic_filtering_level", quanto)
	return func() -> void: v.set(&"anisotropic_filtering_level", prima)


static func _senza_aniso(codice: String, quali: Array) -> String:
	var righe := codice.split("\n")
	for i in righe.size():
		if righe[i].begins_with("uniform sampler") and quali.any(func(q: String) -> bool: return righe[i].contains(" " + q + " ")):
			righe[i] = righe[i].replace("filter_linear_mipmap_anisotropic", "filter_linear_mipmap")
	return "\n".join(righe)


## Lo stesso shader col testo cambiato da [param come] (con dentro i file inclusi), per i materiali il cui file contiene [param dove].
func _codice(dove: String, come: Callable) -> Callable:
	var cambiati := []
	var fatti := {}
	for m in _tutti_i_materiali():
		var sm := m as ShaderMaterial
		if sm == null or sm.shader == null or not sm.shader.resource_path.contains(dove):
			continue
		var prima := sm.shader
		if not fatti.has(prima):
			var c: String = come.call(_intero(prima.code))
			var s := Shader.new()
			s.code = c
			fatti[prima] = s
		cambiati.append([sm, prima])
		sm.shader = fatti[prima]
	if cambiati.is_empty():
		return Callable()
	print("COSTO   shader cambiati: %d, materiali %d" % [fatti.size(), cambiati.size()])
	return func() -> void:
		for c: Array in cambiati:
			(c[0] as ShaderMaterial).shader = c[1]


static func _intero(codice: String) -> String:
	var fuori := PackedStringArray()
	for r in codice.split("\n"):
		if r.strip_edges().begins_with("#include"):
			fuori.append(_intero(FileAccess.get_file_as_string(r.get_slice("\"", 1))))
		else:
			fuori.append(r)
	return "\n".join(fuori)


func _senza_effetti() -> Callable:
	var env: Environment = _cam.get_world_3d().environment
	if env == null:
		return Callable()
	var voci := ["ssao_enabled", "ssil_enabled", "ssr_enabled", "volumetric_fog_enabled"]
	var prima := {}
	for v: String in voci:
		prima[v] = env.get(v)
		env.set(v, false)
	return func() -> void:
		for v: String in voci:
			env.set(v, prima[v])


# ------------------------------------------------------------------------------------------------------------ le texture

## Una copia non compressa di ogni texture della scena, messa al suo posto nei materiali.
func _decomprimi() -> int:
	var fatte := {}
	for m: Material in _tutti_i_materiali():
		if m is ShaderMaterial and (m as ShaderMaterial).shader:
			for u: Dictionary in RenderingServer.get_shader_parameter_list((m as ShaderMaterial).shader.get_rid()):
				var t: Variant = (m as ShaderMaterial).get_shader_parameter(u["name"])
				if t is Texture2D or t is TextureLayered:
					var n := _aperta(t, fatte)
					if n:
						(m as ShaderMaterial).set_shader_parameter(u["name"], n)
		elif m is BaseMaterial3D:
			for i in BaseMaterial3D.TEXTURE_MAX:
				var t := (m as BaseMaterial3D).get_texture(i)
				if t:
					var n := _aperta(t, fatte) as Texture2D
					if n:
						(m as BaseMaterial3D).set_texture(i, n)
	return fatte.values().filter(func(x: Variant) -> bool: return x != null).size()


func _aperta(t: Texture, fatte: Dictionary) -> Texture:
	if fatte.has(t):
		return fatte[t]
	var n: Texture = null
	if t is Texture2D and not t is ViewportTexture:
		var im := (t as Texture2D).get_image()
		if im and im.is_compressed() and im.decompress() == OK:
			n = ImageTexture.create_from_image(im)
	elif t is Texture2DArray:
		var prima := (t as Texture2DArray).get_layer_data(0)
		if prima and prima.is_compressed():
			var l: Array[Image] = []
			for i in (t as Texture2DArray).get_layers():
				var im := (t as Texture2DArray).get_layer_data(i)
				im.decompress()
				l.append(im)
			n = Texture2DArray.new()
			(n as Texture2DArray).create_from_images(l)
	fatte[t] = n
	return n


## [differenza media, massima, la media del quadretto 16x16 peggiore], su 255.
static func _diverse(x: Image, y: Image) -> Array:
	var p := x.get_data()
	var q := y.get_data()
	var l := x.get_width()
	var somma := 0
	var peggio := 0
	var quadri := {}
	for i in p.size():
		var d := absi(p[i] - q[i])
		if d == 0:
			continue
		somma += d
		peggio = maxi(peggio, d)
		var k := Vector2i((i / 3) % l / 16, (i / 3) / l / 16)
		quadri[k] = int(quadri.get(k, 0)) + d
	return [float(somma) / p.size(), peggio, (quadri.values().max() if not quadri.is_empty() else 0) / 768.0]
