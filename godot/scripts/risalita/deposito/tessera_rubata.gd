class_name TesseraRubata
extends Node3D
## Il furto della tessera (tecnici_tessera.md, 8) e il suo stato, che si salva: non rubata, rubata, ripresa. Sta nella sala
## anche quando il deposito non c'è, così la tessera non si perde e non si raddoppia mai: dopo ogni ripartenza l'inventario
## si rimette d'accordo con lo stato ([method _concilia]).
## A due passi dal lettore qualcosa ti urta la gamba: la tessera non c'è più, un alone basso e caldo corre lungo il muro e si
## tuffa nella bocca dello scivolo. Giù non lo raggiungi: è sempre dietro la prossima pila, e la sua luce accende i muri da
## dentro. Se ti fermi, un sonaglio dalla parte giusta.

signal rubata
signal ripresa

enum Stato { DA_RUBARE, RUBATA, RIPRESA }

const TESSERA := &"keycard"
## Quanto vicino al lettore succede (m), e da dove l'agnellino sbuca (dietro la prima pila di gonfiabili).
const VICINO := 2.5
const FUGA := [Vector3(-16.9, 0, 23.0), Vector3(-16.35, 0, 25.0), Vector3(-15.6, 0, 26.9), Vector3(-16.4, 0, 28.6), Vector3(-17.8, 0, 28.8), Vector3(-19.2, 0, 28.8)]
const CORSA := 4.6
## La strada dell'alone nel deposito, dallo scivolo alla parete dei peluche: lì si spegne, perché è uno di loro.
const VIA := [Vector3(-25.6, 0, 28.8), Vector3(-26.1, 0, 26.0), Vector3(-28.8, 0, 26.0), Vector3(-28.8, 0, 29.1), Vector3(-31.4, 0, 29.2),
		Vector3(-32.95, 0, 28.75), Vector3(-34.4, 0, 29.2), Vector3(-35.6, 0, 28.6)]
const CALDO := Color(1.0, 0.62, 0.28)

## Quanto si aspetta il deposito davanti al lettore, al più (s di gioco).
const PAZIENZA := 25.0
## Il primo checkpoint dopo la porta dell'infermeria che si apre con la tessera.
const OLTRE_INFERMERIA := 145

var stato := Stato.DA_RUBARE
var _attesa := 0.0
var lettore: LettoreTessera
var scivolo: ScivoloPacchi
var stanza: DepositoPremi
## La zona è pronta (il deposito costruito): prima non si ruba niente.
var pronto := false
var _alone: OmniLight3D
var _corpo: LadroTessera
var _fuga := -1.0
var _s := 0.0
var _ferma := 0.0
var _t := 0.0
var _lunga: PackedFloat32Array = []
var _presa: Pickup


func _ready() -> void:
	add_to_group(&"persist")
	_alone = OmniLight3D.new()
	_alone.name = "Alone"
	_alone.light_color = CALDO
	_alone.omni_range = 2.6
	_alone.omni_attenuation = 1.4
	_alone.light_energy = 0.0
	_alone.visible = false
	_alone.set_meta(&"risveglio_ignora", true)
	add_child(_alone)
	var tot := 0.0
	_lunga.append(0.0)
	for i in range(1, VIA.size()):
		tot += VIA[i].distance_to(VIA[i - 1])
		_lunga.append(tot)
	CodaSala.dopo(self, _concilia)


func attacca(l: LettoreTessera) -> void:
	lettore = l
	if not l.sbloccato.is_connected(_riconta):
		l.sbloccato.connect(_riconta)
	_aggiorna_lettore()


## Lo stato e l'inventario d'accordo: rubata = non ce l'hai; ripresa e lettore ancora chiuso = ce l'hai.
func _concilia() -> void:
	if not is_inside_tree():
		return
	if lettore and lettore.aperto:
		stato = Stato.RIPRESA    # (un salvataggio di prima del deposito, o la partenza dopo la serranda)
	_aggiorna_lettore()
	var p := GameState.player
	if p == null or not is_instance_valid(p):
		pass
	elif stato == Stato.RUBATA:
		while p.has_item(TESSERA):
			p.remove_item(TESSERA)
	elif stato == Stato.RIPRESA and not (lettore and lettore.aperto) and not p.has_item(TESSERA):
		p.inventory[TESSERA] = 1
	if scivolo:
		scivolo.aperto = stato == Stato.RUBATA
	if is_instance_valid(_presa):
		if stato == Stato.RIPRESA:
			_presa.queue_free()
			_presa = null
		else:
			_accendi_presa()


## Verde: e da sotto il pavimento lei ricomincia a contare. Dieci note. Poi niente.
func _riconta() -> void:
	if stato != Stato.RIPRESA:
		return
	await get_tree().create_timer(1.6, false).timeout
	for i in 10:
		if not is_inside_tree() or GameState.is_dying:
			return
		var v := Audio.suona(&"lei_conta", Vector3(-20.5, -2.5, 23.0), -3.0) as AudioStreamPlayer3D
		if v:
			v.stream = load("res://audio/lei/lei_conta_%02d.ogg" % (i + 1)) as AudioStream
			v.play()
		await get_tree().create_timer(1.2, false).timeout


func _aggiorna_lettore() -> void:
	# (finché non succede, il lettore non si può usare: la tessera sparisce sempre prima. Ma nessuno resta mai chiuso qui:
	# senza tessera il lettore la chiede, e se il deposito non arriva entro PAZIENZA secondi la prende e apre)
	if lettore == null:
		return
	var p := GameState.player
	var ce_l_ha: bool = p != null and is_instance_valid(p) and p.has_item(TESSERA)
	var vuole: bool = stato != Stato.DA_RUBARE or not ce_l_ha or _attesa > PAZIENZA
	if lettore.enabled != vuole:
		lettore.enabled = vuole


## Per le prove e gli strumenti che cominciano dopo il deposito: la tessera è già tornata, il lettore la prende.
func gia_ripresa() -> void:
	stato = Stato.RIPRESA
	_concilia()


## La stanza c'è: la tessera è sulla sua cassa in fondo al covo, se è stata rubata e non ancora ripresa.
func entra(s: DepositoPremi) -> void:
	stanza = s
	pronto = true
	_metti_tessera()


func esce() -> void:
	stanza = null
	pronto = false
	_presa = null


func _metti_tessera() -> void:
	if stanza == null or stato == Stato.RIPRESA or is_instance_valid(_presa):
		return
	_presa = Pickup.new()
	_presa.name = "TesseraRitrovata"
	_presa.item_id = TESSERA
	_presa.item_name = "Keycard"
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.24, 0.16, 0.2)
	f.shape = b
	_presa.add_child(f)
	var q := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.0856, 0.0012, 0.054)
	q.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/tessera/texture/tessera_1.png")
	m.uv1_scale = Vector3(3, 2, 1)
	m.uv1_offset = Vector3(0, 1, 0)
	m.roughness = 0.3
	q.material_override = m
	_presa.add_child(q)
	stanza.covo.porta(_presa)
	# (lo stato lo tiene questo nodo: il Pickup non deve ricordarsi di essere stato tolto)
	_presa.remove_from_group(&"persist")
	_presa.interacted.connect(func(_chi: Node) -> void: _ripresa())
	if not stanza.covo.scesa.is_connected(_accendi_presa):
		stanza.covo.scesa.connect(_accendi_presa)
	_accendi_presa()


## Si vede se è stata rubata; si prende quando la cassetta è arrivata in fondo alla rulliera.
func _accendi_presa() -> void:
	if is_instance_valid(_presa) and stanza:
		_presa.visible = stato == Stato.RUBATA
		_presa.enabled = stato == Stato.RUBATA and stanza.covo.e_scesa()


func _ripresa() -> void:
	if stato != Stato.RUBATA:
		return
	stato = Stato.RIPRESA
	_presa = null
	if scivolo:
		scivolo.aperto = false
	_aggiorna_lettore()
	# (morendo nella conta si riparte dal covo con la tessera in tasca)
	if stanza:
		GameState.reach_checkpoint(stanza.checkpoint_tessera)
	ripresa.emit()


func _process(delta: float) -> void:
	_t += delta
	var p := GameState.player
	if p == null or not is_instance_valid(p) or GameState.is_dying:
		return
	if _fuga >= 0.0:
		_scappa(delta)
	elif stato == Stato.DA_RUBARE:
		# (la tessera apre la porta dell'infermeria: chi è oltre ce l'ha per forza. Se un salvataggio o una partenza di prova
		# non ce l'ha, gliela si rimette: mai nessuna)
		if int(GameState.snapshot.get("order", -1)) >= OLTRE_INFERMERIA and lettore and not lettore.aperto and not p.has_item(TESSERA):
			p.inventory[TESSERA] = 1
		_aggiorna_lettore()
		if lettore and lettore.aperto:
			stato = Stato.RIPRESA     # (aperto senza furto: il deposito non è mai arrivato, o era un salvataggio di prima)
			return
		_aspetta(p, delta)
	elif stato == Stato.RUBATA and stanza and p.global_position.y < -2.0:
		_guida(p, delta)
	elif stato == Stato.RIPRESA and stanza and p.global_position.y < -2.0 and not stanza.premi.spenta:
		stanza.lume("a", Vector3.ZERO, 1.0, CALDO, 0.0)
		stanza.covo.spegni()
		stanza.premi.spegni()


func _aspetta(p: Player, delta: float) -> void:
	if lettore == null or not p.has_item(TESSERA) or not p.input_enabled:
		return
	var d := lettore.global_position - p.global_position
	if Vector2(d.x, d.z).length() > VICINO or absf(d.y) > 2.0 or p.global_position.z < 20.4:
		return
	if not pronto or scivolo == null:
		AttesaZone.attendi(&"deposito")
		_attesa += delta
		return
	if _attesa > PAZIENZA:
		return     # (ormai il lettore è libero: niente furto a sorpresa mentre la passa)
	_ruba(p)


func _ruba(p: Player) -> void:
	stato = Stato.RUBATA
	while p.has_item(TESSERA):
		p.remove_item(TESSERA)
	_aggiorna_lettore()
	scivolo.aperto = true
	_accendi_presa()
	_fuga = 0.0
	_alone.visible = true
	_alone.light_energy = 1.8
	# l'urto alla gamba: l'occhio cede di lato e torna
	RegiaCamera.colpo(Vector3(1, 0, 0.4), 5.0, 3.0)
	p.velocity += Vector3(0.9, 0, 0.5)
	Audio.suona(&"gomma_cade", p.global_position + Vector3.UP * 0.5, 0.0)
	Audio.suona(&"sonaglio", p.global_position + Vector3(-0.6, 0.6, 0.6), 2.0)
	_corpo = LadroTessera.new()
	_corpo.name = "Ladro"
	add_child(_corpo)
	_corpo.velocita = CORSA
	_corpo.global_position = FUGA[0]
	var verso := (FUGA[1] as Vector3) - FUGA[0]
	_corpo.rotation.y = atan2(verso.x, verso.z)
	_corpo.tessera.visible = true
	var strada: Array[Vector3] = []
	for q: Vector3 in FUGA.slice(1):
		strada.append(q)
	_corpo.corri(strada)
	# (la sinistra sale con le dita chiuse su niente: squadra mani)
	var mani := Corpo.di(GameState.player) if is_instance_valid(GameState.player) else null
	if mani:
		mani.tradisce.mano_vuota()
	rubata.emit()


func _scappa(delta: float) -> void:
	_fuga += delta
	var dove: Vector3 = _corpo.global_position if is_instance_valid(_corpo) else _lungo_la_fuga(_fuga * CORSA)
	_alone.global_position = dove + Vector3.UP * 0.42
	_alone.light_energy = 1.8 * (0.8 + 0.2 * sin(_t * 21.0))
	if fmod(_fuga, 0.24) < delta:
		Audio.suona(&"zoccoli_legno", dove, 0.0)
	if dove.x < -17.7 or _fuga > 4.0:
		scivolo.sbatti(9.0)
		Audio.suona(&"impatto_lamiera", Vector3(-18.2, 1.0, ScivoloPacchi.Z), -2.0)
		Audio.suona(&"sonaglio", Vector3(-21.0, -2.0, ScivoloPacchi.Z), 0.0, 0.9)
		if is_instance_valid(_corpo):
			_corpo.queue_free()
		_corpo = null
		_alone.visible = false
		_fuga = -1.0


func _lungo_la_fuga(s: float) -> Vector3:
	for i in range(1, FUGA.size()):
		var d: float = FUGA[i].distance_to(FUGA[i - 1])
		if s < d:
			return FUGA[i - 1].lerp(FUGA[i], s / d)
		s -= d
	return FUGA[-1]


func _via(s: float) -> Vector3:
	for i in range(1, VIA.size()):
		if s <= _lunga[i]:
			return VIA[i - 1].lerp(VIA[i], (s - _lunga[i - 1]) / (_lunga[i] - _lunga[i - 1]))
	return VIA[-1]


## Quanta della [constant VIA] ha fatto chi sta in [param p].
func _strada_di(p: Vector3) -> float:
	var meglio := 0.0
	var dist := INF
	var q := Vector3(p.x, 0, p.z)
	for i in range(1, VIA.size()):
		var c := Geometry3D.get_closest_point_to_segment(q, VIA[i - 1], VIA[i])
		if c.distance_to(q) < dist:
			dist = c.distance_to(q)
			meglio = _lunga[i - 1] + c.distance_to(VIA[i - 1])
	return meglio


## L'alone che ti precede: cinque metri più avanti, sempre dietro la prossima pila; corre a scatti, si ferma, aspetta.
func _guida(p: Player, delta: float) -> void:
	var meta: float = minf(_strada_di(p.global_position) + 5.2, _lunga[-1])
	var prima := _s
	if meta > _s + 0.8 or (_ferma < 0.1 and meta > _s):
		_s = minf(meta, _s + 5.0 * delta)
	_ferma = 0.0 if _s > prima else _ferma + delta
	var dove := _via(_s) + Vector3(0, DepositoPremi.PIANO + 0.45 + absf(sin(_t * 9.0)) * 0.10 * float(_s > prima), 0)
	var arrivato: bool = _s >= _lunga[-1] - 0.01
	stanza.lume("a", dove, 1.5, CALDO, 0.0 if arrivato else 2.6 * (0.85 + 0.15 * sin(_t * 13.0)))
	_alone.visible = not arrivato
	_alone.global_position = dove
	_alone.light_energy = 0.9
	if _s > prima and fmod(_t, 0.22) < delta:
		Audio.suona(&"zoccoli_legno", dove, -3.0)
	if _ferma > 8.0:
		_ferma = 0.2
		Audio.suona(&"sonaglio", dove, 1.0)


func save_state() -> Dictionary:
	return {"stato": int(stato)}


func load_state(s: Dictionary) -> void:
	stato = clampi(int(s.get("stato", 0)), 0, Stato.RIPRESA) as Stato
	CodaSala.dopo(self, _concilia)
