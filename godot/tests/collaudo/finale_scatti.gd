extends Node
## Collaudo 0.5.0 (unione d7bad508): il finale del tunnel col renderer vero, nella camera stagna (SalaSottomarino da
## sola costruita a pezzi, come nel gioco, col giocatore vero; ambiente della sala). FS:. Il giocatore entra di spalle al
## portello e lo chiude: lo schianto di lei, lei si stacca, il silenzio, la girata, i sei bambini fermi, quello col cubo
## porge il foglio, la camera scende sul foglio, nero.
## Scatti dagli occhi: girata (a metà e coi sei in vista), fermo, metà gesto, posa finale, metà discesa, sul foglio,
## ultimo fotogramma. Nei momenti fermo, metà gesto, posa finale e sul foglio la scena si ferma (albero in pausa) e si
## scatta da vicino: le mani e il foglio di fronte, dai due lati, da sopra e da dietro, e il cubo coi suoi dintorni.
## Numeri: le ossa delle mani contro il piano del foglio (distanza e se stanno dentro il foglio), i piedi dei sei contro
## il pavimento (raggio in giù), lei visibile mentre un bambino è visibile, i tempi delle fasi.
## Uso: xvfb-run ... --rendering-driver vulkan --resolution 960x540 --fixed-fps 60 --script res://tests/run.gd --
##   res://tests/collaudo/finale_scatti.gd <cartella>

var cart := ""
var sala: SalaSottomarino
var pl: Player
var cam2: Camera3D
var lamp: OmniLight3D
var fasi := {}
var _t0 := 0.0
var _insieme := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


## Tempo di gioco (s): llvmpipe fa circa un fotogramma al secondo, quindi si conta il tempo del gioco (fixed-fps 60)
## e non quello vero; con l'albero in pausa (scatti da vicino) non avanza.
var _gt := 0.0


func _process(delta: float) -> void:
	if not get_tree().paused:
		_gt += delta


func _t() -> float:
	return _gt - _t0


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _scatta(nome: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(cart.path_join(nome + ".jpg"), 0.9)
	print("FS: %.2f s scatto %s (fase %s)" % [_t(), nome, sala.fase_finale])


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	cart = a[1] if a.size() > 1 else OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(cart)
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	var env := WorldEnvironment.new()
	env.environment = load("res://addons/grafica/sala/ambiente_sala.tres") as Environment
	env.camera_attributes = load("res://addons/grafica/sala/attributi_camera_sala.tres")
	add_child(env)
	sala = SalaSottomarino.new()
	sala.name = "SalaSottomarino"
	add_child(sala)
	await sala.costruisci_a_pezzi()
	pl = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(pl)
	GameState.player = pl
	await _frames(2)
	pl.water_pack.set_equipped(true, false)
	pl.camera.make_current()
	Grafica.imposta("fov", 75.0)
	cam2 = Camera3D.new()
	cam2.fov = 50.0
	cam2.near = 0.01
	cam2.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(cam2)
	lamp = OmniLight3D.new()
	lamp.omni_range = 1.5
	lamp.light_energy = 0.5
	cam2.add_child(lamp)
	var L := sala.lunghezza()
	var d := sala.direzione(L)
	var sg := sala.piano + SalaSottomarino.SOGLIA
	var dentro := sala.punto(L) + d * 1.2
	dentro.y = sg + 0.05
	pl.teleport(dentro, atan2(d.x, d.z))
	await _frames(30)
	sala.fase_finale_cambiata.connect(func(f: String):
		fasi[f] = _t()
		print("FS: %.2f s fase %s" % [_t(), f]))
	var b0: Node = null
	_t0 = _gt
	sala.chiudi_portello()
	var girata_meta := false
	var sei := false
	var gesto_meta := false
	var posa := false
	var discesa := false
	var sul := false
	var ultimo := false
	var porge_t := -1.0
	var ultima: Image = null
	while _t() < 60.0:
		await get_tree().process_frame
		var f := sala.fase_finale
		if b0 == null and not sala._bambini_finale.is_empty():
			b0 = sala._bambini_finale[0]
			# (il primo dei sei può essere il contenitore: il Bambino vero è dentro)
			if not b0.has_signal(&"porge_il_foglio"):
				var interni := b0.find_children("*", "Bambino", true, false)
				if not interni.is_empty():
					b0 = interni[0]
			print("FS: bambino col foglio %s (%s), segnale porge_il_foglio %s" % [b0.name, b0.get_class(), b0.has_signal(&"porge_il_foglio")])
			if b0.has_signal(&"porge_il_foglio"):
				b0.connect(&"porge_il_foglio", func(): porge_t = _t())
		# lei e i bambini mai insieme
		var lei_vis := sala.lei_tunnel != null and is_instance_valid(sala.lei_tunnel) and (sala.lei_tunnel as Node3D).is_visible_in_tree() \
				and sala.lei_tunnel.stato != LeiTunnel.Stato.VIA
		var bimbo_vis := sala._bambini_finale.any(func(b): return (b as Node3D).is_visible_in_tree())
		if lei_vis and bimbo_vis:
			_insieme += 1
		if f == "girata" and not girata_meta and _t() - float(fasi["girata"]) >= sala.finale_girata * 0.5:
			girata_meta = true
			await _scatta("1_girata_meta")
		if f == "girata" and not sei:
			var cam := get_viewport().get_camera_3d()
			if sala._bambini_finale.all(func(b): return (b as Node3D).is_visible_in_tree() and cam.is_position_in_frustum((b as Node3D).global_position + Vector3.UP * 0.9)):
				sei = true
				await _scatta("2_girata_sei_in_vista")
		if f == "fermi" and not fasi.has("fermo_fatto") and _t() - float(fasi["fermi"]) >= 1.0:
			fasi["fermo_fatto"] = true
			await _scatta("3_fermo")
			await _vicino("fermo")
		if porge_t > 0 and not gesto_meta and _t() - porge_t >= 0.6:
			gesto_meta = true
			await _scatta("4_meta_gesto")
			await _vicino("meta_gesto")
		if f == "porge" and not posa and b0 and SalaSottomarino.gesto_finito(b0) and porge_t > 0:
			posa = true
			await _frames(20)
			await _scatta("5_posa_finale")
			await _vicino("posa_finale")
		if f == "foglio" and not discesa and _t() - float(fasi["foglio"]) >= sala.finale_abbassa * 0.5:
			discesa = true
			await _scatta("6_meta_discesa")
		if f == "foglio" and not sul and _t() - float(fasi["foglio"]) >= sala.finale_abbassa + 0.5:
			sul = true
			await _scatta("7_sul_foglio")
			await _vicino("sul_foglio")
		# (in porge senza il segnale: il gesto comincia con la fase)
		if f == "porge" and porge_t < 0:
			porge_t = float(fasi["porge"])
		# l'ultimo fotogramma prima del nero: si tiene l'immagine di ogni fotogramma sul foglio e si salva al nero
		if f == "foglio" and sul:
			await RenderingServer.frame_post_draw
			ultima = get_viewport().get_texture().get_image()
		if f == "nero":
			if ultima and not ultimo:
				ultimo = true
				ultima.save_jpg(cart.path_join("8_ultimo_fotogramma.jpg"), 0.9)
				print("FS: scatto 8_ultimo_fotogramma (l'ultimo prima del nero)")
			break
	var seq := []
	for k in ["schianto", "stacca", "silenzio", "girata", "fermi", "porge", "foglio", "nero"]:
		seq.append("%s %.2f" % [k, float(fasi.get(k, -1.0))])
	print("FS: fasi (s dal portello chiuso): %s; il gesto comincia a %.2f s; fotogrammi con lei e un bambino visibili insieme %d" % [seq, porge_t, _insieme])
	if _insieme > 0:
		print("FS: DIFETTO lei e i bambini insieme per %d fotogrammi" % _insieme)
	print("FS: finito")
	get_tree().quit()


## Le ossa che hanno nel nome una delle [param parole].
static func _ossa(sk: Skeleton3D, parole: Array) -> Array:
	var out := []
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i).to_lower()
		for w in parole:
			if n.contains(w):
				out.append(i)
				break
	return out


func _vicino(quando: String) -> void:
	get_tree().paused = true
	var b0 := sala._bambini_finale[0] as Node3D
	var f := sala.get(&"_foglio") as Node3D
	var sk := b0.find_child("*", true, false) as Skeleton3D
	for s in b0.find_children("*", "Skeleton3D", true, false):
		sk = s
	# il foglio: il piano e il rettangolo (A4) nel mondo
	if f and sk:
		var n := f.global_basis.z.normalized()
		var righe: Array[String] = []
		for i in _ossa(sk, ["hand", "mano", "finger", "dito", "thumb", "index", "palm"]):
			var q := sk.global_transform * sk.get_bone_global_pose(i).origin
			var l := f.global_transform.affine_inverse() * q
			var dentro := absf(l.x) <= SalaSottomarino.FOGLIO.x * 0.5 and absf(l.y) <= SalaSottomarino.FOGLIO.y * 0.5
			righe.append("%s %+.1f cm%s" % [sk.get_bone_name(i), (q - f.global_position).dot(n) * 100.0, " (sul foglio)" if dentro else ""])
		print("FS: %s: foglio in %s, normale %s; ossa delle mani dal piano del foglio: %s" % [quando, f.global_position.snappedf(0.001), n.snappedf(0.01), righe])
	# i piedi dei sei sul pavimento
	var piedi: Array[String] = []
	var sp := get_viewport().world_3d.direct_space_state
	for b in sala._bambini_finale:
		var bs: Skeleton3D = null
		for s in (b as Node3D).find_children("*", "Skeleton3D", true, false):
			bs = s
		if bs == null:
			continue
		var minimo := INF
		for i in _ossa(bs, ["foot", "piede", "toe", "ankle", "caviglia"]):
			var q := bs.global_transform * bs.get_bone_global_pose(i).origin
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.5, q + Vector3.DOWN * 1.0, Layers.WORLD))
			if not h.is_empty():
				minimo = minf(minimo, q.y - h.position.y)
		var box := AABB()
		var primo := true
		for mi in (b as Node3D).find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh and m.is_visible_in_tree():
				var bb := m.global_transform * m.get_aabb()
				box = bb if primo else box.merge(bb)
				primo = false
		var h2 := sp.intersect_ray(PhysicsRayQueryParameters3D.create(b.global_position + Vector3.UP * 0.5, b.global_position + Vector3.DOWN * 1.0, Layers.WORLD))
		piedi.append("%s: ossa dei piedi %.1f cm sopra il pavimento, origine %.1f cm, mesh giù fino a %.1f cm" % [b.name, minimo * 100.0 if minimo < INF else NAN,
				(b.global_position.y - h2.position.y) * 100.0 if not h2.is_empty() else NAN, (box.position.y - h2.position.y) * 100.0 if not h2.is_empty() else NAN])
	print("FS: %s: piedi: %s" % [quando, piedi])
	# gli scatti da vicino
	if f:
		var c := f.global_position
		var n := f.global_basis.z.normalized()
		var x := f.global_basis.x.normalized()
		for v in [["fronte", n * 0.45], ["lato_a", x * 0.4 + n * 0.12], ["lato_b", -x * 0.4 + n * 0.12], ["sopra", Vector3.UP * 0.4 + n * 0.15], ["dietro", -n * 0.4 + Vector3.UP * 0.1]]:
			cam2.global_position = c + v[1]
			cam2.look_at(c, Vector3.UP if absf((c - cam2.global_position).normalized().y) < 0.97 else Vector3.FORWARD)
			cam2.make_current()
			await _scatta("v_%s_%s" % [quando, v[0]])
	# il cubo: la testa del bambino col cubo, da sopra e di lato (non deve entrare in spalle, braccia, foglio)
	var testa := b0.global_position + Vector3.UP * 0.95
	for v in [["cubo_lato_a", b0.global_basis.x * 0.7 + Vector3.UP * 0.1], ["cubo_lato_b", -b0.global_basis.x * 0.7 + Vector3.UP * 0.1], ["cubo_sopra", Vector3.UP * 0.7 + b0.global_basis.z * 0.3]]:
		cam2.global_position = testa + v[1]
		cam2.look_at(testa + Vector3.DOWN * 0.15, Vector3.UP if absf((testa - cam2.global_position).normalized().y) < 0.97 else Vector3.FORWARD)
		cam2.make_current()
		await _scatta("v_%s_%s" % [quando, v[0]])
	var cam_f := sala.get(&"_cam_finale") as Camera3D
	if cam_f and is_instance_valid(cam_f):
		cam_f.make_current()
	else:
		pl.camera.make_current()
	get_tree().paused = false
