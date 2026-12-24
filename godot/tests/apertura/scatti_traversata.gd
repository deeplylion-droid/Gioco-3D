extends Node
## Gli scatti della traversata nella sala vera, per parti (la sala intera non entra in memoria): si montano solo i pezzi
## che si vedono, con l'ambiente e le luci della sala.
## Uso: LOG=... RISOLUZIONE=960x540 tools/scatto_sicuro.sh res://tests/apertura/scatti_traversata.gd <cartella> <t,t,...> [vista] [gi]

const G := "res://assets/ambiente/sala/sala_%s.glb"
const VISTE := {
	"soglia": [Vector3(0.0, 1.6, 18.6), Vector3(0.0, 6.6, -3.0), 62.0],
	"dritto": [Vector3(0.0, 1.6, 18.6), Vector3(0.0, 2.2, 0.0), 62.0],
	"fianco": [Vector3(-10.5, 1.6, 13.5), Vector3(3.0, 8.0, -5.0), 62.0],
	"sotto": [Vector3(2.5, 1.6, 7.0), Vector3(-2.0, 13.0, -6.0), 62.0],
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var tempi := a[2].split(",")
	var viste := (a[3] if a.size() > 3 else "soglia").split(",")
	var gi := a.size() > 4 and a[4] == "gi"
	DirAccess.make_dir_recursive_absolute(a[1])
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Grafica.imposta("antialiasing", 2)
	Grafica.imposta("profondita_campo", false)      # il fuoco lontano sarà spento (post_camera, 3.1)
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	seed(7)
	var radice := Node3D.new()
	var sala := Node3D.new()
	sala.name = "Sala"
	radice.add_child(sala)
	for n in [["Architettura", "architettura"], ["Cupola", "cupola"], ["Piscina", "piscina"], ["Oggetti", "oggetti"], ["TorreScivoli", "torre_scivoli"],
			["VascaCentrale", "vasca_centrale"], ["AreaBimbi", "area_bimbi"], ["Luci", "luci"]]:
		var g := (load(G % n[1]) as PackedScene).instantiate() as Node3D
		g.name = n[0]
		sala.add_child(g)
	for w in [["PavimentiBagnati", ["pavimento"], ["vetro", "glass", "griglia", "grata", "neon", "luce", "insegna"], 0.65, 0.5],
			["SuperficiBagnate", [], ["pavimento", "pozzanghere", "vetro", "glass", "griglia", "grata", "neon", "luce", "insegna", "lampad", "cartellone", "colature"], 0.2, 0.0]]:
		var c: Node = (load("res://addons/acqua/scenes/convertitore_bagnato.tscn") as PackedScene).instantiate()
		c.name = w[0]
		c.set("roots", [NodePath("../Architettura"), NodePath("../Piscina"), NodePath("../AreaBimbi")] as Array[NodePath])
		c.set("name_filter", PackedStringArray(w[1]))
		c.set("exclude_filter", PackedStringArray(w[2]))
		c.set("base_wetness", w[3])
		if w[4] > 0.0:
			c.set("puddle_amount", 0.6)
			c.set("puddle_scale", 0.18)
			c.set("wet_darkening", w[4])
		sala.add_child(c)
	var vetro: Material = load("res://assets/materials/sala/vetro_cupola.tres")
	(sala.find_child("sala_cupola_vetro", true, false) as MeshInstance3D).set_surface_override_material(0, vetro)
	for n in sala.find_children("*pozzanghere*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(i) and mi.mesh.surface_get_material(i).resource_name == "M_amb_pozzanghera":
				mi.set_surface_override_material(i, load("res://addons/acqua/materials/pozzanghera.tres"))
	var look: LookSala = (load("res://scenes/sala/luci_sala.tscn") as PackedScene).instantiate()
	look.percorso_trigger = NodePath()
	look.vetro_cupola = vetro
	look.energia_fari = 2.0
	look.ritratto_mira = Vector3(0, 1.63, 11.95)
	look.crea_gi = gi
	radice.add_child(look)
	var medusa := (load("res://assets/models/medusa/medusa.glb") as PackedScene).instantiate() as Node3D
	medusa.name = "medusa"
	radice.add_child(medusa)
	medusa.position = Vector3(0, 0, 10.15)
	var ap := medusa.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation(&"affacciata"):
		ap.play(&"affacciata")
		ap.seek(0.6, true)
		ap.pause()
	for c: Array in [["M_capelli", "capelli"], ["M_ciocche", "ciocche"], ["M_mani", "mani"], ["M_orbita", "orbita"], ["M_pelle", "pelle"], ["M_tentacoli", "tentacoli"]]:
		_materiale(medusa, c[0], load("res://assets/models/medusa/medusa_%s_bagnata.tres" % c[1]))
	_materiale(medusa, "M_occhio_bulbo", load("res://assets/models/medusa/medusa_occhio.tres"))
	var acqua := MeshInstance3D.new()       # la pozza della piscina, al suo posto e al suo livello
	var b := PlaneMesh.new()
	b.size = Vector2(13.8, 10.4)
	acqua.mesh = b
	var ma := StandardMaterial3D.new()
	ma.albedo_color = Color(0.02, 0.035, 0.04)
	ma.roughness = 0.04
	acqua.material_override = ma
	acqua.position = Vector3(0, -1.05, -0.2)
	radice.add_child(acqua)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 200.0
	radice.add_child(cam)
	get_tree().root.add_child(radice)
	cam.make_current()
	for i in 4:
		await get_tree().process_frame
	look.tempesta.automatica = false
	var lamp := sala.find_child("luce_lampione", true, false) as SpotLight3D
	lamp.light_energy = 3.0
	lamp.visible = true
	for mi: MeshInstance3D in sala.find_children("amb_lampione*", "MeshInstance3D", true, false):   # come la FlickerLight
		for k in mi.mesh.get_surface_count():
			var ml := mi.get_active_material(k) as BaseMaterial3D
			if ml and ml.resource_name == "M_amb_lampadina":
				ml = ml.duplicate()
				ml.emission_enabled = true
				ml.emission = Color(1.0, 0.72, 0.40)
				ml.emission_energy_multiplier = 6.0
				mi.set_surface_override_material(k, ml)
	await _giro(radice, sala, cam, tempi, viste, a[1])
	# il banco: la scena resta aperta e rilegge shader e traversata.gd a ogni richiesta («tempi viste cartella» nel file)
	var banco := OS.get_environment("BANCO")
	while banco != "":
		if FileAccess.file_exists(banco):
			var r := FileAccess.get_file_as_string(banco).strip_edges().split(" ")
			DirAccess.remove_absolute(banco)
			if r[0] == "fine":
				break
			DirAccess.make_dir_recursive_absolute(r[2])
			if r.size() > 3:
				var l := r[3].split("x")
				get_window().size = Vector2i(int(l[0]), int(l[1]))
			await _giro(radice, sala, cam, r[0].split(","), r[1].split(","), r[2])
			print("BANCO pronto")
		await get_tree().create_timer(0.3).timeout
	print("memoria massima del processo %d MB" % (OS.get_static_memory_peak_usage() / 1048576))
	get_tree().quit()


func _giro(radice: Node3D, sala: Node3D, cam: Camera3D, tempi: PackedStringArray, viste: PackedStringArray, cartella: String) -> void:
	for f in ["cupola_sommersa", "cascata", "nastro_lei"]:
		var p := "res://shaders/apertura/%s.gdshader" % f
		if ResourceLoader.exists(p):
			(load(p) as Shader).code = FileAccess.get_file_as_string(p)
	var forma := GDScript.new()
	forma.source_code = FileAccess.get_file_as_string("res://scripts/apertura/traversata.gd").replace("class_name Traversata", "")
	if forma.reload() != OK:
		print("BANCO errore nello script")
		return
	var tr: Node3D = forma.new()
	radice.add_child(tr)
	tr.bambola = radice.get_node_or_null(^"medusa")
	tr.prepara(sala, get_viewport().find_world_3d().environment)
	tr.set_process(false)
	for v in viste:
		var c: Array = VISTE[v]
		cam.fov = c[2]
		cam.look_at_from_position(c[0], c[1])
		for x in tempi:
			tr.vai_a(float(x))
			for i in 7:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var file := cartella.path_join("%s_%05.2f.jpg" % [v, float(x)])
			img.save_jpg(file, 0.93)
			img.resize(1, 1, Image.INTERPOLATE_LANCZOS)
			print("salvato ", file, " media %.1f a %d ms" % [img.get_pixel(0, 0).get_luminance() * 255.0, Time.get_ticks_msec()])
	tr.finisci()
	tr.free()


func _materiale(n: Node, nome: String, m: Material) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var o := mi.mesh.surface_get_material(i)
			if o and o.resource_name == nome:
				mi.set_surface_override_material(i, m)
