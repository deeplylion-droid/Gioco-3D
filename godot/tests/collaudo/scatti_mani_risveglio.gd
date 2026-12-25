extends Node
## Le mani nei primi novanta secondi: scatti ai tempi della tabella (documento mani, sezione 5), nella scena vera.
## Uso: come scatti_mani.gd; argomenti: <cartella> [tempi separati da virgole] [preset]. Con --fixed-fps 20 e --resolution 960x540.
## Per ogni scatto scrive quanto le dita sono lontane dalla pelle di lui.

const LEVEL := "res://scenes/interni/interni.tscn"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var cart: String = a[1]
	DirAccess.make_dir_recursive_absolute(cart)
	var tempi := a[2].split_floats(",") if a.size() > 2 else PackedFloat64Array([0.15, 0.62, 1.0, 1.36, 2.06, 2.75, 3.6, 5.2, 5.9, 7.65, 8.5, 9.6])
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(a[3] if a.size() > 3 else "alto")
	Engine.set_meta(&"precarica_torre_spento", true)
	get_tree().change_scene_to_file(LEVEL)
	for i in 300:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	for i in 6:
		await get_tree().process_frame
	get_tree().paused = false
	var p := GameState.player
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	p.water_pack.set_equipped(false)
	var level := get_tree().current_scene
	var s := level.get_node("Gioco/RisveglioSqualo") as RisveglioSqualo
	level.call(&"fai_risveglio", p, true)
	var c := Corpo.di(p)
	var k := 0
	print("T via ", Time.get_ticks_msec())
	while k < tempi.size() and s.in_corso():
		await get_tree().process_frame
		# (fra uno scatto e l'altro non si disegna: llvmpipe è lento)
		var manca: float = tempi[k] - s._t
		RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_ALWAYS if manca < 0.12 else RenderingServer.VIEWPORT_UPDATE_DISABLED)
		if manca <= 0.0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(cart.path_join("%02d_t%05.2f.png" % [k, s._t]))
			var vicino := INF
			for b in c.braccia:
				for d in 5:
					var q := c.global_transform * b.punta(d)
					for v in s._pelle_vicina(q):
						vicino = minf(vicino, v.distance_to(q))
			print("T SCATTO %05.2f  dita-pelle %.3f  %d ms" % [s._t, vicino, Time.get_ticks_msec()])
			k += 1
	print("FINE")
	get_tree().quit()
