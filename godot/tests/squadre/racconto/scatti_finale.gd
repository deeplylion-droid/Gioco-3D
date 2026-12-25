extends Node
## Scatti del finale dagli occhi del giocatore: [fase, secondi dopo l'inizio della fase]. Ogni riga parte dalla sua fase, così si rifà un pezzo solo.
## Uso: ... --script res://tests/run.gd -- res://tests/squadre/racconto/scatti_finale.gd <cartella> [fase ...]

const QUANDO := {
	&"girata": [2.8], &"foglio": [6.0], &"girotondo": [3.0, 6.6], &"giu": [2.5], &"barca": [1.5, 6.2], &"foto": [4.5],
	&"culla": [1.4], &"quiete": [1.0, 5.4, 8.2], &"mani": [2.6, 4.9], &"tocchi": [0.4, 4.0], &"flash": [0.0], &"fotografia": [6.2, 9.6]}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var fuori := a[1]
	var fasi: Array = a.slice(2) if a.size() > 2 else QUANDO.keys()
	# (si disegna solo quando si scatta: il resto del tempo la scena va avanti al buio, e il giro dura un minuto)
	RenderingServer.render_loop_enabled = false
	for f in fasi:
		var fase := StringName(f)
		var s := (load("res://scenes/racconto/finale_passo.tscn") as PackedScene).instantiate()
		s.get_script().set(&"da", fase)
		add_child(s)
		var fin: FinaleCulla = s.finale
		fin.da_solo = 0.8
		while fin.fase != fase:
			await get_tree().process_frame
		var t := 0.0
		var n := 0
		for q: float in QUANDO[fase]:
			if fase == &"flash":
				while fin._flash.light_energy < 1.0:
					await get_tree().process_frame
			while t < q:
				await get_tree().process_frame
				t += get_process_delta_time()
			if fase == &"foto" and is_instance_valid(GameState.player):
				GameState.player.set_look(0.0, deg_to_rad(-6))
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			var ora := Engine.time_scale
			Engine.time_scale = 0.0 if fase == &"flash" else 0.02
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			Engine.time_scale = ora
			RenderingServer.render_loop_enabled = false
			get_viewport().get_texture().get_image().save_jpg("%s/fin_%02d_%s_%d.jpg" % [fuori, FinaleCulla.FASI.find(fase), fase, n], 0.9)
			n += 1
		print("scatto ", fase)
		s.queue_free()
		RegiaCamera.azzera()
		Pupilla.azzera()
		Lente.azzera()
		for i in 3:
			await get_tree().process_frame
	get_tree().quit()
