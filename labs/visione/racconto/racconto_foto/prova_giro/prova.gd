extends SceneTree
var mondo: Node3D
var cam: Camera3D

func _initialize() -> void:
	mondo = Node3D.new(); root.add_child(mondo)
	cam = Camera3D.new(); cam.fov = 62.0; cam.near = 0.05; mondo.add_child(cam); cam.position = Vector3(0, 1.6, 0)
	await _finestra()
	await _giro()
	quit()

func _scatto() -> Image:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _finestra() -> void:
	var tex := ImageTexture.create_from_image(Image.load_from_file("res://foto.png")); var k := 0.4112
	var telo := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * 2.0 * k * 4.0; telo.mesh = q
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_texture = tex; telo.material_override = mt
	telo.position = Vector3(0, 1.6, -4.0); mondo.add_child(telo)
	var foto := MeshInstance3D.new(); var f := QuadMesh.new(); f.size = Vector2.ONE * 0.0788; foto.mesh = f
	var m := ShaderMaterial.new(); m.shader = load("res://foto_finestra.gdshader"); m.set_shader_parameter("allora", tex)
	m.set_shader_parameter("base_x", Vector3.RIGHT); m.set_shader_parameter("base_y", Vector3.UP); m.set_shader_parameter("base_z", Vector3.FORWARD)
	m.set_shader_parameter("finestra", 1.0); foto.material_override = m; cam.add_child(foto)
	for i in 6: await process_frame
	for campo in [62.0, 90.0]:
		cam.fov = campo; m.set_shader_parameter("tan_mezzo_fov", tan(deg_to_rad(campo * 0.5)))
		for caso in [[0.0, 0.0, Vector3(0, 0, -0.18), 0.0], [9.0, -4.0, Vector3(0.03, -0.02, -0.18), 7.0], [-11.0, 5.0, Vector3(-0.045, 0.012, -0.16), -9.0], [4.0, 2.0, Vector3(0.02, 0.03, -0.20), 14.0]]:
			cam.rotation_degrees = Vector3(caso[1], caso[0], 0); foto.position = caso[2]; foto.rotation_degrees = Vector3(0, 0, caso[3])
			foto.visible = true; var con := await _scatto()
			foto.visible = false; var senza := await _scatto()
			var somma := 0.0; var n := 0; var peggio := 0.0
			for a in range(-18, 19):
				for b in range(-18, 19):
					var w: Vector3 = foto.global_transform * Vector3(a / 18.0 * 0.036, b / 18.0 * 0.036, 0)
					var s := cam.unproject_position(w); var x := int(s.x); var y := int(s.y)
					if x < 0 or y < 0 or x >= con.get_width() or y >= con.get_height(): continue
					var c1 := con.get_pixel(x, y); var c2 := senza.get_pixel(x, y)
					var e := maxf(absf(c1.r - c2.r), maxf(absf(c1.g - c2.g), absf(c1.b - c2.b))) * 255.0
					somma += e; n += 1; peggio = maxf(peggio, e)
			print("FINESTRA campo %.0f testa %+.0f %+.0f foto girata %+.0f: scarto medio %.2f su 255, massimo %.1f (%d punti)" % [campo, caso[0], caso[1], caso[3], somma / maxi(n, 1), peggio, n])
	telo.queue_free(); foto.queue_free(); cam.fov = 62.0; cam.rotation = Vector3.ZERO

func _mat(c: Color, r := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r; return m

func _pezzo(padre: Node3D, mesh: Mesh, pos: Vector3, m: Material, rot := Vector3.ZERO, sca := Vector3.ONE) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = mesh; i.material_override = m; padre.add_child(i); i.position = pos; i.rotation_degrees = rot; i.scale = sca; return i

func _caps(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new(); c.radius = r; c.height = h; return c

func _glb(percorso: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new()
	var b := FileAccess.get_file_as_bytes(percorso)
	if d.append_from_buffer(b, "", s) != OK: print("GLB non letto ", percorso); return Node3D.new()
	return d.generate_scene(s)

# braccia aperte in basso, verso i vicini: la mano sta a meta' strada fra due posti
func _braccia(b: Node3D, spalla: float, mano: float, mezzo: float, m: Material, r := 0.035) -> void:
	for lato in [-1.0, 1.0]:
		var a := Vector3(0.13 * lato, spalla, 0); var z := Vector3(mezzo * lato, mano, 0.0); var c := (a + z) * 0.5; var v := z - a
		var i := _pezzo(b, _caps(r, v.length()), c, m); i.quaternion = Quaternion(Vector3.UP, v.normalized())

func _bimbo_finto(alto: float, m: Material) -> Node3D:
	var b := Node3D.new()
	_pezzo(b, _caps(0.045, alto * 0.42), Vector3(-0.06, alto * 0.21, 0), m); _pezzo(b, _caps(0.045, alto * 0.42), Vector3(0.06, alto * 0.21, 0), m)
	_pezzo(b, _caps(0.105, alto * 0.42), Vector3(0, alto * 0.56, 0), m)
	var s := SphereMesh.new(); s.radius = 0.105; s.height = 0.22; _pezzo(b, s, Vector3(0, alto - 0.115, 0), m)
	return b

func _giro() -> void:
	var amb := Environment.new(); amb.background_mode = Environment.BG_COLOR; amb.background_color = Color.BLACK
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; amb.ambient_light_color = Color(0.4, 0.55, 0.8); amb.ambient_light_energy = 0.035
	amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = amb; mondo.add_child(we)
	# la stanza: 6,4 x 2,75, dal portello (3,2 m dietro) al fondo (6,3 m davanti)
	var muro := _mat(Color(0.42, 0.44, 0.42)); var pav := _mat(Color(0.20, 0.21, 0.22), 0.5)
	for d in [[Vector3(6.4, 0.1, 9.5), Vector3(0, -0.05, -1.55), pav], [Vector3(6.4, 0.1, 9.5), Vector3(0, 2.8, -1.55), muro], [Vector3(0.1, 2.75, 9.5), Vector3(-3.25, 1.375, -1.55), muro], [Vector3(0.1, 2.75, 9.5), Vector3(3.25, 1.375, -1.55), muro], [Vector3(6.4, 2.75, 0.1), Vector3(0, 1.375, -6.35), muro], [Vector3(6.4, 2.75, 0.1), Vector3(0, 1.375, 3.25), muro]]:
		var bx := BoxMesh.new(); bx.size = d[0]; _pezzo(mondo, bx, d[1], d[2])
	# la lanterna: per terra, sotto gli occhi: ogni ombra cade esattamente dietro al suo bambino
	var lan := OmniLight3D.new(); lan.light_color = Color(1.0, 0.70, 0.36); lan.light_energy = 2.6; lan.omni_range = 12.0; lan.omni_attenuation = 0.7; lan.shadow_enabled = true; lan.shadow_bias = 0.03
	mondo.add_child(lan); lan.position = Vector3(0, 0.16, 0)
	# il girotondo: sette posti, sei bambini
	var anello := Node3D.new(); mondo.add_child(anello)
	var raggio := 1.13; var passo := TAU / 7.0; var mezzo := raggio * sin(passo * 0.5)
	var tinte := [null, null, Color(0.55, 0.10, 0.08), Color(0.12, 0.42, 0.16), Color(0.38, 0.16, 0.50), Color(0.10, 0.25, 0.60)]
	var bimbi: Array[Node3D] = []
	for i in 6:
		var b := Node3D.new(); anello.add_child(b)
		var a := passo * (i + 1)
		b.position = Vector3(sin(a), 0, -cos(a)) * raggio; b.rotation.y = -a      # guarda il centro (+Z verso chi sta in mezzo)
		var g := _glb("res://cubo.glb.bin" if i % 2 == 0 else "res://agnello.glb.bin"); b.add_child(g)
		if tinte[i] != null:
			for mi in g.find_children("*", "MeshInstance3D", true, false): (mi as MeshInstance3D).material_override = _mat(tinte[i])
		bimbi.append(b)
	var settimo := Node3D.new(); anello.add_child(settimo); settimo.position = Vector3(0, 0, -raggio)
	var fm := _mat(Color.WHITE); var f := _bimbo_finto(1.02, fm); settimo.add_child(f); _braccia(f, 0.72, 0.56, mezzo, fm, 0.028)
	for lato in [-1.0, 1.0]:
		var t := TorusMesh.new(); t.inner_radius = 0.028; t.outer_radius = 0.085; _pezzo(f, t, Vector3(0.235 * lato, 0.675, 0), fm, Vector3(0, 0, 70.0 * lato))
	for mi in settimo.find_children("*", "MeshInstance3D", true, false): (mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	# la barca appesa in fondo
	var sc := SphereMesh.new(); sc.radius = 1.0; sc.height = 1.0; sc.is_hemisphere = true
	_pezzo(mondo, sc, Vector3(0, 0.88, -4.25), _mat(Color(0.85, 0.30, 0.05), 0.5), Vector3(180, 0, 0), Vector3(0.78, 0.55, 1.55))
	for z in [-2.86, -5.64]:
		for x in [-1.35, 1.35]:
			var a := Vector3(0, 0.88, z); var b := Vector3(x, 2.75, z); var cy := CylinderMesh.new(); cy.top_radius = 0.014; cy.bottom_radius = 0.014; cy.height = (b - a).length()
			_pezzo(mondo, cy, (a + b) * 0.5, _mat(Color(0.6, 0.5, 0.35))).quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	var lb := OmniLight3D.new(); lb.light_color = Color(1.0, 0.72, 0.40); lb.light_energy = 0.0; lb.omni_range = 5.0; lb.shadow_enabled = true; mondo.add_child(lb); lb.position = Vector3(-0.5, 1.9, -3.1)
	for i in 8: await process_frame
	# (1) il buco e' davanti a te, sul muro di sinistra: c'e' solo l'ombra
	anello.rotation.y = deg_to_rad(90); cam.rotation_degrees = Vector3(-4, 90, 0); (await _scatto()).save_png("res://uscita/1_buco.png")
	# (2) ti volti: ogni bambino ha la sua ombra dietro
	cam.rotation_degrees = Vector3(-4, -90, 0); (await _scatto()).save_png("res://uscita/2_bambini.png")
	# (3) tutti giu' per terra: sul muro uno resta in piedi
	for b in bimbi: b.scale = Vector3(1.05, 0.52, 1.05)
	cam.rotation_degrees = Vector3(-6, 78, 0); (await _scatto()).save_png("res://uscita/3_tutti_giu.png")
	# (4) clic: sopra le teste, la barca
	lb.light_energy = 1.6; cam.rotation_degrees = Vector3(-8, 0, 0); (await _scatto()).save_png("res://uscita/4_barca.png")
	for b in bimbi: b.scale = Vector3.ONE
	lb.light_energy = 0.0; (await _scatto()).save_png("res://uscita/5_prima_della_barca.png")
	print("GIRO fatto")
