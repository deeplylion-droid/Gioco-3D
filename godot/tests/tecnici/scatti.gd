extends Node
## Scatti degli ambienti tecnici dagli occhi del giocatore, senza la sala (tests/tecnici/tecnici_gioco.tscn, che si rifà
## con tools/estrai_tecnici.py), al loro posto nel mondo.
## Uso (sotto il render.lock):
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver vulkan --fixed-fps 30 \
##       --resolution 1280x720 --script res://tests/run.gd -- res://tests/tecnici/scatti.gd <cartella> <viste> [chiave=valore ...]
## Viste: nomi di VISTE separati da virgola, oppure giro (i 40 punti delle metriche). Chiavi:
##   stato=nave|festa|lei|muore  preset=alto  attesa=24  vecchio=1 (le luci della 0.6.1)  mani=0 (senza lancia)
##   raccordo=1 (carica anche il raccordo)

const SCENA := "res://tests/tecnici/tecnici_gioco.tscn"
const PLAYER := preload("res://scenes/player/player.tscn")
## nome -> [piedi, dove guarda] (coordinate di Tecnici)
const VISTE := {
	"bordo": [Vector3(36.6, 0, 2.95), Vector3(36.3, 0.0, -3.2)],
	"stivali": [Vector3(41.7, 0, -0.55), Vector3(41.0, 0.1, -1.75)],
	"fila": [Vector3(43.6, 0, -1.4), Vector3(38.0, 0.9, -2.6)],
	"cavedio": [Vector3(38.9, 0, -1.8), Vector3(35.8, 5.6, 0.9)],
	"tunnel": [Vector3(27.6, 0, 0.1), Vector3(36.0, 1.5, -0.4)],
	"soglia": [Vector3(29.4, 0, 0.6), Vector3(38.0, 1.4, -1.6)],
	"cuore": [Vector3(36.5, 0, 3.4), Vector3(40.6, 1.6, -4.0)],
	"posto7": [Vector3(43.6, 0, -1.4), Vector3(46.2, 3.4, -4.6)],
	"scrivania": [Vector3(39.4, 0, 0.2), Vector3(41.8, 0.9, 3.0)],
	"vasca": [Vector3(40.2, 0, 3.0), Vector3(35.6, 0.2, 0.2)],
	"porta": [Vector3(41.0, 0, -0.6), Vector3(46.3, 1.2, 1.6)],
	"ovest": [Vector3(42.8, 0, 1.0), Vector3(30.0, 1.6, -2.0)],
	"onde": [Vector3(1.4, 0, 0.9), Vector3(20.0, 1.9, -0.4)],
	"onde_meta": [Vector3(9.0, 0, 0.9), Vector3(18.0, 1.4, -1.6)],
	"monitor": [Vector3(41.45, 0, 1.55), Vector3(41.6, 1.04, 2.95)],
	"scala": [Vector3(51.6, 0.4, 0.2), Vector3(51.9, 5.4, -4.0)],
	"vena": [Vector3(49.5, 0, 1.6), Vector3(50.0, 2.15, 0.6)],
	"vena_scala": [Vector3(51.5, 2.2, -2.4), Vector3(52.25, 6.4, -4.6)],
	"r1": [Vector3(47.0, 0, 1.4), Vector3(52.0, 1.4, 1.2)],
}
const GIRO := [Vector3(2.0, 0, 0.6), Vector3(8.0, 0, 0.8), Vector3(14.0, 0, 0.8), Vector3(19.5, 0, 0.3), Vector3(26.5, 0, 0.0),
	Vector3(30.2, 0, 0.2), Vector3(33.0, 0, -1.8), Vector3(38.0, 0, -1.9), Vector3(42.2, 0, 0.6), Vector3(44.4, 0, 1.4)]

var opz := {"stato": "nave", "preset": "alto", "attesa": "14", "vecchio": "0", "mani": "1", "raccordo": "0"}
var tec: Node3D
var p: Player


func _ready() -> void:
	Engine.set_meta(&"precarica_torre_spento", true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func prepara() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(opz["preset"])
	if opz["raccordo"] == "1":
		Engine.set_meta(&"risalita_subito", true)
	if opz["vecchio"] == "1":
		LookTecnici.piano_061 = true
	var scena := (load(SCENA) as PackedScene).instantiate()
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	tec = scena.get_node(^"Tecnici")
	p = PLAYER.instantiate()
	p.name = "Player"
	p.position = tec.transform * Vector3(29.4, 0.02, 0.6)
	scena.add_child(p)
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	await _frames(6)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var cartella := a[1]
	var viste := a[2].split(",")
	for k in range(3, a.size()):
		var kv := a[k].split("=")
		opz[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	await prepara()
	if opz["mani"] == "0" and p.water_pack:
		p.water_pack.set_equipped(false, false)
	var fasi := {"nave": 0, "muore": 2}
	if fasi.has(opz["stato"]):
		GameState.imposta_luci(fasi[opz["stato"]])
	elif opz["stato"] != "nave":
		tec.get_node(^"LuciTecnici").call(&"imposta_fase", StringName(opz["stato"]))
	if opz.has("pompe"):
		for i in int(opz["pompe"]):
			(tec.find_child("Risveglio", true, false) as RisveglioSalaPompe)._turbina_accesa(i)
		await _frames(30)
	if opz.has("passi"):
		# i passi sulla griglia, fermati a un certo secondo
		tec.get(&"passi").call(&"avvia")
		await _frames(int(float(opz["passi"]) * 30.0))
	if opz.has("mano"):
		(tec.find_child("Monitor", true, false) as MonitorCrt).mano_sul_vetro()
		opz["attesa"] = "12"
	if opz.has("riflesso"):
		for c in tec.get_node(^"Acqua").find_children("*", "Node3D", true, false):
			if c is WaterBody:
				print("acqua: qualità ", c.get(&"_quality"), " modo ", c.material.get_shader_parameter("reflection_mode"), " cubemap ", c.material.get_shader_parameter("env_cubemap_valid"))
				if opz["riflesso"] == "prova":
					# (un giro solo: acqua com'è, poi forza 25, poi magenta)
					var sup := c.get(&"_surface") as MeshInstance3D
					p.teleport(tec.global_transform * (VISTE["bordo"][0] + Vector3(0, 0.02, 0)), 0.0, 0.0)
					p.look_at_point(tec.global_transform * VISTE["bordo"][1])
					for q in ["com_e", "forza"]:
						match q:
							"forza": c.material.set_shader_parameter("reflection_strength", 6.0)
							"senza_nebbia": get_viewport().get_camera_3d().environment.volumetric_fog_enabled = false
							"senza_gi":
								for g in tec.find_children("*", "VoxelGI", true, false):
									(g as Node3D).visible = false
							"magenta":
								var mm := StandardMaterial3D.new()
								mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
								mm.albedo_color = Color(1, 0, 1)
								sup.material_override = mm
						await _frames(8)
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_jpg(cartella.path_join("r_%s.jpg" % q), 0.9)
						print("acqua ", q, " forza ", c.material.get_shader_parameter("reflection_strength"), " livello ", c.get(&"level"), " vis ", sup.is_visible_in_tree())
				elif opz["riflesso"] == "planare":
					c.set(&"planar_reflection_on_high", true)
					c.call(&"_on_quality_changed", 2)
				else:
					c.material.set_shader_parameter("reflection_strength", float(opz["riflesso"]))
	var lista := []
	if viste[0] == "giro":
		for i in GIRO.size():
			for k in 4:
				lista.append(["g%02d_%s" % [i, "eson"[k]], GIRO[i], GIRO[i] + Vector3(0, 1.45, 0) + [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD][k] * 4.0])
	else:
		for v in (VISTE.keys() if viste[0] == "tutte" else viste):
			lista.append([v, VISTE[v][0], VISTE[v][1]])
	for v in lista:
		p.teleport(tec.global_transform * (v[1] + Vector3(0, 0.02, 0)), 0.0, 0.0)
		p.look_at_point(tec.global_transform * v[2])
		if String(v[0]).begins_with("vena"):
			p.process_mode = Node.PROCESS_MODE_DISABLED
			p.head.global_position = p.global_position + Vector3(0, 1.6, 0)
			await _frames(40)
		await _frames(int(opz["attesa"]))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cartella.path_join(v[0] + ".jpg"), 0.93)
	print("scatti: ", lista.size(), " in ", Time.get_ticks_msec() / 1000.0, " s; draw ",
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	OS.kill(OS.get_process_id())   # (chiudere llvmpipe per bene costa mezzo minuto)
