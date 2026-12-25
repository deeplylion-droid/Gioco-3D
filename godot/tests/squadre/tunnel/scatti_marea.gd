extends "res://tests/squadre/tunnel/giro_mare.gd"
## L'acqua che sale dopo l'àncora, dagli occhi di chi corre verso il portello: il tunnel da s 485 in poi, coi suoi lumi,
## l'approdo e il portello (tutto intero llvmpipe non lo tiene).
##   tools/scatto_sicuro.sh res://tests/squadre/tunnel/scatti_marea.gd cartella=/tmp/marea [preset=basso] [viste=nome,nome]
## corsa=1: il filamento che ti supera, un fotogramma ogni 0,15 s con la camera che corre a 5,8 m/s e guarda dritto.

## [s, di lato, alto, s guardata, di lato, alto, campo, secondi dal vetro rotto, quanto dietro è lei]
const POSTI := {
	"gradini": [512.0, -4.7, 1.62, 519.0, -2.6, -0.3, 75.0, 2.6, 13.0],
	"s522": [522.0, -4.7, 1.62, 545.0, 0.0, 1.0, 75.0, 4.4, 12.0],
	"s522_giu": [522.0, -4.7, 1.62, 519.5, -2.2, -0.4, 75.0, 4.4, 9.0],
	"riga_presto": [538.0, -4.9, 1.62, 541.5, -3.3, -0.2, 75.0, 5.6, 12.0],
	"riga_piena": [541.0, -4.9, 1.62, 545.5, -3.3, -0.2, 75.0, 8.2, 12.0],
	"riga_destra": [541.0, 4.9, 1.62, 545.5, 3.3, -0.2, 75.0, 8.2, 12.0],
	"s543": [543.0, -4.8, 1.62, 552.0, -1.0, 1.4, 75.0, 8.2, 9.0],
	"s543_giu": [543.0, -4.8, 1.62, 541.6, -2.4, 0.0, 75.0, 8.2, 8.5],
	"fine_1_scala": [549.2, -5.8, 3.2, 546.5, -1.0, 0.0, 75.0, 9.6, 9.0],
	"fine_2_pontile": [551.7, -1.6, 4.62, 549.5, 0.4, 0.0, 75.0, 11.0, 8.0],
	"fine_3_portello": [553.4, 0.0, 4.62, 549.0, 0.0, 1.0, 75.0, 12.5, 8.0],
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
	if o.has("corsa"):
		await _corsa(cartella)
	var viste := String(o.get("viste", "nessuna" if o.has("corsa") else "tutte")).split(",")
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


func _corsa(cartella: String) -> void:
	const PASSO := 1.0 / 60.0
	var e := sala.entra
	preload("res://scripts/game/stato_tunnel.gd").filo_visto = false
	sala.lei_stato = SalaSottomarino.Lei.INSEGUE
	sala._v_bersaglio = 5.8
	e.azzera(400.0)
	e._rompi()
	var s := 509.0          # (dove sei quando il vetro si rompe, se corri)
	var t := 0.0
	var n := 0
	var occhi: Camera3D = giocatore.get(&"camera")
	cam.fov = float(Grafica.valore("fov"))
	while n < 16 and s < 548.0:
		s += 5.8 * PASSO
		var p := sala._al(sala.punto(s), sala.destra(s), Vector2(-4.7, sala.piano + 1.62))
		cam.look_at_from_position(p, p + sala.direzione(s) * 5.0)
		giocatore.global_position = p - Vector3(0, 1.6, 0)
		occhi.global_transform = cam.global_transform
		sala._s_bersaglio = s
		sala.lei_s = s - 10.0
		e._process(PASSO)
		if e._filo_t < 0.0:
			continue
		t += PASSO
		if t >= 0.15 * (n + 1) - 0.001:
			n += 1
			sala._metti_lei(0.05)
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(cartella.path_join("corsa_%02d.jpg" % n), 0.93)
			print("salvato corsa ", n, " s ", snappedf(s, 0.1), " filo ", snappedf(e._filo_k, 0.01))
