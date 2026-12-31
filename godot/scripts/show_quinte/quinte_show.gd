class_name QuinteShow
extends Node3D
## Camerini, tana, teatro d'ombre e fossa (docs/visione/reparti/show_quinte.md). L'origine del nodo è il centro del bordo
## del palco: nel mondo [constant ORIGINE]. Si costruisce un passo per fotogramma con [member costruzione_a_pezzi].

const ORIGINE := Vector3(-53.5, 0.0, 30.0)
## Gli ordini dei checkpoint (fra le pozze, 148, e la serranda, 160).
const ORDINI := {"porta": 151, "tana": 152, "segno_a": 153, "segno_c": 154, "palco": 155}

@export var costruzione_a_pezzi := false
## Falso: niente spettacolo, si parte dal segno A.
@export var spettacolo := true
var costruita := false
## 0 da vedere, 1 in corso, 2 vista.
var stato_recita := 0
var sedia: Node3D
var _corpo_sedia: StaticBody3D
var _siediti: Interactable
var _seduto_ora := false
var _vicino_sedia := 0.0
var _in_platea := 0.0
var teatro: TeatroOmbre
var regola: OmbraEsca
var recita: SpettacoloOmbre
var sipario: SiparioBagnato
var camerini: CameriniShow
var dietro: DietroIlTelo
## Da qui verso est (x del mondo: la fine dei costumi) il teatro non si vede più da nessun punto, e non si disegna.
const TEATRO_SI_VEDE_DA := -39.0
var _viva_da := 0.0
## Il lumino da notte della tana (il nono): basso, sul muro di fronte ai lettini.
const LUMINO := Vector3(-43.4, 0.34, 46.05)
var _lumino: Node3D


func _ready() -> void:
	if not costruzione_a_pezzi:
		_costruisci()


func costruisci_a_pezzi() -> void:
	if not costruita:
		await _costruisci()


func _pausa() -> void:
	if costruzione_a_pezzi:
		if not is_inside_tree():
			await tree_entered
		await get_tree().process_frame
		# (anche dopo: la partenza può cambiare proprio in quel fotogramma, e il pezzo che segue chiede i posti nel mondo)
		if not is_inside_tree():
			await tree_entered


func _costruisci() -> void:
	teatro = TeatroOmbre.new()
	teatro.name = "Teatro"
	add_child(teatro)
	teatro.costruisci()
	await _pausa()
	regola = OmbraEsca.new()
	regola.name = "Regola"
	add_child(regola)
	regola.prepara(teatro)
	await _pausa()
	recita = SpettacoloOmbre.new()
	recita.name = "Spettacolo"
	add_child(recita)
	recita.prepara(teatro, regola)
	recita.finito.connect(_dopo_la_recita)
	sipario = SiparioBagnato.new()
	sipario.name = "Sipario"
	add_child(sipario)
	sipario.prepara(teatro, regola, recita)
	await _pausa()
	dietro = DietroIlTelo.new()
	dietro.name = "DietroIlTelo"
	add_child(dietro)
	dietro.costruisci()
	sipario.aperto.connect(dietro.accendi.bind(true))
	await _pausa()
	camerini = CameriniShow.new()
	camerini.name = "Camerini"
	# (i camerini sono scritti nelle coordinate del mondo)
	camerini.position = -ORIGINE
	add_child(camerini)
	camerini.costruisci()
	await _pausa()
	_aria()
	_checkpoint()
	_posto_dei_grandi()
	_zone()
	var eventi := EventiQuinte.new()
	eventi.name = "Eventi"
	eventi.position = -ORIGINE
	add_child(eventi)
	eventi.prepara(self)
	# le lampadine lontane non costano
	for n in camerini.find_children("*", "OmniLight3D", true, false):
		var o := n as OmniLight3D
		o.distance_fade_enabled = true
		o.distance_fade_begin = 13.0
		o.distance_fade_length = 4.0
		o.distance_fade_shadow = 9.0
	# (vasetti, bocche, mani, occhi, scarpine: la loro ombra non si vede, e ogni lampadina li ridisegnava sei volte)
	for g: GeometryInstance3D in camerini.find_children("*", "GeometryInstance3D", true, false):
		if g.get_aabb().size.length() * g.global_basis.get_scale().length() / sqrt(3.0) < 0.5 if g.is_inside_tree() else false:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	costruita = true


## Dove siamo, per il Regista (tensione) e per la nave (tempesta e aria).
func _zone() -> void:
	var o := ORIGINE
	# Nome, centro, misure, tempesta, aria, riposo. La tensione è quella di curva.json; la tana è l'angolo di riposo dei camerini.
	for z: Array in [[&"camerini", Vector3(-28.8, 1.6, 43.0), Vector3(24.0, 4.0, 8.6), 0.25, 0.35, false],
			[&"camerini", Vector3(-47.8, 1.4, 47.6), Vector3(13.8, 3.2, 3.6), 0.2, 0.3, true],
			[&"teatro", Vector3(-53.5, 2.4, 33.6), Vector3(17.0, 11.5, 23.6), 0.45, 0.6, false]]:
		var r := ZonaRegista.crea(z[0], (z[1] as Vector3) - o, z[2], 2.0 if z[5] else -1.0)
		r.riposo = z[5]
		if z[5]:
			r.name = "ZonaRegista_tana"
		add_child(r)
		add_child(ZonaNave.crea(&"tana" if z[5] else z[0], (z[1] as Vector3) - o, z[2], z[3], z[4]))


## Riprende dall'ordine dell'ultimo checkpoint: lo spettacolo non si rivede mai dopo una morte.
func riprendi(ordine: int) -> void:
	if ordine > ORDINI["palco"]:
		stato_recita = 2
		sipario.gia_aperto()
		dietro.accendi(true)
		return
	if ordine < ORDINI["segno_a"]:
		return
	stato_recita = 2
	sipario.chiama(false)
	_accendi_checkpoint()
	regola.comincia(0 if ordine == ORDINI["segno_a"] else (2 if ordine == ORDINI["segno_c"] else 3))
	if ordine == ORDINI["palco"]:
		sipario.comincia()


## In mezzo alla seconda fila, una sedia da grandi. Ti siedi, o ci resti vicino due secondi, o vai avanti: comincia.
func _posto_dei_grandi() -> void:
	var c := Vector3(0, TeatroOmbre.PLATEA, 11.6)
	sedia = preload("res://assets/infermeria/sedia_A.glb").instantiate() as Node3D
	sedia.name = "SediaDaGrandi"
	sedia.position = c + Vector3(0, 0, 0.12)
	sedia.rotation.y = PI
	add_child(sedia)
	# (solida: il piano e lo schienale. Da seduti è spenta, e torna quando ci si è allontanati)
	_corpo_sedia = StaticBody3D.new()
	_corpo_sedia.name = "Corpo"
	_corpo_sedia.collision_layer = Layers.WORLD
	_corpo_sedia.collision_mask = 0
	_corpo_sedia.set_meta(&"superficie", &"legno")
	for q: Array in [[Vector3(0.56, 0.48, 0.56), Vector3(0, 0.24, 0)], [Vector3(0.56, 0.56, 0.12), Vector3(0, 0.72, -0.25)]]:
		var fs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = q[0]
		fs.shape = bs
		fs.position = q[1]
		_corpo_sedia.add_child(fs)
	sedia.add_child(_corpo_sedia)
	var i := Interactable.new()
	i.name = "Siediti"
	i.add_to_group(Interactor.LARGHE)
	i.prompt = "Siediti"
	i.one_shot = true
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.6, 1.0, 0.6)
	f.shape = b
	i.add_child(f)
	i.position = c + Vector3(0, 0.5, 0.1)
	add_child(i)
	i.interacted.connect(_seduto)
	_siediti = i


func _seduto(_chi: Node) -> void:
	var p := GameState.player
	if p and is_instance_valid(p):
		_seduto_ora = true
		_corpo_sedia.collision_layer = 0
		p.accovacciato_forzato = true
		var d := to_global(Vector3(0, TeatroOmbre.PLATEA + 0.02, 11.52))
		p.global_position = d
		p.look_at_point(to_global(Vector3(0, 2.6, TeatroOmbre.TELO_Z)))
	_comincia_recita()


func _comincia_recita() -> void:
	if stato_recita != 0:
		return
	stato_recita = 1
	sipario.chiama(false)
	_siediti.enabled = false
	if spettacolo:
		recita.comincia()
	else:
		_dopo_la_recita()


func _dopo_la_recita() -> void:
	stato_recita = 2
	_alzati()
	_accendi_checkpoint()
	regola.comincia(0)


func _alzati() -> void:
	if _seduto_ora and GameState.player and is_instance_valid(GameState.player):
		GameState.player.accovacciato_forzato = false
	_seduto_ora = false


func _accendi_checkpoint() -> void:
	for n: String in ["SegnoA", "SegnoC", "Palco"]:
		(get_node("Checkpoint" + n) as Checkpoint).set_deferred(&"monitoring", true)


func _physics_process(delta: float) -> void:
	var p := GameState.player
	if not costruita:
		return
	_viva_da += delta
	# (Posa cerca il muro col raggio: serve qualche passo di fisica dopo che la zona è accesa)
	if _viva_da > 0.2 and _lumino == null:
		_lumino = LuminoNotte.metti(self, LUMINO, Vector3.BACK, 9)
		if _lumino == null:
			_lumino = Node3D.new()
			add_child(_lumino)
	if p == null or not is_instance_valid(p):
		return
	# (i primi due secondi tutto acceso: la sonda dell'aria e il riscaldamento devono vedere la sala)
	if _viva_da > 2.0:
		var si := p.global_position.x < TEATRO_SI_VEDE_DA
		if teatro.visible != si:
			for n: Node3D in [teatro, regola, recita, sipario, dietro, sedia]:
				n.visible = si
		si = si_vede_la_foresta(p.global_position)
		for k in 2:
			var c := camerini.get_node("Costumi%d" % k) as Node3D
			if c.visible != si:
				c.visible = si
	if _corpo_sedia.collision_layer == 0 and not _seduto_ora:
		var ds := p.global_position - sedia.global_position
		if Vector2(ds.x, ds.z).length() > 0.80:
			_corpo_sedia.collision_layer = Layers.WORLD
	# seduto, ci si alza camminando
	if _seduto_ora and (Input.is_action_pressed(&"move_forward") or Input.is_action_pressed(&"move_back")
			or Input.is_action_pressed(&"move_left") or Input.is_action_pressed(&"move_right")):
		_alzati()
	if stato_recita != 0:
		return
	var l := to_local(p.global_position)
	if absf(l.x) > TeatroOmbre.X or l.z > TeatroOmbre.Z1 or l.z < TeatroOmbre.Z0 or absf(l.y) > 3.0:
		return
	_vicino_sedia = _vicino_sedia + delta if Vector2(l.x, l.z - 11.6).length() < 1.3 else 0.0
	_in_platea += delta
	if _vicino_sedia > 2.0 or _in_platea > 45.0 or l.z < 3.2:
		_comincia_recita()


## La foresta dei costumi sta dietro un muro: chi sta in [param q] la vede solo attraverso il suo vano, e dove non si vede non si disegna e non fa
## ombra. (Si accendeva passata la soglia del camerino: dal corridoio la stanza sembrava vuota, e i costumi comparivano davanti agli occhi)
static func si_vede_la_foresta(q: Vector3) -> bool:
	if q.z > 43.2 or q.x < -40.5:
		return true
	if q.x > -32.0:
		return false
	# sul filo dello stipite ovest del vano, fino alla fila in fondo (z 47,08): il primo abito a est arriva a x -33,75
	var stipite := CameriniShow.VANO_X - 0.575
	return q.x + (stipite - q.x) * (47.08 - q.z) / (44.6 - q.z) < -33.6


## I riflessi del teatro: una sonda interna, se no nell'ottone e nell'acqua ci sarebbe il cielo della sala.
func _aria() -> void:
	var s := ReflectionProbe.new()
	s.name = "AriaTeatro"
	s.interior = true
	s.box_projection = true
	# (solo i riflessi, come le sonde delle stanze di prima: la luce d'ambiente è quella della sala, fredda, in tutto il gioco)
	s.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	s.intensity = 0.5
	s.size = Vector3(TeatroOmbre.X * 2.0 + 0.5, TeatroOmbre.ALTA - TeatroOmbre.FONDO + 0.4, TeatroOmbre.Z1 - TeatroOmbre.Z0 + 0.5)
	s.position = Vector3(0, (TeatroOmbre.ALTA + TeatroOmbre.FONDO) * 0.5, (TeatroOmbre.Z1 + TeatroOmbre.Z0) * 0.5)
	s.origin_offset = Vector3(0, 0.4, 3.0)
	s.max_distance = 30.0
	s.update_mode = ReflectionProbe.UPDATE_ONCE
	s.cull_mask = 0xFFFFF & ~WaterBody.WATER_LAYER
	add_child(s)


func _checkpoint() -> void:
	_un_checkpoint("Porta", ORDINI["porta"], Vector3(CameriniShow.PORTA_ARTISTI_X, 0, 40.4) - ORIGINE, Vector3(2.4, 2.2, 1.2), PI)
	_un_checkpoint("Tana", ORDINI["tana"], Vector3(-42.2, 0, 47.0) - ORIGINE, Vector3(1.6, 2.2, 2.6), PI * 0.5)
	_un_checkpoint("SegnoA", ORDINI["segno_a"], TeatroOmbre.passerella(OmbraEsca.SEGNI[0]), Vector3(1.6, 2.2, 1.6), PI * 0.0)
	_un_checkpoint("SegnoC", ORDINI["segno_c"], TeatroOmbre.passerella(OmbraEsca.SEGNI[2]), Vector3(1.8, 2.2, 1.8), 0.0)
	_un_checkpoint("Palco", ORDINI["palco"], Vector3(-3.0, 0, -1.2), Vector3(7.0, 2.2, 2.2), 0.0)


func _un_checkpoint(nome: String, ordine: int, p: Vector3, misure: Vector3, giro: float) -> Checkpoint:
	var c := Checkpoint.new()
	c.name = "Checkpoint" + nome
	c.order = ordine
	c.solo_al_buio = true
	c.position = p + Vector3(0, 1.1, 0)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = misure
	f.shape = b
	c.add_child(f)
	var m := Marker3D.new()
	m.name = "Ripartenza"
	m.position = Vector3(0, -1.08, 0)
	m.rotation.y = giro
	c.add_child(m)
	c.spawn_point = m
	add_child(c)
	if ordine >= ORDINI["segno_a"]:
		c.monitoring = false
	return c
