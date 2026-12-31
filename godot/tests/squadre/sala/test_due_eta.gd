extends Node
## CI: {"nome": "La sala a due età: chi entra vede quella di sempre, il nuovo arriva senza farsi vedere", "limite_minuti": 9}
## SalaDiPrima. All'ingresso: tutte le lampade accese, i muri e la luna di sempre, e chi dorme non si disegna, non pensa e non ha corpi.
## Superata la vasca: piscina e area bimbi prendono le cose nuove, e niente compare mentre è inquadrato; i tubi e le rosse di troppo muoiono uno
## alla volta, mai inquadrati, finché restano quattro tubi e cinque rosse. Al blackout tutto il resto.
## I salvataggi fatti in sala (anche con la 0.8) ripartono nell'età giusta, già a posto.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/sala/test_due_eta.gd

const LEVEL := "res://scenes/sala_principale.tscn"
const SUPERFICI := "res://addons/superfici/"
## La strada di chi entra (piedi, sguardo): gira attorno alla vasca e costeggia la piscina guardando in alto e verso i bimbi, dove le cose
## nuove devono comparire; poi si volta.
const STRADA := [
	[Vector3(0.0, 0, 19.2), Vector3(0.0, 1.9, 10.0)], [Vector3(5.8, 0, 13.4), Vector3(1.0, 1.6, 6.0)], [Vector3(6.6, 0, 9.0), Vector3(-6.0, 5.0, -12.0)],
	[Vector3(8.0, 0, 4.4), Vector3(-6.0, 6.0, -14.0)], [Vector3(8.2, 0, -2.0), Vector3(-4.0, 6.0, -14.0)], [Vector3(8.2, 0, -8.6), Vector3(13.5, 5.0, -17.5)],
	[Vector3(3.0, 0, -12.6), Vector3(0.0, 1.0, 8.0)], [Vector3(-8.4, 0, -12.6), Vector3(6.0, 1.0, 12.0)], [Vector3(-12.5, 0, -4.5), Vector3(-19.0, 1.4, 6.0)],
	[Vector3(-9.0, 0, 2.0), Vector3(-18.0, 1.6, 12.0)], [Vector3(-8.6, 0, 9.0), Vector3(-2.0, 1.4, 19.0)],
]

var livello: Node3D
var p: Player
var _pacco: PackedScene
var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	_ok += 1 if c else 0
	_ko += 0 if c else 1
	print("  ok  " if c else "  FALLITO  ", msg)


func _passano(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _metti(dove: Vector3, mira: Vector3) -> void:
	var d := mira - (dove + Vector3.UP * p.stand_eye_height)
	p.teleport(dove, atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))


## La sala da sola (senza gli interni e la risalita), nuova o da un salvataggio.
func _apri(salvataggio := {}) -> void:
	if livello:
		livello.queue_free()
		await _passano(4)
	if salvataggio.is_empty():
		GameState.reset_progress()
	else:
		GameState.prepara_ripresa(salvataggio)
	livello = _pacco.instantiate()
	for via: NodePath in [^"Interni", ^"Risalita"]:
		var n := livello.get_node_or_null(via)
		if n:
			n.get_parent().remove_child(n)
			n.free()
	get_tree().root.add_child(livello)
	get_tree().current_scene = livello
	await _passano(30)
	p = GameState.player
	p.set_physics_process(false)


## Il salvataggio di chi sta in [param dove], come lo scrivono la 0.6.1 e la 0.8 (stesso formato).
func _salvato(checkpoint: String, ordine: int, dove: Vector3, luci: int) -> Dictionary:
	return {"version": GameState.SAVE_VERSION, "scene": LEVEL, "checkpoint": checkpoint, "order": ordine,
			"player": {"position": [dove.x, dove.y, dove.z], "yaw": 0.0, "inventory": {"zaino_pompa": 1}, "water": 12.0, "water_mix": {}},
			"objects": {"Gioco/SogliaSala": {"fatta": true}, "Vasca/VascaCentrale": {"fill": 0.88, "mix": {}}},
			"removed": [], "collectibles": {}, "luci": luci, "time": Time.get_unix_time_from_system()}


# --- Che cosa c'è adesso ----------------------------------------------------------------------

func _regola() -> SalaDiPrima:
	return livello.get_node_or_null(^"SalaDiPrima") as SalaDiPrima


## Tutto quello che dorme fino a [param tempo] (o fino a qualunque).
func _dormono(tempo := -1) -> Array[Node]:
	var out: Array[Node] = []
	for d in _regola()._dormono:
		if tempo < 0 or d.fino_a == tempo:
			for n: Node in d.nodi:
				out.append(n)
	return out


## I corpi di [param n] che la fisica ha davvero nello spazio.
func _corpi_vivi(n: Node) -> int:
	var c := n.find_children("*", "CollisionObject3D", true, false)
	if n is CollisionObject3D:
		c.append(n)
	return c.filter(func(o: CollisionObject3D) -> bool:
		return (PhysicsServer3D.area_get_space(o.get_rid()) if o is Area3D else PhysicsServer3D.body_get_space(o.get_rid())).is_valid()).size()


## Quante superfici dei muri portano i materiali nuovi, e quante sono in tutto.
func _muri() -> Vector2i:
	var r := Vector2i.ZERO
	for via in SalaDiPrima.MURI:
		for m: MeshInstance3D in livello.get_node(via).find_children("*", "MeshInstance3D", true, false):
			for i in (m.mesh.get_surface_count() if m.mesh else 0):
				var s := m.get_active_material(i) as ShaderMaterial
				r.y += 1
				if s and s.shader and s.shader.resource_path.begins_with(SUPERFICI):
					r.x += 1
	return r


func _regia_luci() -> LuciSalaRegia:
	return livello.find_child("RegiaDellaSala", true, false) as LuciSalaRegia


## Lo scivolo rosso fa ombra (x), e la fa alla luna (y).
func _ombra_del_rosso() -> Vector2i:
	var r := livello.find_child("sala_vena_rossa", true, false) as MeshInstance3D
	return Vector2i(int(r.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), int(r.layers & OmbreFerme.STRATO_LUNA != 0))


## Quante lampade hanno il vetro acceso: [tubi, rosse], dai triangoli della mesh.
func _vetri_accesi() -> Array[int]:
	var r: Array[int] = [0, 0]
	var m := livello.find_child("sala_lampade", true, false) as MeshInstance3D
	var regia := _regia_luci()
	for s in m.mesh.get_surface_count():
		var b := m.get_active_material(s) as BaseMaterial3D
		if b == null or not b.emission_enabled:
			continue
		var accesi: PackedInt32Array = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX]
		var primo := {}
		for i in range(0, accesi.size(), 3):
			primo[accesi[i]] = true
		for v: Array in regia._vetri:
			if v[1] == b:
				for nome: String in v[4]:
					var suoi: PackedInt32Array = v[4][nome]
					r[1 if v[3] else 0] += int(not suoi.is_empty() and primo.has(suoi[0]))
	return r


## Le lampade accese: [tubi, rosse, in tutto quelle appese].
func _lampade() -> Array[int]:
	var r: Array[int] = [0, 0, 0]
	for n: Light3D in livello.get_node(^"Sala/Luci").find_children("luce_*", "Light3D", true, false):
		var nome := String(n.name)
		r[2] += 1
		if n.is_visible_in_tree() and n.light_energy > 0.01:
			r[0] += int(nome.begins_with("luce_neon"))
			r[1] += int(nome.begins_with("luce_emergenza"))
	return r


func _nave() -> SalaNave:
	var n := livello.find_children("*", "SalaNave", true, false)
	return n[0] as SalaNave if not n.is_empty() else null


func _barche() -> MultiMeshInstance3D:
	return livello.find_child("Flotta", true, false) as MultiMeshInstance3D


func _luna() -> DirectionalLight3D:
	return livello.find_child("luce_luna", true, false) as DirectionalLight3D


func _nomi(a: Array[Node]) -> String:
	return ", ".join(a.map(func(n: Node) -> String: return String(n.name)))


# --- Le prove ----------------------------------------------------------------------------------

func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Engine.set_meta(&"precarica_torre_spento", true)
	_pacco = load(LEVEL)

	print("--- chi entra")
	await _apri()
	_metti(STRADA[0][0], STRADA[0][1])
	await _passano(30)
	check(SalaDiPrima.adesso() == SalaDiPrima.Tempo.PRIMA, "la sala è quella di sempre (%s)" % _regola().racconta())
	var piscina := _dormono(SalaDiPrima.Tempo.PISCINA)
	var buio := _dormono(SalaDiPrima.Tempo.BUIO)
	check(piscina.size() >= 7 and buio.size() >= 9, "dormono palme e scivoli fino alla piscina (%s), lumini e torta fino al buio (%s)" % [_nomi(piscina), _nomi(buio)])
	_controlla_sonno(piscina + buio)
	var l := _lampade()
	check(l[0] == 29 and l[1] == 20, "i 29 tubi e le 20 rosse sono accesi (%d e %d)" % [l[0], l[1]])
	check(_vetri_accesi() == [29, 20], "e i loro vetri (%s)" % str(_vetri_accesi()))
	check(LuciSalaRegia.muore_ogni == Vector2(2.0, 5.0) and LuciSalaRegia.muore_in == 1.8, "muore una lampada ogni 2-5 secondi, e ci mette 1,8")
	LuciSalaRegia.muore_ogni = Vector2(0.15, 0.3)      # (qui più in fretta: la passeggiata dura 40 secondi)
	LuciSalaRegia.muore_in = 0.4
	var m := _muri()
	check(m.x == 0 and m.y > 50, "i muri hanno i materiali di sempre (%d superfici nuove su %d)" % [m.x, m.y])
	check(_nave() != null and not _nave().visible and not _nave().can_process(), "non piove, e i teli non pendono")
	var fogli := _regola()._scambi.size()
	check(fogli > 40 and not _barche().visible, "%d cartacce della piscina e dei bimbi aspettano, e nessun foglio è una barca" % fogli)
	var luna := _luna()
	var luna_prima := luna.global_basis
	check(absf(luna.light_energy - 0.3) < 0.02, "la luna è quella di sempre, ferma (%.2f)" % luna.light_energy)

	print("--- camminando oltre la vasca")
	var comparse: Array[Node] = []
	var viste := []
	var vecchi := {}
	for n in piscina + buio:
		vecchi[n] = n is Node3D and (n as Node3D).visible
	var lunghe := {}      # (di uno scivolo contano i punti lungo il tubo, non la sua scatola: è mezza sala)
	for d in _regola()._dormono:
		for n: Node in d.nodi:
			if not d.punti.is_empty():
				lunghe[n] = Array(d.punti).map(func(q: Vector3) -> AABB: return AABB(q - Vector3.ONE * d.raggio, Vector3.ONE * d.raggio * 2.0))
	var luna_min := 9.0
	var vive := {}
	for n: Light3D in livello.get_node(^"Sala/Luci").find_children("luce_*", "Light3D", true, false):
		if String(n.name).begins_with("luce_neon") or String(n.name).begins_with("luce_emergenza"):
			vive[n] = true
	var morti: Array[int] = []      # (il fotogramma in cui ognuna comincia a morire)
	var morte_viste := []
	var passo := 0
	var energia := {}
	var muoiono := {}
	var guarda_le_lampade := func(adesso: int) -> void:
		for n: Light3D in vive.keys():
			var ora := n.light_energy if n.visible else 0.0
			if _regia_luci().morta(n):
				if not muoiono.has(n):
					muoiono[n] = true
					morti.append(adesso)
				# (né all'inizio né a metà: si abbassa solo finché non la guardi)
				if ora < float(energia.get(n, 0.0)) - 0.0001 and Vista.vede_scatola(AABB(n.global_position - Vector3.ONE * 0.3, Vector3.ONE * 0.6), null, 0.0, false):
					morte_viste.append(String(n.name))
				if not n.visible:
					vive.erase(n)
			energia[n] = ora
	for i in range(1, STRADA.size()):
		var da: Vector3 = STRADA[i - 1][0]
		var a: Vector3 = STRADA[i][0]
		var quanti := maxi(1, roundi(da.distance_to(a) / 2.2 * 60.0))
		for f in quanti:
			# (la camera è ancora dov'era nel fotogramma che li ha mostrati)
			for n: Node in vecchi:
				if n is Node3D and (n as Node3D).visible != vecchi[n]:
					vecchi[n] = (n as Node3D).visible
					comparse.append(n)
					var si_vede: bool = lunghe[n].any(func(q: AABB) -> bool: return Vista.vede_scatola(q, null, 0.0)) if lunghe.has(n) \
							else n is VisualInstance3D and Vista.vede(n as Node3D, 0.0)
					if si_vede:
						viste.append("%s da %s" % [n.name, p.global_position.snapped(Vector3.ONE * 0.1)])
			passo += 1
			guarda_le_lampade.call(passo)
			var q := (f + 1.0) / quanti
			_metti(da.lerp(a, q), (STRADA[i - 1][1] as Vector3).lerp(STRADA[i][1], smoothstep(0.0, 1.0, q)))
			await get_tree().process_frame
			luna_min = minf(luna_min, luna.light_energy)
		if i == 3:
			check(SalaDiPrima.adesso() == SalaDiPrima.Tempo.PRIMA and comparse.is_empty() and morti.is_empty(), "prima della vasca non cambia niente")
	check(SalaDiPrima.adesso() == SalaDiPrima.Tempo.PISCINA, "superata la vasca comincia la piscina")
	check(piscina.all(func(n: Node) -> bool: return not n is Node3D or (n as Node3D).visible),
			"palme e scivoli hanno preso posto (%s; %s)" % [_nomi(comparse), _regola().racconta().left(120)])
	check(viste.is_empty(), "niente è comparso mentre era inquadrato %s" % str(viste))
	check(piscina.all(func(n: Node) -> bool: return not n is CollisionObject3D or _corpi_vivi(n) > 0), "e adesso hanno i loro corpi")
	check(_ombra_del_rosso() == Vector2i(0, 0), "lo scivolo rosso non toglie la luna a chi aspira sul bordo %s" % _ombra_del_rosso())
	_controlla_sonno(buio)
	check(luna_min < 0.02 and luna.light_energy > 0.02 and not luna.global_basis.is_equal_approx(luna_prima),
			"una nuvola ha coperto la luna, ed è tornata da un'altra parte (minimo %.2f, adesso %.2f)" % [luna_min, luna.light_energy])
	check(_nave().visible and _nave().can_process() and _nave().zona.pioggia > 0.9, "piove dai buchi della cupola (%.2f)" % _nave().zona.pioggia)
	var barche := _barche().multimesh.visible_instance_count
	check(_regola()._scambi.is_empty() and barche > 5, "e i fogli della piscina sono barche (%d; ne mancano %d)" % [barche, _regola()._scambi.size()])
	# (e se ne restava qualcuna, un'occhiata attorno)
	for f in 960:
		if vive.size() <= 9 and f >= 240:
			break
		passo += 1
		guarda_le_lampade.call(passo)
		p.set_look(TAU * f / 240.0, 0.0)
		await get_tree().process_frame
	l = _lampade()
	m = _muri()
	check(m.x == 0, "i muri sono ancora quelli di sempre (%d superfici nuove)" % m.x)
	check(l[0] == 4 and l[1] == 5 and _vetri_accesi() == [4, 5], "restano quattro tubi e cinque rosse (%d e %d, vetri %s)" % [l[0], l[1], str(_vetri_accesi())])
	var insieme := range(1, morti.size()).filter(func(k: int) -> bool: return morti[k] - morti[k - 1] < 8).size()
	check(morti.size() == 40 and insieme == 0, "le altre 40 sono morte una alla volta (%d, %d insieme)" % [morti.size(), insieme])
	check(morte_viste.is_empty(), "nessuna mentre era inquadrata %s" % str(morte_viste))

	print("--- il blackout, da sotto")
	_metti(Vector3(1.0, -9.0, 32.0), Vector3(1.0, -8.0, 40.0))
	await _passano(20)
	GameState.imposta_luci(GameState.Luci.FLASH)
	await _passano(30)
	check(SalaDiPrima.adesso() == SalaDiPrima.Tempo.PISCINA, "nel lampo non cambia ancora niente")
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _passano(60)
	_controlla_buio(buio)

	print("--- ripartire")
	await _apri(_salvato("Gioco/CheckpointStatua", 10, Vector3(0, 0, 14.4), 0))
	check(SalaDiPrima.adesso() == SalaDiPrima.Tempo.PRIMA and _dormono(SalaDiPrima.Tempo.PISCINA).size() == piscina.size() and _muri().x == 0,
			"dalla statua: la sala di sempre (%s)" % _regola().racconta())
	await _apri(_salvato("Gioco/CheckpointSpiaggia", 20, Vector3(0, 0, -14.2), 0))
	check(SalaDiPrima.adesso() == SalaDiPrima.Tempo.PISCINA and _dormono(SalaDiPrima.Tempo.PISCINA).is_empty() and _dormono().size() >= buio.size(),
			"dalla spiaggia: la piscina nuova c'è già (%s)" % _regola().racconta())
	check(_barche().visible and _barche().multimesh.visible_instance_count == barche and _regola()._scambi.is_empty(), "coi fogli già barche (%d)" % _barche().multimesh.visible_instance_count)
	l = _lampade()
	check(l[0] == 4 and l[1] == 5 and _vetri_accesi() == [4, 5] and _muri().x == 0 and _nave().visible and _nave().zona.pioggia > 0.9,
			"con le lampade di troppo già spente (%d tubi e %d rosse), i muri di sempre, e piove già" % [l[0], l[1]])
	await _apri(_salvato("Piscina/CheckpointPozzaVuota", 40, Vector3(0, -2.0, -1.0), 0))
	check(SalaDiPrima.adesso() == SalaDiPrima.Tempo.PISCINA, "dal fondo della piscina: lo stesso")
	await _apri(_salvato("Tecnici/Logica/Checkpoint/CheckpointSalaPompe", 60, Vector3(0, -9.05, 31.76), 0))
	check(SalaDiPrima.adesso() == SalaDiPrima.Tempo.PISCINA, "dalla sala pompe, prima del blackout: lo stesso")
	await _apri(_salvato("Tecnici/Logica/Checkpoint/CheckpointSerranda", 169, Vector3(-15.0, 0, 19.3), 2))
	_controlla_buio([])
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(1 if _ko else 0)


## Chi dorme non si vede, non pensa e non ha corpi.
func _controlla_sonno(nodi: Array[Node]) -> void:
	var svegli := []
	for n in nodi:
		if n is Node3D and (n as Node3D).is_visible_in_tree():
			svegli.append("%s si vede" % n.name)
		if n.can_process():
			svegli.append("%s pensa" % n.name)
		if _corpi_vivi(n) > 0:
			svegli.append("%s ha un corpo" % n.name)
	check(svegli.is_empty(), "i %d nodi che dormono non pesano %s" % [nodi.size(), str(svegli)])


func _controlla_buio(prima: Array[Node]) -> void:
	check(SalaDiPrima.adesso() == SalaDiPrima.Tempo.BUIO and _dormono().is_empty(), "al buio non dorme più niente (%s)" % _regola().racconta())
	check(prima.all(func(n: Node) -> bool: return not n is Node3D or (n as Node3D).visible), "lumini e torta sono al loro posto")
	var m := _muri()
	check(m.x >= 50, "i muri sono quelli nuovi (%d superfici su %d; le altre sono vetri, insegne e oggetti)" % [m.x, m.y])
	var l := _lampade()
	check(l[0] == 0 and l[1] == 5 and _vetri_accesi() == [0, 5], "tubi e rosse di prima sono morti, tranne sulle uscite (%d e %d, vetri %s)" % [l[0], l[1], str(_vetri_accesi())])
	check(_ombra_del_rosso() == Vector2i(1, 1), "lo scivolo rosso fa ombra, anche alla luna %s" % _ombra_del_rosso())
	var basse := livello.find_children("RossaBassa*", "Light3D", true, false).filter(func(n: Light3D) -> bool: return n.is_visible_in_tree())
	check(basse.size() == 8, "otto rosse basse fanno le sagome (%d)" % basse.size())
	check(_nave().visible and _nave().vetri != null, "piove, e dietro gli oblò c'è il mare")
