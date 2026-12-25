extends Node
## Scatti degli interni da inquadrature libere (coordinate di Blender, come in docs/visione/reparti/interni.md).
## Uso:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --fixed-fps 60 --resolution 1280x720 \
##        --script res://tests/run.gd -- res://tests/scatti_interni_kit.gd <cartella> <inquadrature> [preset] [frame] [azioni]
## inquadrature: nomi di [constant VISTE] separati da virgole, o nome=x;y;z;x;y;z (occhio e mira). azioni: metodo=arg, separate da |,
## chiamate sulla scena prima degli scatti.

const VISTE := {
	"scafo": [13.4, 1.25, 1.62, 0.0, 1.35, 1.2],
	"scafo_est": [9.0, 1.3, 1.62, 22.0, 1.3, 1.2],
	"scafo_carta": [12.4, 0.9, 1.62, 9.6, 2.6, 1.25],
	"scafo_ferro": [8.9, 1.9, 1.62, 11.0, 0.0, 1.3],
	"scafo_naso": [10.6, 1.7, 1.5, 10.75, 2.6, 1.35],
	"scafo_oblo": [10.9, 1.35, 1.62, 10.6, -0.25, 1.5],
	"scafo_cancello": [9.2, 0.8, 1.62, 6.6, 3.2, 1.0],
	"scafo_porta": [3.6, 1.3, 1.62, 0.0, 1.3, 1.25],
	"cabine": [-0.95, 1.6, 1.62, -0.95, 12.9, 1.15],
	"cabine_sud": [-0.95, 9.6, 1.62, -0.95, 0.6, 1.2],
	"cabina": [0.25, 7.4, 1.62, 2.2, 9.2, 0.75],
	"cabina_vicino": [1.0, 8.1, 1.62, 2.3, 9.2, 0.6],
	"biancheria": [-0.6, 12.1, 1.62, 2.8, 12.2, 1.1],
	"biancheria_tavolo": [1.0, 11.75, 1.62, 1.75, 12.7, 1.15],
	"docce": [3.4, 11.9, 1.62, 7.9, 13.7, 1.3],
	"spogliatoi": [6.2, 10.6, 1.62, 9.1, 3.0, 1.35],
	"stanzino": [11.6, 8.5, 1.62, 15.1, 8.4, 1.25],
	"lavapiedi": [9.7, 11.5, 1.62, 9.7, 16.4, 0.9],
	"saracinesca": [9.7, 18.9, 1.0, 9.7, 20.6, 1.1],
	"cigno": [1.4, 1.3, 1.62, 3.3, 1.3, 0.3],
	"facce": [1.55, 9.0, 1.75, 2.35, 9.0, 0.6],
	"lui_porta": [0.35, 7.6, 1.62, 2.45, 9.4, 0.65],
	"targa": [-0.95, 3.1, 1.6, -1.7, 3.0, 1.5],
	"guardiano": [9.75, 15.75, 1.62, 12.2, 15.3, 1.0],
	"specchio": [9.0, 4.2, 1.62, 9.2, 3.0, 1.55],
	"tana": [12.3, 8.0, 1.0, 12.3, 6.6, 0.42],
	"tana_muro": [12.4, 7.2, 1.55, 13.6, 10.6, 1.6],
	"dita": [9.7, 19.75, 0.95, 9.7, 20.6, 1.12],
	"velo": [7.2, 1.3, 1.62, 0.0, 1.3, 0.6],
	"mano": [1.1, 11.85, 1.62, 1.95, 12.6, 1.0],
	"striscia": [12.6, 1.2, 1.62, 12.0, 2.6, 1.5],
	"sei": [10.5, 8.6, 1.62, 9.3, 5.6, 0.8],
	"sei_vicino": [10.1, 7.2, 1.45, 9.35, 5.7, 0.8],
	"comodino": [2.0, 9.35, 1.25, 2.60, 10.0, 0.62],
	"targhette": [9.0, 6.2, 1.55, 10.5, 5.6, 1.4],
	"omino": [10.0, 9.5, 1.5, 10.5, 9.5, 1.4],
	"braccioli": [12.6, 8.5, 1.62, 15.0, 8.8, 1.8],
	"unghiate": [15.2, 0.9, 1.62, 16.8, 2.6, 1.45],
	"porta_vicina": [1.7, 1.1, 1.62, 0.0, 1.35, 1.15],
	"oblo_vicino": [10.9, 0.85, 1.6, 10.6, -0.25, 1.5],
}

var out := ""
var level: Node
var p: Player
var cam: Camera3D        # la camera dello strumento: quella del giocatore la muovono testa e corpo, anche da fermi


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[1]
	var viste := (a[2] if a.size() > 2 else "scafo").split(",")
	var preset := a[3] if a.size() > 3 and a[3] != "" else "alto"
	var attesa := int(a[4]) if a.size() > 4 else 24
	var azioni := a[5].split("|", false) if a.size() > 5 else PackedStringArray()
	DirAccess.make_dir_recursive_absolute(out)
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(preset)
	get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
	for i in 10:
		await get_tree().process_frame
	get_tree().paused = false
	level = get_tree().current_scene
	p = GameState.player
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	cam = Camera3D.new()
	cam.fov = p.camera.fov
	cam.near = p.camera.near
	cam.far = p.camera.far
	cam.cull_mask = p.camera.cull_mask
	cam.attributes = p.camera.attributes
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(cam)
	cam.make_current()
	for z in azioni:
		_azione(z)
	# SOLO=Corridoio: le altre stanze non si disegnano (il ciclo corto delle prove); GI=0: senza VoxelGI
	var solo := OS.get_environment("SOLO")
	if solo != "":
		for s in level.get_node(^"Ambienti").get_children():
			(s as Node3D).visible = String(s.name) in solo.split("+")
	if OS.get_environment("GI") == "0":
		for g in level.find_children("*", "VoxelGI", true, false):
			(g as Node3D).visible = false
	RollioInterni.fermo = float(OS.get_environment("ROLLIO")) if OS.has_environment("ROLLIO") else 0.0
	# il neon che sfarfalla e la conchiglia fermi accesi: gli scatti si confrontano
	for n in level.find_children("*", "", true, false):
		if n is LuceConchiglia:
			(n as LuceConchiglia).ferma = 0.9
		elif n.get_script() and String((n.get_script() as Script).get_global_name()) == "Neon" and int(n.get(&"modalita")) != 4:
			# (il morente è quasi sempre spento: gli scatti fermi lo tengono spento; NEON=1 lo accende)
			n.set(&"modalita", 4 if int(n.get(&"modalita")) == 3 and OS.get_environment("NEON") != "1" else 0)
			n.set(&"_raffica", 0.0)
	for v in viste:
		if v.begins_with("!"):
			# !chiave:valore cambia un'impostazione grafica fra uno scatto e l'altro
			Grafica.imposta(v.get_slice(":", 0).trim_prefix("!"), str_to_var(v.get_slice(":", 1)))
			continue
		if v.begins_with("@"):
			_azione(v.trim_prefix("@"))      # un'azione fra uno scatto e l'altro: le sequenze in movimento
			continue
		var nome := v
		var n: Array = []
		if v.contains("="):
			nome = v.get_slice("=", 0)
			for q in v.get_slice("=", 1).split(";"):
				n.append(float(q))
		else:
			n = VISTE[v]
		await _scatto(nome, Vector3(n[0], n[2], -n[1]), Vector3(n[3], n[5], -n[4]), attesa)
	Game.esci(0)


## Nodo:metodo[:argomento] (il nodo cercato per nome sotto la scena; un argomento solo, o un elenco [..] con tutti)
func _azione(z: String) -> void:
	var kv := z.split(":", true, 2)
	var chi := level.find_child(kv[0], true, false)
	if chi == null:
		push_error("scatti: non trovo %s" % kv[0])
		return
	var arg: Variant = str_to_var(kv[2]) if kv.size() > 2 else []
	chi.callv(StringName(kv[1]), arg if arg is Array else [arg])


func _scatto(nome: String, occhio: Vector3, mira: Vector3, attesa: int) -> void:
	p.process_mode = Node.PROCESS_MODE_INHERIT
	var d := (mira - occhio).normalized()
	p.teleport(Vector3(occhio.x, 0.0, occhio.z), atan2(-d.x, -d.z), asin(d.y))
	for i in 2:
		await get_tree().process_frame
	p.process_mode = Node.PROCESS_MODE_DISABLED
	cam.global_position = occhio
	cam.look_at(mira)
	for i in attesa:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out.path_join(nome + ".jpg"), 0.92)
	print("salvato ", nome, " a ", Time.get_ticks_msec() / 1000, " s", " chiamate ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" triangoli ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		" texture MB ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576)
