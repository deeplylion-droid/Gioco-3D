extends Node
## Lo squalo del risveglio è quello della 0.6.1, il corridoio è nuovo: qui si controlla che lui, in tutta la scena, non entri in niente.
## Ogni decimo di secondo si prendono i punti della sua pelle come sono deformati in quel momento (quelli che la scena usa per tenere
## fuori la camera) e si guarda, dall'asse del corridoio, se prima di arrivarci c'è una faccia dei muri, delle porte o degli oggetti.
## Stampa per ogni oggetto quanto ci entra di più (cm) e quando. Il pavimento non conta (ci poggia i piedi).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/interni/test_squalo_corridoio.gd

## Quanto può sfiorare (m): la pelle ha pieghe, la carta dei muri è gonfia.
const SFIORA := 0.03
## Chino ad annusarti ha un gomito dentro il muro a sud, al buio: undici centimetri, come nella 0.6.1 (lì il muro e lui sono nello stesso
## posto; il ferro nuovo sporge un centimetro e mezzo in più). Finché non lo chiamano, da quella parte, non deve fare di più.
const CHINO := 0.12
const ASSE := -1.3

var level: Node3D
var _mesh := []      # [nodo, TriangleMesh, inversa, scatola]
var _peggio := {}    # nome -> [m, secondo, punto]
var _richiamo := 0.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	RollioInterni.fermo = 0.0
	get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
	for i in 300:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	for i in 10:
		await get_tree().process_frame
	level = get_tree().current_scene as Node3D
	for x in level.get_node(^"Ambienti/Corridoio").find_children("*", "MeshInstance3D", true, false):
		var m := x as MeshInstance3D
		if m.mesh and m.is_visible_in_tree() and not String(m.name).begins_with("porta_tagliafuoco") and not String(m.name).begins_with("acqua"):
			var t := m.mesh.generate_triangle_mesh()
			if t:
				_mesh.append([m, t, m.global_transform.affine_inverse(), m.global_transform * m.get_aabb()])
	print("mesh del corridoio: %d" % _mesh.size())
	level.call(&"fai_risveglio", GameState.player, true)
	var s := level.get_node(^"Gioco/RisveglioSqualo") as RisveglioSqualo
	_richiamo = float(s.tempi.get("richiamo", 0.0))
	var campioni := 0
	var massimi := Vector3(-INF, -INF, -INF)
	var minimi := Vector3(INF, INF, INF)
	var prossimo := 0.0
	while s.in_corso():
		await get_tree().process_frame
		var t := float(s.get(&"_t"))
		if t < prossimo or s.squalo == null or not s.squalo.visible:
			continue
		prossimo = t + 0.1
		campioni += 1
		for p in _pelle(s):
			minimi = minimi.min(p)
			massimi = massimi.max(p)
			_guarda(p, t)
	print("%d momenti; lui sta fra %s e %s" % [campioni, minimi.snappedf(0.01), massimi.snappedf(0.01)])
	var nomi := _peggio.keys()
	nomi.sort_custom(func(a, b) -> bool: return _peggio[a][0] > _peggio[b][0])
	var no := 0
	for n: String in nomi:
		var v: Array = _peggio[n]
		var male := float(v[0]) > (CHINO if n.ends_with(" da chino") else SFIORA)
		no += 1 if male else 0
		print("  %s %s: %.1f cm a %.1f s, in %s" % ["FALLITO entra in" if male else "sfiora", n, float(v[0]) * 100.0, v[1], (v[2] as Vector3).snappedf(0.01)])
	if campioni < 80:
		no += 1
		printerr("  FALLITO la scena non è girata (%d momenti)" % campioni)
	print("RISULTATO: %d controlli ok, %d falliti" % [maxi(_mesh.size() - no, 0), no])
	Game.esci(1 if no > 0 else 0)


## I punti della pelle adesso, nello spazio degli interni.
func _pelle(s: RisveglioSqualo) -> PackedVector3Array:
	var out := PackedVector3Array()
	var sk := s.get(&"_scheletro") as Skeleton3D
	var pose: Array[Transform3D] = []
	for bd in s.get(&"_pelle_bind"):
		pose.append(level.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(int(bd[0])) * (bd[1] as Transform3D))
	for pv in s.get(&"_pelle"):
		var ossa: PackedInt32Array = pv[1]
		var pesi: PackedFloat32Array = pv[2]
		var q := Vector3.ZERO
		var tot := 0.0
		for j in ossa.size():
			if pesi[j] > 0.0:
				q += pose[ossa[j]] * (pv[0] as Vector3) * pesi[j]
				tot += pesi[j]
		if tot > 0.0:
			out.append(q / tot)
	return out


func _guarda(p: Vector3, t: float) -> void:
	# (chi sta in mezzo al corridoio non tocca niente: si guardano i punti vicini ai muri e al soffitto)
	if absf(p.z - ASSE) < 0.7 and p.y < 2.0 or p.y < 0.03:
		return
	var a := level.to_global(Vector3(p.x, clampf(p.y, 0.4, 1.9), ASSE))
	var b := level.to_global(p)
	for m in _mesh:
		if (m[3] as AABB).intersects_segment(a, b) == null:
			continue
		var inv: Transform3D = m[2]
		var colpo: Dictionary = (m[1] as TriangleMesh).intersect_segment(inv * a, inv * b)
		if colpo.is_empty():
			continue
		var dentro := ((m[0] as Node3D).global_transform * (colpo["position"] as Vector3)).distance_to(b)
		var nome := String((m[0] as Node).name) + (" da chino" if t < _richiamo and p.z > ASSE else "")
		if dentro > float(_peggio.get(nome, [0.0])[0]):
			_peggio[nome] = [dentro, t, p]
