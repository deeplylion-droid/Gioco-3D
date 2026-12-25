extends Node
## La sala vera, solo i modelli e le luci (senza logica e senza le altre zone: cosi' entra in memoria anche su llvmpipe).
##   ... --script res://tests/run.gd -- res://tests/superfici/scatti_sala_nuda.gd <cartella> <nome> [viste] [preset] [fotogrammi]

const VISTE := {
	"ingresso": [Vector3(0.0, 1.65, 19.2), Vector3(0.0, 1.5, 10.0)],
	"vasca": [Vector3(1.6, 1.65, 15.4), Vector3(0.0, 1.0, 10.8)],
	"piscina": [Vector3(2.0, 1.5, -11.0), Vector3(-1.0, -1.6, 1.5)],
	"bimbi": [Vector3(-12.5, 1.65, -4.5), Vector3(-12.3, 1.4, -15.0)],
	"pavimento": [Vector3(9.0, 1.65, 12.0), Vector3(3.0, 0.0, 5.0)],
	"parete": [Vector3(-16.5, 1.65, 12.0), Vector3(-20.0, 1.3, 8.5)],
	"galleria": [Vector3(18.4, 5.95, -0.5), Vector3(0.0, 0.6, 1.5)],
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var viste := a[3].split(",") if a.size() > 3 else PackedStringArray(VISTE.keys())
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[4] if a.size() > 4 else "alto")
	Superfici.NUOVE = not "nuove=0" in a
	seed(1997)      # i neon difettosi si scelgono a caso: sempre gli stessi, se no prima e dopo non si confrontano
	var scena: Node = (load("res://scenes/sala_principale.tscn") as PackedScene).instantiate()
	for c in scena.get_children():
		if c.name not in [&"Sala", &"LuciSala"]:
			scena.remove_child(c)
			c.free()
	scena.set_script(null)
	var cam := Camera3D.new()
	cam.fov = 70.0
	scena.add_child(cam)
	get_tree().root.add_child(scena)
	cam.make_current()
	cam.look_at_from_position(VISTE[viste[0]][0], VISTE[viste[0]][1])
	for i in 4:
		await get_tree().process_frame
	for n in scena.find_children("*", "Node3D", true, false):
		if n.get_script() and n.get_script().get_global_name() == &"Neon":
			n.process_mode = Node.PROCESS_MODE_DISABLED
			n.call(&"_applica", 0.0 if n.modalita in [Neon.Modalita.SPENTO, Neon.Modalita.MORENTE] else 1.0)
	# LookSala fa sfarfallare i neon difettosi a tempo: dipende dalla velocita' del disegno. Qui stanno tutti accesi e fermi.
	var look := scena.get_node(^"LuciSala")
	for s in look.get(&"_sfarfallanti"):
		(s[0] as Light3D).visible = true
		(s[0] as Light3D).light_energy = s[1]
	(look.get(&"_sfarfallanti") as Array).clear()
	for v in viste:
		cam.look_at_from_position(VISTE[v][0], VISTE[v][1])
		for i in (int(a[5]) if a.size() > 5 else 4):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[1].path_join("%s_%s.jpg" % [a[2], v]), 0.92)
	print("scatti in; texture MB ", snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6, 0.1))
	get_tree().quit()
