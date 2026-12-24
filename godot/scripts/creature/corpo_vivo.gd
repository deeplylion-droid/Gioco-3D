class_name CorpoVivo
extends Node
## Il corpo vivo di lei: muove gli «instance uniform» di medusa_vivo.gdshaderinc (cuore, crepe, luce di dentro, capillari,
## denti che premono, pupilla) su tutte le mesh di un modello. I materiali restano uguali per tutti i corpi: niente copie, niente
## pipeline nuove. Lo crea da sé MedusaStatue quando la pelle è quella viva; si prende con [method di].
##   var c := CorpoVivo.di(medusa)
##   c.stato(&"tenera", 1.5)        # uno di STATI, in tanti secondi
##   c.mette(&"crepe", 0.9, 0.4)    # un valore solo, sopra lo stato (torna con c.lascia(&"crepe"))
##   c.pupilla_a(0.5, 0.1)          # la pupilla di forza (poi c.lascia(&"pupilla"))
## Il battito è quello di LuceDiLei, uno per tutto il gioco; "ferma" (bambola) e il fiato trattenuto lo spengono.

const STATI := {
	# la bambola: ferma, asciutta di luce; sotto, quasi niente
	&"bambola": {&"cuore": 0.0, &"luce": 0.10, &"crepe": 0.42, &"bagnato": 0.80, &"capillari": 0.0, &"preme": 0.0, &"fame": 0.0, &"pupilla": 0.95, &"vene": 0.0, &"faro": 0.35},
	&"curiosa": {&"cuore": 1.0, &"luce": 0.60, &"crepe": 0.45, &"bagnato": 0.88, &"capillari": 0.35, &"preme": 0.0, &"fame": 0.0, &"pupilla": 1.15, &"vene": 0.0, &"faro": 0.7},
	&"tenera": {&"cuore": 1.0, &"luce": 0.85, &"crepe": 0.34, &"bagnato": 0.90, &"capillari": 0.2, &"preme": 0.0, &"fame": 0.0, &"pupilla": 1.75, &"vene": 0.0, &"faro": 0.7},
	&"affamata": {&"cuore": 1.1, &"luce": 0.95, &"crepe": 0.70, &"bagnato": 0.95, &"capillari": 0.85, &"preme": 0.9, &"fame": 0.7, &"pupilla": 0.72, &"vene": 0.45, &"faro": 0.9},
	&"furiosa": {&"cuore": 1.2, &"luce": 1.30, &"crepe": 1.0, &"bagnato": 1.0, &"capillari": 1.0, &"preme": 0.0, &"fame": 1.0, &"pupilla": 0.55, &"vene": 1.0, &"faro": 1.2},
}
const SHADER_PELLE := "medusa_pelle.gdshader"
## La pupilla: si stringe in fretta, si riapre piano.
const STRINGE := 9.0
const RIAPRE := 1.1

var nome_stato: StringName = &"curiosa"
## Quanta luce le arriva nell'occhio (0..1), se qualcuno lo sa (la lanterna, il faro dello show). I lampi li vede da sola.
var abbaglio := 0.0
## Sott'acqua (0..1): i capelli si aprono e galleggiano.
var galleggia := 0.0
## I capelli che arrivano dopo (m, nello spazio del modello): li scrive il movimento secondario.
var trascina := Vector3.ZERO

## Quello che chiede il viso (VoltoLei): si somma allo stato.
var volto := {&"pupilla": 1.0, &"vene": 0.0, &"sorriso": 0.0}
## Quello che muovono i gesti (medusa_gesti.res): la palpebra (0 aperta, 1 chiusa) e l'occhio a mezzaluna.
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

var _mesh: Array[GeometryInstance3D] = []
var _ora := {}
var _da := {}
var _t := 1.0
var _durata := 0.0
var _sopra := {}               # nome -> [da, a, t, durata]
var _pupilla := 1.0
var _hippus := 0.0
var _scritti := {}


static func di(chi: Node) -> CorpoVivo:
	return chi.find_child("CorpoVivo", true, false) as CorpoVivo if chi else null


## Lo mette sul modello [param istanza] se ha la pelle viva (se no null).
static func su(istanza: Node3D) -> CorpoVivo:
	var gia := istanza.get_node_or_null(^"CorpoVivo") as CorpoVivo
	if gia:
		return gia
	var corpo := istanza.find_child("Medusa", true, false) as MeshInstance3D
	var m := corpo.get_active_material(0) as ShaderMaterial if corpo and corpo.mesh else null
	if m == null or m.shader == null or not m.shader.resource_path.ends_with(SHADER_PELLE):
		return null
	var c := CorpoVivo.new()
	c.name = "CorpoVivo"
	for mi in istanza.find_children("*", "MeshInstance3D", true, false):
		c._mesh.append(mi)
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
	if _mesh.is_empty() or not is_instance_valid(_mesh[0]) or not _mesh[0].is_visible_in_tree():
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
	# la pupilla: la luce la stringe di colpo (il lampo, la lanterna), il buio la riapre piano; e da viva trema appena (l'hippus)
	_hippus += delta
	var viva := clampf(float(_ora[&"cuore"]), 0.0, 1.0)
	var luce := clampf(maxf(abbaglio, Nave.lampo_adesso * 0.8), 0.0, 1.0) * viva
	var meta := float(_ora[&"pupilla"]) * float(volto.pupilla) * lerpf(1.0, 0.52, luce) + 0.030 * viva * sin(_hippus * 2.3) * sin(_hippus * 0.71)
	_pupilla = lerpf(_pupilla, meta, 1.0 - exp(-delta * (STRINGE if meta < _pupilla else RIAPRE))) if not _sopra.has(&"pupilla") else meta
	_metti(&"fase", LuceDiLei.fase())
	_metti(&"bpm", LuceDiLei.battiti)
	_metti(&"pupilla", _pupilla)
	_metti(&"galleggia", galleggia)
	_metti(&"sorriso", maxf(volto.sorriso, sorriso_clip))
	_metti(&"vene", maxf(_ora[&"vene"], volto.vene))
	if _scritti.get(&"trascina") != trascina:
		_scritti[&"trascina"] = trascina
		for m in _mesh:
			m.set_instance_shader_parameter(&"trascina", trascina)
	for k in _ora:
		if k != &"pupilla" and k != &"vene":
			_metti(k, float(_ora[k]) * (LuceDiLei.fiato if k == &"cuore" else 1.0))


func _metti(k: StringName, v: float) -> void:
	if absf(float(_scritti.get(k, -99.0)) - v) < 0.0015:
		return
	_scritti[k] = v
	for m in _mesh:
		m.set_instance_shader_parameter(k, v)
