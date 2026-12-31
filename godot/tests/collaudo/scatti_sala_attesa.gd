extends Node
## Scatti dell'infermeria («La sala d'attesa») dagli occhi del giocatore vero, con l'ambiente della sala e la nebbia viola.
## Uso (render.lock): ... --script res://tests/run.gd -- res://tests/collaudo/scatti_sala_attesa.gd <cartella> <stati> <viste> [prima] [basso]
## stati (in ordine, separati da virgole): spenta, luce, lastra, buio, dopo. viste: vedi VISTE. "nuda" fra le parole: senza lancia.

const VISTE := {
	"porta": [Vector3(1.5, 0, 2.75), Vector3(-0.5, 0.95, -1.2)],
	"cartolina": [Vector3(0.95, 0, 1.55), Vector3(-0.35, 0.95, -2.2)],
	"schermo": [Vector3(0.75, 0, -1.55), Vector3(0.45, 1.75, -3.2)],
	"schermo_dx": [Vector3(1.0, 0, -2.05), Vector3(1.05, 1.76, -3.2)],
	"musi": [Vector3(-0.3, 0, -1.55), Vector3(-0.6, 0.55, 0.1)],
	"muso": [Vector3(-0.15, 0, -1.0), Vector3(-0.8, 0.62, -0.35)],
	"agnello": [Vector3(1.35, 0, -0.75), Vector3(-0.49, 0.75, 0.33)],
	"cassaforte": [Vector3(2.2, 0, -1.0), Vector3(-0.9, 0.7, 0.1)],
	"sud": [Vector3(-1.4, 0, 1.3), Vector3(-1.75, 1.45, 3.2)],
	"est": [Vector3(0.9, 0, 0.9), Vector3(3.1, 1.0, 1.4)],
	"ovest": [Vector3(0.6, 0, 1.2), Vector3(-3.2, 1.1, -0.6)],
	"nord": [Vector3(-1.2, 0, -1.5), Vector3(-2.2, 1.0, -3.2)],
	"soffitto": [Vector3(0.3, 0, -1.3), Vector3(0.2, 2.6, 1.2)],
	"grata": [Vector3(0.75, 0, 0.55), Vector3(0.9, -0.1, 1.35)],
	"bambola": [Vector3(0.45, 0, -1.15), Vector3(0.12, 0.72, -2.1)],
	"tacche": [Vector3(-1.45, 0, 1.75), Vector3(-1.4, 1.42, 3.2)],
	"lavandino": [Vector3(-0.15, -0.35, 2.55), Vector3(-0.6, 0.84, 3.2)],
	"lavandino_lato": [Vector3(0.05, -0.62, 2.95), Vector3(-0.6, 0.88, 3.17)],
	"lavandino_fronte": [Vector3(-0.6, -0.1, 2.35), Vector3(-0.6, 0.7, 3.2)],
	"occhio": [Vector3(-0.2, -0.75, -1.05), Vector3(-0.16, 0.56, -0.42)],
}

var cart := ""
var inf: Node3D
var g: Player


func _ready() -> void:
	_run.call_deferred()


func _aspetta(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1]
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	if "basso" in a:
		Grafica.applica_preset("basso")
	if "prima" in a:
		SalaAttesa.attiva = false
		var ig: GDScript = load("res://scripts/risalita/infermeria_gioco.gd")
		ig.set(&"marea", false)
		ig.set(&"due_tempi", false)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var env := WorldEnvironment.new()
	env.environment = RiscaldamentoShader.ambiente()
	add_child(env)
	if "svelto" in a:
		env.environment.ssil_enabled = false
		env.environment.ssao_enabled = false
		env.environment.ssr_enabled = false
		env.environment.volumetric_fog_enabled = false
	inf = (load("res://scenes/risalita/infermeria.tscn") as PackedScene).instantiate() as Node3D
	add_child(inf)
	await get_tree().process_frame
	g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(g)
	await get_tree().process_frame
	GameState.player = g
	g.teleport(Vector3(1.5, 0.05, 2.7), 0.0, 0.0)
	if not "nuda" in a:
		g.add_item(&"zaino_pompa", 1, "Zaino-pompa")
		g.water_pack.set_equipped(true, false)
	else:
		g.water_pack.set_equipped(false, false)
		g.water_pack.visible = false
	g.camera.make_current()
	Grafica.nebbia_viola.zona(inf.get_node(^"NebbiaViola"), true, true)
	await _aspetta(10)
	for h in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if h.name == &"HUD":
			(h as CanvasLayer).visible = false
	var sa := inf.get_node_or_null(^"SalaAttesa") as SalaAttesa
	for st in a[2].split(","):
		match st:
			"luce":
				(inf.get_node(^"Interruttore") as WaterButton).powered = true
				(inf.get_node(^"Interruttore") as WaterButton).pressed.emit()
				await _aspetta(150)
			"lastra":
				(inf.get_node(^"Negatoscopio") as Negatoscopio).con_radiografia = true
			"passa":
				# (sotto la grata: a.[4] secondi della corsa)
				(inf.get_node(^"Pozzetto") as PozzettoInfermeria).passa()
				for tt in [0.9, 2.9, 4.9]:
					while (inf.get_node(^"Pozzetto") as PozzettoInfermeria)._t < tt:
						await get_tree().process_frame
					for v in ["soffitto", "grata"]:
						_guarda(VISTE[v])
						var pz := inf.get_node(^"Pozzetto") as PozzettoInfermeria
						pz.process_mode = Node.PROCESS_MODE_DISABLED
						await _aspetta(4)
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png(cart.path_join("passa_%s_%.1f.png" % [v, tt]))
						pz.process_mode = Node.PROCESS_MODE_INHERIT
				continue
			"buio", "dopo":
				if sa:
					if st == "buio":
						inf.call(&"_su_keycard", g)
						sa.armato = false
						_guarda(VISTE["cassaforte"])
						await get_tree().physics_frame
						sa.colpo()
						await _aspetta(22)
					else:
						await _aspetta(75)
		for v in a[3].split(","):
			_guarda(VISTE[v])
			await _aspetta(2 if st == "buio" else 5)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(cart.path_join("%s_%s.png" % [st, v]))
			print("SCATTO %s_%s" % [st, v])
	get_tree().quit()


func _guarda(v: Array) -> void:
	g.teleport(inf.to_global(v[0]) + Vector3(0, 0.02, 0), 0.0, 0.0)
	g.look_at_point(inf.to_global(v[1]))
