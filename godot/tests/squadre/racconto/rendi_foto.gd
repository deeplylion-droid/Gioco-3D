extends Node
## Rende la foto nera finita dal motore, dagli occhi di chi sta nel girotondo, con la barca, la luna e la stanza vere (racconto.md, 4):
## senza.png (la barca vuota, la gente ai lati), allora.png (col più piccolo), e le maschere. Poi assets_src/finale/foto_nera.py le unisce.
## Uso: ... --resolution 1024x1024 --script res://tests/run.gd -- res://tests/squadre/racconto/rendi_foto.gd <cartella> [seconda: solo quella]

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
	if "seconda" in OS.get_cmdline_user_args():
		gente.visible = false
		await _seconda(f, g, fuori)
		print("foto fatte")
		get_tree().quit()
		return
	await _scatta(fuori + "/senza.png")
	p.visible = true
	g.visible = true
	await _scatta(fuori + "/allora.png")
	p.visible = false
	g.visible = false
	gente.visible = false
	await _seconda(f, g, fuori)
	await _scatta(fuori + "/vuota.png")
	f.barca.visible = false
	await _scatta(fuori + "/stanza.png")
	print("foto fatte")
	get_tree().quit()


## La foto della seconda partita: la stessa barca, la stessa luna, e ci sei tu. La giacca col cappuccio, il guanto contro il flash, e sopra la
## testa un'altra mano, grande, aperta. Sotto il cappuccio c'è solo buio.
func _seconda(f: FinaleCulla, guanto: Node3D, fuori: String) -> void:
	f.attori[0].visible = false
	var tu := CorpoOmbra.new()
	f.barca.dentro.add_child(tu)
	tu.solo_ombra = false
	tu.rotation.y = PI
	tu.position = Vector3(0, -BarcaCulla.SOFFITTO + 0.70 - 0.34, 0.20)
	tu.posa(&"seduto")
	tu._ruota("testa", Vector3(-10.0, 0.0, 8.0))
	# (il corpo è fatto per l'ombra: da vicino gli si toglie il lucido)
	var cera := CorpoOmbra.materiale()
	cera.roughness = 0.75
	cera.albedo_color = Color(0.72, 0.62, 0.55)
	tu._mi.material_override = cera
	await get_tree().process_frame
	# la mano davanti al cappuccio, il gomito in fuori: la stessa posa dell'altra foto
	var ossa := tu._skel
	var testa := ossa.to_global(ossa.get_bone_global_pose(ossa.find_bone("testa")).origin)
	var su := testa + Vector3(0.05, 0.10, 0.34)
	var spalla := ossa.to_global(ossa.get_bone_global_pose(ossa.find_bone("braccio_S")).origin)
	_punta(ossa, "braccio_S", "avambraccio_S", spalla.lerp(su, 0.45) + Vector3(0.17, -0.20, 0.02))
	_punta(ossa, "avambraccio_S", "mano_S", su)
	var mano := f.barca.dentro.to_local(ossa.to_global(ossa.get_bone_global_pose(ossa.find_bone("mano_S")).origin))
	print("mano ", mano, " spalla ", f.barca.dentro.to_local(spalla), " testa ", f.barca.dentro.to_local(testa))
	guanto.visible = true
	guanto.position = mano + Vector3(0.0, 0.03, 0.05)
	guanto.scale = Vector3.ONE * 1.15
	var lei := OmbreBambini.mano_grande()
	lei.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# (esce dal buio: più su del polso il flash non ci arriva)
	var pelle := ShaderMaterial.new()
	pelle.shader = Shader.new()
	pelle.shader.code = """shader_type spatial;
render_mode specular_schlick_ggx;
varying float su;
void vertex() { su = VERTEX.y; }
void fragment() {
	float l = 1.0 - smoothstep(0.02, 0.44, su);
	ALBEDO = vec3(0.50, 0.29, 0.33) * l;
	ROUGHNESS = mix(1.0, 0.38, l);
	SPECULAR = 0.4 * l;
	ALPHA = 1.0 - smoothstep(0.30, 0.56, su);
}"""
	lei.material_override = pelle
	lei.scale = Vector3.ONE * 1.7
	f.barca.dentro.add_child(lei)
	lei.position = tu.position + Vector3(0.05, 1.62, 0.02)
	lei.rotation = Vector3(-0.35, 0.0, -0.18)
	await _scatta(fuori + "/seconda.png")
	guanto.visible = false
	tu.queue_free()
	lei.queue_free()


## Gira un osso perché il suo figlio guardi verso [param dove] (mondo).
func _punta(sk: Skeleton3D, osso: String, figlio: String, dove: Vector3) -> void:
	var i := sk.find_bone(osso)
	var g := sk.get_bone_global_pose(i)
	var ora := (sk.get_bone_global_pose(sk.find_bone(figlio)).origin - g.origin).normalized()
	var vuole := (sk.to_local(dove) - g.origin).normalized()
	g.basis = Basis(Quaternion(ora, vuole)) * g.basis
	sk.set_bone_global_pose(i, g)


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
