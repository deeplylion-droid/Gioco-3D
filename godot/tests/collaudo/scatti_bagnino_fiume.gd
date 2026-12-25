extends "res://tests/collaudo/scatti_firme.gd"
## Il bagnino nel fiume visto da seduto sulla ciambella: le branchie sotto il pelo, la mano, in piedi, a braccia aperte, la schiuma che
## riceve la luce (visione «bambini e squalo», 8). Acqua nera finta, una lampada debole. Uso: ... -- <questo> <cartella>


func _run() -> void:
	Game.pause_on_focus_loss = false
	SqualoFiume.unghie_alla_chiusa = true
	Grafica.salva_su_disco = false
	cartella = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	scena = Node3D.new()
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.sdfgi_enabled = false
	we.environment.volumetric_fog_enabled = false
	we.environment.ssil_enabled = false
	we.environment.ambient_light_energy *= 0.2
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	scena.add_child(we)
	cam = Camera3D.new()
	scena.add_child(cam)
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	cam.current = true
	_muro(Vector3(0, -2.2, 0), Vector3(20, 0.2, 20))
	_muro(Vector3(0, 1.0, -5.0), Vector3(20, 7, 0.2))
	var acqua := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	acqua.mesh = pm
	var am := StandardMaterial3D.new()
	am.albedo_color = Color(0.01, 0.035, 0.04, 0.80)
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.roughness = 0.08
	acqua.material_override = am
	scena.add_child(acqua)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.30)
	l.light_energy = 3.0
	l.omni_range = 6.0
	l.shadow_enabled = true
	l.position = Vector3(1.8, 2.3, -1.4)
	scena.add_child(l)
	var q := SqualoFiume.new()
	scena.add_child(q)
	q.set_physics_process(false)
	await _frames(4)
	var occhi := Vector3(0, 1.0, 3.0)
	q.squalo.visible = true
	q._scia.visible = true
	q._scia.global_position = Vector3(0, 0.012, 0)
	(q._scia.material_override as ShaderMaterial).set_shader_parameter(&"baffi", 0.0)
	q._anima(SqualoFiume.ANIM_NUOTA)
	l.light_energy = 0.15
	q._respiro = 0.45
	await _scatto("1_branchie_sotto", occhi, Vector3(0, 0, -0.3), 60.0, 5)
	l.light_energy = 3.0
	await _scatto("2_pinna_schiuma", occhi, Vector3(0, 0, -0.3), 60.0, 5)
	q._scia.visible = false
	for p in [["3_in_piedi", &"in_piedi_fronte"], ["4_voltato", &"in_piedi_spalle"], ["5_braccia_aperte", &"braccia_aperte"], ["6_mano", &"mano"]]:
		q.posa(p[1], Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.3 if p[1] == &"mano" else 0.0)))
		await _scatto(p[0], occhi, Vector3(0, 0.55, 0), 65.0, 6)
	get_tree().quit(0)
