class_name RegiaAttoUno
extends Node3D
## L'atto I: la bambola non sta ferma. Zone, eventi piccoli (1-19 del catalogo) e colpi degli ambienti che esistono già: interni,
## sala, piscina, camera delle onde, sala pompe, scala di servizio. Il Regista la mette nella sala appena si apre
## (Regista.REGIE); le scene degli altri reparti non si toccano: gli oggetti si cercano per nome e, se uno non c'è più, il suo
## evento non c'è e basta.
## Qui niente uccide e niente attacca: le cose sono state spostate mentre guardavi altrove.

var sala: Node3D
var interni: Node3D
var _nello_stanzino := 0.0
var _sigla_da := -1.0
var _paperelle: Array[Node3D] = []
var _paperella_t := 0.0


func _ready() -> void:
	sala = get_parent() as Node3D
	interni = sala.get_node_or_null(^"Interni") as Node3D
	_zone()
	if interni:
		_interni()
	_sala()
	_tecnici()
	_colpi()


# --- Le zone --------------------------------------------------------------------------------

func _zone() -> void:
	# (centro e misure nel mondo; la sala e la piscina al buio sono un'altra zona: vedi _al_buio)
	for z in [
			[&"risveglio", AABB(Vector3(1.4, -0.5, 38.2), Vector3(11.0, 3.2, 2.8))],
			[&"spogliatoi", AABB(Vector3(-9.9, -0.5, 38.2), Vector3(11.3, 3.2, 2.8))],
			[&"spogliatoi", AABB(Vector3(-6.8, -0.5, 25.6), Vector3(8.2, 3.4, 12.6))],
			[&"stanzino", AABB(Vector3(1.6, -0.5, 30.3), Vector3(3.8, 3.2, 4.5))],
			[&"lavapiedi", AABB(Vector3(-1.4, -0.7, 20.2), Vector3(3.0, 3.4, 9.0))],
			[&"sala", AABB(Vector3(-20.5, -1.5, -26.5), Vector3(41.0, 14.0, 46.6))],
			[&"piscina", AABB(Vector3(-7.2, -3.4, -10.0), Vector3(14.4, 2.9, 15.0))],
			[&"onde", AABB(Vector3(-2.6, -11.2, -1.2), Vector3(9.0, 7.6, 26.8))],
			[&"sala_pompe", AABB(Vector3(-4.2, -11.2, 25.7), Vector3(12.8, 8.0, 22.4))]]:
		var b: AABB = z[1]
		var zona := ZonaRegista.crea(z[0], b.get_center(), b.size)
		if z[0] == &"sala":
			zona.cartolina = true
		add_child(zona)
	GameState.luci_cambiate.connect(func(_f): _al_buio())
	_al_buio()


## Dopo il blackout la sala è un'altra: quella di chi ti cerca.
func _al_buio() -> void:
	var buio := GameState.luci == GameState.Luci.BLACKOUT
	for z in find_children("ZonaRegista_*", "ZonaRegista", false, false):
		var nome := (z as ZonaRegista).id
		if nome in [&"sala", &"sala_buio"] and buio != (nome == &"sala_buio"):
			var nuova := ZonaRegista.crea(&"sala_buio" if buio else &"sala", (z as Node3D).position, (((z as Node).get_child(0) as CollisionShape3D).shape as BoxShape3D).size)
			add_child(nuova)
			z.queue_free()


func _punto(id: StringName, dove: Vector3, vicino := 1.5, lontano := 16.0, sguardo := PuntoRegista.Sguardo.INDIFFERENTE, secondi := 1.0) -> PuntoRegista:
	var e: Dictionary = Regista.catalogo.get(id, {})
	var p := PuntoRegista.crea(id, StringName(e.get("famiglia", "suono")), int(e.get("forza", 2)))
	p.position = dove
	p.vicino = vicino
	p.lontano = lontano
	p.sguardo = sguardo
	p.sguardo_secondi = secondi
	add_child(p)
	return p


func _trova(dove: Node, nome: String) -> Node3D:
	return dove.find_child(nome, true, false) as Node3D if dove else null


func _g() -> Player:
	var g := GameState.player
	return g if g and is_instance_valid(g) else null


# --- Interni (1-7) ---------------------------------------------------------------------------

func _interni() -> void:
	const FV := PuntoRegista.Sguardo.FUORI_VISTA
	# 1. il gancio vuoto: un fischietto non c'è più, il cordino dondola ancora
	var fischietto := _trova(interni, "fischietto_2")
	if fischietto:
		var cordino := _cordino(fischietto.global_position)
		var p := _punto(&"stanzino_fischietto", fischietto.global_position, 1.0, 9.0, FV)
		p.condizione = func(): return _g().has_item(&"zaino_pompa")
		p.partito.connect(func():
			fischietto.visible = false
			cordino.visible = true
			_dondola(cordino, 0.5, 5.0))
		if Regista.visto(&"stanzino_fischietto"):
			fischietto.visible = false
			cordino.visible = true
	# 2. la radio
	var radio := _trova(interni, "radio")
	if radio:
		var p := _punto(&"stanzino_radio", radio.global_position + Vector3.UP * 0.15, 0.8, 6.0, FV, 0.6)
		p.condizione = func(): return _nello_stanzino > 25.0
		p.suono = &"radio_tre_note"
	# 3. qualcosa annusa la fessura della porta dove è scappato lo squalo
	var porta := _trova(interni, "porta_tagliafuoco")
	if porta:
		var p := _punto(&"spogliatoi_annusa", porta.global_position + Vector3(0.35, 0.12, 0.0), 0.5, 3.2)
		p.suono = &"squalo_annusa"
		p.suono_db = -6.0
	# 4. una doccia sola si riapre, calda, mentre esci
	var docce: Array = interni.get(&"_docce") if interni.get(&"_docce") is Array else []
	if docce.size() >= 4:
		var doccia := docce[3] as Node3D
		var p := _punto(&"spogliatoi_doccia", doccia.global_position + Vector3.DOWN * 1.0, 2.0, 9.0, FV, 1.2)
		p.condizione = func(): return bool(interni.get(&"_docce_fatte")) and not bool(interni.get(&"docce_aperte"))
		p.partito.connect(func():
			doccia.set(&"always_on", true)
			await get_tree().create_timer(6.0, false).timeout
			if is_instance_valid(doccia) and not bool(interni.get(&"docce_aperte")):
				doccia.set(&"always_on", false))
	# 5. l'armadietto che ha sbattuto è di nuovo chiuso
	var anta := _trova(interni, "armadietto_sbatte_anta")
	if anta:
		var chiusa := anta.transform
		var p := _punto(&"spogliatoi_armadietto", anta.global_position + Vector3(-0.2, 1.1, 0.0), 1.5, 12.0, FV, 8.0)
		p.condizione = func(): return bool(interni.get(&"_armadietto_fatto")) and not anta.transform.is_equal_approx(chiusa) and not Vista.vede(anta)
		p.partito.connect(func(): anta.transform = chiusa)
	# 6. la grata dell'aria si chiude da dentro, poi zampette che se ne vanno
	var grata := _trova(interni, "grata_aerazione")
	if grata:
		var p := _punto(&"spogliatoi_grata", grata.global_position + Vector3(0.15, -0.2, 0.0), 1.2, 4.5)
		p.partito.connect(func():
			Audio.suona(&"anta_chiude", grata)
			var t := create_tween()
			t.tween_property(grata, ^"rotation:z", 0.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_interval(0.9)
			t.tween_callback(func(): Audio.suona(&"zampette_condotto", grata.global_position + Vector3(-0.8, 0.0, 0.0), -3.0)))
		if Regista.visto(&"spogliatoi_grata"):
			grata.rotation.z = 0.0
	# 7. mentre sei nella vasca lava-piedi i neon muoiono dietro di te, dal più lontano; se ti volti si fermano. Da lì non si torna
	# indietro, e le luci rosse restano: la strada non si spegne mai
	var neon: Array[Node3D] = []
	for nome in ["neon_corridoio_2_neon", "neon_spogliatoi_1_neon"]:
		var n := _trova(interni, nome)
		if n and n.has_method(&"spegni"):
			neon.append(n)
	if neon.size() == 2:
		var p := _punto(&"lavapiedi_neon", neon[1].global_position, 6.0, 16.0, FV, 0.8)
		p.condizione = func(): return _g().global_position.z < 28.8 and _g().global_position.z > 25.2
		p.partito.connect(func():
			for n in neon:
				while is_instance_valid(n) and Vista.vede(n):
					if not is_inside_tree():
						return
					await get_tree().create_timer(0.2, false).timeout
				if is_instance_valid(n):
					n.call(&"spegni")
				if not is_inside_tree():
					return
				await get_tree().create_timer(2.4, false).timeout)


## Il cordino rimasto sul gancio: un nastrino sottile, pronto e nascosto.
func _cordino(gancio: Vector3) -> Node3D:
	var perno := Node3D.new()
	perno.name = "CordinoVuoto"
	add_child(perno)
	perno.global_position = gancio + Vector3(0.0, 0.035, 0.0)
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.047
	t.outer_radius = 0.050
	t.rings = 24
	t.ring_segments = 6
	m.mesh = t
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.07, 0.06)
	mat.roughness = 0.85
	m.material_override = mat
	# (un anello di corda appeso: stretto e lungo)
	m.basis = Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(0.42, 1.6, 1.0))
	m.position = Vector3(0.0, -0.078, 0.004)
	perno.add_child(m)
	perno.visible = false
	return perno


func _dondola(n: Node3D, quanto: float, secondi: float) -> void:
	create_tween().tween_method(func(k: float): if is_instance_valid(n): n.rotation.z = quanto * sin(k * secondi * TAU * 1.15) * pow(1.0 - k, 1.6), 0.0, 1.0, secondi)


# --- Sala e piscina (8-16) --------------------------------------------------------------------

func _luce_normale() -> bool:
	return GameState.luci == GameState.Luci.PRIMA_DEL_RISVEGLIO


func _sala() -> void:
	const FV := PuntoRegista.Sguardo.FUORI_VISTA
	# 8. un pallone rotola col rollio e si ferma a due passi da te
	for n in sala.find_children("ogg_pallone_spiaggia_*", "MeshInstance3D", true, false):
		var palla := n as Node3D
		if palla.global_position.y < -0.05 or palla.global_position.y > 0.1:
			continue
		var p := _punto(&"sala_pallone", palla.global_position + Vector3.UP * 0.2, 3.6, 8.5)
		p.condizione = func(): return _luce_normale() and _strada_del_pallone(palla) != Vector3.INF
		p.partito.connect(_rotola.bind(palla))
	# 9. l'orsacchiotto grande si è seduto sullo sdraio accanto a dove lavoravi
	var orso := _trova(sala, "ogg_orsacchiotto_grande_10")
	var sdraio := _trova(sala, "ogg_lettino_plastica_22")
	if orso and sdraio:
		var pa := PosaAlternativa.new()
		pa.name = "Seduto"
		var padre := (orso.get_parent() as Node3D).global_transform
		pa.pose = [padre.affine_inverse() * POSA_ORSO] as Array[Transform3D]
		orso.add_child(pa)
		var p := _punto(&"sala_orsacchiotto", sdraio.global_position + Vector3.UP * 0.8, 3.0, 22.0, FV, 10.0)
		p.posa = p.get_path_to(pa)
		p.condizione = func(): return _luce_normale() and _g().global_position.y < -0.3
	# 10. le paperelle della spiaggia sono sempre rivolte a te (fuori vista, 30 gradi per volta: _guarda_ti)
	for i in 2:
		var pap := _trova(sala, "ogg_paperella_gigante_%d" % i)
		if pap:
			_paperelle.append(pap)
	# 11. la sigla riparte da sola, più lenta, e muore prima della fine
	var tasto := sala.get_node_or_null(^"Vasca/PulsanteSigla") as Node3D
	if tasto:
		var p := _punto(&"sala_sigla", tasto.global_position + Vector3.UP * 0.3, 10.0, 34.0)
		p.condizione = func(): return _luce_normale() and _sigla_da >= 40.0 and _sigla_da < 420.0 and not Audio.sigla_in_corso()
		p.partito.connect(func():
			var s := Audio.suona(&"sigla_rovinata", null, -9.0, 0.80)
			await get_tree().create_timer(6.4, false).timeout
			Audio.spegni_voce(s, 1.1))
	# 12. il secchio gigante si inclina di otto gradi e versa un filo d'acqua dove eri un attimo fa
	var secchio := _trova(sala, "sala_secchio_gigante")
	if secchio:
		var filo := preload("res://addons/acqua/scenes/bocchetta.tscn").instantiate() as Node3D
		filo.name = "FiloDelSecchio"
		filo.set(&"exit_speed", 0.4)
		filo.set(&"drops_per_second", 160)
		filo.set(&"stream_width", 0.07)
		add_child(filo)
		filo.global_transform = Transform3D(Basis.from_euler(Vector3(-PI / 2, 0, 0)), secchio.global_position + Vector3(0.0, -0.35, 0.86))
		filo.set(&"always_on", false)
		var p := _punto(&"sala_secchio", Vector3(secchio.global_position.x, 0.8, secchio.global_position.z + 0.9), 2.0, 9.0)
		p.condizione = func(): return _luce_normale()
		p.partito.connect(func():
			Audio.suona(&"nave_scricchiolio", secchio, 2.0, 0.8)
			var t := create_tween()
			t.tween_property(secchio, ^"rotation:x", deg_to_rad(8.0), 1.7).set_trans(Tween.TRANS_SINE)
			t.tween_callback(func(): filo.set(&"always_on", true))
			t.tween_interval(3.4)
			t.tween_callback(func(): filo.set(&"always_on", false))
			t.tween_property(secchio, ^"rotation:x", 0.0, 2.2).set_trans(Tween.TRANS_SINE))
	# 14. un'onda batte sullo scafo: la sala pende di lato, tutto quello che è appeso la segue. La grande onda sulla cupola è una sola per
	# partita, quella del portone (atmosfera): prima del blackout il mare sulla cupola l'ha già mostrato la traversata
	var onda := _punto(&"sala_onda_cupola", Vector3(0.0, 2.0, 2.0), 0.0, 26.0)
	onda.condizione = func(): return _luce_normale() and Nave.attiva
	onda.partito.connect(func():
		Nave.spinta(3.2, 2.4)
		Audio.suona(&"nave_scricchiolio", Vector3(0.0, 9.0, -6.0), 1.0, 0.72))
	# 15. la vasca d'arrivo respira: due cerchi larghi, e basta
	var acqua := sala.get_node_or_null(^"Vasche/AcquaVascaArrivo") as Node3D
	var corpo := _acqua_di(acqua)
	if corpo:
		var p := _punto(&"sala_vasca_respira", acqua.global_position + Vector3.UP * 1.1, 1.8, 6.5, PuntoRegista.Sguardo.IN_VISTA, 0.8)
		p.condizione = func(): return _luce_normale()
		p.partito.connect(func():
			for k in 2:
				corpo.call(&"add_impulse", acqua.global_position, 1.3, 0.035)
				Audio.suona(&"bagnato_a_terra", acqua.global_position, -4.0, 0.6)
				if not is_inside_tree():
					return
				await get_tree().create_timer(3.6, false).timeout)
	# 16. il lampione della vasca esita: solo prima che lei si giri
	var sfarf := sala.get_node_or_null(^"Vasca/Sfarfallio")
	if sfarf and sfarf.has_method(&"turn_on"):
		var p := _punto(&"piscina_mano", Vector3(0.0, 2.4, 11.0), 6.0, 20.0)
		p.condizione = func(): return _luce_normale() and not Regista.visto(&"si_e_girata") and float(sfarf.get(&"_level") if sfarf.get(&"_level") != null else 1.0) > 0.5
		p.partito.connect(func():
			sfarf.call(&"turn_off")
			await get_tree().create_timer(0.35, false).timeout
			sfarf.call(&"turn_on"))


## L'orsacchiotto seduto sullo sdraio 22, girato verso la piscina (nel mondo; da scatti_regia.gd).
const POSA_ORSO := Transform3D(Basis(Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0)), Vector3(11.8, 0.36, 1.35))


static func _acqua_di(n: Node) -> Node:
	if n == null:
		return null
	if n.has_method(&"add_impulse"):
		return n
	for f in n.find_children("*", "", true, false):
		if f.has_method(&"add_impulse"):
			return f
	return null


## Dove si ferma il pallone: a due passi dal giocatore, in piano e senza niente in mezzo. INF: da qui non si può.
func _strada_del_pallone(palla: Node3D) -> Vector3:
	var g := _g()
	var da := palla.global_position
	var verso := (g.global_position - da) * Vector3(1, 0, 1)
	if absf(g.global_position.y - da.y) > 0.15 or verso.length() < 3.2:
		return Vector3.INF
	var a := g.global_position - verso.normalized() * 1.9
	a.y = da.y
	var spazio := get_world_3d().direct_space_state
	var fuori: Array[RID] = []
	for c in palla.find_children("*", "CollisionObject3D", true, false):
		fuori.append((c as CollisionObject3D).get_rid())
	for lato: float in [-0.22, 0.22]:
		var s: Vector3 = verso.normalized().cross(Vector3.UP) * lato + Vector3.UP * 0.22
		var q := PhysicsRayQueryParameters3D.create(da + s, a + s, Layers.WORLD | Layers.BARRIERS)
		q.exclude = fuori
		if not spazio.intersect_ray(q).is_empty():
			return Vector3.INF
	# (e il pavimento c'è, lungo tutta la strada)
	for k in 6:
		var x := da.lerp(a, k / 5.0)
		var q := PhysicsRayQueryParameters3D.create(x + Vector3.UP * 0.5, x + Vector3.DOWN * 0.12, Layers.WORLD)
		q.exclude = fuori
		if spazio.intersect_ray(q).is_empty():
			return Vector3.INF
	return a


func _rotola(palla: Node3D) -> void:
	var a := _strada_del_pallone(palla)
	if a == Vector3.INF:
		return
	# (rotola attorno al suo centro vero, e il centro resta alla sua altezza)
	var prima := palla.global_transform
	var ing := Vista.ingombro(palla)
	var c0 := ing.get_center()
	var raggio := maxf(ing.size.y * 0.5, 0.1)
	var strada := a - prima.origin
	strada.y = 0.0
	var asse := Vector3.UP.cross(strada.normalized()).normalized()
	Audio.suona(&"pallone_rotola", palla, 0.0)
	create_tween().tween_method(func(k: float):
		var gira := Basis(asse, k * strada.length() / raggio)
		palla.global_transform = Transform3D(gira, c0 + strada * k - gira * c0) * prima, 0.0, 1.0, 4.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# --- Sotto la sala (17-19) ----------------------------------------------------------------------

func _tecnici() -> void:
	var tec := sala.get_node_or_null(^"Tecnici")
	if tec == null:
		return
	# 17. una pala ferma da anni fa mezza corsa, e l'aria arriva in faccia
	var pala := _trova(tec, "PALA_2")
	if pala:
		var p := _punto(&"onde_pala", pala.global_position + Vector3(-0.6, 1.4, 0.0), 1.6, 6.0)
		p.partito.connect(func():
			Audio.suona(&"nave_gemito", pala, 5.0, 1.25)
			var x := pala.rotation.x
			var t := create_tween()
			t.tween_property(pala, ^"rotation:x", x - deg_to_rad(9.0), 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			t.tween_interval(0.5)
			t.tween_property(pala, ^"rotation:x", x, 3.2).set_trans(Tween.TRANS_SINE))
	# 18. qualcosa corre nel tubo sopra di te, ti sorpassa, si ferma sopra la porta
	var p18 := _punto(&"onde_corre_nel_tubo", Vector3(0.6, -6.2, 13.0), 0.5, 6.5)
	p18.partito.connect(func():
		var g := _g()
		var avanti := signf(-cos(g.yaw)) if absf(cos(g.yaw)) > 0.2 else 1.0
		var da := g.global_position.z - avanti * 7.0
		for k in 5:
			Audio.suona(&"zampette_condotto", Vector3(0.6, g.global_position.y + 3.0, da + avanti * k * 3.4), 2.0 - absf(k - 2) * 1.5)
			if not is_inside_tree():
				return
			await get_tree().create_timer(0.62, false).timeout)
	# 19. cerchi e bolle nella vasca nera, che smettono quando guardi
	var acqua := tec.find_child("AcquaVascaRaccolta", true, false) as Node3D
	if acqua == null:
		acqua = tec.get_node_or_null(^"Acqua/VascaRaccolta") as Node3D
	var corpo := _acqua_di(acqua)
	if corpo:
		var qui := Vector3(-0.9, -9.05, 37.9)
		var p := _punto(&"sala_pompe_bolle", qui, 2.0, 9.0, PuntoRegista.Sguardo.FUORI_VISTA, 0.4)
		p.condizione = _luce_normale
		p.partito.connect(func():
			var s := Audio.suona(&"fossa_ribolle_loop", qui, -10.0, 1.2)
			for k in 12:
				if Vista.guarda(qui, 22.0) or not is_instance_valid(corpo):
					break
				corpo.call(&"add_impulse", qui + Vector3(randf_range(-0.15, 0.15), 0.0, randf_range(-0.15, 0.15)), 0.16, 0.05)
				if not is_inside_tree():
					return
				await get_tree().create_timer(0.25, false).timeout
			Audio.dissolvi(s, 0.15))


# --- I colpi ------------------------------------------------------------------------------------

func _colpi() -> void:
	var sonno := ColpoSonno.new()
	sonno.name = "ColpoSonno"
	add_child(sonno)
	var ricordo := RicordoSala.new()
	ricordo.sala = sala
	add_child(ricordo)
	if interni:
		var orme := ColpoOrme.new()
		orme.name = "Colpo1Orme"
		orme.id = &"orme"
		add_child(orme)
	var girata := ColpoGirata.new()
	girata.name = "Colpo2Girata"
	girata.id = &"si_e_girata"
	girata.medusa = sala.get_node_or_null(^"Vasca/Medusa") as Node3D
	girata.piscina = sala.find_child("SvuotaPiscina", true, false) as PiscinaOnde
	add_child(girata)
	var mon := sala.find_child("Monitor", true, false) as MonitorCrt
	var ris := sala.get_node_or_null(^"Tecnici/Logica/SalaPompe/Risveglio")
	if mon and ris:
		var cam3 := ColpoCam3.new()
		cam3.name = "Colpo3Cam3"
		cam3.id = &"cam3"
		cam3.monitor = mon
		cam3.risveglio = ris
		cam3.guarda = Vector3(-1.35, -9.05, 42.93)
		add_child(cam3)
	var giallo := sala.get_node_or_null(^"Gioco/EnigmaAcquari/AcquarioGiallo") as Node3D
	if giallo:
		var lente := ColpoLente.new()
		lente.name = "Colpo9Lente"
		lente.id = &"occhio_lente"
		lente.acquario = giallo
		add_child(lente)
	var serranda := sala.get_node_or_null(^"Tecnici/Logica/SerrandaMagazzino") as PoweredDoor
	if serranda:
		var piedi := ColpoPiedi.new()
		piedi.name = "Colpo8Piedi"
		piedi.id = &"sei_piedi"
		piedi.serranda = serranda
		add_child(piedi)
	var c := (load("res://scripts/risalita/risalita_gioco.gd") as GDScript).get_script_constant_map()
	if c.has("PORTA_C3") and c.has("CENTRO_POZZE"):
		var passo := ColpoPasso.new()
		passo.name = "Colpo6Passo"
		passo.id = &"passo_in_piu"
		# le due rampe e il pianerottolo: dal piede davanti alla stanza delle pozze alla cima
		var pozze: Vector3 = c["CENTRO_POZZE"]
		var zs := pozze.z - 4.6
		passo.scala = AABB(Vector3(pozze.x - 2.8, pozze.y - 0.3, zs - 2.6), Vector3(13.6, 8.2, 3.2))
		passo.cima = Vector3(pozze.x + 11.0, 0.4, zs - 0.6)
		add_child(passo)


# --- A ogni passo ---------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var g := _g()
	if g == null or not Regista.attivo:
		return
	if Regista.zona and Regista.zona.id == &"stanzino":
		_nello_stanzino += delta
	if int(Audio.conteggio.get(&"sigla_rovinata", 0)) > 0 and _sigla_da < 0.0:
		_sigla_da = 0.0
	if _sigla_da >= 0.0:
		_sigla_da += delta
	_paperella_t += delta
	if _paperella_t > 1.5:
		_paperella_t = 0.0
		_guarda_ti(g)


## 10: non è un evento, è un'abitudine. Nessuno te lo dice, e forse non te ne accorgi mai.
func _guarda_ti(g: Player) -> void:
	if not bool((Regista.catalogo.get(&"sala_paperella", {}) as Dictionary).get("attivo", true)) or not _luce_normale():
		return
	for p in _paperelle:
		if not is_instance_valid(p) or p.global_position.distance_to(g.global_position) > 25.0 or Vista.vede(p):
			continue
		var d := g.global_position - p.global_position
		var voluto := atan2(d.x, d.z)
		var manca := wrapf(voluto - p.global_rotation.y, -PI, PI)
		if absf(manca) > deg_to_rad(12.0):
			p.global_rotation.y += clampf(manca, -deg_to_rad(30.0), deg_to_rad(30.0))
