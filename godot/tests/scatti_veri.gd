extends Node
## Scatti fedeli di una zona qualsiasi, dagli occhi del giocatore: quello che si vede giocando, non una scena di prova.
## La zona sta da sola; il resto è del gioco: l'ambiente e l'esposizione della sala (o quelli che la zona mette alla camera,
## come interni e tecnici), il giocatore vero nel punto (campo, sfocatura e vignetta della sua camera, la nebbia viola se la
## zona ce l'ha), le bianche al 40%. L'HUD è nascosto, i neon che sfarfallano fermi accesi, la tempesta ferma. Niente lancia
## (lancia=1 la mette in mano, come dopo lo zaino).
## Uso, sotto il lucchetto o in una riga di tools/ci/scatti.txt (lì la cartella la mette scatti.py):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --fixed-fps 60 --resolution 1280x720 \
##     --script res://tests/run.gd -- res://tests/scatti_veri.gd <cartella> zona=res://scenes/risalita/infermeria.tscn \
##     viste="1.6,1.6,2.7,22,-6;0.5,1.6,-1.2,0.5,1.4,-3.2" nomi=porta,lastre stati=blackout
##   poi: misura.py <cartella>/*.jpg --tipo infermeria
## zona: un .tscn, o un .gd che si crea con new(). chiama=<funzione> la costruisce (si aspetta); origine=x,y,z la sposta.
## viste: x,y,z degli occhi, poi yaw,pitch in gradi (yaw 0 guarda verso -z, positivo a sinistra) o il punto guardato x,y,z.
## stati: normale (prima del risveglio), blackout. Di serie tutti e due.
## ambiente: sala (di serie), interni, o un .tres. cielo=1 lascia il cielo fuori dalla zona (di serie è nero: la zona è chiusa).
## pronta=<nome>: aspetta AttesaZone. preset=alto. attesa=60 fotogrammi non disegnati per vista, disegni=12 disegnati.
## I file: <nome>_<stato>.jpg. In locale una stanza piccola prende 2-3 minuti, il tunnel più di dieci: quello su GitHub.

const AMBIENTI := {
	"sala": ["res://addons/grafica/sala/ambiente_sala.tres", "res://addons/grafica/sala/attributi_camera_sala.tres"],
	"interni": ["res://addons/grafica/interni/ambiente_interni.tres", "res://addons/grafica/interni/attributi_interni.tres"],
}
## (GameState.Luci: prima del risveglio, blackout)
const STATI := {"normale": 0, "blackout": 2}

var o := {}
var p: Player
## Da quando si aspetta la zona (ms), 0 se è pronta.
var _aspetto := 0


func _ready() -> void:
	_run.call_deferred()


## Una zona che alla fine riscalda gli shader aspetta fotogrammi disegnati: se dopo un minuto non è pronta si comincia a disegnare.
func _process(_delta: float) -> void:
	if _aspetto > 0 and not RenderingServer.render_loop_enabled and Time.get_ticks_msec() - _aspetto > 60000:
		RenderingServer.render_loop_enabled = true
		RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), true)
		print("SCATTI VERI: la zona non è pronta dopo un minuto, da qui si disegna anche mentre carica")


func _run() -> void:
	for a in OS.get_cmdline_user_args().slice(1):
		o[a.get_slice("=", 0) if "=" in a else "cartella"] = a.substr(a.find("=") + 1)
	var cartella: String = o.get("cartella", "user://scatti_veri")
	DirAccess.make_dir_recursive_absolute(cartella)
	seed(1)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	for m in [&"precarica_torre_spento", &"risalita_subito"]:
		Engine.set_meta(m, true)
	Grafica.ripristina_predefiniti()
	Grafica.applica_preset(o.get("preset", "alto"))
	# finché si carica e si aspetta non si disegna: sul renderer software un fotogramma dura secondi
	RenderingServer.render_loop_enabled = false
	RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), false)
	var radice := Node3D.new()
	radice.name = "ZonaSola"
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	var amb: Array = AMBIENTI.get(o.get("ambiente", "sala"), [o.get("ambiente", ""), ""])
	var we := WorldEnvironment.new()
	we.environment = (load(amb[0]) as Environment).duplicate()
	if o.get("cielo", "0") != "1":
		we.environment.background_mode = Environment.BG_COLOR
		we.environment.background_color = Color.BLACK
	if amb[1] != "":
		we.camera_attributes = load(amb[1])
	radice.add_child(we)
	var viste := _viste()
	var stati: PackedStringArray = String(o.get("stati", "normale,blackout")).split(",", false)
	GameState.luci = STATI[stati[0]]
	p = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	radice.add_child(p)
	# fermo nel punto: niente gravità né comandi, la camera resta dove la si mette
	p.process_mode = Node.PROCESS_MODE_DISABLED
	p.get_node(^"HUD").visible = false
	p.water_pack.set_equipped(o.get("lancia", "0") == "1", false)
	# (le mani della 0.7, ferme davanti alla camera nelle prove: nel gioco nuovo non ci sono più)
	var mani := p.get_node_or_null(^"Head/Camera3D/Corpo") as Node3D
	if mani:
		mani.process_mode = Node.PROCESS_MODE_DISABLED
		mani.visible = false
	p.camera.make_current()
	_vai(viste.values()[0])
	var zona: String = o.get("zona", "")
	_aspetto = Time.get_ticks_msec()
	var n: Node3D = (load(zona) as PackedScene).instantiate() if zona.ends_with(".tscn") else load(zona).new()
	if o.has("origine"):
		n.position = _vettore(String(o["origine"]).split_floats(","))
	# (interni e tecnici da soli si portano un giocatore loro)
	if &"giocatore_proprio" in n:
		n.set(&"giocatore_proprio", false)
	radice.add_child(n)
	if o.has("chiama"):
		await n.call(StringName(o["chiama"]))
	while o.has("pronta") and not AttesaZone.e_pronta(StringName(o["pronta"])):
		await get_tree().process_frame
	_aspetto = 0
	RenderingServer.render_loop_enabled = false
	RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), false)
	await _assestata()
	Grafica.applica_tutto()
	var fatti := 0
	for st in stati:
		GameState.imposta_luci(STATI[st])
		_ferma_le_luci(n)
		for i in 120:   # le dissolvenze del cambio di luci
			await get_tree().process_frame
		for nome: String in viste:
			_vai(viste[nome])
			for i in int(o.get("attesa", "60")):
				await get_tree().process_frame
			Grafica.aggiorna_environment()
			RenderingServer.render_loop_enabled = true
			RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), true)
			for i in int(o.get("disegni", "12")):
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(cartella.path_join("%s_%s.jpg" % [nome, st]), 0.92)
			RenderingServer.render_loop_enabled = false
			RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), false)
			print("SCATTO %s_%s  occhi %s  nebbia viola %.0f%%  %.0f s" % [nome, st, p.camera.global_position.snappedf(0.01),
					Grafica.nebbia_viola.quanto * 100.0, Time.get_ticks_msec() / 1000.0])
			if p.camera.global_position.distance_to(viste[nome][0]) > 0.02:
				printerr("SCATTO SBAGLIATO: gli occhi non sono dove li ha chiesti la vista ", nome)
			fatti += 1
	print("SCATTI VERI: finito, %d" % fatti)
	get_tree().quit()


## I nodi che nascono dopo (costruzioni a pezzi): si va avanti quando da due secondi non ne compaiono di più, o dopo un minuto.
func _assestata() -> void:
	var massimo := 0
	var fermi := 0
	var da := Time.get_ticks_msec()
	while fermi < 120 and Time.get_ticks_msec() - da < 60000:
		await get_tree().process_frame
		fermi = 0 if get_tree().get_node_count() > massimo else fermi + 1
		massimo = maxi(massimo, get_tree().get_node_count())


func _vettore(c: PackedFloat64Array, da := 0) -> Vector3:
	return Vector3(c[da], c[da + 1], c[da + 2])


## nome -> [occhi, yaw, pitch] (radianti)
func _viste() -> Dictionary:
	var nomi: PackedStringArray = String(o.get("nomi", "")).split(",", false)
	var fuori := {}
	for r in String(o.get("viste", "0,1.6,0,0,0")).split(";", false):
		var c := r.split_floats(",")
		var yp := Vector2(deg_to_rad(c[3]), deg_to_rad(c[4]))
		if c.size() == 6:
			var d := _vettore(c, 3) - _vettore(c)
			yp = Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		var k := fuori.size()
		fuori[nomi[k] if k < nomi.size() else "v%02d" % k] = [_vettore(c), yp.x, yp.y]
	return fuori


func _vai(v: Array) -> void:
	p.teleport((v[0] as Vector3) - Vector3.UP * p.stand_eye_height, v[1], v[2])
	# (la testa segue il giocatore interpolato e da fermo resterebbe sulla vista di prima: la camera si mette a mano)
	p.camera.global_transform = p.get_aim_transform()
	for z: ZonaNebbiaViola in get_tree().get_nodes_in_group(ZonaNebbiaViola.GRUPPO):
		z.controlla_subito()
	if not Grafica.nebbia_viola.in_zona():
		Grafica.nebbia_viola.quanto = 0.0


func _ferma_le_luci(zona: Node) -> void:
	for x: Neon in zona.find_children("*", "Neon", true, false):
		if x.modalita == Neon.Modalita.SFARFALLA:
			x.modalita = Neon.Modalita.STABILE
			x.livello = 1.0
	for t: Tempesta in get_tree().root.find_children("*", "Tempesta", true, false):
		t.automatica = false
