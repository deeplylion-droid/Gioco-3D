extends Node
## Test automatico dell'inizio del capitolo 1 (scenes/interni/interni.tscn), simulando gli input:
## la scena si carica con le collisioni, il giocatore parte dal marker del risveglio, lo zaino
## si raccoglie dalla rastrelliera, la vasca lava-piedi riempie il serbatoio, il getto sblocca il
## tornello e la turbina alza la saracinesca.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_interni.gd

const LEVEL := "res://scenes/interni/interni.tscn"

var level: Node
var p: Player
var _passed := 0
var _failed := 0


## Il salto più grande della velocità di una mano rispetto al petto in un fotogramma, nella scena dello squalo (m/s):
## quello della 0.3.16 (2,65, nella corsa).
## (31 dicembre: con lo squalo nuovo ogni appoggio picchia davvero, a quattro zampe e di corsa sul bagnato; un tremito, avanti e indietro in due
## fotogrammi, passa comunque questi limiti)
const SALTO_MANI := 4.2
## (0.3.23) Di quanto può spostarsi al più la camera della scena dello squalo in un fotogramma, a 60 e a 30 fps (3 m/s:
## tirarsi su a sedere arriva a 1,5 m/s; il salto del collaudo di grafica-2 su 86ab11f9 era di 0,52 m).
const SALTO_CAMERA_60 := 0.05
const SALTO_CAMERA_30 := 0.10
## Lo stesso per i gomiti: quello della 0.3.16 (3,01, nella corsa).
const SALTO_GOMITI := 5.4

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().change_scene_to_file(LEVEL)
	for i in 300:
		await get_tree().process_frame
		if GameState.player and is_instance_valid(GameState.player):
			break
	await _frames(5)
	level = get_tree().current_scene
	p = GameState.player

	print("La scena e il risveglio")
	check(level != null and level.scene_file_path == LEVEL, "la scena degli interni è caricata")
	check(p != null, "il giocatore è stato creato")
	var start: Marker3D = level.get_node("Gioco/Risveglio")
	check(p.global_position.distance_to(start.global_position) < 0.3, "il giocatore parte dal marker del risveglio")
	check(absf(wrapf(p.yaw + PI / 2.0, -PI, PI)) < 0.2, "e guarda verso est, verso la porta tagliafuoco (inizio con il mostro-squalo)")
	var space := p.get_world_3d().direct_space_state
	var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(15, 1, -1.3), Vector3(15, -1, -1.3)))
	check(not floor_hit.is_empty() and absf(floor_hit.position.y) < 0.05, "il pavimento del corridoio ha la collisione")
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(15, 1, -1.3), Vector3(15, 1, 2.0)))
	check(not wall.is_empty() and absf(wall.position.z) < 0.05, "il muro sud del corridoio ha la collisione")
	var passage := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(6.8, 1, -1.3), Vector3(6.8, 1, -5.0)))
	check(passage.is_empty(), "il passaggio verso gli spogliatoi è libero")
	check(level.find_children("*_neon", "", true, false).size() >= 3, "i neon che sfarfallano sono nodi Neon")
	var rosse := level.find_children("luce_emergenza_*", "", true, false).filter(func(n): return n is LuceEmergenza)
	check(rosse.size() >= 10, "le luci rosse sono LuceEmergenza (%d)" % rosse.size())

	print("Si cammina")
	await _scena_squalo(start)
	p.teleport(start.global_position, PI / 2.0, 0.0)
	await _frames(3)
	Input.action_press(&"move_forward")
	await _frames(40)
	Input.action_release(&"move_forward")
	check(p.global_position.x < start.global_position.x - 0.5, "il giocatore cammina lungo il corridoio")

	await _ombre_nel_corridoio()

	print("Lo zaino sulla rastrelliera dello stanzino")
	check(not p.water_pack.equipped, "si parte senza zaino")
	var pack_node: Node3D = level.get_node("Zaino")
	p.teleport(Vector3(13.6, 0, -8.43), PI / 2.0 * -1.0, 0.0)
	p.look_at_point(pack_node.global_position + Vector3(0, 0.35, 0))
	await _frames(3)
	check(p.interactor.current is PackPickup, "il raggio trova lo zaino")
	await _hold(&"interact", 2)
	await _frames(3)
	check(p.water_pack.equipped and p.has_item(&"zaino_pompa"), "preso lo zaino: la pistola è in mano")
	check(not is_instance_valid(level.get_node_or_null("Zaino")), "lo zaino sparisce dalla rastrelliera")

	print("La vasca lava-piedi riempie il serbatoio")
	var tank: WaterTank = level.get_node("Acqua/VascaLavapiedi")
	p.water_pack.set_tank_amount(0.0)
	p.teleport(Vector3(9.7, 0, -11.6), 0.0, 0.0)
	await _frames(5)
	p.look_at_point(Vector3(9.7, -0.1, -13.2))
	await _frames(3)
	var before := tank.get_liters()
	await _hold(&"suck", 90)
	var gained := p.water_pack.tank_amount
	check(gained > 6.0, "il serbatoio si riempie dalla vasca (%.1f l)" % gained)
	check(tank.get_liters() < before - 5.0, "il livello della vasca lava-piedi scende")
	# Riscontro sulla v0.3.1: la vaschetta si riempie di nuovo quando smetti di aspirare.
	var ricarica := tank.get_node_or_null(^"Ricarica") as RicaricaVasca
	check(ricarica != null and absf(ricarica.get_livello() * tank.capacity_liters - before) < 0.05,
		"la vasca lava-piedi si riempie di nuovo fino al livello di partenza (%.1f l)" % before)
	var svuotata := tank.get_liters()
	await _frames(60)
	check(tank.get_liters() <= svuotata + 0.01, "appena smetti di aspirare l'acqua non risale subito")
	await _frames(240)
	var risale := tank.get_liters()
	check(risale > svuotata + 1.0, "poi risale piano (da %.1f a %.1f l in 4 s)" % [svuotata, risale])
	await _frames(60 * 26)
	check(absf(tank.get_liters() - before) < 0.05, "e torna com'era (%.1f l)" % tank.get_liters())

	print("Il pulsante del tornello dietro il vetro rotto")
	var button: WaterButton = level.get_node("Meccanismi/PulsanteTornello")
	var blocker: StaticBody3D = level.get_node("Meccanismi/BloccoTornello")
	var block := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(9.5, 1, -15.5), Vector3(9.5, 1, -17.5)))
	check(not block.is_empty(), "il tornello chiuso blocca il passaggio")
	p.water_pack.set_tank_amount(20.0)
	p.teleport(Vector3(10.2, 0, -16.0), 0.0, 0.0)
	await _frames(5)
	p.look_at_point(button.global_position + Vector3(0, 0.15, 0))
	await _frames(3)
	await _hold(&"spray", 90)
	if not button.powered:
		print("  (il getto colpisce: ", p.water_pack.hit_collider, " in ", p.water_pack.hit_point, ")")
	check(button.powered, "il getto passa dal vetro rotto e preme il pulsante")
	check(blocker.process_mode == Node.PROCESS_MODE_DISABLED, "il tornello si sblocca")
	await _frames(3)
	block = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(9.5, 1, -15.5), Vector3(9.5, 1, -17.5)))
	check(block.is_empty(), "si passa dal tornello")

	print("La turbina alza la saracinesca")
	var turbine: Turbine = level.get_node("Meccanismi/TurbinaSaracinesca")
	var door: Saracinesca = level.get_node("Meccanismi/Saracinesca")
	check(not door.is_open, "la saracinesca è chiusa")
	p.teleport(Vector3(10.3, 0, -17.6), 0.0, 0.0)
	await _frames(5)
	for round in 8:
		if door.is_open:
			break
		p.water_pack.set_tank_amount(20.0)
		p.look_at_point(turbine.global_position + Vector3(0, 0.15, 0))
		await _hold(&"spray", 150)
		for i in 60:
			if door.is_open:
				break
			await get_tree().physics_frame
	for i in 900:
		if door.is_open:
			break
		await get_tree().physics_frame
	check(door.is_open, "la saracinesca è su (turbina %.2f)" % turbine.energy)
	var exit_ray := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(9.7, 1, -19.5), Vector3(9.7, 1, -21.5)))
	check(exit_ray.is_empty(), "l'uscita verso la sala principale è libera")

	print("La Polaroid sullo sportello dell'armadietto rosso")
	var pol: Node3D = level.get_node("Polaroid/Polaroid02")
	var g := pol.global_transform
	# lo sportello chiuso di armadietti_ovest_09_rosso: la lamiera è a x 3,454, le punte delle alette delle feritoie
	# (da y 1,55 a 1,76, da z -7,15 a -7,01) a 3,473
	check(absf(g.origin.x - 0.0008 - 3.473) < 0.002 and g.basis.y.dot(Vector3.RIGHT) > 0.99,
		"la P2 poggia sulle alette fuori dallo sportello e guarda il corridoio (x %.4f)" % g.origin.x)
	check(g.origin.z > -7.12 and g.origin.z < -7.04 and g.origin.y > 1.6 and g.origin.y < 1.7 and g.basis.z.y > 0.99,
		"sulle feritoie, dritta (%s)" % g.origin)
	check(pol.find_children("Scotch*", "MeshInstance3D", false, false).size() == 2, "con due pezzetti di scotch")
	p.teleport(Vector3(4.6, 0, -7.08), PI / 2.0, 0.0)
	await _frames(5)
	p.look_at_point(pol.global_position)
	await _frames(3)
	check(p.interactor.current is PolaroidPhoto, "il raggio trova la Polaroid P2 sullo sportello")
	print("")
	print("RISULTATO: %d controlli ok, %d falliti" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


## Le lampade del corridoio nuovo che fanno luce adesso: la conchiglia, i tre oblò, il neon, il freddo dalla porta, le tre rosse.
func _luci_nuove_accese() -> PackedStringArray:
	var out := PackedStringArray()
	for x in level.find_children("*", "Light3D", true, false):
		var l := x as Light3D
		var q := l.global_position
		if not l.is_visible_in_tree() or l.light_energy < 0.01 or q.z < -2.7 or q.x < -0.3 or q.x > 22.5:
			continue
		var padre := String(l.get_parent().name)
		if not padre.begins_with("RossaDiPrima") and not padre.begins_with("Atmosfera") and not padre.begins_with("MostroSqualo") and l.name != &"LuceViola":
			out.append(padre + "/" + String(l.name))
	var aria := level.find_child("AriaCorridoio", true, false) as Node3D
	if aria and aria.is_visible_in_tree():
		out.append("AriaCorridoio")
	return out


## Ogni lampada con l'ombra in più si paga in tutto il corridoio: la 0.6.1 ne mostrava tredici, la 0.8.2 venti.
func _ombre_nel_corridoio() -> void:
	print("Le lampade con l'ombra che si vedono dal corridoio")
	var luci: Node = (level.find_children("*", "RisveglioSqualo", true, false)[0] as RisveglioSqualo).luci
	while luci.call(&"in_passaggio"):
		await get_tree().process_frame
	var peggio := 0
	var dove := ""
	for x: float in [21.2, 18.5, 15.6, 13.0, 10.0, 7.0, 4.0, 1.5]:
		for yaw: float in [PI / 2.0, -PI / 2.0]:
			p.teleport(Vector3(x, 0.0, -1.3), yaw, 0.0)
			await _frames(3)
			var n := _ombre_in_vista(p.camera)
			if n > peggio:
				peggio = n
				dove = "a x %.1f, verso %s" % [x, "ovest" if yaw > 0.0 else "est"]
	check(peggio > 0 and peggio <= 13, "sono al più tredici (%d, %s)" % [peggio, dove])
	# di là dal muro: i fasci degli oblò non lo passano (l'ombra resta), e torna la rossa della 0.6.1 che filtrava
	var faro := level.get_node(^"ObloMare/FaroOblo2") as Light3D
	var rossa := level.find_child("RossaCheFiltra", true, false) as Light3D
	check(faro.distance_fade_shadow < 10.0 and is_equal_approx(faro.light_indirect_energy, 1.0) and is_equal_approx(faro.light_volumetric_fog_energy, 5.0) and not rossa.visible,
		"nel corridoio la rossa che filtrava negli spogliatoi non c'è")
	peggio = 0
	for q: Vector3 in [Vector3(6.8, 0, -3.6), Vector3(6.8, 0, -6.2), Vector3(10.5, 0, -5.0), Vector3(5.6, 0, -10.6), Vector3(9.7, 0, -11.6), Vector3(12.5, 0, -8.4)]:
		for giro in 4:
			p.teleport(q, giro * PI / 2.0, 0.0)
			await _frames(3)
			var n := _ombre_in_vista(p.camera)
			if n > peggio:
				peggio = n
				dove = "a %s, girato di %d gradi" % [q, giro * 90]
	check(faro.distance_fade_shadow >= 40.0 and is_zero_approx(faro.light_indirect_energy) and is_zero_approx(faro.light_volumetric_fog_energy) and rossa.visible and is_equal_approx(rossa.light_energy, 2.8),
		"negli spogliatoi gli oblò tengono l'ombra e non accendono la nebbia, e la rossa filtra come allora")
	p.teleport(Vector3(6.8, 0, -1.3), 0.0, 0.0)
	await _frames(3)
	check(is_equal_approx(faro.light_volumetric_fog_energy, 5.0) and not rossa.visible, "tornando nel corridoio i fasci ci sono di nuovo")
	check(peggio <= 15, "e di lampade con l'ombra se ne vedono al più quindici (%d, %s)" % [peggio, dove])


func _ombre_in_vista(cam: Camera3D) -> int:
	var n := 0
	var piani := cam.get_frustum()
	for x in level.find_children("*", "Light3D", true, false):
		var l := x as Light3D
		if l is DirectionalLight3D or not l.shadow_enabled or not l.is_visible_in_tree():
			continue
		var r := l.get_param(Light3D.PARAM_RANGE)
		var d := l.global_position.distance_to(cam.global_position)
		if l.distance_fade_enabled and d > l.distance_fade_shadow + l.distance_fade_length:
			continue
		if piani.all(func(q: Plane) -> bool: return q.distance_to(l.global_position) < r):
			n += 1
	return n


## L'inizio con il mostro-squalo (scripts/interni/risveglio_squalo.gd), fatto girare davvero: la bocca
## spalancata davanti alla faccia, lui che corre dentro il corridoio e passa la porta, la porta che si
## chiude e resta chiusa, il giocatore che riprende il controllo dov'era.
func _scena_squalo(start: Marker3D) -> void:
	print("L'inizio con il mostro-squalo")
	var s := level.get_node_or_null("Gioco/RisveglioSqualo") as RisveglioSqualo
	check(s != null and not s.tempi.is_empty(), "c'è la scena dello squalo, con i tempi dell'animazione")
	if s == null:
		return
	var pos0 := p.global_position
	var fatto := [false]
	s.finito.connect(func(): fatto[0] = true)
	# la torcia non c'è più (scelta dell'utente del 23 ottobre)
	check(p.find_children("*", "Torcia", true, false).is_empty() and not InputMap.has_action(&"torcia"),
		"il giocatore non ha la torcia, e niente tasto F")
	level.call(&"fai_risveglio", p, true)
	await _frames(2)
	check(not p.input_enabled and s.in_corso() and s.squalo != null, "il giocatore non si muove: la camera è guidata")
	var perno := level.find_child("PernoPortaTagliafuoco", true, false) as Node3D
	check(perno != null and absf(perno.rotation_degrees.y - s.apertura_porta) < 1.0, "la porta tagliafuoco è aperta (%.0f gradi)" % s.apertura_porta)
	var min_dist := 99.0
	var max_apertura := 0.0
	var max_angolo_in_minaccia := 0.0
	var dentro := true
	var alla_porta_y := 0.0
	var porta_t: float = s.tempi.get("porta", 10.0)
	var t := 0.0
	var corsa_x := -99.0
	var mani_z := Vector2(INF, -INF)
	var richiamo_t: float = s.tempi.get("richiamo", 5.4)
	var mano_bocca := INF
	var coda_porta := INF
	var mani_prima := {}
	var mani_vel := {}
	var mani_salto := 0.0
	var mani_salto_quando := ""
	var coda_porta_quando := ""
	var mano_bocca_quando := ""
	var pelle_muro := 0.0
	var pelle_muro_dove := ""
	var spazio: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var pavimento := -INF
	var mani_quando := ""
	var pelle_min := 99.0
	# (dalla 0.3.22) la camera non trema: niente rollio dopo che la testa si è raddrizzata, e nessuno scatto
	var rollio := 0.0
	var scatto := 0.0
	var scatto_quando := ""
	var avanti_prima := Vector3.ZERO
	var vel_prima := -1.0
	# (dalla 0.3.22) la camera un filo indietro, mai dentro i muri o le cose del corridoio
	var cam_muro := INF
	var cam_muro_dove := ""
	var arretra_max := 0.0
	var sfera := SphereShape3D.new()
	sfera.radius = 0.12
	# (dalla 0.3.22) nei morsi la bocca si chiude del tutto: la distanza fra il labbro e la punta del mento scende sotto
	# quella della posa del modello (lo scheletro a riposo, il sorriso scolpito che davanti lascia una fessura)
	var morso_min := INF
	var sch := s.get(&"_scheletro") as Skeleton3D
	var oss: Dictionary = s.get(&"_ossa")
	var chiusa_rif := (sch.global_basis * sch.get_bone_global_rest(int(oss["bocca"])).origin).distance_to(
		sch.global_basis * sch.get_bone_global_rest(int(oss["mento_punta"])).origin)
	var minaccia_t: float = s.tempi.get("minaccia", 2.4)
	# (dalla 0.3.23) il buio coi tre lampi, ti annusa, i morsi imprevedibili
	var luce_t: float = s.tempi.get("luce", 0.0)
	var apre_t: float = s.tempi.get("apre", minaccia_t - 0.4)
	var morsi: Array = s.tempi.get("morsi", [])
	var pausa: Array = s.tempi.get("pausa", [0.0, 0.0])
	var buio_max := 0.0
	var lampi := 0
	var lampo_luce := 0.0
	var lampo_prima := false
	var lampo_ultimo := -1.0
	var lampi_dist: Array[float] = []
	var lampi_angolo := 0.0
	var annusa_chiusa := 0.0
	var annusa_lato: Array[float] = []
	var pausa_ferma := 0.0
	var testa_prima := Vector3.ZERO
	var ultimo_chiusa := 0
	# (la luce della scena è quella della 0.6.1, LuciDiPrima: otto rosse sue, e le lampade del corridoio nuovo spente)
	var lampade := level.find_children("*", "LuceEmergenza", true, false).filter(func(n: Node) -> bool: return not String(n.name).begins_with("RossaDiPrima"))
	var rosse := level.find_children("RossaDiPrima*", "", true, false)
	var accese := _luci_nuove_accese()
	check(rosse.size() == 8 and accese.is_empty(), "nella scena il corridoio ha le otto rosse della 0.6.1 (%d) e nessuna delle luci nuove%s" % [rosse.size(), "" if accese.is_empty() else ": " + ", ".join(accese)])
	# (collaudo di grafica-2 su 86ab11f9: la camera saltava di 0,52 m in un fotogramma) la camera non salta mai
	var salto_cam := 0.0
	var salto_cam_quando := ""
	var cam_prima := Vector3.ZERO
	var rosse_piene := -1.0      # fin dove arrivano le rosse nei lampi, e dopo
	var rosse_raccolte := -1.0
	# (ricontrollo di grafica-2 su 8e481b9c: la mano destra entrava nel cartello del pavimento bagnato) polso, mano e
	# artigli mai dentro le collisioni del corridoio (cartello compreso), con 3 cm di margine; il pavimento no (le mani
	# possono poggiare a terra)
	var mani_oggetti := ""
	var sfera_mano := SphereShape3D.new()
	sfera_mano.radius = 0.03
	while not fatto[0] and t < 24.0:
		await get_tree().process_frame
		t += 1.0 / 60.0
		var cam := p.camera
		if s.in_corso():
			if cam_prima != Vector3.ZERO and cam.global_position.distance_to(cam_prima) > salto_cam:
				salto_cam = cam.global_position.distance_to(cam_prima)
				salto_cam_quando = "a %.2f s" % t
			cam_prima = cam.global_position
		if t > luce_t + 1.0:
			rollio = maxf(rollio, absf(cam.rotation.z))
		if rosse_piene < 0.0 and t > 0.7:
			rosse_piene = _portata_minima(rosse)
		if rosse_raccolte < 0.0 and t > luce_t + 0.3:
			rosse_raccolte = _portata_minima(rosse)
		# il buio: fino alla luce il corridoio è spento, tranne i lampi; a ogni lampo lui è più vicino e si vede
		var lu := float(s.get(&"_luce"))
		if t < luce_t - 0.02:
			var acceso := lu > 0.5
			# (un lampo sfarfalla: acceso, un attimo spento, acceso; conta una volta sola)
			if acceso and not lampo_prima and t - lampo_ultimo > 0.15:
				lampi += 1
				var testa_l: Vector3 = s.call(&"_bone_mondo", "testa")
				lampi_dist.append(cam.global_position.distance_to(testa_l))
				var corpo_l: Vector3 = (s.call(&"_bone_mondo", "spina") as Vector3).lerp(testa_l, 0.5)
				lampi_angolo = maxf(lampi_angolo, rad_to_deg((-cam.global_basis.z).angle_to(corpo_l - cam.global_position)))
			# nei lampi una luce illumina davvero lui (collaudo di grafica-2: nel primo era una sagoma nera)
			var ll := s.get(&"_luce_lampo") as OmniLight3D
			if acceso and ll and ll.light_energy > 0.0 and (ll.light_cull_mask & RisveglioSqualo.STRATO_SQUALO):
				lampo_luce = maxf(lampo_luce, ll.light_energy)
			lampo_prima = acceso
			if acceso:
				lampo_ultimo = t
			if not acceso:
				buio_max = maxf(buio_max, lu)
		# lo scatto: quanto cambia in un fotogramma la velocità con cui gira lo sguardo (un tremore la fa saltare)
		var av := -cam.global_basis.z
		if avanti_prima != Vector3.ZERO:
			var vel := rad_to_deg(av.angle_to(avanti_prima)) * 60.0
			if vel_prima >= 0.0 and t > luce_t + 1.0 and absf(vel - vel_prima) > scatto:
				scatto = absf(vel - vel_prima)
				scatto_quando = "a %.2f s" % t
			vel_prima = vel
		avanti_prima = av
		var qs := PhysicsShapeQueryParameters3D.new()
		qs.shape = sfera
		qs.transform = Transform3D(Basis(), cam.global_position)
		qs.collision_mask = Layers.WORLD
		var tocchi := spazio.intersect_shape(qs, 4)
		if not tocchi.is_empty() and cam_muro_dove == "":
			cam_muro_dove = "a %.2f s in %s" % [t, (tocchi[0]["collider"] as Node).name]
		arretra_max = maxf(arretra_max, float(s.call(&"arretra", t, porta_t + 1.9)))
		if t > minaccia_t + 0.3 and t < richiamo_t and s.squalo != null:
			morso_min = minf(morso_min, (s.call(&"_bone_mondo", "bocca") as Vector3).distance_to(s.call(&"_bone_mondo", "mento_punta")))
		if s.squalo == null or not s.squalo.visible:
			continue
		if mani_oggetti == "":
			for lato in ["L", "R"]:
				var im := sch.find_bone("mano." + lato)
				var gm := sch.global_transform * sch.get_bone_global_pose(im)
				var lungo := 0.15
				for c in sch.get_bone_children(im):
					lungo = maxf(lungo, sch.get_bone_rest(c).origin.length())
				for k in 6:
					var qm := gm.origin + gm.basis.y.normalized() * (lungo + 0.10) * k / 5.0
					if qm.y < p.global_position.y + 0.05:
						continue
					var qq := PhysicsShapeQueryParameters3D.new()
					qq.shape = sfera_mano
					qq.transform = Transform3D(Basis(), qm)
					qq.collision_mask = Layers.WORLD
					for h in spazio.intersect_shape(qq, 4):
						if h["collider"] is Player:
							continue
						mani_oggetti = "mano.%s a %.2f s, (%.2f, %.2f, %.2f) in %s" % [lato, t, qm.x, qm.y, qm.z, (h["collider"] as Node).name]
						break
		var occhio := p.camera.global_position
		for q: Vector3 in s.call(&"_pelle_vicina", occhio):
			pelle_min = minf(pelle_min, q.distance_to(occhio))
		var bocca: Vector3 = s.call(&"_punto_bocca")
		var apertura: float = s.call(&"_bone_mondo", "bocca").distance_to(s.call(&"_bone_mondo", "mento_punta"))
		# ti annusa: la bocca chiusa, il muso dalla sua sinistra alla sua destra (rispetto a dove guarda all'inizio)
		if t > luce_t + 0.3 and t < apre_t - 0.1:
			annusa_chiusa = maxf(annusa_chiusa, apertura)
		# (rispetto alla camera: è lì che si sente il fiuto, attaccato alla bocca)
		if absf(t - (luce_t + 0.8)) < 0.009 or absf(t - (apre_t - 0.45)) < 0.009:
			annusa_lato.append((bocca - occhio).dot(p.camera.global_basis.x.normalized()))
		# la pausa: la testa ferma (meno di 4 cm/s), la bocca spalancata
		var testa_q: Vector3 = s.call(&"_bone_mondo", "testa")
		if t > float(pausa[0]) + 0.2 and t < float(pausa[1]) - 0.2 and testa_prima != Vector3.ZERO:
			pausa_ferma = maxf(pausa_ferma, testa_q.distance_to(testa_prima) * 60.0)
		testa_prima = testa_q
		if not morsi.is_empty() and t > float(morsi.back()[0]) and t < float(morsi.back()[0]) + 0.6 and apertura < chiusa_rif - 0.015:
			ultimo_chiusa += 1
		if t > minaccia_t + 0.2 and t < richiamo_t - 0.1:
			min_dist = minf(min_dist, occhio.distance_to(bocca))
			max_apertura = maxf(max_apertura, apertura)
			var avanti := -p.camera.global_basis.z
			max_angolo_in_minaccia = maxf(max_angolo_in_minaccia, rad_to_deg(avanti.angle_to(bocca - occhio)))
		for osso in ["spina", "testa", "radice"]:
			var b: Vector3 = s.call(&"_bone_mondo", osso)
			if b.x > 22.3:
				continue
			if b.z < -2.5 or b.z > -0.1 or b.y > 2.4:
				dentro = false
		# le mani (il polso: l'osso della mano parte lì), col palmo e gli artigli 10 cm più in là
		if t < porta_t - 0.8:
			for osso in ["mano.L", "mano.R"]:
				var m: Vector3 = s.call(&"_bone_mondo", osso)
				if m.z > mani_z.y:
					mani_quando = "%s a %.2f s" % [osso, t]
				mani_z = Vector2(minf(mani_z.x, m.z), maxf(mani_z.y, m.z))
		# il braccio alzato resta accanto al muso (lo spazio fra braccio e testa, scelta A dell'utente del 29 ottobre):
		# dal richiamo in poi nessun polso va vicino alla bocca (nella 0.3.16 almeno 26 cm; ricontrollo del 30 ottobre:
		# nel giro la mano destra entrava nel muso e gli artigli uscivano dalla bocca)
		# (e anche il gomito, la mano e gli artigli, da bocca, mascella e mento: secondo ricontrollo del 30 ottobre,
		# il gomito passava a 7,6 cm dal mento e gli artigli attraversavano la bocca aperta)
		if t > richiamo_t:
			var sk: Skeleton3D = s.get(&"_scheletro")
			var testa_punti: Array[Vector3] = []
			var testa_nomi := ["bocca", "mascella", "mento_punta"]
			for o in testa_nomi:
				var i := sk.find_bone(o)
				testa_punti.append((sk.global_transform * sk.get_bone_global_pose(i)).origin)
			var braccio_punti := {}
			for lato in ["L", "R"]:
				var g := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("avambraccio." + lato))
				var m := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mano." + lato))
				braccio_punti["gomito." + lato] = g.origin
				braccio_punti["polso." + lato] = m.origin
				# (la mano è lunga circa 26 cm, gli artigli 10 cm oltre: lungo l'asse dell'osso, la y)
				braccio_punti["artigli." + lato] = m.origin + m.basis.y.normalized() * 0.36 * sk.global_transform.basis.get_scale().x
			# le mani non tremano (terzo ricontrollo del 30 ottobre: alla porta la sinistra saltava fra un fotogramma e
			# l'altro): la velocità rispetto al petto non cambia più di SALTO_MANI in un fotogramma (la 0.3.16 al più
			# 2,65 m/s, nella corsa)
			var petto := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("petto"))
			# (e i gomiti, al più SALTO_GOMITI: alla porta il sinistro scattava di 10 cm in due fotogrammi)
			for chi in ["polso.L", "polso.R", "gomito.L", "gomito.R"]:
				var nel_petto: Vector3 = petto.affine_inverse() * (braccio_punti[chi] as Vector3)
				if mani_prima.has(chi):
					var v: Vector3 = (nel_petto - (mani_prima[chi] as Vector3)) * 60.0
					if mani_vel.has(chi):
						var salto := (v - (mani_vel[chi] as Vector3)).length()
						var limite := SALTO_MANI if chi.begins_with("polso") else SALTO_GOMITI
						if salto / limite > mani_salto / SALTO_MANI:
							mani_salto = salto / limite * SALTO_MANI
							mani_salto_quando = "%s a %.2f s, %.2f m/s su %.2f" % [chi, t, salto, limite]
					mani_vel[chi] = v
				mani_prima[chi] = nel_petto
			for nome in braccio_punti:
				for k in testa_punti.size():
					var dmb := (braccio_punti[nome] as Vector3).distance_to(testa_punti[k])
					if dmb < mano_bocca:
						mano_bocca = dmb
						mano_bocca_quando = "%s da %s a %.2f s" % [nome, testa_nomi[k], t]
		# la pelle nei muri (ricontrollo del 30 ottobre), dal richiamo finché si vede: i punti della pelle deformata
		# che la scena usa per la camera (uno ogni CELLA), quelli entro 1,5 m dal petto e dalla testa; un raggio dal
		# petto a ognuno più su di 25 cm dal pavimento: se trova un muro prima, il punto è oltre, di quanto resta
		if t > richiamo_t:
			var da: Vector3 = s.call(&"_bone_mondo", "petto")
			if pavimento == -INF:
				var hp: Dictionary = spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, da + Vector3.DOWN * 4.0, Layers.WORLD))
				pavimento = (hp.position as Vector3).y if not hp.is_empty() else -99.0
			var punti: PackedVector3Array = s.call(&"_pelle_vicina", da)
			punti.append_array(s.call(&"_pelle_vicina", s.call(&"_bone_mondo", "testa")))
			for w in punti:
				if w.y < pavimento + 0.25:
					continue
				var h: Dictionary = spazio.intersect_ray(PhysicsRayQueryParameters3D.create(da, w, Layers.WORLD))
				if h.is_empty():
					continue
				var dm := (h.position as Vector3).distance_to(w)
				if dm > pelle_muro:
					pelle_muro = dm
					pelle_muro_dove = "a %.2f s, (%.2f, %.2f, %.2f) in %s" % [t, w.x, w.y, w.z, (h.collider as Node).name]
		# la coda e la porta che si chiude (ricontrollo del 30 ottobre: fermo dietro la porta, la punta della coda
		# restava 15 cm dalla parte del giocatore con la porta chiusa): con la porta quasi chiusa (meno di 8 gradi) e lui
		# ancora visibile, nessun punto della pelle dalla parte del giocatore del battente (che va da x 21,93 a 22,00)
		if perno and t > porta_t and absf(perno.rotation_degrees.y) < 8.0:
			for w: Vector3 in s.call(&"_pelle_vicina", s.call(&"_bone_mondo", "coda2")):
				if w.y > pavimento + 0.05 and w.z > -2.3 and w.z < -0.3 and w.x < coda_porta:
					coda_porta = w.x
					coda_porta_quando = "a %.2f s, (%.2f, %.2f, %.2f), porta a %.1f gradi" % [t, w.x, w.y, w.z, perno.rotation_degrees.y]
		var spina: Vector3 = s.call(&"_bone_mondo", "spina")
		if absf(spina.x - 21.97) < 0.3:
			alla_porta_y = maxf(alla_porta_y, spina.y)
		corsa_x = maxf(corsa_x, s.call(&"_bone_mondo", "radice").x)
	check(min_dist < 0.55, "la bocca arriva addosso alla camera (%.2f m)" % min_dist)
	check(max_apertura > 0.28, "ed è spalancata (%.2f m tra il labbro e il mento)" % max_apertura)
	check(max_angolo_in_minaccia < 22.0, "la camera la guarda in faccia (al massimo %.0f° di lato)" % max_angolo_in_minaccia)
	check(dentro, "lo squalo resta dentro il corridoio (niente muri attraversati)")
	check(mani_z.x > -2.46 and mani_z.y < -0.2, "anche le mani, fino alla porta: nel giro non entrano nei muri (polsi fra z %.2f e %.2f, i muri a -2,59 e -0,01; la destra si appoggia al suo; la più a nord: %s)" % [mani_z.x, mani_z.y, mani_quando])
	check(mani_oggetti == "", "polsi, mani e artigli non entrano mai negli oggetti del corridoio, cartello compreso (3 cm di margine)%s" % ((": " + mani_oggetti) if mani_oggetti != "" else ""))
	check(mano_bocca >= 0.26, "le braccia restano accanto al muso: gomiti, polsi e artigli ad almeno 26 cm da bocca, mascella e mento (al più vicino %.2f m, %s)" % [mano_bocca, mano_bocca_quando])
	check(mani_salto <= SALTO_MANI, "mani e gomiti si muovono lisci: la velocità rispetto al petto non cambia più che nella 0.3.16 in un fotogramma (%s)" % mani_salto_quando)
	check(coda_porta > 22.02, "con la porta chiusa la coda è tutta oltre il battente (il punto più indietro a x %.2f, il battente fino a 22,00; %s)" % [coda_porta, coda_porta_quando])
	check(pelle_muro < 0.01, "la pelle non entra nei muri, neanche oltre la porta (al più %.3f m%s)" % [pelle_muro, (", " + pelle_muro_dove) if pelle_muro > 0.0 else ""])
	check(pelle_min >= RisveglioSqualo.DISTANZA_PELLE, "la camera non entra mai nello squalo (al più vicino %.3f m dalla sua pelle)" % pelle_min)
	check(salto_cam < SALTO_CAMERA_60, "e non salta mai: al più %.3f m in un fotogramma a 60 fps (%s)" % [salto_cam, salto_cam_quando])
	check(rollio < 0.001 and not s.has_method(&"_scossa_passo"),
		"la camera non trema: niente rollio dopo che la testa si è raddrizzata (%.4f rad), niente scosse ai passi" % rollio)
	check(scatto < 120.0, "lo sguardo gira senza scatti (la sua velocità cambia al più di %.0f °/s in un fotogramma, %s)" % [scatto, scatto_quando])
	check(cam_muro_dove == "", "la camera, un filo più indietro (%.2f m), non entra nei muri: 12 cm liberi tutto intorno%s" % [arretra_max, (" (tocca " + cam_muro_dove + ")") if cam_muro_dove != "" else ""])
	check(buio_max < 0.06 and lampi == 3, "all'inizio il corridoio è al buio (luce al più %.2f) e la luce sfarfalla tre volte (%d lampi)" % [buio_max, lampi])
	check(lampi_dist.size() == 3 and lampi_dist[0] > lampi_dist[1] + 0.4 and lampi_dist[1] > lampi_dist[2] + 0.4,
		"a ogni lampo lui è più vicino (la testa a %s m)" % str(lampi_dist.map(func(x): return snappedf(x, 0.01))))
	check(lampi_angolo < 30.0, "e nei lampi la camera lo guarda (al più %.0f° di lato)" % lampi_angolo)
	check(is_equal_approx(rosse_piene, 4.2) and rosse_raccolte > 0.0 and rosse_raccolte < 3.0,
		"nei lampi le rosse riempiono il corridoio, dopo stanno attorno alle lampade (la portata va da %.1f a %.1f m)" % [rosse_piene, rosse_raccolte])
	check(lampo_luce > 5.0, "e una luce lo illumina davanti (forza %.1f, nel primo lampo)" % lampo_luce)
	check(annusa_chiusa < chiusa_rif + 0.03, "annusando la bocca è chiusa (labbro-mento al più %.3f m)" % annusa_chiusa)
	check(annusa_lato.size() == 2 and annusa_lato[0] < -0.1 and annusa_lato[1] > 0.1,
		"il muso (e il fiuto) passa dalla sinistra alla destra della camera (%s m)" % str(annusa_lato.map(func(x): return snappedf(x, 0.01))))
	check(s.find_children("*", "CanvasLayer", true, false).is_empty(), "niente sullo schermo: né gocce né fiato (l'autore, 26 dicembre)")
	check(pausa_ferma < 0.04, "nella pausa la testa resta ferma (al più %.3f m/s)" % pausa_ferma)
	check(ultimo_chiusa >= 15, "l'ultimo morso resta chiuso (%d fotogrammi a 60 fps)" % ultimo_chiusa)
	# (subito: più tardi chi sta in piedi respira, e la camera con lui)
	var ripreso := p.input_enabled and p.camera.position.is_zero_approx() and is_zero_approx(p.camera.rotation.z)
	# il passaggio: il rosso cala mentre sale la luce del corridoio nuovo, e nessuna delle due fa un salto (si guarda quanto è accesa ogni
	# lampada, non la sua energia: la conchiglia e gli oblò tremano da soli)
	var in_passaggio: bool = s.luci.in_passaggio()
	var conchiglia := level.find_child("LuceConchiglia*", true, false)
	var porta_fredda := level.find_child("LuceDallaPorta", true, false) as Light3D
	var fredda_piena := float(s.luci.get(&"_porta_piena"))
	var fascio := level.get_node(^"ObloMare/FaroOblo3") as Light3D
	var nuvola := 0.0
	var prima := []
	var salto := 0.0
	var secondi := 0.0
	while s.luci.in_passaggio() and secondi < 6.0:
		await get_tree().process_frame
		secondi += 1.0 / 60.0
		if not s.luci.in_passaggio():
			break
		var ora := [float(rosse[2].get(&"fattore")), float(conchiglia.get(&"fattore")), porta_fredda.light_energy / fredda_piena]
		nuvola = maxf(nuvola, fascio.light_volumetric_fog_energy * maxf(float(s.luci.call(&"_densa")), 0.02))
		for i in prima.size():
			salto = maxf(salto, absf(float(ora[i]) - float(prima[i])))
		if prima.is_empty():
			# (la scena finisce a passaggio già cominciato: lì il rosso e la luce nuova si pareggiano)
			salto = absf(float(ora[0]) + float(ora[1]) - 1.0)
		prima = ora
	salto = maxf(salto, maxf(float(prima[0]), 1.0 - float(prima[1])))
	check(in_passaggio and salto < 0.02, "quando ti rialzi si passa dal rosso alla luce del corridoio nuovo senza salti (al più %.1f%% in un fotogramma)" % (salto * 100.0))
	check(nuvola <= 5.0 * 0.02 * 1.01 and is_equal_approx(fascio.light_volumetric_fog_energy, 5.0),
		"nella nebbia della scena il fascio dell'oblò non fa una nuvola (al più %.2f, di solito 0,10), poi torna com'è" % nuvola)
	check(level.find_children("RossaDiPrima*", "", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty(), "e le rosse di allora non ci sono più")
	var lampade_ok := true
	for le in lampade:
		lampade_ok = lampade_ok and float(le.get(&"fattore")) == 1.0
	for v in level.find_children("*_vetro", "MeshInstance3D", true, false):
		lampade_ok = lampade_ok and (v as MeshInstance3D).material_override == null
	var dopo := _luci_nuove_accese()
	check(lampade_ok and dopo.size() >= 9, "finito il passaggio le lampade del corridoio sono accese come prima (%d)" % dopo.size())
	check(morso_min < chiusa_rif - 0.02,
		"nei morsi la bocca si chiude del tutto, più del sorriso scolpito che lascia una fessura (labbro-mento al minimo %.3f m, nella posa del modello %.3f)" % [morso_min, chiusa_rif])
	check(corsa_x > 22.2, "corre fino oltre la porta tagliafuoco (x %.2f)" % corsa_x)
	check(alla_porta_y > 0.0 and alla_porta_y < 1.35, "alla porta si abbassa per passare (schiena a %.2f m)" % alla_porta_y)
	check(fatto[0] and t < porta_t + 4.5, "la scena finisce (%.1f s)" % t)
	var audio := get_node_or_null(^"/root/Audio")
	if audio:
		var c: Dictionary = audio.get(&"conteggio")
		check(int(c.get(&"squalo_minaccia", 0)) == 1 and int(c.get(&"jilly_richiamo", 0)) == 1
				and int(c.get(&"squalo_sbuffo", 0)) == 1 and int(c.get(&"porta_chiusa", 0)) >= 1,
			"si sentono il fiato, il richiamo di Jilly, lo sbuffo e la porta che sbatte")
		check(int(c.get(&"squalo_passo", 0)) >= 8, "e i passi pesanti (%d)" % int(c.get(&"squalo_passo", 0)))
		check(int(c.get(&"squalo_denti", 0)) == 3 and int(c.get(&"squalo_ringhio", 0)) == 1,
			"i denti ai tre morsi e il ringhio quando si gira")
	check(ripreso, "il giocatore riprende il controllo, la camera torna normale")
	check(p.global_position.distance_to(pos0) < 0.05, "ed è ancora dove si è svegliato")
	check(s.squalo == null, "lo squalo non c'è più")
	check(perno != null and is_zero_approx(perno.rotation.y), "la porta tagliafuoco è chiusa")
	var space := p.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(21.0, 1.0, -1.3), Vector3(23.5, 1.0, -1.3))
	q.exclude = [p.get_rid()]
	var muro := space.intersect_ray(q)
	check(not muro.is_empty() and absf(muro.position.x - 21.95) < 0.1, "e da lì non si passa")
	# (0.3.23) la stessa scena a 30 fps (chi gioca a 30 fps): la scena avanza di 1/30 s per fotogramma; la camera non
	# salta e non entra mai nella pelle
	s.avvia(p)
	s.set_process(false)
	var salto30 := 0.0
	var salto30_quando := ""
	var pelle30 := 99.0
	var prima30 := Vector3.ZERO
	var t30 := 0.0
	while s.in_corso() and t30 < 24.0:
		s.call(&"_process", 1.0 / 30.0)
		t30 += 1.0 / 30.0
		await get_tree().process_frame
		if not s.in_corso():
			break
		var c30 := p.camera.global_position
		if prima30 != Vector3.ZERO and c30.distance_to(prima30) > salto30:
			salto30 = c30.distance_to(prima30)
			salto30_quando = "a %.2f s" % t30
		prima30 = c30
		for q30: Vector3 in s.call(&"_pelle_vicina", c30):
			pelle30 = minf(pelle30, q30.distance_to(c30))
	check(not s.in_corso() and salto30 < SALTO_CAMERA_30 and pelle30 >= RisveglioSqualo.DISTANZA_PELLE,
		"a 30 fps la camera non salta (al più %.3f m in un fotogramma, %s) e non entra nello squalo (al più vicino %.3f m)" % [salto30, salto30_quando, pelle30])


func _portata_minima(lampade: Array) -> float:
	var minima := INF
	for n: Node in lampade:
		for o in n.find_children("*", "OmniLight3D", false, false):
			minima = minf(minima, (o as OmniLight3D).omni_range)
	return minima


func check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
		print("  ok    ", what)
	else:
		_failed += 1
		printerr("  FALLITO ", what)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _hold(action: StringName, frames: int) -> void:
	Input.action_press(action)
	await _frames(frames)
	Input.action_release(action)
