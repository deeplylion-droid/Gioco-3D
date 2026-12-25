extends Node
## Gli scatti del finale, ai loro istanti (secondi dallo schianto), dalla camera del gioco.
##   tools/scatto_sicuro.sh res://tests/squadre/tunnel/scatti_partitura.gd cartella=/tmp/finale tempi=8,12,20,24,31,40,46,48,51 [spente=disegni,ombra]
##   giri=1: le tre tirate del volantino con le mani.
##   da=N: salta le righe prima di N secondi (per rifare un pezzo solo).  volta=S: a S secondi il giocatore si volta (di serie 16)
const SCENA := preload("res://tests/squadre/tunnel/scena_finale.gd")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var cartella: String = o.get("cartella", "/tmp/finale")
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset(o.get("preset", "alto"))
	for r in String(o.get("spente", "")).split(",", false):
		PartituraFinale.accese[StringName(r)] = false
	var sala := SCENA.costruisci(get_tree())
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	Nave.attiva = true
	for i in 20:
		await get_tree().physics_frame
	for c in GameState.player.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var p := sala.partitura
	if o.has("giri"):                # giri=1: le tre tirate del volantino, coi secondi da quando si chiude il portello
		Input.action_press(&"interact")
		sala.chiudi_portello()
		var tg := 0.0
		for q in String(o.get("tempi", "1.5,2.0,2.4,3.0,3.6")).split_floats(","):
			while tg < q:
				tg += get_process_delta_time()
				await get_tree().process_frame
			Engine.time_scale = 0.001
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(cartella.path_join("giro_%.1f.jpg" % q), 0.92)
			print("salvato giro ", q, " volantino ", snappedf(sala._volantino.rotation.z, 0.01))
			Engine.time_scale = 1.0
		print("SCATTI: finito")
		OS.kill(OS.get_process_id())
	# il portello già chiuso
	sala._perno.global_transform.basis = sala._perno_chiuso
	GameState.player.input_enabled = false
	sala.finito = true
	sala._guarda_oblo = true
	var tempi := String(o.get("tempi", "1,5,9,12,17,20,23,31,40,46,48,51,55")).split_floats(",")
	var da := float(o.get("da", "0"))
	if da > 0.0:
		p.prepara()
		for r in PartituraFinale.RIGHE:
			if float(r[1]) < da and not r[0] in [&"specchio", &"sguardo", &"lanterna", &"disegni"]:
				PartituraFinale.accese[r[0]] = false
	sala._finale()
	var volta := float(o.get("volta", "16"))
	var voltato := false
	var scala := float(o.get("svelto", "10"))
	for q in tempi:
		while p.t < q - 0.12:
			var passo := scala
			if q - p.t < 0.5:
				passo = 4.0
			# (vicino a una riga si rallenta: gli istanti restano giusti)
			Engine.time_scale = passo
			if not voltato and p.t > volta and p.t < 19.0:
				voltato = true
			await get_tree().process_frame
		Engine.time_scale = 1.0
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var f := "t%04.1f" % q
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join(f + ".jpg"), 0.92)
		print("salvato ", f, " a t ", snappedf(p.t, 0.01), " ms ", Time.get_ticks_msec())
	print("SCATTI: finito")
	OS.kill(OS.get_process_id())       # (all'uscita normale Godot resta fermo un minuto e mezzo col blocco in mano)
