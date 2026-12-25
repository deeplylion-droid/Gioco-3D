extends "res://tests/squadre/tunnel/giro_mare.gd"
## L'acqua che sale dopo l'àncora, dagli occhi di chi corre verso il portello: il tunnel da s 485 in poi, coi suoi lumi,
## l'approdo e il portello (tutto intero llvmpipe non lo tiene).
##   tools/scatto_sicuro.sh res://tests/squadre/tunnel/scatti_marea.gd cartella=/tmp/marea [preset=basso] [viste=nome,nome]

## [s, di lato, alto, s guardata, di lato, alto, campo, secondi dal vetro rotto, quanto dietro è lei]
const POSTI := {
	"c501": [501.0, -4.7, 1.62, 513.0, -3.2, 0.9, 75.0, 1.3, 13.0],
	"c505": [505.0, -4.7, 1.62, 517.0, -3.2, 0.9, 75.0, 1.9, 13.0],
	"c509": [509.0, -4.7, 1.62, 521.0, -3.2, 0.9, 75.0, 2.6, 13.0],
	"c513": [513.0, -4.7, 1.62, 525.0, -3.2, 0.9, 75.0, 3.2, 13.0],
	"c517": [517.0, -4.7, 1.62, 529.0, -3.2, 0.9, 75.0, 3.8, 10.0],
	"c521": [521.0, -4.7, 1.62, 533.0, -3.2, 0.9, 75.0, 4.5, 10.0],
	"c525": [525.0, -4.7, 1.62, 537.0, -3.2, 0.9, 75.0, 5.1, 10.0],
	"c529": [529.0, -4.7, 1.62, 541.0, -3.2, 0.9, 75.0, 5.8, 10.0],
	"c533": [533.0, -4.7, 1.62, 545.0, -3.2, 0.9, 75.0, 6.4, 10.0],
	"c537": [537.0, -4.7, 1.62, 549.0, -3.2, 0.9, 75.0, 7.1, 10.0],
	"c541": [541.0, -4.7, 1.62, 553.0, -3.2, 0.9, 75.0, 7.7, 10.0],
	"c545": [545.0, -4.7, 1.62, 557.0, -3.2, 0.9, 75.0, 8.4, 10.0],
	"lato_526": [526.0, 4.7, 1.62, 527.5, -4.6, 0.0, 75.0, 5.0, 10.0],
	"lato_534": [534.0, 4.7, 1.62, 536.0, -4.6, 0.0, 75.0, 6.4, 10.0],
	"radente_530": [530.0, -4.9, 0.35, 538.0, -3.6, 0.02, 75.0, 5.6, 10.0],
	"radente_538": [538.0, -4.9, 0.35, 547.0, -4.6, 0.1, 75.0, 7.2, 10.0],
	"scala_vicino": [546.0, -3.6, 1.3, 548.8, -5.6, 0.2, 60.0, 9.0, 8.0],
	"scala_dopo": [546.0, -3.6, 1.3, 548.8, -5.6, 0.2, 60.0, 14.0, 8.0],
	"dal_portello": [553.4, 0.0, 4.62, 549.0, 0.0, 0.5, 75.0, 12.5, 8.0],
}


const SCENA := preload("res://tests/squadre/tunnel/scena_finale.gd")


func _run() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var cartella: String = o.get("cartella", "/tmp/marea")
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"prepara_effetti_spento", &"oblo_senza_preparazione", &"morbidezza_spenta"]:
		Engine.set_meta(m, true)
	Grafica.applica_preset(o.get("preset", "alto"))
	sala = SCENA.costruisci(get_tree(), true, 485.0)
	giocatore = GameState.player
	giocatore.process_mode = Node.PROCESS_MODE_DISABLED
	giocatore.visible = false
	for c in giocatore.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	cam = Camera3D.new()
	cam.near = 0.05
	get_tree().current_scene.add_child(cam)
	cam.make_current()
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	Nave.attiva = true
	Nave.ferma(7.0)
	sala.set_process(false)
	var e := sala.entra
	e.set_process(false)
	sala.lei_tunnel.riemergi(sala.punto(530.0), sala.direzione(530.0), 0.5)
	for i in 100:
		await get_tree().process_frame
	sala.lei_tunnel.insegui()
	var viste := String(o.get("viste", "tutte")).split(",")
	for nome: String in POSTI:
		if not ("tutte" in viste or nome in viste):
			continue
		var v: Array = POSTI[nome]
		_vai(v)
		sala._s_bersaglio = minf(v[0], sala.lunghezza())
		sala.lei_s = sala._s_bersaglio - float(v[8])
		sala.lei_stato = SalaSottomarino.Lei.INSEGUE
		e.azzera(400.0)
		e._rompi()
		for k in int(float(v[7]) * 30.0):
			e._process(1.0 / 30.0)
		for i in 14:
			sala._metti_lei(0.05)
			await get_tree().process_frame
		if o.has("luci"):
			for l: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
				if l.is_visible_in_tree() and l.light_color.g < 0.6 and l.light_energy > 0.01:
					print("luce ", l.get_path(), " energia ", snappedf(l.light_energy, 0.1), " raggio ", l.get("omni_range"), " a s ", snappedf(sala.proietta_vicino(sala.to_local(l.global_position), 530.0, 40.0)[0], 0.1), " alta ", snappedf(l.global_position.y - sala.piano, 0.1))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.93)
		print("salvato ", nome, " acqua sopra la banchina ", snappedf(e.alta(v[0]), 0.01), " rosa a s ", snappedf(e._rosa_s, 0.1))
	print("SCATTI: finito")
	OS.kill(OS.get_process_id())
