extends RefCounted
## Collaudo 0.5.0: la sala a pezzi col renderer vero (la sala intera su llvmpipe non sta nei 15 GB). Si prendono dalla
## sala solo i nodi che servono ([param parti], percorsi dalla radice), con la loro posizione nel mondo e gli stessi nomi,
## sotto una radice nuova, con l'ambiente e gli attributi della camera della sala (LookSala) e un giocatore; le mesh
## partono spente e si accendono solo quelle entro [member raggio] m da due punti ([method accendi]). Come
## scatti_bambino_acquari.gd (ambienti) e scatti_lei_sbuca.gd.

const SALA := "res://scenes/sala_principale.tscn"
var radice: Node3D
var giocatore: Player
var raggio := 22.0
var _prima := {}
var _accese := {}
var _messa := {}   # come l'ha lasciata accendi()
var _albero: SceneTree
## Nodi (e i loro figli) da non spegnere mai.
var sempre: Array[Node] = []


func carica(albero: SceneTree, parti: Array, scena := SALA, spegni := true) -> Node3D:
	_albero = albero
	radice = Node3D.new()
	radice.name = "SalaAPezzi"
	# Finché si carica non si disegna niente, ma ogni mesh tiene il suo `visible`: così quello che il gioco nasconde nel suo
	# _ready (i segnaposto, come acqua_lavapiedi) resta nascosto. (Prima si spegneva ogni mesh appena entrava, e accendi()
	# riaccendeva anche i segnaposto: 25 dicembre, il «rettangolo bianco» dei lavapiedi.)
	radice.visible = not spegni
	var tutta := (load(scena) as PackedScene).instantiate()
	var look: LookSala = null
	for percorso in parti:
		var n := tutta.get_node_or_null(NodePath(percorso)) as Node3D
		if n == null:
			print("PARTI: manca ", percorso)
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
	giocatore = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	radice.add_child(giocatore)
	albero.root.add_child(radice)
	albero.current_scene = radice
	GameState.player = giocatore
	for i in 30:
		await albero.process_frame
	return radice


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


func _spegnibile(n: Node) -> bool:
	if giocatore and is_instance_valid(giocatore) and giocatore.is_ancestor_of(n):
		return false
	for s in sempre:
		if is_instance_valid(s) and (s == n or s.is_ancestor_of(n)):
			return false
	return true


## Accende le mesh entro [member raggio] m da [param da] o da [param a]; spegne le altre.
func accendi(da: Vector3, a: Vector3) -> int:
	var n_accese := 0
	for n in radice.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not _spegnibile(g):
			# (spenta all'arrivo prima di finire fra quelle da non spegnere: torna com'era)
			if _prima.has(g):
				g.visible = _prima[g]
				_prima.erase(g)
			continue
		# la prima volta com'è; dopo, se il gioco l'ha accesa o spenta nel frattempo, vale quello che ha deciso il gioco
		if not _prima.has(g) or g.visible != _messa.get(g, g.visible):
			_prima[g] = g.visible
		var box := g.global_transform * g.get_aabb()
		var vicino := box.grow(raggio).has_point(da) or box.grow(raggio).has_point(a)
		var vuole: bool = _prima[g] and vicino
		g.visible = vuole
		_messa[g] = vuole
		if vuole:
			_accese[g] = true
			n_accese += 1
		else:
			_accese.erase(g)
	radice.visible = true
	return n_accese
