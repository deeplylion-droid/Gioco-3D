extends Node
## Le firme nel buio e l'ombra vera (visione «bambini e squalo», interventi 1 e 2), in una stanza di prova nera.
## Uso (sotto il render.lock): xvfb-run -a -s "-screen 0 960x540x24" godot --path godot --rendering-driver vulkan \
##   --resolution 960x540 --script res://tests/run.gd -- res://tests/collaudo/scatti_firme.gd <cartella> [solo=nome,nome] [prima]

const CUBO := "res://scenes/creature/bambino_cubo.tscn"
const AGNELLO := "res://scenes/creature/bambino_agnello.tscn"
var cartella := ""
var solo := PackedStringArray()
var scena: Node3D
var cam: Camera3D
var tenue: OmniLight3D


func _ready() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _scatto(nome: String, da: Vector3, a: Vector3, fov := 75.0, attesa := 12) -> void:
	if not solo.is_empty() and not Array(solo).any(func(x): return nome.begins_with(x)):
		return
	cam.fov = fov
	cam.look_at_from_position(da, a, Vector3.UP)
	await _frames(attesa)
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_png(cartella.path_join(nome + ".png"))
	print("scatto ", nome)


func _muro(pos: Vector3, dim: Vector3) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = dim
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.43, 0.41)
	mat.roughness = 0.55
	m.material_override = mat
	scena.add_child(m)
	m.position = pos


func _bimbo(path: String, pos: Vector3, giro := 0.0) -> Bambino:
	var b := (load(path) as PackedScene).instantiate() as Bambino
	b.modalita = Bambino.Modalita.OSSERVA
	b.reazione = Bambino.Reazione.NESSUNA
	b.distanza_fuga = 0.0
	b.inclina_ogni = 0.0
	scena.add_child(b)
	b.position = pos
	b.rotation.y = giro
	return b


func _run() -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	var args := OS.get_cmdline_user_args()
	cartella = args[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	for a in args:
		if a.begins_with("solo="):
			solo = a.substr(5).split(",")
	if args.has("prima"):
		FirmaLuce.attive = false
	scena = Node3D.new()
	var we := WorldEnvironment.new()
	we.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	we.environment.sdfgi_enabled = false
	we.environment.volumetric_fog_enabled = false
	we.environment.ssil_enabled = false
	we.environment.ambient_light_energy *= 0.15
	we.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	scena.add_child(we)
	cam = Camera3D.new()
	scena.add_child(cam)
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	cam.current = true
	# un corridoio largo 2 m, come quello del fiume: il muro di fondo a z = -0,6
	_muro(Vector3(0, -0.1, 8), Vector3(8, 0.2, 20))
	_muro(Vector3(0, 1.3, -0.7), Vector3(8, 2.6, 0.2))
	_muro(Vector3(-1.2, 1.3, 8), Vector3(0.2, 2.6, 18))
	_muro(Vector3(1.2, 1.3, 8), Vector3(0.2, 2.6, 18))
	_muro(Vector3(0, 2.7, 8), Vector3(3, 0.2, 18))
	var cubo := _bimbo(CUBO, Vector3(0.0, 0, 0.55))
	var agn := _bimbo(AGNELLO, Vector3(0.0, 0, 0.55))
	agn.visible = false
	await _frames(30)
	var occhi := func(d: float) -> Vector3: return Vector3(0.0, 1.62, 0.55 + d)
	var testa := Vector3(0, 0.95, 0.55)
	# 1. il buio: 14 m e 3 m
	await _scatto("a_cubo_14m", occhi.call(14.0), testa)
	await _scatto("a_cubo_8m", occhi.call(7.0), testa)
	# una luce tenue rossa della nave, per vedere i materiali a 3 m
	tenue = OmniLight3D.new()
	tenue.light_color = Color(1.0, 0.35, 0.25)
	tenue.light_energy = 1.5
	tenue.omni_range = 5.0
	tenue.position = Vector3(-0.7, 2.3, 2.6)
	scena.add_child(tenue)
	await _scatto("b_cubo_3m", occhi.call(2.4), testa, 50.0)
	cubo.visible = false
	agn.visible = true
	await _scatto("b_agnello_3m", occhi.call(2.4), testa, 50.0)
	tenue.visible = false
	await _scatto("a_agnello_14m", occhi.call(14.0), testa)
	await _scatto("a_agnello_8m", occhi.call(7.0), testa)
	# 2. la lanterna e l'ombra vera
	agn.visible = false
	cubo.visible = true
	cubo.position = Vector3(-0.12, 0, 0.05)
	var l := LanternaCampeggio.new()
	l.accesa_all_inizio = true
	scena.add_child(l)
	l.position = Vector3(-0.42, 0, 1.4)
	await _scatto("c_lanterna_ombra_chiusa", occhi.call(5.0), Vector3(0, 1.1, 0.5), 50.0, 20)
	if FirmaLuce.attive:
		cubo.ombra_vera = true
		await _scatto("c_lanterna_ombra_vera", occhi.call(5.0), Vector3(0, 1.1, 0.5), 50.0, 20)
		await _scatto("c_lanterna_ombra_vera_12m", occhi.call(12.0), Vector3(0, 1.1, 0.5), 75.0, 20)
	get_tree().quit(0)
