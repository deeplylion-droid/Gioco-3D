extends Node
## Collaudo 0.5.0 (unione d7bad508): lo squalo nel fiume lento, col gioco vero (F9 «Fiume lento», senza schermo). SQ:.
## Il giocatore sale sulla ciambella all'imbarco; paratie 1 e 3 a sinistra (la strada giusta, come scatti_storia_fiume).
## Politiche (secondo argomento): "subisce" (mai il getto: morso, morso, poi solo urti fino all'approdo), "getto" (getto
## sul muso a ogni attacco: respinto), "misto" (il primo attacco subito, poi getto).
## Ogni fotogramma di fisica: stato dello squalo, tratto, dietro; ogni 10 fotogrammi con lo squalo visibile (SQ: M): il
## pelo vero sotto di lui (le mesh acqua_nastro/acqua_lastra del fiume, raggio verticale sui triangoli), l'origine dello
## squalo e la scia rispetto al pelo, il fondo sotto (raggio sul mondo) contro il punto più basso del corpo, le sponde a
## destra e sinistra contro la metà larghezza del corpo. Lei: la sua luce o lei visibili mentre lo squalo c'è (DIFETTO).
## Il morso: dove si riparte, le paratie prima e dopo, le morti; dopo due morsi solo urti (giro della ciambella 3 s).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/collaudo/squalo_gioco.gd <politica>

const S := SqualoFiume.Stato
var politica := "subisce"
var fiume: FiumeLento
var sq: SqualoFiume
var p: Player
var difetti: Array[String] = []
var _celle := {}
const CELLA := 2.0
var _t0 := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _t() -> float:
	return (Time.get_ticks_msec() - _t0) / 1000.0


func _difetto(s: String) -> void:
	difetti.append(s)
	print("SQ: DIFETTO " + s)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _arriva() -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 900000:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path != "res://scenes/ui/caricamento.tscn" and GameState.player and is_instance_valid(GameState.player) \
				and GameState.player.is_inside_tree() and not GameState.is_restoring():
			return true
	return false


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	politica = a[1] if a.size() > 1 else "subisce"
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	GameState.reset_progress()
	print("SQ: F9 fiume: %s" % MenuProva.parti(get_tree(), "fiume"))
	await _arriva()
	await _fisica(30)
	var level := get_tree().current_scene
	var ris := level.get_node_or_null(^"Risalita")
	if ris and ris.has_method(&"carica_subito"):
		ris.call(&"carica_subito")
	for i in 6000:
		await get_tree().process_frame
		fiume = level.find_child("FiumeLento", true, false) as FiumeLento
		if fiume and fiume.squalo:
			break
	if fiume == null or fiume.squalo == null:
		_difetto("niente FiumeLento o squalo")
		_fine()
		return
	sq = fiume.squalo as SqualoFiume
	p = GameState.player
	if not p.has_item(&"zaino_pompa"):
		p.add_item(&"zaino_pompa", 1, "Zaino-pompa")
	p.water_pack.set_equipped(true, false)
	p.water_pack.set_tank_amount(1000.0)
	_t0 = Time.get_ticks_msec()
	print("SQ: arrivato, giocatore a %s, luci %s, checkpoint %s, corrente %s" % [p.global_position.snappedf(0.01), GameState.luci,
			GameState.snapshot.get("checkpoint", "-"), fiume.corrente_accesa()])
	_indice_acqua()
	var par1 := fiume.get_node_or_null(^"Paratia1") as ParatiaFiume
	var par3 := fiume.get_node_or_null(^"Paratia3") as ParatiaFiume
	if par1:
		par1.a_destra = false
	if par3:
		par3.a_destra = false
	var paratie := _paratie()
	print("SQ: paratie %s" % [paratie])
	var mk: Node3D = null
	for n in level.find_children("Imbarco", "Node3D", true, false):
		if n is Marker3D:
			mk = n
	p.teleport(mk.global_position if mk else fiume.ciambella(), 0.0, 0.0)
	await _fisica(3)
	fiume.sali(p)
	await _fisica(5)
	print("SQ: salito %s, tratto %s" % [fiume.a_bordo(), fiume.tratto.name if fiume.tratto else "-"])
	var morti0 := GameState.morti_totali
	fiume.morso_dallo_squalo.connect(func():
		var cp := fiume.ciambella()
		print("SQ: %.1f s RIPARTENZA dopo il morso %d (giro %d): tratto %s s %.2f, ciambella %s, a bordo %s, paratie %s (prima %s), morti %d -> %d, squalo %s, letale ora %s" % [
				_t(), fiume.morsi, fiume.morsi_giro, fiume.tratto.name, fiume.s, cp.snappedf(0.01), fiume.a_bordo(), _paratie(), paratie,
				morti0, GameState.morti_totali, S.find_key(sq.stato), sq.letale])
		if _paratie() != paratie:
			_difetto("le paratie cambiano col morso")
		if fiume.tratto != fiume.imbarco:
			_difetto("dopo il morso non si riparte dall'imbarco"))
	sq.urta.connect(func(): print("SQ: %.1f s URTO (morsi nel giro %d, letale %s)" % [_t(), fiume.morsi_giro, sq.letale]))
	sq.respinto.connect(func(): print("SQ: %.1f s RESPINTO" % _t()))
	sq.attacca.connect(func(): print("SQ: %.1f s ATTACCA (letale %s, dietro %.2f, tratto %s)" % [_t(), sq.letale, sq.dietro, fiume.tratto.name]))
	sq.compare.connect(func(): print("SQ: %.1f s COMPARE (tratto %s, s %.1f)" % [_t(), fiume.tratto.name, fiume.s]))
	sq.morde.connect(func(): print("SQ: %.1f s MORDE" % _t()))
	var ult_stato := -1
	var ult_tratto := ""
	var n := 0
	var attacchi := 0
	var urto_da := -1.0
	var giro_iniziale := 0.0
	var max_scia := 0.0
	var max_or := 0.0
	var min_fondo := INF
	var min_sponda := INF
	var t_inizio := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_inizio < 1500000:
		await get_tree().physics_frame
		n += 1
		if fiume.arrivato:
			print("SQ: %.1f s APPRODO, squalo %s" % [_t(), S.find_key(sq.stato)])
			break
		var tn := String(fiume.tratto.name) if fiume.tratto else "-"
		if tn != ult_tratto:
			ult_tratto = tn
			print("SQ: %.1f s tratto %s (sbagliato %s, imbarco %s), squalo %s, morsi giro %d" % [_t(), tn, fiume.tratto.ramo_sbagliato,
					fiume.tratto == fiume.imbarco, S.find_key(sq.stato), fiume.morsi_giro])
		if sq.stato != ult_stato:
			ult_stato = sq.stato
			print("SQ: %.1f s squalo %s, dietro %.2f, tratto %s s %.1f" % [_t(), S.find_key(sq.stato), sq.dietro, tn, fiume.s])
			if sq.stato == S.ATTACCO:
				attacchi += 1
			if sq.stato == S.URTO:
				urto_da = _t()
				giro_iniziale = p.yaw
		# niente squalo nel tratto d'imbarco
		if fiume.tratto == fiume.imbarco and sq.squalo.visible and not fiume.get(&"_nel_nero"):
			if n % 60 == 0:
				_difetto("squalo visibile nel tratto d'imbarco (%s)" % S.find_key(sq.stato))
		# lei e lui mai insieme
		if sq.squalo.visible:
			var l := AcquaDiLei._luce
			var lq := AcquaDiLei._lei
			if (l and is_instance_valid(l) and l.is_visible_in_tree() and l.light_energy > 0.01) or (lq and is_instance_valid(lq) and lq.is_visible_in_tree()):
				if n % 60 == 0:
					_difetto("lo squalo e lei insieme (luce %s, lei %s)" % [l.is_visible_in_tree() if l else false, lq.is_visible_in_tree() if lq else false])
		# la politica
		if sq.stato == S.ATTACCO and (politica == "getto" or (politica == "misto" and attacchi > 1)):
			var muso := sq.get(&"_muso") as Node3D
			if muso:
				p.look_at_point(muso.global_position)
				Input.action_press(&"spray")
		else:
			Input.action_release(&"spray")
		# le misure
		if sq.squalo.visible and sq.stato != S.MORSO and n % 10 == 0:
			var q := sq.squalo.global_position
			var h := _pelo(q)
			var scia := sq.get(&"_scia") as Node3D
			var corpo := _aabb(sq.squalo)
			var fondo := _raggio(q + Vector3.UP * 0.3, Vector3.DOWN, 6.0)
			var dx := sq.squalo.global_basis.x.normalized()
			dx.y = 0.0
			var sx := _raggio(Vector3(q.x, h - 0.1, q.z), -dx, 4.0)
			var ds := _raggio(Vector3(q.x, h - 0.1, q.z), dx, 4.0)
			var mezza := corpo.size.x * 0.5 if absf(dx.x) > absf(dx.z) else corpo.size.z * 0.5
			var r := "SQ: M %.1f s %s %s s %.1f dietro %.2f: origine-pelo %+.3f" % [_t(), S.find_key(sq.stato), tn, fiume.s, sq.dietro, q.y - h if h > -INF else NAN]
			if scia and scia.visible:
				r += ", scia-pelo %+.3f" % (scia.global_position.y - h)
				max_scia = maxf(max_scia, absf(scia.global_position.y - h))
			if sq.stato == S.SEGUE:
				max_or = maxf(max_or, absf(q.y - h))
			if fondo < INF:
				var y_fondo := q.y + 0.3 - fondo
				var margine := corpo.position.y - y_fondo
				r += ", fondo %.2f sotto l'origine, corpo giù fino a %.2f sotto (margine %+.2f)" % [q.y - y_fondo, q.y - corpo.position.y, margine]
				min_fondo = minf(min_fondo, margine)
			if sx < INF or ds < INF:
				var spon := minf(sx, ds)
				r += ", sponde %.2f / %.2f, mezzo corpo %.2f" % [sx, ds, mezza]
				min_sponda = minf(min_sponda, spon - mezza)
			if n % 60 == 0 or sq.stato == S.ATTACCO:
				print(r)
		# l'urto: la ciambella gira 3 s
		if urto_da >= 0.0 and _t() - urto_da >= 3.2:
			print("SQ: %.1f s dopo l'urto la ciambella ha girato %.0f gradi" % [_t(), rad_to_deg(wrapf(p.yaw - giro_iniziale, -PI, PI))])
			urto_da = -1.0
	Input.action_release(&"spray")
	print("SQ: riassunto: morsi %d (nel giro %d), attacchi %d, scia-pelo al più %.3f m, origine-pelo mentre segue al più %.3f m, margine sul fondo il più piccolo %.2f m, margine sulle sponde il più piccolo %.2f m, morti %d -> %d" % [
			fiume.morsi, fiume.morsi_giro, attacchi, max_scia, max_or, min_fondo, min_sponda, morti0, GameState.morti_totali])
	# dopo l'approdo: niente squalo
	await _fisica(60 * 5)
	print("SQ: 5 s dopo l'approdo: squalo %s, visibile %s" % [S.find_key(sq.stato), sq.squalo.visible])
	if sq.squalo.visible:
		_difetto("squalo visibile dopo l'approdo")
	_fine()


func _fine() -> void:
	print("SQ: difetti %d" % difetti.size())
	for d in difetti:
		print("SQ:   " + d)
	print("SQ: finito")
	Game.esci(0)


func _paratie() -> Array:
	var out := []
	for c in fiume.find_children("Paratia*", "ParatiaFiume", true, false):
		out.append("%s:%s" % [c.name, (c as ParatiaFiume).a_destra])
	out.sort()
	return out


func _aabb(n: Node3D) -> AABB:
	var a := AABB()
	var primo := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var b := m.global_transform * m.get_aabb()
		a = b if primo else a.merge(b)
		primo = false
	return a


func _raggio(da: Vector3, dir: Vector3, lungo: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(da, da + dir * lungo)
	q.collision_mask = Layers.WORLD
	var h := get_tree().root.get_world_3d().direct_space_state.intersect_ray(q)
	return da.distance_to(h.position) if not h.is_empty() else INF


# --- Il pelo vero: i triangoli delle mesh dell'acqua del fiume -------------------------------------------

func _indice_acqua() -> void:
	var tri := 0
	for mi in fiume.get_parent().find_children("acqua_*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var f := m.mesh.get_faces()
		var xf := m.global_transform
		for i in range(0, f.size(), 3):
			var t := PackedVector3Array([xf * f[i], xf * f[i + 1], xf * f[i + 2]])
			var lo := Vector2(minf(t[0].x, minf(t[1].x, t[2].x)), minf(t[0].z, minf(t[1].z, t[2].z)))
			var hi := Vector2(maxf(t[0].x, maxf(t[1].x, t[2].x)), maxf(t[0].z, maxf(t[1].z, t[2].z)))
			for cx in range(floori(lo.x / CELLA), floori(hi.x / CELLA) + 1):
				for cz in range(floori(lo.y / CELLA), floori(hi.y / CELLA) + 1):
					var k := Vector2i(cx, cz)
					if not _celle.has(k):
						_celle[k] = []
					(_celle[k] as Array).append(t)
			tri += 1
	print("SQ: triangoli dell'acqua %d" % tri)


func _pelo(q: Vector3) -> float:
	var k := Vector2i(floori(q.x / CELLA), floori(q.z / CELLA))
	var best := -INF
	for t in _celle.get(k, []):
		var hit = Geometry3D.ray_intersects_triangle(Vector3(q.x, q.y + 5.0, q.z), Vector3.DOWN, t[0], t[1], t[2])
		if hit != null and (best == -INF or absf((hit as Vector3).y - q.y) < absf(best - q.y)):
			best = (hit as Vector3).y
	return best
