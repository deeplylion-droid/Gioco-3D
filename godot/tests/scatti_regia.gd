extends Node
## Scatti della regia dagli occhi del giocatore, con la sala a pezzi (parti_sala.gd: la sala intera non sta in memoria).
## ... scatti_regia.gd <cartella> <quale[,quale]>     quali: orme, girata, orso
## Sotto il render.lock, con almeno 13,5 GB liberi.

## Dove sta il nodo Tecnici nella sala.
const TECNICI := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(0, -9.05, 1.36))
const PARTI := preload("res://tests/collaudo/parti_sala.gd")
var cartella := ""
var ps: RefCounted
var g: Player


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"precarica_torre_spento", true)
	Regista.colpi_in_prova = true
	var a := OS.get_cmdline_user_args()
	cartella = a[1]
	Grafica.applica_preset(OS.get_environment("PRESET") if OS.get_environment("PRESET") != "" else "alto")
	for quale in a[2].split(","):
		await call(StringName("_" + quale))
	get_tree().quit()


func _carica(parti: Array, raggio := 22.0) -> Node3D:
	ps = PARTI.new()
	ps.raggio = raggio
	var r: Node3D = await ps.carica(get_tree(), parti)
	g = ps.giocatore
	g.camera.make_current()
	if "Tecnici/Ambienti/SalaPompe" in parti:
		# (le insegne le crea tecnici.gd, che qui non c'è)
		var cuore := CuorePompe.new()
		cuore.name = "CuorePompe"
		r.get_node(^"Tecnici").add_child(cuore)
		var stanza := r.get_node(^"Tecnici/Ambienti/SalaPompe") as Node3D
		cuore.costruisci(stanza)
		cuore.global_transform = stanza.global_transform
		ps.sempre.append(cuore)
		await get_tree().process_frame
	var regia := RegiaAttoUno.new()
	regia.name = "Regia"
	ps.sempre.append(regia)
	r.add_child(regia)
	for i in 5:
		await get_tree().process_frame
	return r


## Le parti dei Tecnici da sole: le luci segnaposto del modello (le spegne tecnici.gd, che qui non c'è) e il posto di quelle vere.
func _luci_tecnici(r: Node3D) -> void:
	for l in r.find_children("*", "Light3D", true, false):
		if (l as Light3D).light_energy > 200.0:
			(l as Light3D).visible = false
	var buio := r.get_node_or_null(^"Tecnici/Buio") as Node3D
	if buio:
		buio.global_transform = TECNICI
	var look := r.get_node_or_null(^"Tecnici/LuciTecnici") as Node
	if look and look.get(&"ambiente"):
		g.camera.environment = look.get(&"ambiente")


func _scatta(nome: String, attesa := 12) -> void:
	for i in attesa:
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	if DisplayServer.get_name() != "headless":
		g.get_viewport().get_texture().get_image().save_jpg(cartella.path_join(nome + ".jpg"), 0.93)
	print("SCATTO ", nome)


func _posa(dove: Vector3, guarda: Vector3) -> void:
	g.teleport(dove, 0.0)
	g.look_at_point(guarda)
	g.set_physics_process(false)
	ps.accendi(dove, guarda)


func _orme() -> void:
	var r: Node3D = await _carica(["Interni"], 9.0)
	(r.get_node(^"Interni") as Node3D).set(&"giocatore_proprio", false)
	var c := r.get_node(^"Regia/Colpo1Orme") as ColpoOrme
	for d in c._mie + c._sue:
		(d as Decal).set_meta(&"x", 1)
	c.scena_di_prova(g)
	g.set_physics_process(false)
	c.prova()
	# il corridoio dopo il tornello, dove si vedono tutte
	for k in 8:
		g.global_position = Vector3(0.05 * (k % 2), 0.0, 24.0 - k * 0.36)
		g.velocity = Vector3(0, 0, -1.5)
		c._bagnate = 1.0
		c._passo(&"", true, 1.0)
	g.velocity = Vector3.ZERO
	c.in_corso = false
	ps.accendi(g.global_position, g.global_position + Vector3(0, 0, 3))
	g.set_look(PI, deg_to_rad(-40.0))
	await _scatta("orme_1_prima", 14)
	for i in c._mie.size():
		if c._mie[i].visible:
			c._la_sua(i)
	c._dietro(g)
	for d in c._pari:
		d.global_position += Vector3(0, 0, 1.24)      # (ci si è già voltati: i talloni erano dall'altra parte)
	await _scatta("orme_2_dopo", 8)
	var corpo := Corpo.di(g)
	if corpo:
		corpo.visible = false
	g.water_pack.view_model.visible = false
	g.set_look(PI, deg_to_rad(-52.0))
	await _scatta("orme_3_senza_lancia", 8)


func _girata() -> void:
	var r: Node3D = await _carica(["Sala/Architettura", "Sala/Piscina", "Sala/VascaCentrale", "Sala/Interattivi", "LuciSala", "Vasca/VascaCentrale", "Vasca/Medusa", "Vasca/PulsanteSigla", "Vasca/Sfarfallio",
			"Piscina/Pozza", "Piscina/PulsantePortello", "Piscina/SvuotaPiscina"], 13.0)
	var c := r.get_node(^"Regia/Colpo2Girata") as ColpoGirata
	var acqua := r.get_node_or_null(^"Piscina/AcquaPozza") as Node3D
	c.piscina.vasca.fill = 0.0
	if acqua:
		acqua.visible = false
	_posa(Vector3(2.0, -2.2, 0.3), Vector3(1.2, 0.6, 7.8))
	await _scatta("girata_1_prima", 16)
	c.parte()
	await _scatta("girata_2_dopo", 10)
	g.camera.fov = 30.0
	await _scatta("girata_3_zoom", 8)


func _orso() -> void:
	var r: Node3D = await _carica(["Sala/Architettura", "Sala/Piscina", "Sala/Oggetti", "LuciSala"], 11.0)
	var orso := r.find_child("ogg_orsacchiotto_grande_10", true, false) as Node3D
	(orso.find_child("Seduto", false, false) as PosaAlternativa).metti(1)
	_posa(Vector3(7.6, 0.0, 0.2), Vector3(11.8, 0.7, 1.2))
	await _scatta("orso_vicino", 16)
	_posa(Vector3(4.0, -2.2, 0.0), Vector3(11.8, 0.8, 1.2))
	await _scatta("orso_dal_fondo", 10)


func _piedi() -> void:
	var r: Node3D = await _carica(["Sala/Architettura", "Tecnici/Ambienti/Raccordo", "Tecnici/Logica/SerrandaMagazzino", "Tecnici/Logica/LettoreTessera", "Tecnici/LuciTecnici", "Tecnici/Atmosfera", "Tecnici/Acqua", "LuciSala"], 8.0)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	_luci_tecnici(r)
	var c := r.get_node(^"Regia/Colpo8Piedi") as ColpoPiedi
	c.scena_di_prova(g)
	g.set_physics_process(false)
	c.serranda.set_physics_process(false)
	c._lancia(Corpo.Lancia.UNA_MANO)
	ps.accendi(g.global_position, c.serranda.global_position)
	for k in 3:
		c._apri_a([0.22, 0.60, 0.60][k])
		if k == 2:
			c._si_girano()
		await _scatta("piedi_%d" % (k + 1), 14 if k == 0 else 8)
	c._via()
	c._apri_a(1.9)
	await _scatta("piedi_4_nessuno", 8)


## Un evento del catalogo prima e dopo, dallo stesso posto: [param dove] e [param guarda] sono i piedi e lo sguardo.
func _evento(r: Node3D, id: StringName, dove: Vector3, guarda: Vector3, attese: Array) -> void:
	var regia := r.get_node(^"Regia")
	var p := regia.find_child("Punto_" + String(id), true, false) as PuntoRegista
	if p == null:
		print("SCATTO manca ", id)
		return
	_posa(dove, guarda)
	await _scatta("%s_0" % id, 14)
	var pa := p.posa_alternativa()
	if pa:
		pa.metti(1)
	else:
		p.partito.emit()
	for k in attese.size():
		await _scatta("%s_%d" % [id, k + 1], attese[k])


func _fischietto() -> void:
	var r: Node3D = await _carica(["Interni"], 5.0)
	var f := r.find_child("fischietto_2", true, false) as Node3D
	var d := f.global_position
	print("SCATTO fischietto a ", d)
	await _evento(r, &"stanzino_fischietto", Vector3(3.5, 0.02, 32.5).lerp(Vector3(d.x, 0.02, d.z), 0.35), d, [6, 20])


func _pala() -> void:
	var r: Node3D = await _carica(["Tecnici/Ambienti/CameraOnde", "Tecnici/LuciTecnici", "Tecnici/Atmosfera", "Tecnici/Acqua"], 9.0)
	_luci_tecnici(r)
	var b := Vista.ingombro(r.find_child("PALA_2", true, false) as Node3D)
	var c := b.get_center()
	print("SCATTO pala ", b)
	await _evento(r, &"onde_pala", Vector3(c.x - 3.4, -9.05, c.z + 1.2), c, [20, 40])


func _secchio() -> void:
	var r: Node3D = await _carica(["Sala/Architettura", "Sala/Piscina", "Sala/Oggetti", "LuciSala"], 11.0)
	var s := (r.find_child("sala_secchio_gigante", true, false) as Node3D).global_position
	print("SCATTO secchio a ", s)
	await _evento(r, &"sala_secchio", Vector3(s.x + 3.0, 0.0, s.z + 5.0), s, [30, 30])


## Il monitor della sala pompe quando parte la seconda pompa, e la telecamera di carta nell'angolo.
func _cam3() -> void:
	var r: Node3D = await _carica(["Tecnici/Ambienti/SalaPompe", "Tecnici/Logica/SalaPompe", "Tecnici/LuciTecnici", "Tecnici/Atmosfera", "Tecnici/Acqua"], 7.0)
	_luci_tecnici(r)
	var c := r.get_node_or_null(^"Regia/Colpo3Cam3") as ColpoCam3
	if c == null or not c.acceso:
		print("SCATTO cam3 manca")
		return
	print("SCATTO carta ", c.angolo)
	c._monta()
	ps.sempre.append(c)
	var tubo := c.monitor.get_node(c.monitor.luce_path) as Node3D
	_posa(c.guarda, tubo.global_position)
	c.in_corso = true
	c.parte()
	await _scatta("cam3_1", 24)
	c._t = ColpoCam3.DURATA - 3.0
	var occhi := tubo.global_position + (c.guarda + Vector3.UP * 1.5 - tubo.global_position).normalized() * 0.95
	RegiaCamera.scena(&"scatto", Transform3D(Basis.looking_at(tubo.global_position - occhi, Vector3.UP), occhi), 40.0)
	await _scatta("cam3_2_saluta", 24)
	c._vista.get_texture().get_image().save_jpg(cartella.path_join("cam3_3_schermo.jpg"), 0.93)
	c._t = 0.0
	RegiaCamera.scena(&"scatto", Transform3D(Basis.looking_at(c.angolo - c.guarda - Vector3.UP * 1.6, Vector3.UP), c.guarda + Vector3.UP * 1.6), 45.0)
	c._carta.visible = true
	await _scatta("cam3_4_angolo", 10)


## Le zone dopo la sala, da sole.
func _zona(scena: String) -> Node3D:
	var r := Node3D.new()
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	var casa := (load(scena) as PackedScene).instantiate() as Node3D
	r.add_child(casa)
	g = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	r.add_child(g)
	g.set_physics_process(false)
	g.camera.make_current()
	for i in 200:
		await get_tree().process_frame
	return casa


func _da(dove: Vector3, guarda: Vector3) -> void:
	g.teleport(dove, 0.0)
	g.look_at_point(guarda)


func _infermeria() -> void:
	var casa := await _zona("res://scenes/risalita/infermeria.tscn")
	var z := casa.find_child("*RegiaZone*", false, false)
	var regia: RegiaZone = null
	for n in casa.get_children():
		if n is RegiaZone:
			regia = n
	print("SCATTO regia ", regia, " ", z)
	var f := regia.get_node(^"FoglioCerotti") as FoglioCerotti
	f.aggiorna(3)
	_da(Vector3(0.62, 0.0, -2.1), f.global_position)
	g.water_pack.view_model.visible = false
	Corpo.di(g).visible = false
	g.camera.fov = 26.0
	await _scatta("foglio_3", 20)
	if OS.get_environment("SOLO") != "":
		return
	g.camera.fov = 70.0
	_da(Vector3(1.2, 0.0, -1.6), Vector3(-1.0, 0.5, 0.0))
	await _scatta("attesa_0", 10)
	regia._punto_di(&"infermeria_attesa").partito.emit()
	await _scatta("attesa_1", 6)


func _tenda() -> void:
	var casa := await _zona("res://scenes/risalita/infermeria.tscn")
	var c := casa.find_child("CerottoOrsetto", true, false) as Node3D
	c.visible = true
	_da(Vector3(0.5, 0.0, 1.7), Vector3(2.3, 1.6, 1.4))
	await _scatta("tenda_0", 14)
	casa.find_child("Punto_infermeria_tenda", true, false).partito.emit()
	await _scatta("tenda_1", 27)
	RegiaCamera.scena(&"scatto", Transform3D(Basis.looking_at(Vector3(0.1, -0.35, 1.0), Vector3.UP), c.global_position + Vector3(-0.08, 0.22, -0.6)), 34.0)
	g.water_pack.view_model.visible = false
	Corpo.di(g).visible = false
	await _scatta("tenda_2_orsetto", 12)


func _ciabatte() -> void:
	var casa := await _zona("res://scenes/rapide/rapide.tscn") as RapideGioco
	casa.progresso = 4
	var regia: RegiaZone = null
	for n in casa.get_children():
		if n is RegiaZone:
			regia = n
	var pas := regia.get_node(^"PastelloPedana") as Node3D
	pas.visible = true
	_da(casa.to_global(RegiaZone.PASTELLO + Vector3(1.1, 0.0, -0.9)), pas.global_position)
	await _scatta("pastello", 12)
	if OS.get_environment("SOLO") != "":
		return
	var p := regia._punto_di(&"rapide_ciabattine")
	p.partito.emit()
	_da(casa.to_global(Vector3(35.6, -0.8, 6.2)), p.global_position)
	await _scatta("ciabatte_lontano", 12)
	_da(casa.to_global(RegiaZone.CIABATTE + Vector3(-2.6, 0.0, -1.5)), p.global_position + Vector3(0, -0.1, 0))
	g.water_pack.view_model.visible = false
	Corpo.di(g).visible = false
	await _scatta("ciabatte_vicino", 10)


func _lente() -> void:
	var r: Node3D = await _carica(["Sala/Architettura", "Gioco/EnigmaAcquari/AcquarioGiallo"], 8.0)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	var c := r.get_node(^"Regia/Colpo9Lente") as ColpoLente
	c.scena_di_prova(g)
	g.set_physics_process(false)
	if g.water_pack.view_model and OS.get_environment("SENZA") != "":
		g.water_pack.view_model.visible = false
		Corpo.di(g).visible = false
	ps.accendi(g.global_position, c.acquario.global_position)
	c.prova()
	for k in 4:
		c._cresce = [0.12, 0.45, 1.0, 1.0][k]
		if k == 3:
			c._batte = 1.0
		await _scatta("lente_%d" % (k + 1), 12 if k == 0 else (1 if k == 3 else 6))
		print("SCATTO occhio visibile %s in_corso %s cresce %.2f ing %s pelo %s da %s cam %s" % [c._occhio.visible, c.in_corso, c._cresce, Vista.ingombro(c._occhio), c._mat.get_shader_parameter(&"pelo"), c._da, g.camera.global_position])


func _sonno() -> void:
	var r: Node3D = await _carica(["Interni"], 11.0)
	var c := r.get_node(^"Regia/ColpoSonno") as ColpoSonno
	g.teleport(Vector3(-2.7, 0.02, 31.5), 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	ps.accendi(g.global_position, g.global_position)
	c.prova()
	c._t = 4.0
	c._dorme(g)
	ps.sempre.append(c)
	await _scatta("sonno_0_chiusi", 4)
	c._t = 3.0
	c._apre(g)
	c._palpebre.visible = false
	c.fase = ColpoSonno.Fase.DORME
	c._t = -100.0
	await _scatta("sonno_1_apre", 16)
	if OS.get_environment("CONFRONTO") != "":
		# (i preset basso e medio non hanno il VoxelGI, e le sonde degli interni spengono la luce d'ambiente: la stessa cosa col cielo)
		for n in r.find_children("*", "ReflectionProbe", true, false):
			(n as ReflectionProbe).ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
		await _scatta("sonno_2_ambiente", 16)
