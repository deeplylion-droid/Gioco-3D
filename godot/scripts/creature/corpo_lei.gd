class_name CorpoLei
extends Node
## Quello che in lei si muove da solo, sopra le animazioni: il battito nella campana, la pupilla, le vene, il sorriso, la palpebra delle
## clip, i capelli che arrivano dopo la testa. I colori non li tocca: sono quelli dei suoi materiali. Coi valori di partenza è ferma
## com'era nella 0.6.1. Lo crea da sé MedusaStatue sui corpi bagnati (la statua del titolo e lo spot restano fermi); si prende con [method di].
##   var c := CorpoLei.di(medusa)
##   c.stato(&"tenera", 1.5)        # uno di STATI, in tanti secondi
##   c.mette(&"luce", 0.9, 0.4)     # un valore solo, sopra lo stato (torna con c.lascia(&"luce"))
##   c.pupilla_a(0.5, 0.1)          # la pupilla di forza (poi c.lascia(&"pupilla"))
## Il battito è quello di LuceDiLei, uno per tutto il gioco; «ferma» (bambola) e il fiato trattenuto lo spengono.

## Da bambola è ferma; da viva il cuore batte; furiosa ha le vene, come quando attacca. La pupilla è sempre la sua: la muovono le scene.
const STATI := {
	&"bambola": {&"cuore": 0.0, &"luce": LUCE, &"pupilla": 1.0, &"vene": 0.0},
	&"curiosa": {&"cuore": 1.0, &"luce": LUCE, &"pupilla": 1.0, &"vene": 0.0},
	&"tenera": {&"cuore": 1.0, &"luce": LUCE, &"pupilla": 1.0, &"vene": 0.0},
	&"affamata": {&"cuore": 1.0, &"luce": LUCE, &"pupilla": 1.0, &"vene": 0.0},
	&"furiosa": {&"cuore": 1.0, &"luce": LUCE, &"pupilla": 1.0, &"vene": 1.0},
}
## La luce dei canali della campana, quella di sempre (medusa_vivo.gdshaderinc).
const LUCE := 0.6
## La pupilla: si stringe in fretta, si riapre piano.
const STRINGE := 9.0
const RIAPRE := 1.1
## La pelle dei corpi vivi: quella bagnata.
const PELLE := "M_pelle_bagnata"
const DELLA_CAMPANA: Array[StringName] = [&"fase", &"bpm", &"cuore", &"luce"]
const DELL_OCCHIO: Array[StringName] = [&"pupilla", &"vene", &"sorriso"]

var nome_stato: StringName = &"curiosa"
## Quanta luce le arriva nell'occhio (0..1), se qualcuno lo sa (il faro dello show). I lampi li vede da sola.
var abbaglio := 0.0
## I capelli che arrivano dopo la testa (m, nello spazio del modello): una molla tirata dalla velocità della testa. Da bambola stanno fermi.
var trascina := Vector3.ZERO
var capelli_molli := true
const CAPELLI_MOLLA := 34.0
const CAPELLI_SMORZA := 5.0
const CAPELLI_MASSIMO := 0.12
const CAPELLI: Array[StringName] = [&"capelli_x", &"capelli_y", &"capelli_z"]

## Quello che chiede il viso (VoltoLei): si somma allo stato.
var volto := {&"pupilla": 1.0, &"vene": 0.0, &"sorriso": 0.0}
## Quello che muovono i gesti (medusa_gesti.res): la palpebra (0 aperta, 1 chiusa) e l'occhio a mezzaluna. Se la clip dopo non li muove
## tornano a zero da soli: chi scivola sotto a occhio chiuso, quando riesce lo riapre.
var palpebra_clip := 0.0:
	set(v):
		if v != palpebra_clip and is_instance_valid(_medusa):
			_medusa._imposta_chiusura(v)
			_medusa._occhio_dritto(1.0 if v > 0.001 else 0.0, 0.08)
		palpebra_clip = v
var sorriso_clip := 0.0
var _medusa: MedusaStatue
## Lo stato segue l'umore della sua mente (Lei). La furia no: la chiede chi la fa attaccare (attacca, il tunnel).
var segue_umore := true

const DI_UMORE := {CervelloLei.Umore.BAMBOLA: &"bambola", CervelloLei.Umore.CURIOSA: &"curiosa", CervelloLei.Umore.COMPAGNA: &"tenera",
	CervelloLei.Umore.SOLA: &"tenera", CervelloLei.Umore.DELUSA: &"affamata", CervelloLei.Umore.CACCIATRICE: &"affamata"}

var _ap: AnimationPlayer
var _clip := ""
var _clip_muove := {}         # palpebra_clip, sorriso_clip -> la clip di adesso li muove?
var _campana: MeshInstance3D
var _occhio: MeshInstance3D
var _ora := {}
var _da := {}
var _t := 1.0
var _durata := 0.0
var _sopra := {}               # nome -> [da, a, t, durata]
var _pupilla := 1.0
var _tempo := 0.0
var _scritti := {}
var _chiome: Array = []         # [mesh, le sue tre forme (numeri)]
var _sk: Skeleton3D
var _osso_testa := -1
var _testa_prima := Vector3.INF
var _cap := Vector3.ZERO
var _cap_v := Vector3.ZERO


static func di(chi: Node) -> CorpoLei:
	return chi.find_child("CorpoLei", true, false) as CorpoLei if chi else null


## Lo mette sul modello [param istanza] se è un corpo vivo, cioè bagnato (se no null).
static func su(istanza: Node3D) -> CorpoLei:
	var gia := istanza.get_node_or_null(^"CorpoLei") as CorpoLei
	if gia:
		return gia
	var corpo := istanza.find_child("Medusa", true, false) as MeshInstance3D
	var pelle := corpo.get_active_material(0) if corpo and corpo.mesh else null
	if pelle == null or pelle.resource_name != PELLE:
		return null
	var c := CorpoLei.new()
	c.name = "CorpoLei"
	c._campana = corpo
	c._occhio = istanza.find_child("Medusa_Occhio", true, false) as MeshInstance3D
	c._ap = istanza.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for nome in ["Medusa_Capelli", "Medusa_Ciocche"]:
		var m := istanza.find_child(nome, true, false) as MeshInstance3D
		var forme := CAPELLI.map(func(f: StringName) -> int: return m.find_blend_shape_by_name(f)) if m else []
		if forme.size() == 3 and not -1 in forme:
			c._chiome.append([m, forme])
	c.nome_stato = DI_UMORE.get(Lei.umore, &"curiosa")
	c._ora = (STATI[c.nome_stato] as Dictionary).duplicate()
	istanza.add_child(c)
	c._medusa = istanza.get_parent() as MedusaStatue
	return c


func _ready() -> void:
	Lei.umore_cambiato.connect(func(u: CervelloLei.Umore) -> void:
		if segue_umore and nome_stato != &"furiosa":
			stato(DI_UMORE.get(u, &"curiosa"), 1.5))


func stato(nome: StringName, secondi := 1.0) -> void:
	if not STATI.has(nome) or (nome == nome_stato and _t >= 1.0):
		return
	nome_stato = nome
	_da = _ora.duplicate()
	_t = 0.0
	_durata = maxf(secondi, 0.001)


func mette(cosa: StringName, valore: float, secondi := 0.3) -> void:
	_sopra[cosa] = [float(_ora.get(cosa, 0.0)), valore, 0.0, maxf(secondi, 0.001)]


func lascia(cosa: StringName) -> void:
	_sopra.erase(cosa)


func pupilla_a(valore: float, secondi := 0.12) -> void:
	mette(&"pupilla", valore, secondi)


func _process(delta: float) -> void:
	if not is_instance_valid(_campana) or not _campana.is_visible_in_tree():
		return
	var verso: Dictionary = STATI[nome_stato]
	if _t < 1.0:
		_t = minf(_t + delta / _durata, 1.0)
		var e := _t * _t * (3.0 - 2.0 * _t)
		for k in verso:
			_ora[k] = lerpf(_da[k], verso[k], e)
	for k in _sopra:
		var s: Array = _sopra[k]
		s[2] = minf(s[2] + delta / s[3], 1.0)
		_ora[k] = lerpf(s[0], s[1], s[2])
	if _t >= 1.0:
		for k in verso:
			if not _sopra.has(k):
				_ora[k] = move_toward(_ora[k], verso[k], delta * 1.5)
	# la pupilla: la luce la stringe di colpo (il lampo, il faro), il buio la riapre piano; e da viva trema appena
	_tempo += delta
	var viva := clampf(float(_ora[&"cuore"]), 0.0, 1.0)
	var abbaglia := clampf(maxf(abbaglio, Nave.lampo_adesso * 0.8), 0.0, 1.0) * viva
	var meta := float(_ora[&"pupilla"]) * float(volto.pupilla) * lerpf(1.0, 0.62, abbaglia) + 0.020 * viva * sin(_tempo * 2.3) * sin(_tempo * 0.71)
	_pupilla = lerpf(_pupilla, meta, 1.0 - exp(-delta * (STRINGE if meta < _pupilla else RIAPRE))) if not _sopra.has(&"pupilla") else meta
	_metti(&"fase", LuceDiLei.fase())
	_metti(&"bpm", LuceDiLei.battiti)
	_metti(&"cuore", float(_ora[&"cuore"]) * LuceDiLei.fiato)
	_metti(&"luce", float(_ora[&"luce"]))
	_metti(&"pupilla", _pupilla)
	_metti(&"vene", maxf(_ora[&"vene"], volto.vene))
	_metti(&"sorriso", maxf(volto.sorriso, sorriso_clip))
	if capelli_molli and not _chiome.is_empty():
		_capelli(delta, viva)
	if palpebra_clip > 0.0 or sorriso_clip > 0.0:
		_riapri(delta)


## La palpebra e il sorriso lasciati a metà da un gesto, se la clip che suona adesso non li muove.
func _riapri(delta: float) -> void:
	if _ap == null or not _ap.is_playing():
		return
	if _ap.current_animation != _clip:
		_clip = _ap.current_animation
		var a := _ap.get_animation(_clip)
		_clip_muove = {&"palpebra_clip": false, &"sorriso_clip": false}
		for i in a.get_track_count():
			var cosa := a.track_get_path(i).get_concatenated_subnames()
			if _clip_muove.has(cosa):
				_clip_muove[cosa] = true
	for cosa: StringName in _clip_muove:
		if not _clip_muove[cosa]:
			set(cosa, move_toward(float(get(cosa)), 0.0, delta / 0.3))


## I capelli: la testa parte e loro restano; si ferma e loro arrivano, passano e tornano (mezzo secondo).
func _capelli(delta: float, viva: float) -> void:
	if _sk == null:
		_sk = _campana.get_node_or_null(_campana.skeleton) as Skeleton3D
		_osso_testa = _sk.find_bone("testa") if _sk else -1
		if _osso_testa < 0:
			capelli_molli = false
			return
	var testa := _sk.get_bone_global_pose(_osso_testa)
	var ora := _sk.global_transform * testa.origin
	var passo := ora - _testa_prima if _testa_prima != Vector3.INF else Vector3.ZERO
	_testa_prima = ora
	if passo.length() > 1.5 or delta <= 0.0:       # un teletrasporto, una ripartenza
		_cap = Vector3.ZERO
		_cap_v = Vector3.ZERO
	else:
		# (a passi di al più 1/60 s: la molla resta stabile anche a pochi fotogrammi)
		var n := maxi(1, ceili(delta * 60.0 - 0.01))
		var h := minf(delta, 0.1) / n
		for i in n:
			_cap -= passo / n * 0.55
			_cap_v += (-_cap * CAPELLI_MOLLA - _cap_v * CAPELLI_SMORZA) * h
			_cap = (_cap + _cap_v * h).limit_length(CAPELLI_MASSIMO)
	var prima := trascina
	trascina = _sk.global_basis.orthonormalized().inverse() * _cap * viva if _cap.length() * viva > 0.0008 else Vector3.ZERO
	if trascina == prima and trascina == Vector3.ZERO:
		return
	# (le forme si sommano prima delle ossa: lo spostamento va detto com'è per la testa a riposo)
	var q := (testa.basis * _sk.get_bone_global_rest(_osso_testa).basis.inverse()).orthonormalized().inverse() * trascina
	for c: Array in _chiome:
		for a in 3:
			(c[0] as MeshInstance3D).set_blend_shape_value(c[1][a], q[a])


func _metti(k: StringName, v: float) -> void:
	if absf(float(_scritti.get(k, -99.0)) - v) < 0.0015:
		return
	_scritti[k] = v
	var m := _campana if k in DELLA_CAMPANA else _occhio
	if is_instance_valid(m):
		m.set_instance_shader_parameter(k, v)
