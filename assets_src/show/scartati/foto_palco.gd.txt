extends Node
## La diciassettesima Polaroid: la platea vista dal palco, la sera dello spettacolo, con otto bambini in piedi che applaudono.
## È uno scatto del motore coi modelli del gioco; poi assets_src/show/foto_palco.py lo mette nella carta della Polaroid.
## Uso (xvfb, vulkan, --resolution 1024x1024): run.gd -- res://tests/show/foto_palco.gd <uscita.png>

const PROVA := preload("res://tests/show/prova_show.gd")
const CHI := ["bambino_coro_rosso", "bambino_coro_blu", "bambino_cubo", "bambino_agnello", "bambino_coro_verde", "bambino_coro_viola", "bambino_coro_blu", "bambino_coro_verde"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var v: VascaShow = PROVA.crea(self, false, &"bordo", false)
	v.regia.ferma()
	v.set_physics_process(false)
	v.lei.modo = LeiShow.Modo.VIA
	v.lei.corpo.visible = false
	v.pubblico.visible = false
	v.luci.sipario.visible = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in CHI.size():
		var b := (load("res://scenes/creature/%s.tscn" % CHI[i]) as PackedScene).instantiate() as Node3D
		b.set(&"rivelato_all_inizio", true)
		b.set(&"segue_con_la_testa", false)
		v.add_child(b)
		# in piedi nelle prime due file, davanti ai sedili, girati verso il palco
		var fila := i % 2
		b.position = Vector3(-1.75 + i * 0.5 + rng.randf_range(-0.12, 0.12), StrutturaShow.FILA_H * (fila + 1), StrutturaShow.TRIBUNA_Z + fila * StrutturaShow.FILA_P + 0.35)
		b.rotation.y = (PI if CHI[i] == "bambino_agnello" else 0.0) + rng.randf_range(-0.15, 0.15)
		b.set_process(false)
		b.set_physics_process(false)
		for ap in b.find_children("*", "AnimationPlayer", true, false):
			for a in (ap as AnimationPlayer).get_animation_list():
				if String(a).ends_with("batte_le_zampe"):
					(ap as AnimationPlayer).play(a)
					(ap as AnimationPlayer).seek(rng.randf_range(0.0, 0.8), true)
	# il lampo della macchina e le luci calde di quella sera
	var l := SpotLight3D.new()
	l.position = Vector3(0.5, 2.4, 6.0)
	l.spot_range = 24.0
	l.spot_angle = 30.0
	l.light_color = Color(1.0, 0.93, 0.82)
	l.light_energy = 16.0
	l.shadow_enabled = true
	v.add_child(l)
	l.look_at(v.to_global(Vector3(0, 1.2, 18.0)), Vector3.UP)
	var cam := Camera3D.new()
	cam.fov = 62.0
	v.add_child(cam)
	cam.position = Vector3(0.25, 1.75, 13.0)
	cam.look_at(v.to_global(Vector3(-0.1, 1.45, 18.0)), Vector3.UP)
	cam.current = true
	for i in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1])
	print("FOTO")
	get_tree().quit()
