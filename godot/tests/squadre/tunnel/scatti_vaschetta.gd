extends Node
## La vaschetta lava-piedi con la medusina accesa e qualcuno in piedi accanto: la rete di luce non deve passargli attraverso.
## Uso: tools/scatto_sicuro.sh res://tests/squadre/tunnel/scatti_vaschetta.gd cartella=/tmp/vas [preset=alto|basso] [viste=nome]
## Per ogni vista due scatti: <nome>_prima (la rete com'era nella 0.8.0) e <nome>_dopo. Solo le cose vicine, e una vista per volta
## (llvmpipe non tiene tutti gli interni).

## occhio e mira
const VISTE := {
	"soffitto": [Vector3(9.7, 1.62, -11.6), Vector3(9.7, 2.4, -14.2)],
	"davanti": [Vector3(9.2, 1.62, -11.4), Vector3(9.9, 1.3, -14.6)],
	"dietro": [Vector3(9.4, 1.62, -16.3), Vector3(9.8, 1.6, -12.6)],
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var cartella: String = o.get("cartella", "/tmp/vas")
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"prepara_effetti_spento", true)
	Grafica.applica_preset(o.get("preset", "alto"))
	var level := (load("res://scenes/interni/interni.tscn") as PackedScene).instantiate()
	var centro := Vector3(9.7, 1.0, -13.6)
	get_tree().root.disable_3d = true
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	for i in 30:
		await get_tree().process_frame
	var v := level.get_node(^"VaschettaLuce") as VaschettaLuce
	v.spegni(true)
	await get_tree().process_frame
	for n: VisualInstance3D in level.find_children("*", "VisualInstance3D", true, false):
		var qui := n.global_position if n is Light3D else n.global_transform * n.get_aabb().get_center()
		var tocca := not n is Light3D and (n.global_transform * n.get_aabb()).grow(0.8).has_point(centro)
		if n is VoxelGI or n is ReflectionProbe or not (tocca or qui.distance_to(centro) < 5.0):
			n.visible = false
	# chi le sta davanti: un corpo di prova alto come il giocatore
	var chi := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.24
	c.height = 1.7
	chi.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.33, 0.32)
	chi.material_override = m
	level.add_child(chi)
	for i in 120:
		if not v._medusine.posizioni().is_empty():
			break
		await get_tree().physics_frame
	chi.global_position = v._medusine.posizioni()[0] * Vector3(1, 0, 1) + Vector3(0.5, 0.85, -0.2)
	var p := GameState.player
	if p:
		p.process_mode = Node.PROCESS_MODE_DISABLED
		p.global_position = Vector3(9.7, 0.0, -18.0)
	var cam := Camera3D.new()
	cam.fov = 80.0
	if p and p.camera:
		cam.attributes = p.camera.attributes
		cam.environment = p.camera.environment
	level.add_child(cam)
	cam.make_current()
	get_tree().root.disable_3d = false
	var viste := String(o.get("viste", "soffitto")).split(",")
	for nome: String in viste:
		cam.look_at_from_position(VISTE[nome][0], VISTE[nome][1])
		for come: String in ["prima", "dopo"]:
			var dopo := come == "dopo"
			v._rete.set_meta(&"grafica_ombra_originale", dopo)
			v._rete.shadow_enabled = dopo
			Grafica._applica_sagoma(v._rete)
			for i in (12 if dopo else 25):
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(cartella.path_join("%s_%s.jpg" % [nome, come]), 0.93)
			print("salvato ", nome, " ", come, " medusina ", v._medusine.posizioni(), " rete ", v._rete.light_energy, " ombra ", v._rete.shadow_enabled, " sagoma ", v._rete.light_projector)
	print("memoria massima del processo")
	OS.kill(OS.get_process_id())
