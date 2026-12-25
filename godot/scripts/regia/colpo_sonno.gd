class_name ColpoSonno
extends Colpo
## «Ti sei addormentato». Il giocatore posa il mouse e se ne va, in un posto sicuro. Dopo [constant QUIETO] secondi gli occhi del
## personaggio si chiudono piano, e qualcuno canticchia. Quando torna e tocca un comando si riaprono: è seduto per terra, davanti a
## lui sei giocattoli in cerchio e il settimo è lui; impronte piccole che ci girano dentro; sul guanto un cerotto che non aveva.
## Nessuno l'ha mai preso. Una volta per partita, e mai due volte nello stesso posto della storia: se non succede, non succede.
##
## Sicuro vuol dire: a terra, fermo, all'asciutto, niente regola in corso, niente lei vicina, il Regista in quiete, un metro e
## mezzo di pavimento piano davanti. Chi tocca un comando mentre gli occhi si chiudono li riapre subito, e non è successo.
## Non toglie niente: il gioco non aspetta, i comandi tornano 1,5 s dopo il primo tocco.

const QUIETO := 65.0
const SI_CHIUDONO := 6.0
const ALZATI := 1.5
## Il cerchio: il centro è davanti al giocatore, che ne chiude il giro.
const RAGGIO := 0.92
const GIOCHI := ["res://assets/fiume_lento/paperella.glb", "res://assets/fiume_lento/secchiello.glb", "res://assets/fiume_lento/pallone.glb",
	"res://assets/infermeria/orsetto_N.glb", "res://assets/fiume_lento/ciabatta.glb", "res://assets/storia_disegni/pastello.glb"]
## Il lato più lungo di ognuno (m): i modelli hanno scale diverse.
const LUNGHI := [0.24, 0.22, 0.34, 0.26, 0.21, 0.13]

enum Fase { SVEGLIO, SI_ADDORMENTA, DORME, SI_ALZA }

var fase := Fase.SVEGLIO
var _t := 0.0
var _cerca := 0.0
var _tela: CanvasLayer
var _palpebre: Palpebre
var _ninna: Node
var _tocco := false
var _yaw := 0.0
var _posa := Transform3D.IDENTITY
var _cose: Node3D


func _ready() -> void:
	super._ready()
	id = &"sonno"
	process_priority = 10


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e as InputEventMouseMotion).relative.length() < 2.0:
		return
	if e is InputEventJoypadMotion and absf((e as InputEventJoypadMotion).axis_value) < 0.35:
		return
	if e is InputEventKey or e is InputEventMouse or e is InputEventJoypadButton or e is InputEventJoypadMotion:
		_tocco = true
		if fase >= Fase.DORME:
			# (il primo tocco serve solo a svegliarsi: niente menu, niente attrezzi mentre si aprono gli occhi)
			get_viewport().set_input_as_handled()


func pronta() -> bool:
	var g := giocatore()
	if g == null or not g.input_enabled or not g.is_on_floor() or g.is_in_water(0.02) or g.is_on_ladder():
		return false
	if Regista.tensione_voluta > 4.5:      # (solo dove la storia riposa: mai in un enigma che corre, mai dove è appena passata lei)
		return false
	if g.velocity.length() > 0.05 or Regista.stato != Regista.Stato.QUIETE or Regista.tempo < 240.0:
		return false
	if Regista.lei_comanda() or RegiaCamera.occupata() or AcquaDiLei.distanza_lei(g.global_position) < 18.0:
		return false
	return _trova_posto(g)


## Da che parte guardare perché davanti ci stia il cerchio: un disco di pavimento piano e libero.
func _trova_posto(g: Player) -> bool:
	for i in 12:
		var y := g.yaw + TAU * float((i + 1) / 2) / 12.0 * (1.0 if i % 2 == 0 else -1.0)
		if _piano(g, y):
			_yaw = y
			return true
	return false


func _piano(g: Player, yaw: float) -> bool:
	var spazio := get_world_3d().direct_space_state
	var c := g.global_position + Vector3(-sin(yaw), 0.0, -cos(yaw)) * RAGGIO
	for k in 10:
		var a := TAU * k / 10.0
		for r in [RAGGIO + 0.22, RAGGIO * 0.5]:
			var p := c + Vector3(cos(a), 0.0, sin(a)) * float(r)
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.7, p + Vector3.DOWN * 0.25, Layers.WORLD | Layers.PROPS)
			q.exclude = [g.get_rid()]
			var u := spazio.intersect_ray(q)
			if u.is_empty() or absf(u.position.y - g.global_position.y) > 0.045 or (u.normal as Vector3).y < 0.97:
				return false
		var m := PhysicsRayQueryParameters3D.create(c + Vector3.UP * 0.3, c + Vector3.UP * 0.3 + Vector3(cos(a), 0.0, sin(a)) * (RAGGIO + 0.25), Layers.WORLD | Layers.PROPS)
		m.exclude = [g.get_rid()]
		if not spazio.intersect_ray(m).is_empty():
			return false
	return true


func _notification(che: int) -> void:
	# (dalla pausa o da un'altra finestra non si torna già mezzi addormentati)
	if fase < Fase.DORME and (che == NOTIFICATION_UNPAUSED or che == NOTIFICATION_APPLICATION_FOCUS_OUT):
		_tocco = true


func _process(delta: float) -> void:
	var g := giocatore()
	if g == null or not acceso or GameState.is_dying:
		return
	match fase:
		Fase.SVEGLIO:
			_t = 0.0 if _tocco else _t + delta
			_tocco = false
			if _t < QUIETO or fatto() or not Regista.attivo:
				return
			_cerca -= delta
			if _cerca <= 0.0:
				_cerca = 2.0
				if pronta():
					addormenta()
		Fase.SI_ADDORMENTA:
			_t += delta
			if _tocco or not is_instance_valid(g):
				_svegliato_prima()
			elif _t >= SI_CHIUDONO + 0.6:
				_dorme(g)
		Fase.DORME:
			_t += delta
			RegiaCamera.scena(id, _posa, 58.0)
			if _tocco and _t > 0.3:
				_apre(g)
		Fase.SI_ALZA:
			_t += delta
			var k := smoothstep(0.55, ALZATI, _t)
			var testa := Transform3D(g.get_aim_basis(), g.get_eye_position())
			if k < 1.0:
				RegiaCamera.scena(id, Transform3D(_posa.basis.slerp(testa.basis, k), _posa.origin.lerp(testa.origin, k)), lerpf(58.0, 70.0, k))
			var c := Corpo.di(g)
			if c and _t > 0.35 and _t - delta <= 0.35 and c.has_method(&"guarda_dorso"):
				c.call(&"guarda_dorso", 0.5)         # (che cos'ho sulla mano?)
			if c and _t > 1.1 and _t - delta <= 1.1:
				c.mano(Corpo.DESTRA).lascia(0.4)
			if _t >= ALZATI:
				RegiaCamera.lascia(id, 0.25)
				g.input_enabled = true
				if c:
					c.lancia(Corpo.Lancia.AUTO)
				fase = Fase.SVEGLIO
				_t = 0.0
				_tela.queue_free()
				fine()


func addormenta() -> void:
	fase = Fase.SI_ADDORMENTA
	_t = 0.0
	_tocco = false
	_tela = CanvasLayer.new()
	_tela.layer = 88
	add_child(_tela)
	_palpebre = Palpebre.new()
	_tela.add_child(_palpebre)
	_palpebre.apertura = 1.0
	_palpebre.chiudi(SI_CHIUDONO)
	_palpebre.luce_passo = 0.12
	_palpebre.luce_meta = 0.55


## Ha toccato qualcosa mentre gli occhi si chiudevano: un colpo di sonno, e basta.
func _svegliato_prima() -> void:
	fase = Fase.SVEGLIO
	_t = 0.0
	_tocco = false
	_palpebre.apri(0.35)
	var via := _tela
	get_tree().create_timer(0.6, false).timeout.connect(func(): if is_instance_valid(via): via.queue_free())


func _dorme(g: Player) -> void:
	if not _prova_ora and not Regista.chiedi_colpo(id):
		_svegliato_prima()
		return
	fase = Fase.DORME
	in_corso = true
	_t = 0.0
	_tocco = false
	g.input_enabled = false
	Cerotti.regala()
	_metti_il_cerchio(g)
	g.set_look(_yaw, deg_to_rad(-6.0))
	var avanti := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var occhio := g.global_position + Vector3.UP * 0.66 - avanti * 0.10
	_posa = Transform3D(Basis.looking_at((avanti * 1.0 + Vector3.DOWN * 0.50).normalized(), Vector3.UP).rotated(avanti, 0.07), occhio)
	RegiaCamera.scena(id, _posa, 58.0)
	var c := Corpo.di(g)
	if c:
		c.lancia(Corpo.Lancia.APPESA)
		c.mano(Corpo.DESTRA).vai(Transform3D(Corpo.base_mano(Vector3(-0.42, 0.42, -0.80), Vector3(0.10, 0.85, 0.52)), Vector3(0.12, -0.165, -0.31)), &"abbandonata" if PoseMani.esiste(&"abbandonata") else &"riposo", 0.01, true)
	_si_sente(g.global_position + avanti * RAGGIO)


## Quanto più piano del solito (dB) canta ogni volta, avvicinandosi: chi è nell'altra stanza deve credere di averla immaginata.
const VICINA := [-24.0, -17.0, -10.0, -4.0]


## A occhi chiusi: canta, da così lontano che forse no, e ogni volta più vicino; passi piccoli che ti girano intorno; sei cose
## che si posano; lo strappo. Poi più niente. Se non torni, ogni tanto ricanta, piano, e basta.
func _si_sente(centro: Vector3) -> void:
	if preload("res://addons/audio/catalogo.gd").SUONI.has(&"ninna_nanna_lontana"):
		# (28 s, le quattro volte sono già dentro: dietro un muro, nella stanza, vicina, all'orecchio)
		_ninna = Audio.suona(&"ninna_nanna_lontana")
		await aspetta(28.5)
	else:
		for db: float in VICINA:
			_ninna = Audio.suona(&"ninna_nanna", null, db)
			await aspetta(7.4)
			if fase != Fase.DORME:
				return
	for k in 12:
		if fase != Fase.DORME:
			return
		var a := TAU * k / 12.0
		Audio.suona(&"passo_bambino_muta", centro + Vector3(cos(a), 0.0, sin(a)) * RAGGIO, 0.0)
		if k % 2 == 1:
			Audio.suona(&"bagnato_a_terra", centro + Vector3(cos(a), 0.0, sin(a)) * RAGGIO, 3.0, 1.2)
		await aspetta(0.34)
	await aspetta(0.7)
	if fase == Fase.DORME:
		Audio.suona(&"cerotto_strappo")
	while fase == Fase.DORME:
		await aspetta(randf_range(70.0, 110.0))
		if fase == Fase.DORME:
			_ninna = Audio.suona(&"ninna_nanna", null, -18.0)


func _apre(_g: Player) -> void:
	fase = Fase.SI_ALZA
	_t = 0.0
	if is_instance_valid(_ninna):
		Audio.dissolvi(_ninna, 0.4)
	_palpebre.apri(0.7)


## I sei giocattoli e le impronte: restano lì, finché non si riparte.
func _metti_il_cerchio(g: Player) -> void:
	if is_instance_valid(_cose):
		_cose.queue_free()
	_cose = Node3D.new()
	_cose.name = "Girotondo"
	_cose.top_level = true
	add_child(_cose)
	var avanti := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var centro := g.global_position + avanti * RAGGIO
	var mio := atan2(-avanti.z, -avanti.x)            # l'angolo del giocatore sul cerchio
	var r := Regista.caso(id)
	for i in GIOCHI.size():
		if not ResourceLoader.exists(GIOCHI[i]):
			continue
		var a := mio + TAU * (i + 1) / 7.0
		var n := (load(GIOCHI[i]) as PackedScene).instantiate() as Node3D
		var dove := centro + Vector3(cos(a), 0.0, sin(a)) * RAGGIO
		_cose.add_child(n)
		var b := Vista.ingombro(n)
		var s: float = LUNGHI[i] / maxf(maxf(b.size.x, b.size.y), maxf(b.size.z, 0.001))
		n.scale *= s
		# (rivolti al centro, nessuno proprio dritto)
		n.global_rotation.y = atan2(centro.x - dove.x, centro.z - dove.z) + r.randf_range(-0.25, 0.25)
		b = Vista.ingombro(n)
		n.global_position += dove - Vector3(b.get_center().x, b.position.y, b.get_center().z)
	for k in 26:
		var a := mio + TAU * k / 26.0 + 0.1
		var dir := Vector3(-sin(a), 0.0, cos(a))
		var fuori := Vector3(cos(a), 0.0, sin(a))
		TiRimetteAPosto.posa_impronta(_cose, centro + fuori * (RAGGIO * 0.66 + (0.05 if k % 2 == 0 else -0.05)), dir, k % 2 == 0, 0.0, 0.9)


var _prova_ora := false


func prova() -> void:
	saltato = false
	var g := giocatore()
	if g == null or not _trova_posto(g):
		return
	_prova_ora = true
	addormenta()


func pulisci() -> void:
	if fase != Fase.SVEGLIO:
		RegiaCamera.lascia(id, 0.0)
		if is_instance_valid(_tela):
			_tela.queue_free()
	fase = Fase.SVEGLIO
