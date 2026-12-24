extends Node
## Ogni stanza ha una voce, ogni muro pesa. Figlio dell'autoload Audio (Audio.stanze).
##
## La stanza di chi ascolta si riconosce dal pavimento sotto i piedi: il suo percorso nell'albero si cerca in stanze.json
## (o la meta «acustica» col nome della riga, per le zone fatte da codice). Dà il riverbero, quanta tempesta arriva
## (cielo) e come suona il pavimento quando non lo dice lui.
##
## I muri: un raggio fra chi ascolta e ogni sorgente che suona. Libero, dietro la testa (ciò che sta alle spalle è più
## scuro: basta girarsi per capire), dietro un vetro, un muro, più muri. Se c'è un varco vicino il suono arriva dal
## varco, non dal muro. Niente da mettere a mano: chi aggiunge una stanza mette la riga in stanze.json, e basta.
##
## Indietro: attive = false (un riverbero solo e nessun muro, come nella 0.6.1).

const FILE := "res://addons/audio/stanze.json"
const TRASPARENTE := &"si_vede_attraverso"
const RAGGI_PER_GIRO := 3
const PASSO := 0.05
const VENTAGLIO: Array[float] = [0.35, -0.35, 0.75, -0.75, 1.2, -1.2, 1.75, -1.75]
const VARCO_MAX := 9.0

signal cambiata(nome: StringName)

var attive := true
var dati := {}
## La riga di stanze.json in cui è chi ascolta, e il suo nome (&"" finché non si sa).
var stanza := {}
var nome: StringName = &""
## Quanta tempesta arriva qui adesso (0-1), sfumata.
var cielo := 0.0
## Il pavimento sotto i piedi: il nome della superficie se il pavimento lo dice (meta «passo» o «superficie»), o la stanza.
var pavimento: StringName = &""

var _audio: Node
var _sorgenti := {}        # id del lettore -> [lettore, stato, varco (INF: nessuno), posto vero, unit_size, valori, dietro, posto applicato]
var _t := 0.0
var _t_piedi := 0.0
var _giro := 0
var _coda := 0.86
var _damping := 0.35
var _bagnato := 0.2
var _per_collisore := {}   # id del collisore -> [riga, passo]


func prepara(audio: Node) -> void:
	_audio = audio
	dati = JSON.parse_string(FileAccess.get_file_as_string(FILE))


## Segue un lettore 3D finché suona. [param unit]: la sua unit_size.
func segui(p: AudioStreamPlayer3D, unit: float) -> void:
	if not attive:
		return
	var s := [p, &"", Vector3.INF, p.global_position, unit, [], 0.0, p.global_position]
	_sorgenti[p.get_instance_id()] = s
	_guarda(s)
	_applica(s, 1.0)


## Il nome della stanza per un pavimento (o per un nodo qualsiasi): la riga di stanze.json, vuota se non c'è.
func riga_di(n: Node) -> Dictionary:
	var a := n
	while a:
		if a.has_meta(&"acustica"):
			return riga(StringName(a.get_meta(&"acustica")))
		a = a.get_parent()
	var percorso := String(n.get_path())
	for r: Dictionary in dati["stanze"]:
		for pezzo: String in r["nodi"]:
			if percorso.contains(pezzo):
				return r
	return {}


func riga(quale: StringName) -> Dictionary:
	for r: Dictionary in dati["stanze"]:
		if r["nome"] == String(quale):
			return r
	return {}


## Per il menu, i test e le scene scritte: questa stanza, subito.
func entra(quale: StringName) -> void:
	_entra(riga(quale))
	cielo = float(stanza.get("cielo", 0.0))
	_coda = float(stanza.get("coda", _coda))
	_bagnato = float(stanza.get("bagnato", _bagnato))


## Non si sa più dove si è (cambio di scena): lo dirà il prossimo pavimento, subito e senza sfumare.
func esci() -> void:
	nome = &""
	stanza = {}


func _entra(r: Dictionary) -> void:
	if r.is_empty() or StringName(r["nome"]) == nome:
		return
	var prima := nome == &""
	stanza = r
	nome = StringName(r["nome"])
	if prima:
		cielo = float(r["cielo"])
		_coda = float(r["coda"])
		_damping = float(r["damping"])
		_bagnato = float(r["bagnato"])
	cambiata.emit(nome)


func aggiorna(delta: float) -> void:
	if not attive:
		return
	_t_piedi -= delta
	if _t_piedi <= 0.0:
		_t_piedi = 0.2
		_senti_i_piedi()
	if not stanza.is_empty():
		var k := 1.0 - exp(-3.0 * delta)
		cielo = lerpf(cielo, float(stanza["cielo"]), k)
		_coda = lerpf(_coda, float(stanza["coda"]), k)
		_damping = lerpf(_damping, float(stanza["damping"]), k)
		_bagnato = lerpf(_bagnato, float(stanza["bagnato"]), k)
	_t += delta
	if _t < PASSO:
		return
	_t = 0.0
	_audio.missaggio.stanza(_coda, _damping, _bagnato, {&"Corpo": 1.0})
	var vive := _sorgenti.keys()
	for id in vive:
		var s: Array = _sorgenti[id]
		if not is_instance_valid(s[0]) or not (s[0] as Node).is_inside_tree() \
				or not (s[0].playing or _audio._finto(s[0]) or (s[0].get_parent() is AudioLoop and s[0].get_parent().is_suonando())):
			_sorgenti.erase(id)
	vive = _sorgenti.keys()
	for i in mini(RAGGI_PER_GIRO, vive.size()):
		_guarda(_sorgenti[vive[(_giro + i) % vive.size()]])
	_giro += RAGGI_PER_GIRO
	for id in vive:
		_applica(_sorgenti[id], 0.3)


func _spazio() -> PhysicsDirectSpaceState3D:
	var v := get_viewport()
	return v.world_3d.direct_space_state if v and v.world_3d else null


func _raggio(da: Vector3, a: Vector3) -> Dictionary:
	var s := _spazio()
	if s == null or da.is_equal_approx(a):
		return {}
	return s.intersect_ray(PhysicsRayQueryParameters3D.create(da, a, 1))


func _senti_i_piedi() -> void:
	var gv: Variant = _audio._giocatore
	if not is_instance_valid(gv) or not (gv as Node3D).is_inside_tree():
		return
	var g := gv as Node3D
	var da := g.global_position + Vector3.UP * 1.0
	var h := _raggio(da, da + Vector3.DOWN * 7.0)
	if h.is_empty() or h["collider"] == null:
		return
	var c: Node = h["collider"]
	var id := c.get_instance_id()
	if not _per_collisore.has(id):
		var r := riga_di(c)
		_per_collisore[id] = [r, _superficie(c, r)]
	var v: Array = _per_collisore[id]
	pavimento = v[1]
	_entra(v[0])


static func _superficie(c: Node, r: Dictionary) -> StringName:
	var n := c
	while n:
		for m in [&"passo", &"superficie"]:
			if n.has_meta(m):
				return StringName(n.get_meta(m))
		n = n.get_parent()
	return StringName(r.get("passo", ""))


## Che cosa c'è fra chi ascolta e la sorgente.
func _guarda(s: Array) -> void:
	var p: AudioStreamPlayer3D = s[0]
	var ciclo := p.get_parent() as AudioLoop
	if ciclo:
		s[3] = ciclo.global_position
	elif p.global_position != s[7]:
		s[3] = p.global_position          # si è mossa lei (o chi la porta): è il posto vero
		s[7] = s[3]
	var orecchio: Vector3 = _audio.ascoltatore()
	var vero: Vector3 = s[3]
	var stato := _fra(orecchio, vero)
	s[2] = Vector3.INF
	s[6] = 0.0
	if stato == &"muro" or stato == &"muri":
		var v := _varco(orecchio, vero)
		if v != Vector3.INF:
			stato = &"varco"
			s[2] = v
	elif stato == &"libero":
		var cam := get_viewport().get_camera_3d()
		if cam and orecchio.distance_to(vero) > 0.8:
			var d := (vero - orecchio).normalized().dot(-cam.global_basis.z)
			s[6] = clampf((-d - 0.1) / 0.7, 0.0, 1.0)        # 0 davanti e di lato, 1 proprio dietro
	s[1] = stato


func _fra(da: Vector3, a: Vector3) -> StringName:
	var d := da.distance_to(a)
	var h := _raggio(da, a)
	# (la sorgente sta quasi sempre appena dentro al suo oggetto: un altoparlante, una grata)
	if h.is_empty() or h["position"].distance_to(a) < 0.7:
		return &"libero"
	var n: Node = h["collider"]
	while n:
		if n.is_in_group(TRASPARENTE):
			return &"vetro"
		n = n.get_parent()
	var r := _raggio(a, da)
	var spesso: float = h["position"].distance_to(r["position"]) if not r.is_empty() else d
	return &"muro" if spesso < 1.2 else &"muri"


## Un varco da cui il suono gira l'angolo: il punto da cui sembra arrivare, alla distanza vera della strada. INF se non c'è.
func _varco(da: Vector3, a: Vector3) -> Vector3:
	var v := a - da
	var piano := Vector3(v.x, 0.0, v.z)
	if piano.length() < 0.5 or absf(v.y) > 3.5:
		return Vector3.INF
	var verso := piano.normalized()
	var meglio := Vector3.INF
	var strada := INF
	for g in VENTAGLIO:
		var dir := verso.rotated(Vector3.UP, g)
		var h := _raggio(da, da + dir * VARCO_MAX)
		var fin: float = VARCO_MAX if h.is_empty() else maxf(da.distance_to(h["position"]) - 0.3, 0.0)
		for q: float in [0.35, 0.65, 1.0]:
			var m := da + dir * fin * q
			if fin * q < 0.6:
				continue
			var h2 := _raggio(m, a)
			if h2.is_empty() or h2["position"].distance_to(a) < 0.7:
				var l := fin * q + m.distance_to(a)
				if l < strada:
					strada = l
					meglio = da + dir * l
				break
	return meglio if strada < v.length() * 1.8 + 3.0 else Vector3.INF


func _applica(s: Array, k: float) -> void:
	var p: AudioStreamPlayer3D = s[0]
	var m: Dictionary = dati["muri"][String(s[1])]
	var meta := [log(float(m["taglio"])), float(m["att"]), float(m["filtro"]), float(m["db"])]
	if s[1] == &"libero" and s[6] > 0.0:
		var d: Dictionary = dati["muri"]["dietro"]
		meta = [lerpf(meta[0], log(float(d["taglio"])), s[6]), meta[1], float(d["filtro"]) * s[6], float(d["db"]) * s[6]]
	if s[5].is_empty():
		s[5] = meta.duplicate()
		p.emission_angle_enabled = true       # (cono di 0,1 gradi: chi ascolta è sempre fuori, il filtro vale sempre)
		p.emission_angle_degrees = 0.1
	var mosso := k >= 1.0
	for i in 4:
		if absf(s[5][i] - meta[i]) > 0.02:
			s[5][i] = lerpf(s[5][i], meta[i], k)
			mosso = true
	if mosso:
		_metti(p, s)
	_sposta(p, s)


func _metti(p: AudioStreamPlayer3D, s: Array) -> void:
	p.attenuation_filter_cutoff_hz = exp(s[5][0])
	p.attenuation_filter_db = s[5][1]
	p.emission_angle_filter_attenuation_db = s[5][2]
	p.unit_size = maxf(s[4] * db_to_linear(s[5][3]), 0.1)


func _sposta(p: AudioStreamPlayer3D, s: Array) -> void:
	var ciclo := p.get_parent() is AudioLoop
	if ciclo and s[2] == Vector3.INF and p.position == Vector3.ZERO:
		return
	if not ciclo and p.global_position != s[7]:
		s[3] = p.global_position          # (chi lo suona l'ha spostato: comanda lui)
	if s[2] != Vector3.INF:
		p.global_position = s[2]
	elif ciclo:
		p.position = Vector3.ZERO
	elif p.global_position != s[3]:
		p.global_position = s[3]
	s[7] = p.global_position
