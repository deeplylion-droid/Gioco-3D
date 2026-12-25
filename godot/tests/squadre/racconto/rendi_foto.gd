extends Node
## Rende la foto nera finita dal motore, dagli occhi di chi sta nel girotondo, con la barca, la luna e la stanza vere (racconto.md, 4):
## senza.png (la barca vuota, la gente ai lati), allora.png (col più piccolo), e le maschere. Poi assets_src/finale/foto_nera.py le unisce.
## Uso: ... --resolution 1024x1024 --script res://tests/run.gd -- res://tests/squadre/racconto/rendi_foto.gd <cartella>

const MEZZO := 0.4112


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var fuori := OS.get_cmdline_user_args()[1]
	var s := (load("res://scenes/racconto/finale_passo.tscn") as PackedScene).instantiate()
	s.set_script(null)
	add_child(s)
	s.get_node(^"Player").queue_free()
	var stanza := (load("res://scripts/racconto/finale/finale_passo.gd") as GDScript)
	var n := Node3D.new()
	add_child(n)
	# (la stanza di prova, senza farla partire)
	n.set_script(stanza)
	n.call(&"_stanza")
	n.set_process_unhandled_input(false)
	var f := FinaleCulla.nuovo()
	n.add_child(f)
	f.barca.visible = true
	f.barca.mare = 0.0
	for a in f.attori:
		a.visible = false
	f._mare.set_shader_parameter(&"forza", 0.75)
	f._mare.set_shader_parameter(&"pupilla", 0.9)
	f._lampada_barca.light_energy = 5.5
	var cam := Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.fov = rad_to_deg(2.0 * atan(MEZZO))
	n.add_child(cam)
	cam.position = FinaleCulla.TU + Vector3(0, 1.6, 0)
	cam.make_current()
	# il flash della macchina di allora: poco sopra l'obiettivo
	var fl := SpotLight3D.new()
	fl.light_color = Color(0.93, 0.96, 1.0)
	fl.light_energy = 2.4
	fl.spot_range = 12
	fl.spot_angle = 34
	fl.spot_attenuation = 0.6
	fl.shadow_enabled = true
	fl.position = cam.position + Vector3(0.10, 0.16, 0)
	n.add_child(fl)
	var gente := Node3D.new()
	n.add_child(gente)
	# ognuno dov'è adesso chi porta il suo colore; in due posti dove oggi non c'è nessuno, una treccia e un fiocco
	var chi := {1: &"margherita", 2: &"berretto", 3: &"squalo", 4: &"aquilone", 5: &"ape"}
	for i: int in chi:
		_metti(gente, chi[i], f._posto(i) * Vector3(1.05, 1, 1), FinaleCulla.BARCA + Vector3(0, 0, 0.8))
	_metti(gente, &"treccia", FinaleCulla.BARCA + Vector3(-1.45, 0, 0.35), FinaleCulla.BARCA + Vector3(0, 0, 0.8))
	_metti(gente, &"fiocco", FinaleCulla.BARCA + Vector3(1.42, 0, -0.05), FinaleCulla.BARCA + Vector3(0, 0, 0.8))
	# il cubo era già così
	f.attori[0].visible = true
	f.attori[0].position = f._posto(0) * Vector3(1.05, 1, 1)
	f._voltati(f.attori[0], cam.position)
	# il più piccolo, seduto sul cuscino: contro il flash alza una mano, e il guanto è di tre misure più grande
	var p := OmbreBambini.vestito(&"balena", Vector2(0.20, 0.66))
	p.position = Vector3(0, -BarcaCulla.SOFFITTO + 0.70 - 0.42, 0.52)
	f.barca.dentro.add_child(p)
	var g := Node3D.new()
	var bianco := StandardMaterial3D.new()
	bianco.albedo_color = Color(0.78, 0.77, 0.73)
	bianco.roughness = 0.8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	OmbreBambini._osso(st, Vector3(0.10, -0.14, 0), Vector3(0.03, -0.03, 0.02), 0.030, 0.052)
	OmbreBambini._palla(st, Vector3(0, 0.03, 0.02), Vector3(0.082, 0.080, 0.040), 16)
	for d: Array in [[-0.055, 0.30, 0.10], [-0.012, 0.05, 0.115], [0.034, -0.16, 0.105], [0.072, -0.95, 0.075]]:
		var b0 := Vector3(d[0], 0.085 if d[0] < 0.06 else 0.03, 0.02)
		OmbreBambini._osso(st, b0, b0 + Vector3(-sin(d[1]), cos(d[1]), 0.1) * d[2], 0.027, 0.024)
	var gm := MeshInstance3D.new()
	gm.mesh = st.commit()
	gm.material_override = bianco
	g.add_child(gm)
	g.position = p.position + Vector3(-0.015, 0.865, 0.20)
	f.barca.dentro.add_child(g)
	p.visible = false
	g.visible = false
	for i in 12:
		await get_tree().process_frame
	await _scatta(fuori + "/senza.png")
	p.visible = true
	g.visible = true
	await _scatta(fuori + "/allora.png")
	p.visible = false
	g.visible = false
	gente.visible = false
	f.attori[0].visible = false
	await _scatta(fuori + "/vuota.png")
	f.barca.visible = false
	await _scatta(fuori + "/stanza.png")
	print("foto fatte")
	get_tree().quit()


func _metti(padre: Node3D, chi: StringName, dove: Vector3, verso: Vector3) -> void:
	var o := OmbreBambini.vestito(chi)
	padre.add_child(o)
	o.position = dove
	var d := (verso - dove).lerp(FinaleCulla.TU - dove, 0.35)
	o.rotation.y = atan2(d.x, d.z)


func _scatta(dove: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dove)
