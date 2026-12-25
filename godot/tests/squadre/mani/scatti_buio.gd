extends "res://tests/tecnici/scatti.gd"
## Le mani quando la luce va via davvero, nella sala pompe: la presa che cede, la stretta, il tremito quando lei risale.
## Accese solo le cose entro [constant VICINO] metri e lo schermo disegnato solo per gli scatti: tutta la sala non sta in memoria.
## Uso: ... --fixed-fps 30 --script res://tests/run.gd -- res://tests/squadre/mani/scatti_buio.gd <cartella> [secondi separati da virgola]
const POSTO := Vector3(43.6, 0, -1.4)
const VICINO := 4.0


## Le mesh lontane si svuotano mentre entrano, prima che il motore ne prepari i materiali: è quello che riempie la memoria.
func _alleggerisci(n: Node) -> void:
	if n is GPUParticles3D or n is CPUParticles3D:
		n.amount = 1
		n.visible = false
	elif n is MultiMeshInstance3D and is_instance_valid(tec):
		n.multimesh = null
	elif n is MeshInstance3D and n.mesh and not n.is_in_group(&"mani") and not (is_instance_valid(p) and (p == n or p.is_ancestor_of(n))):
		var ab: AABB = n.global_transform * n.get_aabb()
		if not ab.grow(VICINO).has_point(_posto) or n.mesh.get_surface_count() > 6:
			n.mesh = null


var _posto := Vector3.ZERO


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	opz["preset"] = "basso"
	DirAccess.make_dir_recursive_absolute(a[1])
	RenderingServer.render_loop_enabled = false
	var prova := (load(SCENA) as PackedScene).instantiate()
	_posto = (prova.get_node(^"Tecnici") as Node3D).transform * (POSTO + Vector3(-1.5, 1.0, 0))
	prova.free()
	get_tree().node_added.connect(_alleggerisci)
	await prepara()
	get_tree().node_added.disconnect(_alleggerisci)
	print("SALVATO caricata")
	var ris := tec.find_child("Risveglio", true, false) as RisveglioSalaPompe
	var qui := tec.global_transform * (POSTO + Vector3(0, 0.02, 0))
	p.teleport(qui, 0.0, 0.0)
	for i in 3:
		ris._turbina_accesa(i)
	await _frames(80)      # (le mani sanno che la partita è cominciata: dopo due secondi il buio le spaventa)
	ris._risveglio()
	await _frames(1)
	var c := Corpo.di(p)
	for q: float in (a[2] if a.size() > 2 else "5.9,6.2,16.8,18.5").split_floats(","):
		p.look_at_point(tec.global_transform * Vector3(39.4, 0.8, -1.2))
		while ris.regia.t < q - 0.1 and ris.regia.in_corso:
			await get_tree().process_frame
		for g: GeometryInstance3D in tec.find_children("*", "GeometryInstance3D", true, false):
			var ab := g.global_transform * g.get_aabb()
			if g is GPUParticles3D or g is CPUParticles3D or g is MultiMeshInstance3D:
				g.visible = false
			elif g.visible and not ab.grow(VICINO).has_point(qui):
				g.visible = false
		for v in get_tree().root.find_children("*", "FogVolume", true, false) + get_tree().root.find_children("*", "Decal", true, false):
			(v as Node3D).visible = false
		var e := get_viewport().find_world_3d().environment
		if e:
			e.volumetric_fog_enabled = false
			e.ssr_enabled = false
			e.sdfgi_enabled = false
			e.ssao_enabled = false
		RenderingServer.render_loop_enabled = true
		await _frames(3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[1].path_join("%04.1f.png" % q))
		RenderingServer.render_loop_enabled = false
		print("SALVATO %.2f cede %.3f stretta %.2f trema %.2f" % [ris.regia.t, c.timore.cede(), c.timore.stretta, c.tremore()])
	OS.kill(OS.get_process_id())
