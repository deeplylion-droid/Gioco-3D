extends Node
## Scatti dagli occhi del giocatore (build 0.5.0, «La storia», lato enigmi): il bambino col cubo agli acquari
## (EnigmaAcquari._bambino_col_cubo, BambinoSfuggita con guarda_il_disegno) in quattro momenti:
##   1. visto da lontano, mentre guarda in su il disegno col pastello in mano;
##   2. a 6 m, quando gira la testa verso il giocatore;
##   3. mentre scappa nel varco fra il cilindro e il muro est;
##   4. il pastello rimasto per terra, da in piedi.
## La sala intera, sul renderer software, non sta nei 15 GB della macchina: come scatti_lei_sbuca (branch
## lavoro/collaudo-morbidezza-leggera) si caricano solo le parti che servono, con gli stessi nomi (la sala, le sue luci e
## gli acquari), con l'ambiente e gli attributi della camera della sala (LookSala), al buio come nel gioco dopo la
## tappa 8, e un giocatore; le mesh della sala partono spente e si accendono solo quelle entro [member raggio] m dalla
## camera o dal bambino. Senza serranda e senza tappa 8 gli acquari ci sono e lei è già andata via (come nelle scene di
## prova di EnigmaAcquari). Ogni scatto dopo 12 fotogrammi disegnati.
## Uso (renderer vero, sotto il render.lock, con almeno 13,5 GB liberi):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-driver vulkan --resolution 1280x720 \
##     --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/scatti_bambino_acquari.gd <cartella>

const SALA := "res://scenes/sala_principale.tscn"
const PARTI := ["Sala", "LuciSala", "Gioco/EnigmaAcquari"]

var raggio := 22.0
var _cartella := ""
var _radice: Node3D
var _prima := {}
var _accese := {}
var _testa := -1
var _scappa := -1
var _caduto := Vector3.INF


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_cartella = a[1] if a.size() > 1 else "user://scatti_bambino_acquari"
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	DirAccess.make_dir_recursive_absolute(_cartella)
	var radice := Node3D.new()
	radice.name = "SalaPerAcquari"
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
	tutta.free()
	for c in radice.find_children("*", "LookSala", true, false):
		look = c
	var we := WorldEnvironment.new()
	we.environment = look.ambiente if look else (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment)
	we.camera_attributes = look.attributi_camera if look else null
	radice.add_child(we)
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	radice.add_child(p)
	get_tree().root.add_child(radice)
	get_tree().current_scene = radice
	GameState.player = p
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	for i in 30:
		await get_tree().process_frame
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var enigma := radice.get_node(^"Gioco/EnigmaAcquari") as EnigmaAcquari
	var b := enigma.bambino_disegno
	if b == null:
		push_error("niente bambino agli acquari")
		get_tree().quit(1)
		return
	b.bambino.alza_la_testa.connect(func(): _testa = Engine.get_physics_frames())
	b.bambino.scappa.connect(func(): _scappa = Engine.get_physics_frames())
	b.pastello_caduto.connect(func(d): _caduto = d)
	var qui := b.global_position
	p.camera.make_current()
	Grafica.imposta("fov", 75.0)
	# 1. da lontano (a circa 12 m, dal lato della sala): prima di spalle, così compare, poi lo si guarda
	var lontano := Vector3(13.0, 0.0, -9.0)
	_accendi(lontano + Vector3.UP * 1.6, qui)
	RenderingServer.render_loop_enabled = false
	p.teleport(lontano, 0.0, 0.0)
	for i in 120:
		p.look_at_point(lontano + (lontano - qui).normalized() * 5.0 + Vector3.UP * 1.6)
		await get_tree().physics_frame
		if b.stato == BambinoSfuggita.Stato.GUARDA and i > 30:
			break
	print("  (comparso: %s, a %.1f m)" % [BambinoSfuggita.Stato.find_key(b.stato), Vector2(qui.x - lontano.x, qui.z - lontano.z).length()])
	p.look_at_point(qui + Vector3.UP * 1.0)
	await _fisica(4)
	await _scatta("acquari_1_da_lontano")
	# 2. a 6 m quando gira la testa: si avvicina da sud, guardandolo
	var verso := Vector3(0.0, 0.0, 1.0)
	var d := 6.8
	RenderingServer.render_loop_enabled = false
	while d > 4.0 and _testa < 0:
		p.teleport(qui + verso * d, 0.0, 0.0)
		p.look_at_point(b.bambino.global_position + Vector3.UP * 0.9)
		await get_tree().physics_frame
		d -= 0.02
	print("  (gira la testa a %.2f m)" % d)
	await _fisica(15)
	p.look_at_point(b.bambino.global_position + Vector3.UP * 0.9)
	_accendi(p.get_eye_position(), qui)
	await _scatta("acquari_2_a_6m_gira_la_testa")
	# 3. mentre scappa
	RenderingServer.render_loop_enabled = false
	for i in 60 * 3:
		p.look_at_point(b.bambino.global_position + Vector3.UP * 0.9)
		await get_tree().physics_frame
		if _scappa > 0 and Engine.get_physics_frames() - _scappa >= 20:
			break
	p.look_at_point(b.bambino.global_position + Vector3.UP * 0.9)
	await _scatta("acquari_3_scappa")
	# 4. il pastello per terra, da in piedi a un paio di metri
	RenderingServer.render_loop_enabled = false
	await _fisica(60 * 4)
	var pastello := b.pastello
	if pastello:
		var da := pastello.global_position + Vector3(0.0, 0.0, 1.0) * 1.8
		p.teleport(Vector3(da.x, qui.y, da.z), 0.0, 0.0)
		await _fisica(4)
		p.look_at_point(pastello.global_position)
		_accendi(p.get_eye_position(), pastello.global_position)
		await _fisica(2)
		await _scatta("acquari_4_pastello_per_terra")
		print("  (pastello a %s, il bambino %s)" % [pastello.global_position, BambinoSfuggita.Stato.find_key(b.stato)])
	else:
		print("  (niente pastello)")
	print("memoria massima del processo %d MB" % (OS.get_static_memory_peak_usage() / 1048576))
	print("SCATTI FINITI")
	get_tree().quit()


func _scatta(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_cartella.path_join(nome + ".jpg"), 0.9)
	print("SCATTO %s" % nome)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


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


## Ogni mesh della sala che entra nella scena parte spenta (se non è fra quelle accese, o del giocatore, o del bambino).
func _aggiunto(n: Node) -> void:
	if n is GeometryInstance3D and _radice and _radice.is_ancestor_of(n) and not _accese.has(n) and _della_sala(n):
		if not _prima.has(n):
			_prima[n] = (n as GeometryInstance3D).visible
		(n as GeometryInstance3D).visible = false


func _della_sala(n: Node) -> bool:
	var b :=_radice.get_node_or_null(^"Gioco/EnigmaAcquari/BambinoAcquari")
	if b and b.is_ancestor_of(n):
		return false
	return not (GameState.player and is_instance_valid(GameState.player) and GameState.player.is_ancestor_of(n))


## Accende le mesh entro raggio m dalla camera o dal bambino (il resto spento; il giocatore e il bambino come sono).
func _accendi(da: Vector3, a: Vector3) -> void:
	_accese.clear()
	var n_accese := 0
	for n in _radice.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not _della_sala(g):
			continue
		if not _prima.has(g):
			_prima[g] = g.visible
		var bb := g.global_transform * g.get_aabb()
		var vicino := (da.clamp(bb.position, bb.end).distance_to(da) < raggio or a.clamp(bb.position, bb.end).distance_to(a) < raggio) \
				and bool(_prima[g])
		if vicino:
			_accese[g] = true
			n_accese += 1
		g.visible = vicino
	print("mesh accese %d di %d" % [n_accese, _prima.size()])
