extends "res://scatta2.gd"
## La torre provata con volumi semplici (i modelli veri non sono in questa cartella): lanterna aperta, lampo con le ombre
## dei tralicci, pioggia nel vuoto, la luce di lei dal pozzo.
func _m(c: Color, r := 0.45, me := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r; m.metallic = me; return m
func asta(a: Vector3, z: Vector3, r: float, m: Material) -> void:
	var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = a.distance_to(z); c.radial_segments = 10; c.rings = 1
	var mi := MeshInstance3D.new(); mi.mesh = c; mi.material_override = m; rad.add_child(mi)
	mi.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (z - a).normalized())) if absf((z - a).normalized().y) < 0.9999 else Basis(), (a + z) * 0.5)
func scatola(c: Vector3, d: Vector3, m: Material) -> void:
	var b := BoxMesh.new(); b.size = d; var mi := MeshInstance3D.new(); mi.mesh = b; mi.material_override = m; rad.add_child(mi); mi.global_position = c

func torre() -> void:
	env.volumetric_fog_density = 0.022; env.volumetric_fog_length = 60
	var cielo := ShaderMaterial.new(); cielo.shader = load("res://cielo_tempesta.gdshader"); var sky := Sky.new(); sky.sky_material = cielo; sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var muro := _m(Color(0.20, 0.21, 0.20), 0.6); var cols := [Color(0.75, 0.10, 0.05), Color(0.85, 0.50, 0.06), Color(0.06, 0.42, 0.38), Color(0.05, 0.16, 0.50)]
	scatola(Vector3(30, -3, -26.2), Vector3(20.4, 34, 0.4), muro); scatola(Vector3(30, -3, -3.8), Vector3(20.4, 34, 0.4), muro)
	scatola(Vector3(40.2, -3, -15), Vector3(0.4, 34, 22.8), muro); scatola(Vector3(19.8, -3, -15), Vector3(0.4, 34, 22.8), muro); scatola(Vector3(30, -20.2, -15), Vector3(20.4, 0.4, 22.8), muro)
	var centri := [Vector2(25.3, -20.7), Vector2(36.6, -20.7), Vector2(36.6, -9.3), Vector2(25.3, -9.3)]
	for k in 4:
		var m := _m(cols[k], 0.35, 0.1); var c: Vector2 = centri[k]
		var a := []
		for q in [Vector2(-1.8, -1.8), Vector2(1.8, -1.8), Vector2(1.8, 1.8), Vector2(-1.8, 1.8)]: a.append(c + q)
		for q in a: asta(Vector3(q.x, -20, q.y), Vector3(q.x, 13, q.y), 0.17, m)
		var y := -20.0
		while y < 12.0:
			for i in 4:
				var p: Vector2 = a[i]; var n: Vector2 = a[(i + 1) % 4]
				asta(Vector3(p.x, y + 3, p.y), Vector3(n.x, y + 3, n.y), 0.07, m); asta(Vector3(p.x, y, p.y), Vector3(n.x, y + 3, n.y), 0.05, m)
			if int(y + 20) % 6 == 0: scatola(Vector3(c.x, y + 3.0, c.y), Vector3(4.2, 0.12, 4.6), _m(Color(0.30, 0.12, 0.05), 0.6))
			y += 3.0
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	for i in 15:
		var k0 := i % 4; var k1 := (i + 1 + rng.randi() % 2) % 4; var y0 := 11.0 - i * 1.9; var l := PackedVector3Array()
		var p0 := Vector3(centri[k0].x, y0, centri[k0].y); var p1 := Vector3(centri[k1].x, y0 - 5.0, centri[k1].y); var mez := Vector3(30.8, 0, -15) + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-7, 7))
		for j in 41:
			var u := j / 40.0; var q := p0.lerp(p1, u); var c := (1.0 - u) * (1.0 - u) * p0 + 2.0 * u * (1.0 - u) * Vector3(mez.x, y0 - 2.0, mez.z) + u * u * p1; l.append(Vector3(c.x, q.y, c.z))
		var am := tubo_da(l, 0.80); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = _m(cols[rng.randi() % 4].lerp(Color(0.9, 0.85, 0.75), 0.15), 0.18); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED; rad.add_child(mi)
	# la lanterna: travi e vetri (tre mancano)
	var ferro := _m(Color(0.05, 0.055, 0.06), 0.5, 0.5); var vetro := ShaderMaterial.new(); vetro.shader = load("res://vetro_cupola.gdshader")
	for i in 9: asta(Vector3(20 + i * 2.5, 14.0, -26), Vector3(20 + i * 2.5, 14.0, -4), 0.09, ferro)
	for j in 10: asta(Vector3(20, 14.05, -26 + j * 2.44), Vector3(40, 14.05, -26 + j * 2.44), 0.07, ferro)
	for i in 8:
		for j in 9:
			if [Vector2i(3, 4), Vector2i(4, 4), Vector2i(4, 5), Vector2i(2, 5)].has(Vector2i(i, j)): continue
			var pm := PlaneMesh.new(); pm.size = Vector2(2.4, 2.34); var v := MeshInstance3D.new(); v.mesh = pm; v.material_override = vetro; v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rad.add_child(v); v.global_position = Vector3(21.25 + i * 2.5, 14.1, -24.78 + j * 2.44)
	# pioggia
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2600:
		var x := rng.randf_range(26.0, 35.6); var z := rng.randf_range(-20.0, -10.0); var f := Vector2(rng.randf(), rng.randf())
		for t in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
			st.set_uv(Vector2(t[0], t[1])); st.set_uv2(f); st.add_vertex(Vector3(x, 0, z))
	var pi_ := MeshInstance3D.new(); pi_.mesh = st.commit(); var mp := ShaderMaterial.new(); mp.shader = load("res://pioggia_vuoto.gdshader"); pi_.material_override = mp; pi_.custom_aabb = AABB(Vector3(18, -21, -28), Vector3(24, 36, 26)); rad.add_child(pi_)
	# lei dal pozzo
	var acqua := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 1.75; cy.bottom_radius = 1.75; cy.height = 0.05; acqua.mesh = cy; var ma := _m(Color(1.0, 0.24, 0.55)); ma.emission_enabled = true; ma.emission = Color(1.0, 0.24, 0.55); ma.emission_energy_multiplier = 2.2; acqua.material_override = ma; rad.add_child(acqua); acqua.global_position = Vector3(31, -19.9, -15)
	var o := OmniLight3D.new(); o.light_color = Color(1.0, 0.24, 0.55); o.light_energy = 16; o.omni_range = 20; o.omni_attenuation = 0.9; o.shadow_enabled = true; o.light_volumetric_fog_energy = 2.5; rad.add_child(o); o.global_position = Vector3(31, -18.6, -15)
	for q in [[Vector3(39.4, -3.5, -21), Color(1, 0.035, 0.02), 3.5], [Vector3(20.8, -9, -9), Color(1, 0.035, 0.02), 3.5], [Vector3(27.6, 1.8, -20), Color(1, 0.66, 0.36), 3.0], [Vector3(34.2, -7.0, -10.4), Color(1, 0.66, 0.36), 3.0]]:
		var e := OmniLight3D.new(); e.light_color = q[1]; e.light_energy = q[2]; e.omni_range = 9; rad.add_child(e); e.global_position = q[0]
	var lam := DirectionalLight3D.new(); lam.light_color = Color(0.74, 0.82, 1.0); lam.shadow_enabled = true; lam.light_angular_distance = 0.6; lam.directional_shadow_max_distance = 70; lam.light_volumetric_fog_energy = 1.6; rad.add_child(lam); lam.look_at_from_position(Vector3.ZERO, Vector3(0.22, -1.0, 0.14), Vector3.FORWARD)
	for v in [["torre_giu_buio", 0.0, 0], ["torre_giu_lampo", 1.0, 0], ["torre_su_lampo", 1.0, 1], ["torre_su_buio", 0.0, 1]]:
		lam.light_energy = 0.12 + 7.0 * v[1]; cielo.set_shader_parameter("lampo", v[1] * 0.9); cielo.set_shader_parameter("lampo_dir", Vector3(-0.2, 1.0, -0.14).normalized()); mp.set_shader_parameter("lampo", v[1]); vetro.set_shader_parameter("lampo", v[1])
		cam.fov = 74
		if v[2] == 0: cam.global_position = Vector3(23.6, 1.6, -15.2); cam.look_at(Vector3(31.4, -14.0, -15.0), Vector3.UP)
		else: cam.global_position = Vector3(37.4, -18.3, -15.8); cam.look_at(Vector3(30.0, 6.0, -14.6), Vector3.UP)
		await scatto(v[0], 7)
	await pulisci()

func tubo_da(l: PackedVector3Array, r: float) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var idx := PackedInt32Array(); var col := 20
	for i in l.size():
		var t := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized(); var lato := t.cross(Vector3.UP).normalized(); var su := lato.cross(t)
		for k in col + 1:
			var a := TAU * k / col; var d := lato * sin(a) - su * cos(a); v.append(l[i] + d * r); n.append(d)
	for i in l.size() - 1:
		for k in col:
			var q := i * (col + 1) + k; idx.append_array([q, q + 1, q + col + 1, q + 1, q + col + 2, q + col + 1])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return am
