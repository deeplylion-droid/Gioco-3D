class_name ArrivaDalloScivolo
extends Node3D
## Lei arriva dallo scivolo (docs/visione/reparti/sala.md, intervento 5). Nella sala al buio, prima del nascondino: due
## secondi di nero, un colpo in alto a destra, e dentro la plastica dello scivolo rosso una luce con un'ombra lunga, le
## braccia avanti, che scende verso di te. In fondo mancano tre metri: cade nella vasca. Non è venuta a prenderti: è
## venuta a giocare. Dopo il nascondino ti passa sopra la testa nel tubo turchese, e adesso è davanti.
## La luce è la sua sola ([AcquaDiLei]): i tubi pieni d'acqua entrano in acque_extra, quindi il rosa non mente. Qui le si dà
## l'ombra (le palme e i giocattoli girano per tutta la stanza) e la si mette un metro sotto l'asse, dove illumina la sala.
## Chi conduce ([LeiSalaAlBuio]) chiama [method comincia] e [method sopra_di_te] e a ogni passo [method passo], finché è vero.
## Indietro: ArrivaDalloScivolo.gioco = false.

## Per l'audio, coi suoni al loro posto: &"toc" (parte), &"plastica" (il tubo flette, a ogni giunto), &"vuoto" (la bocca, tre
## decimi senza niente), &"tonfo", &"ride", &"bussa" (risponde allo sparo).
signal succede(cosa: StringName, dove: Vector3)
signal arrivata

enum Fase { FERMA, NERO, ROSSO, CADE, RIDE, TURCHESE }

const NERO := 2.0
const VELOCITA := 7.7
const VELOCITA_SOPRA := 5.0
const CADUTA := 0.62
const RISATA := 1.6
## Ogni quanti metri un giunto (tools/blender/sala_vene.py, MODULO).
const GIUNTO := 3.2
const ENERGIA := 7.0
const PORTATA := 13.0

## Nei test e negli scatti (--script) è spento, come il Regista e la nave: chi lo vuole lo accende.
## (Non nel valore della static var: gira quando la classe si carica, anche nel thread.)
static var gioco := true
## Nei test vale solo se il test l'ha acceso da sé (gioco_nei_test).
static var gioco_nei_test := false

var fase := Fase.FERMA
var cielo: CieloSala
var acqua: AcquaDiLei
var metri := 0.0
var _t := 0.0
var _giunto := 0
var _pelo := 0.0
var _poi := Callable()
var _extra_prima: Array[AABB] = []
var _luce: OmniLight3D
var _schizzo: SchizzoTuffo


func _ready() -> void:
	_luce = OmniLight3D.new()
	_luce.name = "LuceNelloScivolo"
	_luce.omni_range = PORTATA
	_luce.omni_attenuation = 0.85
	_luce.light_size = 0.15
	_luce.shadow_enabled = true
	_luce.shadow_bias = 0.04
	_luce.set_meta(&"grafica_priorita_ombra", 0)
	_luce.light_bake_mode = Light3D.BAKE_DISABLED
	_luce.light_volumetric_fog_energy = 0.35
	_luce.set_meta(&"risveglio_ignora", true)
	_luce.visible = false
	add_child(_luce)


func in_corso() -> bool:
	return fase != Fase.FERMA


## Comincia la discesa. [param pelo]: la quota dell'acqua della vasca dove cade. Falso se adesso lei non può essere qui.
func comincia(a: AcquaDiLei, pelo: float) -> bool:
	if not _si_puo(a):
		return false
	_pelo = pelo
	_t = 0.0
	fase = Fase.NERO
	return true


## Ti passa sopra la testa, nel turchese; alla fine [param poi] (l'avviso della fossa).
func sopra_di_te(a: AcquaDiLei, poi: Callable) -> bool:
	if not _si_puo(a) or not _parti(cielo.curva_turchese, VELOCITA_SOPRA):
		return false
	_poi = poi
	fase = Fase.TURCHESE
	return true


func _si_puo(a: AcquaDiLei) -> bool:
	if cielo == null:
		cielo = get_tree().get_first_node_in_group(&"cielo_sala") as CieloSala
	acqua = a
	return gioco and (gioco_nei_test or not OS.get_cmdline_args().has("--script")) and fase == Fase.FERMA and cielo != null and cielo.attivo and a != null \
			and a.fase == AcquaDiLei.Fase.LONTANA and a.puo_venire()


## Lei in un tubo: la luce di [AcquaDiLei] ci corre dentro (accesa e propria), quella con l'ombra la segue.
func _parti(c: Curve3D, velocita: float) -> bool:
	var punti := PackedVector3Array()
	_extra_prima = acqua.acque_extra
	var pieni: Array[AABB] = []
	var lunga := c.get_baked_length()
	var n := int(lunga / 1.0)
	for i in n + 1:
		var q := c.sample_baked(lunga * i / n, true)
		punti.append(q)
		pieni.append(AABB(q - Vector3.ONE * 0.9, Vector3.ONE * 1.8))
	acqua.acque_extra = pieni
	if acqua.in_giro():
		acqua.lascia()
	if not acqua.percorri(punti, velocita, null, 0.0):
		acqua.acque_extra = _extra_prima
		return false
	metri = 0.0
	_giunto = 0
	_t = 0.0
	return true


## Un passo di fisica. Vero finché la scena è sua.
func passo(delta: float) -> bool:
	if fase == Fase.FERMA:
		return false
	_t += delta
	match fase:
		Fase.NERO:
			if _t >= NERO:
				if _parti(cielo.curva_rossa, VELOCITA):
					fase = Fase.ROSSO
					cielo.acqua_negli_scivoli(1.0)
					succede.emit(&"toc", cielo.curva_rossa.sample_baked(0.6))
				else:
					ferma()
		Fase.ROSSO, Fase.TURCHESE:
			_scorri(delta)
		Fase.CADE:
			var k := _t / CADUTA
			var bocca := cielo.curva_rossa.sample_baked(cielo.curva_rossa.get_baked_length())
			_luce.global_position = Vector3(bocca.x - 0.55 * k, lerpf(bocca.y, _pelo - 0.4, k * k), bocca.z - 0.65 * k)
			_luce.light_energy = ENERGIA * 0.8
			if k >= 1.0:
				_tonfo()
		Fase.RIDE:
			_luce.light_energy = move_toward(_luce.light_energy, 0.0, ENERGIA * delta / 0.7)
			_luce.visible = _luce.light_energy > 0.02
			if _t >= RISATA:
				ferma()
				arrivata.emit()
	return fase != Fase.FERMA


func _scorri(delta: float) -> void:
	var rosso := fase == Fase.ROSSO
	var c := cielo.curva_rossa if rosso else cielo.curva_turchese
	var lunga := c.get_baked_length()
	metri = minf(metri + (VELOCITA if rosso else VELOCITA_SOPRA) * _spinta() * delta, lunga)
	var su := smoothstep(0.0, 0.35, _t)
	var dove := cielo.luce_nel_rosso(metri, su) if rosso else cielo.luce_nel_turchese(metri, su)
	# la luce sta appena sotto il tubo: lei è dentro, e la plastica fa da paralume
	_luce.visible = true
	_luce.light_color = LuceDiLei.colore
	_luce.light_energy = ENERGIA * su * (1.0 if rosso else 0.8)
	_luce.global_position = dove + Vector3.DOWN * 1.05
	if int(metri / GIUNTO) > _giunto:
		_giunto = int(metri / GIUNTO)
		succede.emit(&"plastica", dove)
	if metri >= lunga:
		_spegni_tubo(rosso)
		acqua.lascia()
		acqua.acque_extra = _extra_prima
		_t = 0.0
		if rosso:
			fase = Fase.CADE
			succede.emit(&"vuoto", dove)
		else:
			var poi := _poi
			ferma()
			if poi.is_valid():
				poi.call()


## Sul rosso parte piano, prende velocità in fondo: è uno scivolo.
func _spinta() -> float:
	if fase != Fase.ROSSO:
		return 1.0
	return lerpf(0.72, 1.5, pow(metri / cielo.curva_rossa.get_baked_length(), 1.4))


func _spegni_tubo(rosso: bool) -> void:
	if rosso:
		cielo.luce_nel_rosso(-100.0, 0.0)
	else:
		cielo.luce_nel_turchese(-100.0, 0.0)


func _tonfo() -> void:
	fase = Fase.RIDE
	_t = 0.0
	var dove := Vector3(_luce.global_position.x, _pelo, _luce.global_position.z)
	if _schizzo == null:
		_schizzo = SchizzoTuffo.new()
		_schizzo.top_level = true
		add_child(_schizzo)
	_schizzo.schizza(dove, 1.6)
	WaterManager.add_drop_ring(dove, 1.6)
	succede.emit(&"tonfo", dove)
	succede.emit(&"ride", dove)


## Tutto spento, com'era.
func ferma() -> void:
	if cielo and cielo.m_rosso:
		_spegni_tubo(true)
		_spegni_tubo(false)
	if acqua and is_instance_valid(acqua) and fase in [Fase.ROSSO, Fase.TURCHESE]:
		acqua.lascia()
		acqua.acque_extra = _extra_prima
	fase = Fase.FERMA
	_poi = Callable()
	_luce.visible = false
	_luce.light_energy = 0.0
