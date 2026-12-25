extends Node
## La sala principale a pezzi per prove e scatti della nave (intera, renderizzata, non sta nella memoria della macchina di
## prova): solo le parti che servono, al loro posto, senza la logica della sala. Le mesh partono spente e si accendono
## quelle vicine alla vista.

const SALA := "res://scenes/sala_principale.tscn"
const PARTI := ["Sala", "LuciSala", "Piscina/Pozza", "Piscina/AcquaPozza", "Vasche"]
const RAGGIO := 20.0

## Senza sonde né VoxelGI: per guardare un effetto, non per gli scatti della consegna.
var leggera := false
var radice: Node3D
var look: LookSala
var cam: Camera3D
## I pezzi della sala che si tolgono prima di entrare in scena, per la memoria.
var via := ["AreaBimbi", "TorreScivoli", "Interattivi", "AngoloPalloni", "AngoloScatoloni"]
## Le viste che serviranno ([da, a]): le mesh lontane da tutte non entrano nemmeno.
var viste: Array = []
var _prima := {}
var _accese := {}


func monta(spente := true, parti := PARTI) -> void:
	Game.pause_on_focus_loss = false
	Grafica.salva_su_disco = false
	GameState.save_to_disk = false
	radice = Node3D.new()
	radice.name = "SalaAPezzi"
	if spente:
		get_tree().node_added.connect(_aggiunto)
	var tutta := (load(SALA) as PackedScene).instantiate()
	for percorso in parti:
		var n := tutta.get_node_or_null(NodePath(percorso)) as Node3D
		if n == null:
			print("manca ", percorso)
			continue
		var tr := n.transform
		var padre := n.get_parent() as Node3D
		if padre != tutta and padre:
			tr = padre.transform * tr
		n.get_parent().remove_child(n)
		n.transform = tr
		if percorso == "Sala":
			for v in via:
				if n.has_node(v):
					n.get_node(v).free()
		if not viste.is_empty():
			_sfoltisci(n, tr)
		radice.add_child(n)
		if n is LookSala:
			look = n
			look.crea_area_bimbi = false
			look.crea_sonde = not leggera
			look.crea_gi = not leggera
	tutta.free()
	# (il vetro della cupola lo mette la logica della sala, che qui non c'è)
	var vetro := radice.find_child("sala_cupola_vetro", true, false) as MeshInstance3D
	if vetro and look and look.vetro_cupola:
		for i in vetro.mesh.get_surface_count():
			vetro.set_surface_override_material(i, look.vetro_cupola)
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.05
	cam.far = 60.0
	radice.add_child(cam)
	get_tree().root.add_child(radice)
	cam.make_current()
	cam.global_position = Vector3(0, 1.6, 19.4)


func _sfoltisci(n: Node, mondo: Transform3D) -> void:
	for f in n.get_children():
		_sfoltisci(f, mondo * (f as Node3D).transform if f is Node3D else mondo)
	if n is MeshInstance3D and n.get_child_count() == 0 and (n as MeshInstance3D).mesh:
		var b := mondo * (n as MeshInstance3D).get_aabb()
		for v in viste:
			if _distanza(b, v[0]) < RAGGIO or _distanza(b, v[1]) < RAGGIO:
				return
		n.free()


func _aggiunto(n: Node) -> void:
	if n is GeometryInstance3D and radice.is_ancestor_of(n) and not _accese.has(n):
		if not _prima.has(n):
			_prima[n] = (n as GeometryInstance3D).visible
		(n as GeometryInstance3D).visible = false


func inquadra(da: Vector3, a: Vector3) -> void:
	cam.look_at_from_position(da, a)
	_accese.clear()
	for n in radice.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not _prima.has(g):
			_prima[g] = g.visible
		var b := g.global_transform * g.get_aabb()
		var vicino: bool = _prima[g] and (_distanza(b, da) < RAGGIO or _distanza(b, a) < RAGGIO)
		if vicino:
			_accese[g] = true
		g.visible = vicino


static func _distanza(b: AABB, p: Vector3) -> float:
	return p.clamp(b.position, b.end).distance_to(p)
