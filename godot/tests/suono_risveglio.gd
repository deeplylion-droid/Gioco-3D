extends Node
## (di lavoro) La traccia del suono della scena dello squalo, per il video (tests/video_risveglio.gd): il livello vero gira senza schermo, e dal bus generale si
## prende tutto quello che si sente. Il mescolatore senza uscita vera resta indietro di qualche centesimo ogni secondo, quindi è la scena ad andare al suo passo
## (Engine.time_scale): nella traccia ogni suono sta dove sta nella scena, e nessuno cambia tono.
## Scrive scena.f32 (campioni in virgola mobile, sinistra e destra) e scena.json (la frequenza, a che campione è la scena in ogni fotogramma, che suoni partono).
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/suono_risveglio.gd <cartella>      (senza --fixed-fps)

const LEVEL := "res://scenes/interni/interni.tscn"

var _presa := AudioEffectCapture.new()


func _ready() -> void:
	_run.call_deferred()


## A che punto è il mescolatore, in secondi: i blocchi già mescolati e il tempo passato dall'ultimo.
func _orologio() -> float:
	return _presa.get_pushed_frames() / AudioServer.get_mix_rate() + AudioServer.get_time_since_last_mix()


func _run() -> void:
	var cartella: String = OS.get_cmdline_user_args()[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	seed(1)
	Game.pause_on_focus_loss = false
	AudioLoop.forza_riproduzione(true)      # (senza un'uscita vera i suoni si contano soltanto)
	get_tree().change_scene_to_file(LEVEL)
	for i in 600:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	for i in 60:
		await get_tree().process_frame
	Engine.max_fps = 60
	_presa.buffer_length = 40.0
	AudioServer.add_bus_effect(0, _presa)
	for i in 30:
		await get_tree().process_frame
	var s := get_tree().current_scene.get_node("Gioco/RisveglioSqualo") as RisveglioSqualo
	var a := get_node(^"/root/Audio")
	var contati: Dictionary = (a.get(&"conteggio") as Dictionary).duplicate()
	var suoni: Array = []
	var punti: Array = []
	var fatto := [false]
	s.finito.connect(func() -> void: fatto[0] = true)
	_presa.clear_buffer()
	var primo := _presa.get_pushed_frames()
	get_tree().current_scene.call(&"fai_risveglio", GameState.player, true)
	while bool(s.call(&"in_attesa")):
		await get_tree().process_frame
	var inizio := _orologio() - float(s.get(&"_t"))
	var orologio := inizio
	while not fatto[0]:
		await get_tree().process_frame
		var t := float(s.get(&"_t"))
		# (l'orologio del mescolatore va a scatti: si segue piano)
		orologio += get_process_delta_time() / maxf(Engine.time_scale, 0.01)
		orologio += (_orologio() - orologio) * 0.1
		Engine.time_scale = clampf(1.0 + 4.0 * (orologio - inizio - t), 0.7, 1.3)
		punti.append([t, (orologio * AudioServer.get_mix_rate()) - primo])
		var conta: Dictionary = a.get(&"conteggio")
		for nome in conta:
			if int(conta[nome]) > int(contati.get(nome, 0)):
				suoni.append([String(nome), t])
				contati[nome] = conta[nome]
	Engine.time_scale = 1.0
	for i in 60:
		await get_tree().process_frame
	var presi := _presa.get_frames_available()
	var f := FileAccess.open(cartella.path_join("scena.f32"), FileAccess.WRITE)
	f.store_buffer(_presa.get_buffer(presi).to_byte_array())
	f.close()
	f = FileAccess.open(cartella.path_join("scena.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"frequenza": AudioServer.get_mix_rate(), "campioni": presi, "persi": _presa.get_discarded_frames(), "punti": punti, "suoni": suoni}))
	f.close()
	print("RISULTATO suono: %d campioni (%.2f s), %d persi, %d suoni" % [presi, presi / AudioServer.get_mix_rate(), _presa.get_discarded_frames(), suoni.size()])
	Game.esci()
