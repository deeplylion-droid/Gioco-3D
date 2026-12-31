extends Node
## L'acqua del lava-piedi mentre si aspira, dagli occhi di chi gioca, con gli interni da soli. Gira uguale sulla 0.6.1 e adesso.
## Uso: regole_lavapiedi.gd <cartella> vivo=1 (ogni fotogramma disegnato, come giocando) | vivo=0 (come il film: si disegna solo allo scatto)
## Alla fine, a gioco fermo, lo stesso fotogramma togliendo una cosa per volta: dice da che cosa viene il difetto.

const POSTO := Vector3(-9.7, 0.0, 40.9)

var o := {}
var p: Player
var vivo := true
var cartella := ""
var _t0 := 0


func _ready() -> void:
	_run.call_deferred()


func _disegna(si: bool) -> void:
	RenderingServer.render_loop_enabled = si
	RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), si)


func _run() -> void:
	_t0 = Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0) if "=" in a else "cartella"] = a.substr(a.find("=") + 1)
	cartella = o["cartella"]
	vivo = o.get("vivo", "1") == "1"
	DirAccess.make_dir_recursive_absolute(cartella)
	seed(1)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	Grafica.applica_preset(o.get("preset", "alto"))
	var radice := Node3D.new()
	radice.name = "InterniSoli"
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color.BLACK
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	radice.add_child(we)
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	radice.add_child(p)
	p.get_node(^"HUD").visible = false
	var n := (load("res://scenes/interni/interni.tscn") as PackedScene).instantiate() as Node3D
	n.position = POSTO
	n.set(&"giocatore_proprio", false)
	radice.add_child(n)
	# (si disegna finché l'acqua non ha fotografato la stanza, come nel gioco: con la vista spenta la fotografia non viene mai)
	for i in 60:
		await RenderingServer.frame_post_draw
		var fatte := true
		for b: Node in n.find_children("*", "", true, false):
			if b.has_method(&"get_surface") and b.get(&"material"):
				fatte = fatte and b.get(&"_env_capture") != null and (b.get(&"material") as ShaderMaterial).get_shader_parameter(&"env_cubemap_valid") == true
		if fatte and i > 14:
			print("FOTOGRAFIA fatta dopo %d fotogrammi" % i)
			break
	_disegna(false)
	p.water_pack.set_equipped(true, false)
	p.water_pack.tank_amount = 0.0
	p.teleport(Vector3(0.0, 0.0, 29.3), 0.0)
	for i in 60:
		await get_tree().physics_frame
	Grafica.applica_tutto()
	p.input_enabled = true
	p.look_at_point(Vector3(0.0, -0.1, 27.7))
	# (nel film si arriva qui dopo ventisette secondi di gioco)
	for i in int(o.get("attesa", "300")):
		await get_tree().physics_frame
	p.look_at_point(Vector3(0.0, -0.1, 27.7))
	_monta_spie()
	await _avanti(int(o.get("prima", "40")))
	await _scatta("0_ferma")
	Input.action_press(&"suck")
	await _avanti(50)
	await _scatta("1_aspira_50")
	await _avanti(40)
	await _scatta("2_aspira_90")
	if o.get("varianti", "1") == "1":
		await _varianti()
	Input.action_release(&"suck")
	print("RISULTATO: fatto, 0 falliti")
	get_tree().quit(0)


## [param k] fotogrammi di gioco: disegnati tutti, o nessuno.
func _avanti(k: int) -> void:
	_disegna(vivo)
	for i in k:
		if vivo:
			await RenderingServer.frame_post_draw
		else:
			await get_tree().physics_frame


func _scatta(nome: String, disegni := 4) -> void:
	get_tree().paused = true
	_disegna(true)
	for i in disegni:
		await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_jpg(cartella.path_join(nome + ".jpg"), 0.92)
	_disegna(vivo)
	get_tree().paused = false
	print("SCATTO %s in %.0f s, tanica %.1f" % [nome, (Time.get_ticks_msec() - _t0) / 1000.0, p.water_pack.tank_amount])
	_onde(nome)


## La simulazione delle increspature, copiata in una vista piccola: altezza (m) minima e massima, salto fra vicini, e l'immagine.
var _spie := {}


func _monta_spie() -> void:
	for b: Node in get_tree().root.find_children("*", "", true, false):
		if not (&"ripple_sim" in b) or b.get(&"ripple_sim") == null:
			continue
		var s: Object = b.get(&"ripple_sim")
		var v := SubViewport.new()
		v.size = s.get(&"size")
		v.use_hdr_2d = true
		v.disable_3d = true
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var r := ColorRect.new()
		r.size = Vector2(v.size)
		var sh := Shader.new()
		sh.code = "shader_type canvas_item; render_mode unshaded; uniform sampler2D t : filter_nearest; void fragment() { vec4 q = texture(t, UV); COLOR = vec4(q.r * 4.0 + 0.5, q.b, q.a, 1.0); }"
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("t", s.get(&"texture"))
		r.material = m
		v.add_child(r)
		get_tree().root.add_child(v)
		_spie[String(b.get_parent().name) + "_" + String(b.name)] = [v, s]


func _onde(nome: String) -> void:
	for k in _spie:
		var im: Image = (_spie[k][0] as SubViewport).get_texture().get_image()
		var s: Object = _spie[k][1]
		if im == null or im.is_empty():
			print("ONDE %s %s: niente" % [nome, k])
			continue
		var lo := 1e9
		var hi := -1e9
		var dx := 0.0
		var dy := 0.0
		var rosa := 0.0
		var schiuma := 0.0
		for y in im.get_height():
			for x in im.get_width():
				var c := im.get_pixel(x, y)
				var h := (c.r - 0.5) / 4.0
				lo = minf(lo, h)
				hi = maxf(hi, h)
				schiuma = maxf(schiuma, c.g)
				rosa = maxf(rosa, c.b)
				if x > 0:
					dx = maxf(dx, absf(c.r - im.get_pixel(x - 1, y).r) / 4.0)
				if y > 0:
					dy = maxf(dy, absf(c.r - im.get_pixel(x, y - 1).r) / 4.0)
		print("ONDE %s %s (%dx%d, cella %s): altezza %.4f..%.4f m, salto fra vicini x %.4f y %.4f, schiuma %.2f, rosa %.3f" % [nome, k, im.get_width(), im.get_height(),
				s.call(&"cell_size"), lo, hi, dx, dy, schiuma, rosa])
		im.convert(Image.FORMAT_RGB8)
		im.resize(im.get_width() * 4, im.get_height() * 4, Image.INTERPOLATE_NEAREST)
		im.save_jpg(cartella.path_join("onde_%s_%s.jpg" % [nome, k]), 0.95)


func _varianti() -> void:
	get_tree().paused = true
	var peli := []
	for n: MeshInstance3D in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var m := n.get_active_material(0) if n.mesh and n.mesh.get_surface_count() > 0 else null
		if m is ShaderMaterial and (m as ShaderMaterial).shader and (m as ShaderMaterial).shader.resource_path.contains("water_surface"):
			peli.append(n)
			var mm := m as ShaderMaterial
			print("PELO %s: " % n.get_path(), ["reflection_mode", "onde_forza", "ripple_normal_strength", "refraction_strength", "reflection_strength", "absorption", "turbidity", "env_cubemap_valid",
					"riflesso_in_emissione", "max_view_depth", "alta"].map(func(q: String) -> String: return "%s=%s" % [q, mm.get_shader_parameter(q)]))
	for q in ["water_lei", "water_lei_stato", "water_lei_velo", "water_quality", "nave_giu"]:
		print("GLOBALE %s = %s" % [q, RenderingServer.global_shader_parameter_get(q)])
	var luci := get_tree().root.find_children("*", "Light3D", true, false).filter(func(l: Node) -> bool: return (l as Light3D).shadow_enabled)
	var lancia: Node3D = p.water_pack.get(&"view_model")
	_disegna(true)
	var par := {"senza_onde_vive": [&"onde_forza", 0.0], "senza_increspature": [&"ripple_normal_strength", 0.0], "senza_riflesso": [&"reflection_strength", 0.0],
			"senza_raggi": [&"reflection_mode", 0], "senza_rifrazione": [&"refraction_strength", 0.0]}
	for k in par:
		var prima := peli.map(func(x: MeshInstance3D) -> Variant: return (x.get_active_material(0) as ShaderMaterial).get_shader_parameter(par[k][0]))
		for x: MeshInstance3D in peli:
			(x.get_active_material(0) as ShaderMaterial).set_shader_parameter(par[k][0], par[k][1])
		await _variante(k)
		for i in peli.size():
			(peli[i].get_active_material(0) as ShaderMaterial).set_shader_parameter(par[k][0], prima[i])
	for x: MeshInstance3D in peli:
		RenderingServer.instance_set_visible(x.get_instance(), false)
	await _variante("senza_pelo")
	for x: MeshInstance3D in peli:
		RenderingServer.instance_set_visible(x.get_instance(), x.is_visible_in_tree())
	for l: Light3D in luci:
		RenderingServer.light_set_shadow(l.get_base(), false)
	await _variante("senza_ombre")
	for l: Light3D in luci:
		RenderingServer.light_set_shadow(l.get_base(), true)
	if lancia:
		lancia.visible = false
		await _variante("senza_lancia")
		lancia.visible = true
	await _variante("tutto")
	get_tree().paused = false


func _variante(nome: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join("3_%s.jpg" % nome), 0.92)
	print("SCATTO 3_%s in %.0f s" % [nome, (Time.get_ticks_msec() - _t0) / 1000.0])
