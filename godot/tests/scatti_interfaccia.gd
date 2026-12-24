extends Node
## Scatti dell'interfaccia senza caricare la sala (veloci): dietro, uno scatto vero del gioco dato come argomento.
## Uso: xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##   --fixed-fps 60 --script res://tests/run.gd -- res://tests/scatti_interfaccia.gd <cartella> <sfondo.jpg> <cosa,cosa>
## cosa: stile

var cartella := ""
var sfondo: TextureRect


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cartella = a[1]
	DirAccess.make_dir_recursive_absolute(cartella)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	var cl := CanvasLayer.new()
	cl.layer = -10
	add_child(cl)
	sfondo = TextureRect.new()
	sfondo.texture = ImageTexture.create_from_image(Image.load_from_file(a[2]))
	sfondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sfondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sfondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cl.add_child(sfondo)
	await _frames(5)
	for cosa in a[3].split(","):
		await call(StringName("_" + cosa))
	print("SCATTI FINITI")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _scatta(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.9)
	print("SCATTO ", nome)


func _stile() -> void:
	var m: Node = load("res://addons/grafica/menu_opzioni.tscn").instantiate()
	add_child(m)
	await _frames(5)
	await _scatta("stile_opzioni")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	m.get_node(^"Menu").call(&"mostra_scheda", 1)
	await _frames(5)
	await _scatta("stile_opzioni_blackout")
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	m.queue_free()
	var c: Node = load("res://scenes/ui/comandi.tscn").instantiate()
	add_child(c)
	await _frames(5)
	await _scatta("stile_comandi")
	c.queue_free()
	await _frames(2)
	var fila := HBoxContainer.new()
	fila.position = Vector2(60, 250)
	add_child(fila)
	var quanti := [0.15, 0.4, 0.7, 1.0]
	for i in 4:
		for nome in ["corri", "salvato"]:
			var d := DisegnoPastello.nuovo(nome, 140, 0.55)
			fila.add_child(d)
			(d.material as ShaderMaterial).set_shader_parameter(&"traccia", quanti[i])
	await _frames(3)
	await _scatta("stile_pastello")
	fila.queue_free()


func _pausa() -> void:
	var p := Game.get_node(^"PauseOverlay") as Pausa
	Nave.ferma_a(0.8)
	for blackout in [false, true]:
		GameState.imposta_luci(GameState.Luci.BLACKOUT if blackout else GameState.Luci.PRIMA_DEL_RISVEGLIO)
		for t in ([0.0, 1.0] if not blackout else [1.0, 18.0, 27.2, 58.0, 78.0]):
			Game.set_paused(true)
			await _frames(3)
			p.set_process(false)
			p.dopo(t)
			if t == 0.0:
				p.set(&"_livello", 0.55)
				p.call(&"_scrivi_shader")
			elif t == 78.0:
				p.voce(&"esci").grab_focus()
				p.set(&"_guarda", 1.0)
				p.set(&"_rimani", 5.0)
				p.call(&"_scrivi_rimani")
				p.call(&"_scrivi_shader")
			await _frames(3)
			await _scatta("pausa_%s_%04.1f" % ["dopo" if blackout else "prima", t])
			p.set_process(true)
			Game.set_paused(false)
			await _frames(2)


func _palpebre() -> void:
	Dissolvenza.palpebre = false     # (niente suoni)
	var d := Dissolvenza.di(get_tree())
	await _frames(3)
	d.set_process(false)
	for x in [["lei_1", &"lei", 0.75, 0.0, false], ["lei_2", &"lei", 1.5, 0.0, false], ["bambini", &"bambini", 1.2, 0.0, false],
			["fessura", &"lei", 1.15, 0.12, true], ["mezza", &"lei", 1.15, 0.30, true], ["quasi", &"lei", 1.15, 0.8, true]]:
		d.chiudi_occhi(x[1])
		d.set(&"_luce_t", x[2])
		d.set(&"_apertura", x[3])
		if x[4]:
			d.set(&"_ferma_da", 0.45)
		d.call(&"_scrivi_palpebre")
		await _frames(3)
		await _scatta("palpebre_" + x[0])
	d.queue_free()


## Gli aiuti e gli inviti, sopra uno scatto del gioco.
func _aiuti() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 60
	add_child(cl)
	var r := Control.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(r)
	for g in [&"abbassati", &"aspira", &"guarda", &"lampada"]:
		var a := Aiuti.new(r)
		a.set_script(a.get_script())
		a.set(&"_radice", r)
		a.set_physics_process(false)
		a.call(&"_mostra", g)
		await _frames(40)
		await _scatta("aiuto_" + g)
		a.call(&"_via", 0.0)
		a.free()
		await _frames(2)
	cl.queue_free()
