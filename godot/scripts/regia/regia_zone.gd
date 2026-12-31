class_name RegiaZone
extends Node3D
## Gli eventi piccoli delle zone dopo la sala: fiume, infermeria, pozze, torre, condotte, tunnel, magazzino. Il Regista ne mette
## una in ogni zona appena entra nel livello ([constant Regista.ZONE]); le zone si costruiscono a pezzi, quindi qui si aspetta che gli
## oggetti ci siano. Un oggetto che manca, manca il suo evento. Coordinate della zona.
## La regola: si muove quello che c'era già, mentre non lo guardi; mai sulla strada; mai mentre comanda lei.

var zona: StringName
var casa: Node3D
var _prove := 0
var _fatti := {}
var _cavallo: Node3D


func _ready() -> void:
	casa = get_parent() as Node3D
	_costruisci()


func _costruisci() -> void:
	# (riprova ogni due secondi per mezzo minuto: le zone arrivano a pezzi; se intanto la zona è uscita dalla scena si smette)
	if not is_inside_tree():
		return
	# (mai a metà: un evento fatto di più cose, come le teste nel bagnetto del fiume, prendeva solo quelle già arrivate)
	if &"costruita" in casa and not bool(casa.get(&"costruita")):
		get_tree().create_timer(0.3, false).timeout.connect(_costruisci)
		return
	call(StringName("_" + String(zona)))
	_prove += 1
	if _prove < 15:
		get_tree().create_timer(2.0, false).timeout.connect(_costruisci)


func _nuovo(id: StringName) -> bool:
	return not _fatti.has(id)


func _n(percorso: String) -> Node3D:
	return casa.get_node_or_null(NodePath(percorso)) as Node3D


## [param dove] nello spazio della zona.
func _punto(id: StringName, dove: Vector3, vicino: float, lontano: float, fuori_vista := false, secondi := 1.0) -> PuntoRegista:
	_fatti[id] = true
	var e: Dictionary = Regista.catalogo.get(id, {})
	var p := PuntoRegista.crea(id, StringName(e.get("famiglia", "suono")), int(e.get("forza", 2)))
	p.position = dove
	p.vicino = vicino
	p.lontano = lontano
	p.sguardo = PuntoRegista.Sguardo.FUORI_VISTA if fuori_vista else PuntoRegista.Sguardo.INDIFFERENTE
	p.sguardo_secondi = secondi
	add_child(p)
	return p


func _punto_di(id: StringName) -> PuntoRegista:
	return get_node_or_null(NodePath("Punto_" + String(id))) as PuntoRegista


func _g() -> Player:
	var g := GameState.player
	return g if g and is_instance_valid(g) else null


func _area(id: StringName, scatola: AABB) -> void:
	if _fatti.has(id):
		return
	_fatti[id] = true
	add_child(ZonaRegista.crea(id, scatola.get_center(), scatola.size))


## Le facce (o i corpi) si girano verso di te, tutte insieme, solo se non se ne vede nessuna. [param al_piu] gradi.
func _girate(id: StringName, nodi: Array[Node3D], vicino: float, lontano: float, al_piu := 70.0) -> void:
	if nodi.size() < 3 or not _nuovo(id):
		return
	var c := Vector3.ZERO
	for n in nodi:
		c += n.global_position / nodi.size()
	var p := _punto(id, to_local(c), vicino, lontano, true, 1.5)
	# (sta in mezzo a chi c'è adesso, e i pupazzi dondolano: a ogni caricamento qualche centimetro più in là)
	p.set_meta(&"si_muove", true)
	p.condizione = func(): return nodi.all(func(n): return is_instance_valid(n) and not Vista.vede(n))
	p.partito.connect(func():
		var g := _g()
		for n in nodi:
			if not is_instance_valid(n):
				continue
			var d := g.global_position - n.global_position
			var manca := wrapf(atan2(d.x, d.z) - n.global_rotation.y, -PI, PI)
			n.global_rotation.y += clampf(manca, -deg_to_rad(al_piu), deg_to_rad(al_piu)))


# --- Rapide -----------------------------------------------------------------------------------

## Le ciabattine: sei paia in fila sulla riva dei fenicotteri, le punte verso l'acqua. Quando sei passato dal bivio non c'erano.
func _rapide() -> void:
	var z := casa as RapideGioco
	if z == null:
		return
	if _nuovo(&"rapide"):
		_area(&"rapide", AABB(Vector3(-2.0, -5.0, -12.0), Vector3(48.0, 16.0, 44.0)))
		# (ogni tappa della strada è un passo capito: chi va avanti non è perso)
		z.tappa.connect(func(nome: StringName): Regista.progresso(StringName("rapide_" + nome)))
	if _nuovo(&"rapide_pastello"):
		_pastello(z)
	if not _nuovo(&"rapide_ciabattine"):
		return
	# (la roccia arriva a pezzi: finché non c'è il terreno sotto la prima, si riprova)
	var paia: Array[Node3D] = []
	var spazio := get_world_3d().direct_space_state
	var prima := casa.to_global(CIABATTE)
	if spazio.intersect_ray(PhysicsRayQueryParameters3D.create(prima + Vector3.UP * 1.2, prima + Vector3.DOWN * 2.0, Layers.WORLD)).is_empty():
		return
	var dir := Vector3.BACK       # verso l'acqua
	var lato := dir.cross(Vector3.UP)
	for k in 12:
		var dove := casa.to_global(CIABATTE + lato * (0.30 * (k / 2) + 0.12 * (k % 2)))
		var u := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(dove + Vector3.UP * 1.2, dove + Vector3.DOWN * 2.0, Layers.WORLD))
		if u.is_empty() or (u.normal as Vector3).y < 0.9:
			continue
		var n := (load("res://assets/fiume_lento/ciabatta.glb") as PackedScene).instantiate() as Node3D
		n.visible = false
		add_child(n)
		var b := Vista.ingombro(n)
		n.scale *= 0.17 / maxf(b.size.x, maxf(b.size.z, 0.001))
		var su := u.normal as Vector3
		# (il modello è lungo in X, con la punta verso -X: un giro di tre quarti la porta verso l'acqua)
		n.global_basis = Basis.looking_at((dir - su * dir.dot(su)).normalized(), su).rotated(su, PI * 1.5 + sin(k * 2.7) * 0.08) * Basis.from_scale(n.scale)
		n.global_position = Vector3.ZERO
		b = Vista.ingombro(n)
		n.global_position = (u.position as Vector3) - Vector3(b.get_center().x, b.position.y + 0.002, b.get_center().z)
		paia.append(n)
	if paia.size() < 8:
		for n in paia:
			n.queue_free()
		return
	var p := _punto(&"rapide_ciabattine", CIABATTE + Vector3(-0.8, 0.1, 0.0), 4.5, 14.0, true, 1.0)
	p.condizione = func(): return z.progresso >= 4 and paia.all(func(n): return not Vista.vede_punto((n as Node3D).global_position))
	p.partito.connect(func():
		for n in paia:
			n.visible = true)


## Un pastello sulla pedana, da dove si guarda il tramonto. Quando ci sei passato non c'era.
func _pastello(z: RapideGioco) -> void:
	var dove := casa.to_global(PASTELLO)
	var u := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(dove + Vector3.UP, dove + Vector3.DOWN, Layers.WORLD))
	if u.is_empty() or (u.normal as Vector3).y < 0.97:
		return
	var n := (load("res://assets/storia_disegni/pastello.glb") as PackedScene).instantiate() as Node3D
	n.name = "PastelloPedana"
	n.visible = false
	add_child(n)
	var b := Vista.ingombro(n)
	n.scale *= 0.13 / maxf(b.size.x, maxf(b.size.y, maxf(b.size.z, 0.001)))
	n.global_rotation.y = 0.8
	b = Vista.ingombro(n)
	n.global_position += (u.position as Vector3) - Vector3(b.get_center().x, b.position.y, b.get_center().z)
	var p := _punto(&"rapide_pastello", PASTELLO + Vector3.UP * 0.1, 2.0, 9.0, true, 1.0)
	p.condizione = func(): return z.progresso >= 1 and not Vista.vede_punto(n.global_position)
	p.partito.connect(func(): n.visible = true)


## In coordinate R, sulla pedana di legno.
const PASTELLO := Vector3(8.6, 0.6, 2.4)
## In coordinate R: la riva piana a nord della pozza dei fenicotteri, oltre il bivio. La prima ciabatta; le altre verso -X.
const CIABATTE := Vector3(39.5, -0.86, 8.75)


# --- Fiume ------------------------------------------------------------------------------------

func _fiume() -> void:
	_area(&"fiume", AABB(Vector3(-40, -2, -32), Vector3(72, 12, 62)))
	var teste: Array[Node3D] = []
	var festa: Array[Node3D] = []
	for c in ["turchese", "bianco", "blu", "viola", "verde", "rosso"]:
		var t := _n("Bagnetto/Pupazzo_%s/Testa" % c)
		if t:
			teste.append(t)
		var f := _n("Festa/Pedana/Pupazzo_%s" % c)
		if f:
			festa.append(f)
	_girate(&"fiume_teste", teste, 3.5, 16.0)
	_girate(&"fiume_festa", festa, 3.5, 16.0, 180.0)
	# (altoparlante e pappagallo: nel fiume di oggi non ci sono, i loro due suoni aspettano un oggetto; spenti in eventi.json)
	if _nuovo(&"fiume_scatolone"):
		var p := _punto(&"fiume_scatolone", Vector3.ZERO, 0.0, 80.0)
		p.dietro = 7.0
		p.suono = &"tonfo_acqua_lontano"
		p.suono_db = 4.0


# --- Infermeria -------------------------------------------------------------------------------

func _infermeria() -> void:
	_area(&"infermeria", AABB(Vector3(-3.4, -0.5, -3.4), Vector3(6.8, 3.6, 6.8)))
	var seduti: Array[Node3D] = []
	for x in ["Posto1/Coniglio", "Posto2/Papera", "Posto3/Polpo", "Posto4/Elefante", "Posto6/Foca"]:
		var n := _n("SalaAttesa/" + x)
		if n:
			seduti.append(n)
	_girate(&"infermeria_attesa", seduti, 1.6, 7.0, 55.0)
	if _nuovo(&"infermeria_tenda") and _n("tenda_binario_B") and _n("orsetto_N"):
		_prepara_tenda(_n("tenda_binario_B"), _n("orsetto_N"))
	if _nuovo(&"infermeria_giostrina") and _n("Giostrina"):
		var g := _n("Giostrina")
		var p := _punto(&"infermeria_giostrina", g.position + Vector3.DOWN * 0.3, 0.8, 7.0)
		p.suono = &"carillon_quattro_note"
		p.partito.connect(func(): create_tween().tween_property(g, ^"rotation:y", g.rotation.y + 1.6, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT))
	if _nuovo(&"infermeria_cavallo") and _n("cavallo_dondolo_N"):
		_cavallo = _n("cavallo_dondolo_N")
		var p := _punto(&"infermeria_cavallo", _cavallo.position + Vector3.UP * 0.4, 1.4, 7.0, true, 1.0)
		p.partito.connect(_dondola)


## La finta: la tenda del lettino respira. La nave si abbassa, il telo si gonfia verso di te e torna, quattro volte, sempre più piano; poi
## è una tenda. Dietro non c'è nessuno: l'orsetto di prima, con un cerotto sulla fronte che prima non aveva.
func _prepara_tenda(tenda: Node3D, orso: Node3D) -> void:
	var cerotto := _cerotto_in_fronte(orso)
	var p := _punto(&"infermeria_tenda", Vista.ingombro(tenda).get_center() - casa.global_position, 1.3, 4.6)
	p.condizione = func():
		var g := _g()
		return casa.to_local(g.global_position).x < 1.9 and Vista.guarda(p.global_position, 28.0, 6.0)
	p.partito.connect(func(): _respira(tenda, orso, cerotto))
	if Regista.visto(&"infermeria_tenda") and cerotto:
		cerotto.visible = true


func _respira(tenda: Node3D, orso: Node3D, cerotto: Node3D) -> void:
	const FIATO := 2.7
	var com_era := tenda.transform
	# (l'asta della flebo sta contro il telo: si inclina con lui, spinta)
	var asta := _n("asta_flebo_N")
	var asta_era := asta.transform if asta else Transform3D.IDENTITY
	Audio.quadro(&"ascolto", 0.8)
	var t := 0.0
	while t < FIATO * 4.0 and is_instance_valid(tenda):
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var dt := get_process_delta_time()
		if int(t / FIATO) != int((t - dt) / FIATO) or t == 0.0:
			Audio.suona(&"altoparlante_respira", tenda.global_position + Vector3.DOWN * 1.3, -4.0 - 3.0 * int(t / FIATO), 0.72)
		t += dt
		# (solo verso la stanza: dall'altra parte c'è il lettino)
		var a := 0.085 * (0.5 - 0.5 * cos(t * TAU / FIATO)) * (1.0 - 0.2 * int(t / FIATO))
		tenda.transform = Transform3D(Basis(Vector3.BACK, -a) * com_era.basis, com_era.origin)
		if asta:
			asta.transform = Transform3D(Basis(Vector3.BACK, a) * asta_era.basis, asta_era.origin)
	if not is_instance_valid(tenda):
		return
	tenda.transform = com_era
	if asta:
		asta.transform = asta_era
	Audio.suona(&"tenda_asta", tenda, -12.0)
	for i in 100:
		if cerotto and is_instance_valid(orso) and not Vista.vede(orso, 2.0):
			cerotto.visible = true
			break
		await get_tree().create_timer(0.3, false).timeout
		if not is_inside_tree():
			return
	await get_tree().create_timer(6.0, false).timeout
	Audio.quadro(&"ascolto", 3.0, false)


## Un cerotto dei bambini appoggiato sulla fronte dell'orsetto, nascosto. Il punto si trova sulla mesh vera, da davanti.
func _cerotto_in_fronte(orso: Node3D) -> MeshInstance3D:
	var mi := orso.find_children("*", "MeshInstance3D", true, false)
	if mi.is_empty():
		return null
	var m := mi[0] as MeshInstance3D
	var b := Vista.ingombro(orso)
	var davanti := orso.global_basis.z.normalized()
	var da := Vector3(b.get_center().x, b.position.y + b.size.y * 0.875, b.get_center().z) + orso.global_basis.x.normalized() * 0.022 + davanti * 0.6
	var inv := m.global_transform.affine_inverse()
	var tri := m.mesh.generate_triangle_mesh()
	var u := tri.intersect_ray(inv * da, (inv.basis * -davanti).normalized()) if tri else {}
	if u.is_empty():
		return null
	var dove: Vector3 = m.global_transform * (u.position as Vector3)
	var q := QuadMesh.new()
	q.size = Vector2(0.066, 0.0263)
	var c := MeshInstance3D.new()
	c.name = "CerottoOrsetto"
	c.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/regia/cerotti.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.roughness = 0.62
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.uv1_scale = Vector3(512.0 / 1024.0, 204.0 / 1020.0, 1.0)
	mat.uv1_offset = Vector3(0.0, 3.0 * 204.0 / 1020.0, 0.0)      # (il cuore, sul foglio dei cerotti)
	c.material_override = mat
	# (la stanza è già passata da UnificaMateriali: il cerotto, che arriva dopo, si portava uno shader tutto suo da compilare a gioco avviato)
	UnificaMateriali.unifica(c)
	c.visible = false
	add_child(c)
	# (steso sulla fronte, che è inclinata all'indietro, sopra il pelo)
	var su := ((m.global_basis.inverse().transposed() * (u.normal as Vector3)).normalized() * 0.6 + davanti * 0.4).normalized()
	if su.dot(davanti) < 0.2:
		su = davanti
	c.global_transform = Transform3D(Basis.looking_at(-su, Vector3.UP).rotated(su, 0.35), dove + su * 0.0035)
	return c


## Il cavallo va avanti da solo finché non lo guardi. Allora è fermo.
func _dondola() -> void:
	var com_era := _cavallo.transform
	var t := 0.0
	while t < 25.0 and is_instance_valid(_cavallo):
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var dt := get_process_delta_time()
		t += dt
		if Vista.vede(_cavallo, 14.0):
			break
		var a := 0.11 * sin(t * TAU / 1.7) * minf(1.0, t)
		_cavallo.transform = com_era * Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO)
		if int(t / 0.85) != int((t - dt) / 0.85):
			Audio.suona(&"nave_scricchiolio", _cavallo, -9.0, 2.1)
	if is_instance_valid(_cavallo):
		_cavallo.transform = com_era


# --- Pozze --------------------------------------------------------------------------------------

func _pozze() -> void:
	_area(&"pozze", AABB(Vector3(-4.1, -1.5, -4.1), Vector3(8.2, 5.2, 8.2)))
	if not _nuovo(&"pozze_cerchi") or _n("EnigmaPozze/Pozza_2_2") == null:
		return
	var p := _punto(&"pozze_cerchi", Vector3(0, 0.3, 0), 0.0, 6.5)
	p.partito.connect(func():
		# dal centro in fuori, un anello alla volta: qualcosa ha toccato quella di mezzo
		for r in 3:
			if not is_inside_tree():
				return
			for i in 5:
				for j in 5:
					if maxi(absi(i - 2), absi(j - 2)) != r:
						continue
					var v := _n("EnigmaPozze/Pozza_%d_%d/Acqua" % [i, j])
					var a := RegiaAttoUno._acqua_di(v) if v else null
					if a:
						a.call(&"add_impulse", v.global_position + Vector3.UP * 0.7, 0.22, 0.05)
			await get_tree().create_timer(0.42, false).timeout)


# --- Torre --------------------------------------------------------------------------------------

## Un pallone cade nel vuoto, da sopra di te fino in fondo; il tonfo arriva dopo. Qualcuno, lassù, lo ha lasciato.
func _torre() -> void:
	var cp: Array = casa.get(&"checkpoint") if casa.get(&"checkpoint") is Array else []
	if cp.size() < 3 or not _nuovo(&"torre_pallone"):
		return
	var b := AABB((cp[0] as Node3D).position, Vector3.ZERO)
	for c in cp:
		b = b.expand((c as Node3D).position)
	_area(&"torre", b.grow(6.0))
	var palla := (load("res://assets/fiume_lento/pallone.glb") as PackedScene).instantiate() as Node3D
	palla.visible = false
	add_child(palla)
	var centro := b.get_center()
	var p := _punto(&"torre_pallone", centro, 0.0, 60.0)
	p.condizione = func(): return _g().is_on_floor() and _vuoto(centro) != Vector3.INF
	p.partito.connect(func():
		var q := _vuoto(centro)
		if q == Vector3.INF:
			return
		palla.visible = true
		var alto := q.y + 9.0
		var fondo := to_global(b.position).y - 2.0
		var giu := maxf(alto - fondo, 4.0)
		var t := create_tween()
		t.tween_method(func(s: float):
			palla.global_position = Vector3(q.x, alto - 4.9 * s * s * 0.72, q.z)
			palla.rotation = Vector3(s * 2.1, s * 1.3, 0.0), 0.0, sqrt(giu / 3.53), sqrt(giu / 3.53))
		t.tween_callback(func():
			palla.visible = false
			Audio.suona(&"tonfo_acqua_lontano", Vector3(q.x, fondo, q.z), 5.0)))


## Un punto libero nel vuoto davanti al giocatore (4-7 m), con niente sopra e niente sotto per 6 m.
func _vuoto(_centro: Vector3) -> Vector3:
	var g := _g()
	var avanti := Vector3(-sin(g.yaw), 0.0, -cos(g.yaw))
	var spazio := get_world_3d().direct_space_state
	for d in [5.0, 6.5, 4.0]:
		for giro in [0.0, 0.35, -0.35]:
			var q := g.global_position + avanti.rotated(Vector3.UP, giro) * float(d)
			var r := PhysicsRayQueryParameters3D.create(q + Vector3.UP * 9.0, q + Vector3.DOWN * 6.0, Layers.WORLD)
			var v := PhysicsRayQueryParameters3D.create(g.get_eye_position(), q + Vector3.UP, Layers.WORLD)
			v.exclude = [g.get_rid()]
			if spazio.intersect_ray(r).is_empty() and spazio.intersect_ray(v).is_empty():
				return q
	return Vector3.INF


# --- Tunnel: prima che cominci ---------------------------------------------------------------------

## Tre nocche sul vetro, di lato, da fuori. Solo nei momenti in cui lei non insegue.
func _tunnel() -> void:
	if not _nuovo(&"tunnel_bussa"):
		return
	var orologio := Timer.new()
	orologio.wait_time = 0.5
	orologio.autostart = true
	orologio.timeout.connect(_abisso)
	add_child(orologio)
	_bussa()
	var p := _punto(&"tunnel_bussa", Vector3.ZERO, 0.0, 9999.0)
	# (nell'abisso, s 393-440, e dal portello in poi il Regista tace)
	p.condizione = func(): return casa.get(&"_s_bersaglio") == null or float(casa.get(&"_s_bersaglio")) < 385.0
	p.partito.connect(func():
		var lato := 1.0 if Regista.caso(&"tunnel_bussa").randf() < 0.5 else -1.0
		for k in 3:
			var g := _g()
			if not is_inside_tree() or g == null or Regista.lei_comanda():
				return
			var destra := Vector3(cos(g.yaw), 0.0, -sin(g.yaw))
			Audio.suona(&"bussata_corta", g.global_position + destra * lato * 3.6 + Vector3.UP * 1.4, 2.0 - k * 2.0)
			await get_tree().create_timer(0.55, false).timeout)


## (ColpoBussa e StazioneTunnel non si nominano: si portavano dietro tutto il tunnel, 16.000 righe compilate prima di aprire la sala)
const COLPO_BUSSA := "res://scripts/regia/colpo_bussa.gd"


## Colpo 10, nella stazione: il tunnel si costruisce a pezzi, si aspetta che ci sia.
func _bussa() -> void:
	for i in 60:
		var st = casa.get(&"stazione")
		if st is Node3D and st.has_signal(&"chiusa_dentro"):
			var c: Node = (load(COLPO_BUSSA) as GDScript).new()
			c.name = "Colpo10Bussa"
			c.stazione = st
			add_child(c)
			return
		await get_tree().create_timer(1.0, false).timeout
		if not is_inside_tree():
			return


## Nell'abisso (s 393-440) la nave tace e resta il respiro.
const ABISSO := Vector2(393.0, 440.0)
var _nell_abisso := false


func _abisso() -> void:
	var s := float(casa.get(&"_s_bersaglio")) if casa.get(&"_s_bersaglio") != null else 0.0
	var ora := Regista.attivo and s > ABISSO.x and s < ABISSO.y and not GameState.is_dying
	if ora != _nell_abisso:
		_nell_abisso = ora
		Audio.quadro(&"vuoto", 2.0, ora)


func _exit_tree() -> void:
	if _nell_abisso:
		Audio.quadro(&"vuoto", 0.5, false)
