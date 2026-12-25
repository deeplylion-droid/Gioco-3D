class_name ContaLei
extends Node3D
## Adesso conta lei (tecnici_tessera.md, 11; DECISIONI.md: nascondino coi ripari). Presa la tessera, lei sale dal boccaporto
## fino alle spalle e conta, a occhio chiuso: finché conta è buio, e ci si sposta. Quando smette apre l'occhio, e la sua luce
## gira per la stanza: se fra l'occhio e te c'è un riparo, non ti trova. Poi richiude e ricomincia, e conta di meno.
## La prima volta che ti scopre fa finta di niente: guarda dall'altra parte e ricomincia. È troppo bello giocare. La seconda ti
## prende. Il getto la manda giù per un po'. Fuori dalla passerella non ti cerca più, ma continua a contare.

signal comincia
signal apre
signal scoperto(finta: bool)
signal finita

enum Stato { FERMA, SALE, CONTA, APRE, CERCA, FINTA, CHIUDE, GIU, PRESA }

## Le note di ogni giro e quanto dura una nota (s): dieci in dodici secondi, otto in otto, sei in cinque, mai meno.
const GIRI := [[10, 1.2], [8, 1.0], [6, 0.84]]
const CENTRO := Vector3(-32.9, DepositoPremi.ACQUA, 25.35)
const OCCHIO := 0.95
const CERCA := 8.0
## Per quanto (s) ti deve avere nella luce.
const SCOPRE := 0.35
const CONO := 24.0
## Dove il gioco vale: la passerella nord, e dalla parte del boccaporto.
const CAMPO := AABB(Vector3(-36.65, -5.0, 20.6), Vector3(6.2, 4.0, 9.6))

var attiva := false
var stato := Stato.FERMA
var giro := 0
var finte := 0
var acqua: AcquaDiLei
var _stanza: DepositoPremi
var _marker: Marker3D
var _faro: SpotLight3D
var _t := 0.0
var _note := 0
var _vista := 0.0
var _voci: Array[AudioStream] = []
var _verso := 0.0          # dove guarda (rad, attorno a y; 0 = verso -z)


func _ready() -> void:
	_stanza = get_parent() as DepositoPremi
	for i in 10:
		_voci.append(load("res://audio/lei/lei_conta_%02d.ogg" % (i + 1)) as AudioStream)
	_marker = Marker3D.new()
	_marker.name = "Centro"
	_marker.position = CENTRO
	add_child(_marker)
	acqua = AcquaDiLei.new()
	acqua.name = "AcquaDiLeiDeposito"
	acqua.punti_uscita = [_marker]
	acqua.pelo = DepositoPremi.ACQUA
	acqua.profondita = 4.0
	acqua.zona_raggio = 16.0
	acqua.zona_dislivello = 3.0
	acqua.chiave_zona = &"deposito"
	acqua.usa_senso = false
	add_child(acqua)
	acqua.spruzzata_giocando.connect(_spruzzata)
	_faro = SpotLight3D.new()
	_faro.name = "Sguardo"
	_faro.light_color = DepositoPremi.ROSA
	_faro.spot_range = 9.0
	_faro.spot_angle = CONO + 6.0
	_faro.spot_angle_attenuation = 0.6
	_faro.shadow_enabled = true
	_faro.shadow_normal_bias = 2.0
	_faro.light_energy = 0.0
	_faro.visible = false
	_faro.light_volumetric_fog_energy = 2.0
	_faro.position = CENTRO + Vector3.UP * OCCHIO
	_faro.set_meta(&"risveglio_ignora", true)
	add_child(_faro)


func avvia() -> void:
	if attiva:
		return
	attiva = true
	giro = 0
	_vai(Stato.SALE)
	comincia.emit()


func ferma() -> void:
	if not attiva:
		return
	attiva = false
	if acqua.fase == AcquaDiLei.Fase.AFFIORA:
		acqua.immergi(1.2)
	_vai(Stato.FERMA)
	finita.emit()


func _note_del_giro() -> int:
	return GIRI[mini(giro, GIRI.size() - 1)][0]


func _passo() -> float:
	return GIRI[mini(giro, GIRI.size() - 1)][1]


func _vai(s: Stato) -> void:
	stato = s
	_t = 0.0
	match s:
		Stato.SALE:
			var p := GameState.player
			acqua.affiora(_marker, p.global_position if p and is_instance_valid(p) else CENTRO + Vector3.LEFT, OCCHIO, "conta", 1.6)
			_palpebra(1.0, 0.05)
		Stato.CONTA:
			_note = 0
			_vista = 0.0
			_palpebra(1.0, 0.4)
		Stato.APRE:
			_palpebra(0.0, 0.5)
			_verso = _verso_di(_giocatore())
			_verso += 1.0 if randf() < 0.5 else -1.0
			apre.emit()
		Stato.FINTA:
			finte += 1
			scoperto.emit(true)
		Stato.GIU:
			if acqua.fase == AcquaDiLei.Fase.AFFIORA:
				acqua.immergi(0.5)


func _giocatore() -> Player:
	return GameState.player if GameState.player and is_instance_valid(GameState.player) else null


func _palpebra(v: float, secondi: float) -> void:
	var l: MedusaAffacciata = AcquaDiLei._lei
	if l and is_instance_valid(l) and l.volto:
		l.volto.palpebra(v, secondi)


func _verso_di(p: Node3D) -> float:
	if p == null:
		return _verso
	var d := p.global_position - CENTRO
	return atan2(-d.x, -d.z)


## Il giocatore è dove il gioco vale: sulla passerella o davanti alla parete, non nel covo e non nei canyon.
func nel_campo(p: Node3D) -> bool:
	return p != null and CAMPO.has_point(p.global_position + Vector3.UP * 0.5)


## Vero se dall'occhio si vede il giocatore: testa, petto o ginocchia, senza niente in mezzo.
func lo_vede(p: Player) -> bool:
	if not nel_campo(p):
		return false
	var o := CENTRO + Vector3.UP * OCCHIO
	var alto: float = 0.92 if p.is_crouching else 1.6
	var spazio := get_world_3d().direct_space_state
	var visti := 0
	for y in [alto, alto * 0.62, 0.35]:
		var q := PhysicsRayQueryParameters3D.create(o, p.global_position + Vector3.UP * float(y), Layers.WORLD | Layers.PROPS, [p.get_rid()])
		if spazio.intersect_ray(q).is_empty():
			visti += 1
	# (un piede che spunta non basta)
	return visti >= 2


func _physics_process(delta: float) -> void:
	if stato == Stato.FERMA:
		return
	var p := _giocatore()
	if p == null or GameState.is_dying:
		return
	_t += delta
	if p.global_position.y > -2.0 and stato != Stato.PRESA:
		ferma()
		return
	match stato:
		Stato.SALE:
			if _t > 1.7:
				_vai(Stato.CONTA)
		Stato.CONTA:
			var n := int(_t / _passo())
			if n >= _note and _note < _note_del_giro():
				_note += 1
				_nota(_note == _note_del_giro())
			if _t > _passo() * (_note_del_giro() + 0.4):
				_vai(Stato.APRE)
		Stato.APRE:
			if _t > 0.8:
				_vai(Stato.CERCA)
		Stato.CERCA:
			_cerca(p, delta)
			if stato == Stato.CERCA and _t > CERCA:
				_vai(Stato.CHIUDE)
		Stato.FINTA:
			# ti ha visto: resta un attimo di troppo, poi guarda via, come se niente fosse
			if _t > 1.1:
				_verso += delta * 1.6
			if _t > 2.6:
				_vai(Stato.CHIUDE)
		Stato.CHIUDE:
			_palpebra(1.0, 0.35)
			if _t > 0.6:
				giro += 1
				_vai(Stato.CONTA)
		Stato.GIU:
			if _t > 4.5:
				_vai(Stato.SALE)
	_luci(delta)


func _nota(ultima: bool) -> void:
	var dove := CENTRO + Vector3.UP * 0.8
	if ultima and giro == 0:
		Audio.suona(&"lei_conta_ultima", dove, 2.0)
	else:
		# (le dieci note sono dieci file, in ordine: il catalogo ne prenderebbe una a caso)
		var v := Audio.suona(&"lei_conta", dove, 1.0) as AudioStreamPlayer3D
		if v:
			v.stream = _voci[clampi(_note - 1, 0, _voci.size() - 1)]
			v.pitch_scale = 1.0
			v.play()
	_colpo = 1.0


var _colpo := 0.0


func _cerca(p: Player, delta: float) -> void:
	# la testa spazza la passerella avanti e indietro, attorno a dove crede che tu sia
	var meta := _verso_di(p)
	var spazza := sin(_t * 0.95) * 1.05
	_verso = rotate_toward(_verso, meta + spazza, delta * 1.1)
	if absf(wrapf(meta - _verso, -PI, PI)) < deg_to_rad(CONO) and lo_vede(p):
		_vista += delta
	else:
		_vista = maxf(0.0, _vista - delta * 0.5)
	if _vista > SCOPRE:
		_vista = 0.0
		if finte == 0:
			_vai(Stato.FINTA)
		else:
			_prendi()


func _prendi() -> void:
	_vai(Stato.PRESA)
	scoperto.emit(false)
	if acqua.fase == AcquaDiLei.Fase.AFFIORA and AcquaDiLei._lei:
		acqua.call(&"_prendi")
	else:
		GameState.kill_player(&"medusa")


func _spruzzata() -> void:
	if stato != Stato.PRESA and stato != Stato.FERMA:
		_vai(Stato.GIU)


## Mentre conta è quasi buio, un filo di rosa a ogni nota; mentre cerca, la luce è il suo sguardo.
func _luci(delta: float) -> void:
	_colpo = maxf(0.0, _colpo - delta * 2.2)
	var cerca := stato == Stato.CERCA or stato == Stato.FINTA or stato == Stato.PRESA
	var vuole := 9.0 if cerca else (5.0 * minf(1.0, _t / 0.8) if stato == Stato.APRE else 0.0)
	_faro.light_energy = move_toward(_faro.light_energy, vuole, delta * 22.0)
	_faro.visible = _faro.light_energy > 0.01
	_faro.rotation = Vector3(-0.02, _verso, 0)
	if _stanza:
		_stanza.passa = 0.8 if cerca else 0.25 * _colpo
		if _stanza.rosa:
			_stanza.rosa.light_energy = 1.2 if cerca else 0.35 + 1.6 * _colpo
		_stanza.lume("b", CENTRO + Vector3(4.5, 0.2, -1.6), 5.5, DepositoPremi.ROSA, 0.15 + 2.2 * _colpo)
		if _stanza.parete:
			_stanza.parete.guardano(CENTRO + Vector3.UP * OCCHIO if stato != Stato.GIU else Vector3.ZERO)
	var l: MedusaAffacciata = AcquaDiLei._lei
	if cerca and l and is_instance_valid(l) and l.is_inside_tree() and stato != Stato.PRESA:
		l.rotation.y = lerp_angle(l.rotation.y, _verso + PI, 1.0 - exp(-4.0 * delta))
