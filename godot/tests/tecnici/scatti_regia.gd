extends "res://tests/tecnici/scatti.gd"
## Scatti del risveglio della sala pompe ai secondi della tabella (RegiaRisveglio), senza la sala.
## Uso: come scatti.gd: scatti_regia.gd <cartella> <gruppo> [chiave=valore ...]   gruppi: SCENE qui sotto
## Fra uno scatto e l'altro il tempo corre (time_scale); negli ultimi due decimi va piano.

const POSTO := Vector3(43.6, 0, -1.4)
## gruppo -> [[secondo, piedi, dove guarda], ...]
const SCENE := {
	"tutto": [[3.4, POSTO, Vector3(39.4, 1.0, -1.6)], [5.5, POSTO, Vector3(39.4, 1.0, -1.6)], [6.9, POSTO, Vector3(39.4, 1.0, -1.6)],
		[7.95, POSTO, Vector3(39.4, 1.0, -1.6)], [8.6, POSTO, Vector3(39.4, 1.0, -1.6)], [9.7, POSTO, Vector3(40.4, 0.1, -1.5)],
		[11.1, POSTO, Vector3(40.4, 0.1, -1.5)], [13.0, POSTO, Vector3(40.4, 0.1, -1.5)], [15.0, POSTO, Vector3(36.0, 0.9, 0.4)],
		[20.5, POSTO, Vector3(35.5, 2.2, 0.6)], [22.35, POSTO, Vector3(37.0, 5.0, 0.6)], [22.62, POSTO, Vector3(37.0, 5.0, 0.6)],
		[24.6, POSTO, Vector3(38.9, 0.3, 0.4)], [26.45, POSTO, Vector3(37.0, 5.0, 0.6)], [28.6, POSTO, Vector3(37.0, 1.5, -1.0)]],
	"fosfene": [[5.8, POSTO, Vector3(39.6, 0.9, -1.3)], [6.75, POSTO, Vector3(39.6, 0.9, -1.3)], [7.4, POSTO, Vector3(39.6, 0.9, -1.3)],
		[7.95, POSTO, Vector3(39.6, 0.9, -1.3)], [8.4, POSTO, Vector3(39.6, 0.9, -1.3)], [9.2, POSTO, Vector3(39.6, 0.9, -1.3)]],
	"misto": [[3.4, POSTO, Vector3(39.4, 1.0, -1.6)], [6.75, POSTO, Vector3(39.6, 0.9, -1.3)], [7.4, POSTO, Vector3(39.6, 0.9, -1.3)],
		[7.95, POSTO, Vector3(39.6, 0.9, -1.3)], [8.5, POSTO, Vector3(39.6, 0.9, -1.3)], [9.2, POSTO, Vector3(39.6, 0.9, -1.3)],
		[9.75, POSTO, Vector3(40.4, 0.1, -1.5)], [11.15, POSTO, Vector3(40.4, 0.1, -1.5)], [13.05, POSTO, Vector3(40.4, 0.1, -1.5)],
		[22.3, Vector3(42.6, 0, -0.9), Vector3(37.6, 5.0, 0.8)], [22.66, Vector3(42.6, 0, -0.9), Vector3(37.6, 5.0, 0.8)],
		[24.55, POSTO, Vector3(36.6, 2.4, 0.5)], [28.4, POSTO, Vector3(45.7, 0.3, -1.0)]],
	"mano": [[20.8, Vector3(42.0, 0, -0.9), Vector3(36.4, 3.4, 0.8)], [22.3, Vector3(42.0, 0, -0.9), Vector3(37.0, 5.2, 0.8)],
		[22.6, Vector3(42.0, 0, -0.9), Vector3(37.0, 5.2, 0.8)], [24.55, Vector3(36.6, 0, 3.05), Vector3(36.4, -0.6, 0.9)],
		[24.7, Vector3(42.0, 0, -0.9), Vector3(37.4, 3.2, 0.8)], [26.35, Vector3(42.0, 0, -0.9), Vector3(37.0, 5.2, 0.8)]],
	"anteprima": [[5.6, POSTO, Vector3(39.4, 1.0, -1.6)], [7.95, Vector3(43.7, 0, -1.5), Vector3(40.0, 0.9, -0.9)],
		[11.15, POSTO, Vector3(40.4, 0.1, -1.5)], [22.32, Vector3(43.2, 0, -0.6), Vector3(37.4, 4.6, 0.8)], [24.55, Vector3(36.6, 0, 3.05), Vector3(36.4, -0.6, 0.9)]],
	"festa": [[5.6, POSTO, Vector3(39.4, 1.0, -1.6)], [5.85, Vector3(36.6, 0, 2.95), Vector3(36.3, 0.4, -3.2)]],
	"porta1": [[22.32, Vector3(49.6, 0, 1.4), Vector3(52.6, 1.3, 1.45)]],
	"porta": [[20.8, Vector3(49.6, 0, 1.4), Vector3(52.6, 1.3, 1.45)], [22.3, Vector3(49.6, 0, 1.4), Vector3(52.6, 1.3, 1.45)],
		[22.62, Vector3(49.6, 0, 1.4), Vector3(52.6, 1.3, 1.45)], [24.4, Vector3(49.6, 0, 1.4), Vector3(52.6, 1.3, 1.45)]],
}


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	for k in range(3, a.size()):
		var kv := a[k].split("=")
		opz[kv[0]] = kv[1]
	if a[2].begins_with("porta"):
		opz["raccordo"] = "1"
	DirAccess.make_dir_recursive_absolute(a[1])
	await prepara()
	if opz["mani"] == "0" and p.water_pack:
		p.water_pack.set_equipped(false, false)
	var ris := tec.find_child("Risveglio", true, false) as RisveglioSalaPompe
	p.teleport(tec.global_transform * (POSTO + Vector3(0, 0.02, 0)), 0.0, 0.0)
	for i in 3:
		ris._turbina_accesa(i)
	await _frames(4)
	if a[2].begins_with("porta"):
		(tec.get_node(^"Logica/SalaPompe/Maniglione") as PortaManiglione).apri()
	ris._risveglio()
	await _frames(1)
	var n := 0
	for q in SCENE[a[2]]:
		var s: float = q[0]
		p.teleport(tec.global_transform * (q[1] + Vector3(0, 0.02, 0)), 0.0, 0.0)
		p.look_at_point(tec.global_transform * q[2])
		while ris.regia.t < s - 0.22 and ris.regia.in_corso:
			Engine.time_scale = clampf((s - 0.2 - ris.regia.t) * 30.0, 1.0, 8.0)
			await get_tree().process_frame
		Engine.time_scale = 1.0
		while ris.regia.t < s - 0.01 and ris.regia.in_corso:
			await get_tree().process_frame
		if not ris.regia.in_corso:
			await _frames(18)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(a[1].path_join("%02d_%04.1f.jpg" % [n, s]), 0.93)
		n += 1
	print("scatti: ", n, " in ", Time.get_ticks_msec() / 1000.0, " s")
	OS.kill(OS.get_process_id())
