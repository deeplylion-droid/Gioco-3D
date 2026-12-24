extends Node
## Scatti della messa in scena «Il vetro» del titolo (MenuScena), dal menu vero.
## Uso (sotto il render.lock):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##        --script res://tests/run.gd -- res://tests/scatti_menu_vetro.gd <cartella> <scatti,...> [preset] [fotogrammi]
## Scatti: bassa, lampo, emersione, mezza, alta.

const TITOLO := "res://scenes/ui/menu_principale.tscn"
const SCATTI := {
	"bassa": {"rollio": 1.2},
	"lampo": {"rollio": -1.6, "lampo": 0.85, "luce": Vector3(0.6, 1.2, 2.2)},
	"emersione": {"tuffo": 0.95, "lampo": 0.8, "luce": Vector3(0.9, 1.0, 1.9), "rollio": 0.0},
	"mezza": {"livello": 2.95, "luce": Vector3(0.0, 2.35, 0.9), "rollio": 0.8, "vita": 7.0, "sale": 0.0},
	"alta": {"livello": 3.70, "luce": Vector3(0.2, 3.0, 1.2), "rollio": -0.6, "vita": 7.0, "sale": 0.9, "campana": 3.0},
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var cartella := a[1]
	var nomi := (a[2] if a.size() > 2 else "bassa").split(",")
	var preset := a[3] if a.size() > 3 else "alto"
	var fotogrammi := int(a[4]) if a.size() > 4 else 24
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(preset)
	if preset != "basso":
		# (su llvmpipe l'illuminazione globale non serve qui e costa minuti)
		Grafica.imposta("gi", 0)
		Grafica.imposta("ssil", 0)
	get_tree().change_scene_to_file(TITOLO)
	await _frames(3)
	var menu := get_tree().current_scene
	if Dissolvenza.presente(get_tree()):
		Dissolvenza.di(get_tree()).queue_free()
	var scena: MenuScena = menu.call(&"scena")
	var tempesta: Tempesta = menu.get_node("Tempesta")
	tempesta.automatica = false
	scena.dirige = false
	for n in nomi:
		var s: Dictionary = SCATTI[n]
		scena.livello = s.get("livello", 2.05)
		scena.tuffo = s.get("tuffo", 0.0)
		scena.rollio_fisso = s.get("rollio", 1.0)
		scena.vita = s.get("vita", 5.0)
		scena.statua.idle_channel_light = s.get("campana", 0.4)
		scena.palpebra = s.get("palpebra", 0.0)
		scena.sale = s.get("sale", 0.0)
		scena.luce_a = s.get("luce", Vector3(-0.35, 1.25, -0.9))
		for i in fotogrammi:
			_tieni_lampo(tempesta, float(s.get("lampo", 0.0)))
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(cartella.path_join(n + ".png"))
		print("SCATTO %s linea %s t=%.0f s, video %d MB, disegni %d" % [n, scena.linea_schermo() * 720.0, Time.get_ticks_msec() / 1000.0,
				int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) >> 20,
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	get_tree().quit()


func _tieni_lampo(t: Tempesta, i: float) -> void:
	if i <= 0.0:
		return
	t.set(&"_impulsi", [])
	t.intensita = i
	t.luce.visible = true
	t.luce.light_energy = t.energia_lampo * i
	t.set(&"_elevazione", deg_to_rad(38.0))
	t.call(&"_imposta_direzione", PI * 0.82)
	t.set(&"_seme", 3.0)
	t.call(&"_imposta_parametri", i, 1.0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
