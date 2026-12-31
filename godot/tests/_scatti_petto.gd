extends Node
## Lei da vicino, davanti e di lato, in ogni animazione che usano le zone di scena (show, ombra, le prese): un foglio per libreria. Per
## controllare con gli occhi che sia sempre vestita, in ogni posa e da ogni parte. Una riga per animazione: inizio, metà e fine, davanti e di lato.
## Uso (o una riga di tools/ci/scatti.txt): ... --script res://tests/run.gd -- res://tests/squadre/scena/scatti_lei.gd <cartella> [clip=a,b]

const M := "res://assets/models/medusa/"
const LIBRERIE := {"spot": M + "medusa_spot.res", "show": "res://assets/show/medusa_show.res", "ombra": "res://assets/show_quinte/lei_ombra.res",
	"inseguimento": M + "medusa_inseguimento.res", "gesti": M + "medusa_gesti.res", "infermeria": M + "medusa_infermeria.res", "tunnel": M + "medusa_tunnel.res"}
const ALTRE := ["affacciata", "fluttua", "insegue", "fauce_apre"]
const LARGO := 250
const ALTO := 330

var cartella := ""
var cam: Camera3D
var corpo: MedusaAffacciata


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var arg := OS.get_cmdline_user_args().slice(1)
	var solo := PackedStringArray()
	for a in arg:
		if a.begins_with("clip="):
			solo = a.substr(5).split(",")
		elif not "=" in a:
			cartella = a
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	var r := Node3D.new()
	r.name = "ProvaLei"
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.20, 0.22, 0.24)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.9, 0.95, 1.0)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = e
	r.add_child(we)
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-35, 25, 0)
	sole.light_energy = 1.1
	r.add_child(sole)
	cam = Camera3D.new()
	cam.fov = 32.0
	r.add_child(cam)
	cam.make_current()
	corpo = MedusaAffacciata.new()
	corpo.name = "LeiProva"
	corpo.model = LeiOblo.MODELLO
	corpo.bell_material = LeiOblo.CAMPANA
	corpo.material_map = LeiOblo.MATERIALI.duplicate()
	corpo.animazioni_inseguimento = true
	corpo.gocce = false
	r.add_child(corpo)
	var ap := corpo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var sk := corpo.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for k: String in LIBRERIE:
		if not ap.has_animation_library(k) and ResourceLoader.exists(LIBRERIE[k]):
			ap.add_animation_library(k, load(LIBRERIE[k]))
	var gruppi := {}
	for n: String in ap.get_animation_list():
		var lib := n.get_slice("/", 0)
		if n in ALTRE:
			lib = "prese"
		elif not lib in LIBRERIE:
			continue
		if not solo.is_empty() and not n in solo:
			continue
		if not gruppi.has(lib):
			gruppi[lib] = []
		gruppi[lib].append(n)
	var petto := -1
	for nome: String in ["petto", "torace", "spina", "collo"]:
		petto = sk.find_bone(nome)
		if petto >= 0:
			break
	print("osso guardato: ", sk.get_bone_name(petto) if petto >= 0 else "nessuno")
	for lib: String in gruppi:
		var righe: Array = gruppi[lib]
		var foglio := Image.create(LARGO * 6, ALTO * righe.size(), false, Image.FORMAT_RGB8)
		for j in righe.size():
			print("riga ", j, ": ", righe[j])
			ap.play(righe[j], 0.0)
			var dura := ap.current_animation_length
			for q in 3:
				ap.seek(dura * [0.08, 0.5, 0.92][q], true)
				ap.speed_scale = 0.0
				for i in 5:
					await get_tree().process_frame
				var c := sk.global_transform * (sk.get_bone_global_pose(petto).origin if petto >= 0 else Vector3(0, 1.2, 0))
				# davanti è dove guarda il busto: la spalla destra meno la sinistra, girata
				var avanti := _avanti(sk)
				for v in 2:
					var da := avanti if v == 0 else avanti.cross(Vector3.UP).normalized()
					cam.look_at_from_position(c + da * 2.1 + Vector3.UP * 0.10, c + Vector3.DOWN * 0.05, Vector3.UP)
					for i in 3:
						await RenderingServer.frame_post_draw
					var im := get_viewport().get_texture().get_image()
					im.convert(Image.FORMAT_RGB8)
					var h := im.get_height()
					var w := int(h * float(LARGO) / ALTO)
					var pezzo := im.get_region(Rect2i((im.get_width() - w) / 2, 0, w, h))
					pezzo.resize(LARGO, ALTO, Image.INTERPOLATE_LANCZOS)
					foglio.blit_rect(pezzo, Rect2i(0, 0, LARGO, ALTO), Vector2i((q * 2 + v) * LARGO, j * ALTO))
				ap.speed_scale = 1.0
		foglio.save_jpg(cartella.path_join("lei_%s.jpg" % lib), 0.9)
	print("LEI: finito")
	get_tree().quit()


static func _avanti(sk: Skeleton3D) -> Vector3:
	var s := -1
	var d := -1
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i).to_lower()
		if ("spalla" in n or "clavic" in n or "shoulder" in n or "upper_arm" in n or "braccio" in n) and not "avambr" in n:
			if n.ends_with("l") and s < 0:
				s = i
			elif n.ends_with("r") and d < 0:
				d = i
	if s < 0 or d < 0:
		return Vector3.BACK
	var lato := sk.global_transform.basis * (sk.get_bone_global_pose(s).origin - sk.get_bone_global_pose(d).origin)
	var a := lato.cross(Vector3.UP)
	return a.normalized() if a.length() > 0.02 else Vector3.BACK
