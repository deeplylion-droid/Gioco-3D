extends Node
## Scatti di «Ti rimette a posto»: la ninna nanna a occhi chiusi, il risveglio da terra, la scia e le impronte, il guanto.
## Il giocatore è messo a un checkpoint e la fine della presa si fa partire senza la ripartenza (che ricarica il livello).
## Uso: xvfb-run ... godot --path godot --rendering-driver vulkan --resolution 1280x720 --script res://tests/run.gd --
##   res://tests/scatti_risveglio.gd <scena> <cartella> x,y,z,yaw [morti] [tempi separati da virgola]

var cartella := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var a := OS.get_cmdline_user_args()
	cartella = a[2]
	var dove := a[3].split_floats(",")
	var morti := int(a[4]) if a.size() > 4 else 1
	var tempi := a[5].split_floats(",") if a.size() > 5 else PackedFloat64Array([0.4, 1.35, 1.9, 2.6, 3.4, 5.0])
	Grafica.applica_preset("alto")
	get_tree().change_scene_to_file(a[1])
	while GameState.player == null or not GameState.player.is_inside_tree():
		await get_tree().process_frame
	for i in 6:
		await get_tree().physics_frame
	var p := GameState.player
	p.teleport(Vector3(dove[0], dove[1], dove[2]), deg_to_rad(dove[3]))
	for i in 20:
		await get_tree().physics_frame
	DeathSequence.risveglio_nei_test = true
	GameState.morti_totali = morti
	GameState.morti_al_checkpoint = 1
	GameState.is_dying = false
	var seq := (load("res://scenes/ui/death_sequence.tscn") as PackedScene).instantiate() as DeathSequence
	seq.cause = &"medusa"
	GameState.add_child(seq)
	seq.elapsed = 2.1
	for i in 3:
		await get_tree().process_frame
	seq._done = true
	seq._palpebre.luce = 1.0
	await _scatta("0_culla")
	seq.fade_in()
	Engine.time_scale = 0.0
	Engine.time_scale = 1.0
	var t := 0.0
	var k := 0
	while k < tempi.size():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= tempi[k]:
			await _scatta("%d_%.2f" % [k + 1, tempi[k]])
			k += 1
	print("TRACCE acqua %s verso %s impronte %d" % [TiRimetteAPosto._corrente.acqua, TiRimetteAPosto._corrente.verso, TiRimetteAPosto._corrente.strada.size()])
	get_tree().quit()


func _scatta(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.92)
