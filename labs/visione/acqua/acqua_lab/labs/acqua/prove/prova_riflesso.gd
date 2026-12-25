extends "res://prove/prova_acqua.gd"
## Lo specchio che mostra quello che sopra non c'e': uno strato visto solo dalla camera del riflesso.
const SOLO_ACQUA := 1 << 13
var pezzi: Array[Node3D] = []

func _mesh(m: Mesh, mat: Material, p: Vector3, padre: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat; mi.position = p; mi.layers = SOLO_ACQUA; padre.add_child(mi); return mi

## Una sagoma di lei fatta di forme semplici (la prova riguarda lo specchio, non il modello): busto, testa, occhio, capelli, braccia, campana.
func _fantasma() -> Node3D:
	var r := Node3D.new(); add_child(r)
	var pelle := StandardMaterial3D.new(); pelle.albedo_color = Color(0.45, 0.45, 0.72); pelle.roughness = 0.4
	var capelli := StandardMaterial3D.new(); capelli.albedo_color = Color(0.85, 0.7, 0.78); capelli.roughness = 0.5
	var bianco := StandardMaterial3D.new(); bianco.albedo_color = Color(0.95, 0.9, 0.92); bianco.emission_enabled = true; bianco.emission = Color(0.9, 0.7, 0.8); bianco.emission_energy_multiplier = 0.5
	var iride := StandardMaterial3D.new(); iride.albedo_color = Color(0.9, 0.2, 0.45); iride.emission_enabled = true; iride.emission = Color(1.0, 0.2, 0.5); iride.emission_energy_multiplier = 1.2
	var nero := StandardMaterial3D.new(); nero.albedo_color = Color(0.02, 0.0, 0.01)
	var campana := StandardMaterial3D.new(); campana.albedo_color = Color(0.9, 0.35, 0.6); campana.emission_enabled = true; campana.emission = Color(1.0, 0.25, 0.55); campana.emission_energy_multiplier = 0.9
	var cap := CapsuleMesh.new(); cap.radius = 0.17; cap.height = 0.85; _mesh(cap, pelle, Vector3(0, 1.35, 0), r)
	var t := SphereMesh.new(); t.radius = 0.27; t.height = 0.54; _mesh(t, pelle, Vector3(0, 2.0, 0), r)
	var c := SphereMesh.new(); c.radius = 0.36; c.height = 0.62; _mesh(c, capelli, Vector3(0, 2.1, -0.12), r)
	var o := SphereMesh.new(); o.radius = 0.17; o.height = 0.34; _mesh(o, bianco, Vector3(0, 2.0, 0.17), r)
	var i := SphereMesh.new(); i.radius = 0.1; i.height = 0.2; _mesh(i, iride, Vector3(0, 2.0, 0.27), r)
	var n := SphereMesh.new(); n.radius = 0.045; n.height = 0.09; _mesh(n, nero, Vector3(0, 2.0, 0.345), r)
	for x in [-1.0, 1.0]:
		var b := CapsuleMesh.new(); b.radius = 0.055; b.height = 1.0; var mb := _mesh(b, pelle, Vector3(0.42 * x, 1.25, 0.25), r); mb.rotation_degrees = Vector3(-35, 0, 28 * x)
	var g := SphereMesh.new(); g.radius = 0.75; g.height = 0.9; g.is_hemisphere = true; _mesh(g, campana, Vector3(0, 0.12, 0), r)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.45, 0.75); l.light_energy = 3.0; l.omni_range = 5.0; l.position = Vector3(0, 1.7, 1.2); l.light_cull_mask = SOLO_ACQUA; r.add_child(l)
	return r

func _prova() -> void:
	_nuova(true)
	lei_oggi.visible = false
	var st: WaterStyle = wb.style
	st.absorption = Vector3(0.95, 0.24, 0.20); st.turbidity = 0.16; st.scatter_color = Color(0.03, 0.16, 0.17); st.scatter_ambient = 0.012; st.reflection_strength = 1.6
	rimb.set_pixel(0, 0, Color(0.10, 0.14, 0.13, 2.4)); rimb_tex.update(rimb)
	cam.position = Vector3(-0.9, 1.6, 2.35); cam.look_at(Vector3(0.35, 0.0, -1.3)); cam.cull_mask = 0xFFFFF & ~SOLO_ACQUA
	# sott'acqua la sua luce vera, come nell'avviso
	lei_nuova = WaterGlowLight.new(); _rosa(lei_nuova); lei_nuova.position = Vector3(0.5, -0.85, -1.1); lei_nuova.glow_strength = 0.9; lei_nuova.glow_radius = 4.0; add_child(lei_nuova)
	_lei(0.5, -1.1, 1.7, 0.0, 0.0, 0.0)
	await _scatta("0_niente", 8)
	var f := _fantasma(); f.position = Vector3(0.5, wb.level, -1.1); f.rotation_degrees.y = -10
	var pr := WaterPlanarReflection.new(); wb.add_child(pr); pr.setup(wb)
	pr.camera.cull_mask = SOLO_ACQUA; pr.viewport.transparent_bg = true
	pr.camera.environment.background_mode = Environment.BG_CLEAR_COLOR; pr.camera.environment.volumetric_fog_enabled = false
	wb.material.set_shader_parameter("reflection_mode", 3)
	wb.material.set_shader_parameter("planar_distortion", 0.14)
	_lei(0.5, -1.1, 2.2, 1.0, 0.5, 0.0)
	await _scatta("1_arriva", 8)
	_lei(0.5, -1.1, 2.2, 1.0, 0.0, 1.0)
	await _scatta("2_fiato", 8)
	# la stessa cosa vista dalla camera del giocatore con lo strato acceso: dove sarebbe davvero
	cam.cull_mask = 0xFFFFF
	await _scatta("3_esce", 6)
	get_tree().quit()
