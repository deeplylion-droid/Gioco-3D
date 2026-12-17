extends Node
## Collaudo 0.5.0: UNO scatto (e due accanto) dagli occhi di lei affacciata alla fossa della sala al buio, col giocatore a
## 7 m davanti, non schiarito (zona 5, richiesta del coordinatore del 17 dicembre). Come scatti_lei_sbuca.gd della
## morbidezza (lavoro/collaudo-morbidezza-leggera): solo Sala, LuciSala, Vasche e Gioco/LeiSbuca in una radice nuova,
## l'ambiente della sala, le mesh entro 22 m accese. LA:.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 960x540 --fixed-fps 60 --script res://tests/run.gd --
##   res://tests/collaudo/lei_affacciata.gd <cartella> [preset]

const SALA := "res://scenes/sala_principale.tscn"
const PARTI := ["Sala", "LuciSala", "Vasche", "Gioco/LeiSbuca"]

var raggio := float(OS.get_environment("SCATTI_RAGGIO")) if OS.has_environment("SCATTI_RAGGIO") else 22.0
var _cartella := ""
var _nome := "sbuca"
var _radice: Node3D
var _lei: Node
var _prima := {}         # GeometryInstance3D -> se era visibile (quelle nascoste dal gioco restano nascoste)
var _accese := {}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_cartella = a[1] if a.size() > 1 else "user://scatti_affacciata"
	_nome = "affacciata"
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size() > 2 else "alto")
	var radice := Node3D.new()
	radice.name = "SalaPerSbuca"
	_radice = radice
	get_tree().node_added.connect(_aggiunto)
	var tutta := (load(SALA) as PackedScene).instantiate()
	var look: LookSala = null
	for percorso in PARTI:
		var n := tutta.get_node_or_null(NodePath(percorso)) as Node3D
		if n == null:
			print("manca ", percorso)
			continue
		var tr := _globale(n, tutta)
		# (lo stesso percorso sotto la radice nuova: "Gioco/LeiSbuca" va in un nodo "Gioco")
		var padre: Node3D = radice
		var pezzi: PackedStringArray = String(percorso).split("/")
		for i in pezzi.size() - 1:
			var c := padre.get_node_or_null(NodePath(pezzi[i])) as Node3D
			if c == null:
				c = Node3D.new()
				c.name = pezzi[i]
				padre.add_child(c)
			padre = c
		n.get_parent().remove_child(n)
		n.transform = tr
		padre.add_child(n)
		if n is LookSala:
			look = n
	tutta.free()
	if look == null:
		for c in radice.find_children("*", "LookSala", true, false):
			look = c
	var we := WorldEnvironment.new()
	we.environment = look.ambiente if look else (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment)
	we.camera_attributes = look.attributi_camera if look else null
	radice.add_child(we)
	_lei = radice.get_node(^"Gioco/LeiSbuca")
	var lei := _lei as LeiSbuca
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	radice.add_child(p)
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	GameState.player = p
	for i in 30:
		await get_tree().process_frame
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	for v in lei.vasche:
		var t := v as WaterTank
		t.fill = clampf((lei.livello_pieno - t.get_floor_global_y()) / t.inner_size.y, 0.0, t.max_fill)
	lei.distanza_presa = 0.0
	p.teleport(lei.punto_sbuca.global_position + lei.punto_sbuca.global_basis.z * 7.0 + Vector3(0, 0.1, 0), 0.0, 0.0)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	p.camera.make_current()
	_accendi(p.get_eye_position(), lei.punto_sbuca.global_position)
	for i in 120:
		await get_tree().process_frame
	lei.call(&"_ricomincia")
	for i in 3:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(_cartella)
	lei.call(&"_sbuca")
	var t := 0.0
	var momenti := [lei.durata_sbuca + 0.1, lei.durata_sbuca + 0.6, lei.durata_sbuca + 1.2]
	var k := 0
	while k < momenti.size():
		# dagli occhi del giocatore fermo a 7 m, che guarda dove lei sale
		p.look_at_point(lei.punto_sbuca.global_position + Vector3.UP * 1.2)
		p.camera.global_transform = p.get_aim_transform()
		if t >= float(momenti[k]):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(_cartella.path_join("%s_%d.jpg" % [_nome, k]), 0.92)
			print("LA: scatto %s_%d a %.2f s dallo sbucare, fase %s, giocatore a %.2f m dalla fossa" % [_nome, k, t,
					LeiSbuca.Fase.keys()[lei.fase], p.global_position.distance_to(lei.punto_sbuca.global_position)])
			k += 1
		await get_tree().process_frame
		t += get_process_delta_time()
	print("memoria massima del processo %d MB" % (OS.get_static_memory_peak_usage() / 1048576))
	print("FINE")
	get_tree().quit()


## La posizione di [param n] nella scena [param tutta] (non ancora nell'albero).
static func _globale(n: Node3D, tutta: Node) -> Transform3D:
	var tr := n.transform
	var q := n.get_parent()
	while q and q != tutta:
		if q is Node3D:
			tr = (q as Node3D).transform * tr
		q = q.get_parent()
	if tutta is Node3D:
		tr = (tutta as Node3D).transform * tr
	return tr


## Ogni mesh della sala che entra nella scena parte spenta (se non è fra quelle accese, o di lei, o del giocatore).
func _aggiunto(n: Node) -> void:
	if n is GeometryInstance3D and _radice and _radice.is_ancestor_of(n) and not _accese.has(n) and _della_sala(n):
		if not _prima.has(n):
			_prima[n] = (n as GeometryInstance3D).visible
		(n as GeometryInstance3D).visible = false


func _della_sala(n: Node) -> bool:
	if _lei and _lei.is_ancestor_of(n):
		return false
	return not (GameState.player and is_instance_valid(GameState.player) and GameState.player.is_ancestor_of(n))


## Accende le mesh entro raggio m dalla camera o dalla fossa (e il resto spento; lei e il giocatore come sono).
func _accendi(da: Vector3, a: Vector3) -> void:
	_accese.clear()
	var n_accese := 0
	for n in _radice.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not _della_sala(g):
			continue
		if not _prima.has(g):
			_prima[g] = g.visible
		var b := g.global_transform * g.get_aabb()
		var vicino := (da.clamp(b.position, b.end).distance_to(da) < raggio or a.clamp(b.position, b.end).distance_to(a) < raggio) \
				and bool(_prima[g])
		if vicino:
			_accese[g] = true
			n_accese += 1
		g.visible = vicino
	print("mesh accese %d di %d" % [n_accese, _prima.size()])
