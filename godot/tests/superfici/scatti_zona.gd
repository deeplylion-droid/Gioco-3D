extends Node
## Scatti di una scena vera del gioco da punti fissi, per il prima e dopo delle superfici.
##   ... --script res://tests/run.gd -- res://tests/superfici/scatti_zona.gd scena=res://... fuori=/cartella nome=x [preset=alto]
##       [nuove=1] [attesa=12] viste=nome:x,y,z:x,y,z;...

var o := {"scena": "res://scenes/interni/interni.tscn", "fuori": "/tmp", "nome": "x", "preset": "alto", "nuove": "1", "attesa": "10",
	"viste": "risveglio:20.4,1.62,-1.25:8.0,1.15,-1.35;muro:13.25,1.55,-1.15:13.45,1.30,-2.6;vicino:12.95,1.42,-2.02:13.15,1.33,-2.6;valvola:16.9,1.55,-0.8:15.7,1.55,-2.6;radente:19.0,1.45,-2.05:10.0,0.9,-2.6;porta:9.6,1.6,-1.2:6.7,1.0,-2.7"}


func _ready() -> void:
	_run.call_deferred()


func _v(t: String) -> Vector3:
	var p := t.split_floats(",")
	return Vector3(p[0], p[1], p[2])


func _run() -> void:
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(o["preset"])
	if o.has("imposta"):        # chiave=valore delle impostazioni grafiche sopra il preset, per esempio imposta=ombre:2,gi:1
		for c in String(o["imposta"]).split(","):
			Grafica.imposta(c.get_slice(":", 0), int(c.get_slice(":", 1)))
	Superfici.NUOVE = o["nuove"] == "1"
	var t0 := Time.get_ticks_msec()
	get_tree().change_scene_to_file(o["scena"])
	for i in 6:
		await get_tree().process_frame
	get_tree().call_group(&"hud", &"hide")
	for n in get_tree().current_scene.find_children("*", "Node3D", true, false):   # neon fermi: stesse luci in tutti gli scatti
		if n.get_script() and n.get_script().get_global_name() == &"Neon":
			n.process_mode = Node.PROCESS_MODE_DISABLED
			n.call(&"_applica", 0.0 if n.modalita in [Neon.Modalita.SPENTO, Neon.Modalita.MORENTE] else 1.0)
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = c.name.begins_with("Post") or "post" in String(c.name).to_lower()
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.05
	add_child(cam)
	var pl := GameState.player as Node3D
	if pl:
		pl.visible = false
	if o.has("bagna"):       # nome del disegno:viva(0/1): bagna un pastello bianco prima degli scatti
		for p in get_tree().get_nodes_in_group(&"pastello_bianco"):
			if String(p.disegno) == String(o["bagna"]).get_slice(":", 0):
				var m: Vector2 = p.misura
				for y in [0.35, 0.0, -0.3]:
					for x in range(-5, 6):
						p.bagna(p.to_global(Vector3(m.x * 0.1 * x, m.y * y, 0)), String(o["bagna"]).ends_with(":1"))
	for v in String(o["viste"]).split(";"):
		var p := v.split(":")
		cam.look_at_from_position(_v(p[1]), _v(p[2]))
		cam.make_current()
		for i in int(o["attesa"]):
			cam.make_current()
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(String(o["fuori"]).path_join("%s_%s.jpg" % [o["nome"], p[0]]), 0.93)
	print("scatti in ", Time.get_ticks_msec() - t0, " ms; texture MB ", snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6, 0.1),
		" draw ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
