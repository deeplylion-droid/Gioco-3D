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
## «Buio. Due secondi.» Quanto resta delle rosse d'emergenza nel nero, mentre scende e in quanti secondi tornano: con le rosse
## accese il tubo era già tutto rosso, e lei dentro non si vedeva.
const ROSSE_NERO := 0.0
const ROSSE_SCENDE := 0.10
const ROSSE_TORNANO := 1.8
## La risata arriva dopo il tonfo, quando l'acqua si è quasi fermata.
const RIDE_DOPO := 0.55
## «Se spari a un tubo, bum. Due secondi, e da dentro rispondono: bum, bum.» Due volte per caricamento e mai di fila: poi è un gioco vecchio.
const RISPONDE_DOPO := 2.0
const RISPOSTE := 2
const FRA_DUE_RISPOSTE := 25.0

## Nei test e negli scatti (--script) è spento, come il Regista e la nave: chi lo vuole lo accende.
## (Non nel valore della static var: gira quando la classe si carica, anche nel thread.)
static var gioco := true
## Il nero e i suoni della scena (indietro: false, e tutto torna acceso e muto com'era).
static var nero := true
static var suoni := true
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
var _riso := false
var risposte := 0
var _attesa := -1.0
var _riposo := 0.0
var _colpi := 0
var _dove := Vector3.ZERO
var _rosse: Array = []   # [luce, energia]
var _vetri: Array = []   # [materiale, emissione]
var _quanto_rosse := 1.0
var _verso_rosse := 1.0
var _passo_rosse := 1.0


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
	succede.connect(_suona)
	set_process(false)
	process_priority = 50


func in_corso() -> bool:
	return fase != Fase.FERMA


## Comincia la discesa. [param pelo]: la quota dell'acqua della vasca dove cade. Falso se adesso lei non può essere qui.
func comincia(a: AcquaDiLei, pelo: float) -> bool:
	if not _si_puo(a):
		return false
	_pelo = pelo
	_t = 0.0
	fase = Fase.NERO
	_riso = false
	ascolta_il_getto()
	_rosse_a(ROSSE_NERO, 0.12)
	succede.emit(&"nero", global_position)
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
					_rosse_a(ROSSE_SCENDE, 1.2)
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
			if not _riso and _t >= RIDE_DOPO:
				_riso = true
				succede.emit(&"ride", Vector3(_luce.global_position.x, _pelo, _luce.global_position.z))
				_rosse_a(1.0, ROSSE_TORNANO)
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
	if _verso_rosse < 1.0:
		_rosse_a(1.0, 0.4)


# --- Il nero ---------------------------------------------------------------------------------

## Le rosse d'emergenza della sala (e i loro vetri) verso [param quanto] (0-1) in [param secondi].
func _rosse_a(quanto: float, secondi: float) -> void:
	if not nero:
		return
	if _rosse.is_empty() and _vetri.is_empty():
		if quanto >= 1.0:
			return
		_trova_le_rosse()
	_verso_rosse = quanto
	_passo_rosse = absf(quanto - _quanto_rosse) / maxf(secondi, 0.01)
	set_process(true)


func _livello() -> Node:
	var n: Node = cielo
	while n.get_parent() and n.get_parent() != get_tree().root:
		n = n.get_parent()
	return n


func _trova_le_rosse() -> void:
	var sala := cielo.get_parent() if cielo else null
	if sala == null:
		return
	# le lampade sulle uscite e le otto basse del blackout (LuciSalaRegia), che sono quelle che tingono la stanza
	for nome: String in ["luce_emergenza_*", "RossaBassa*"]:
		for l: Node in _livello().find_children(nome, "Light3D", true, false):
			if (l as Light3D).visible and (sala.is_ancestor_of(l) or l.get_parent() is LuciSalaRegia):
				_rosse.append([l, (l as Light3D).light_energy])
	var lampade := sala.find_child("sala_lampade", true, false) as MeshInstance3D
	if lampade == null or lampade.mesh == null:
		return
	for i in lampade.mesh.get_surface_count():
		var m := lampade.get_active_material(i) as BaseMaterial3D
		if m and m.emission_enabled and LookSala._emissione_rossa(m):
			_vetri.append([m, m.emission_energy_multiplier])


func _process(delta: float) -> void:
	_rispondi(delta)
	if _rosse.is_empty() and _vetri.is_empty():
		set_process(_attesa >= 0.0 or _riposo > 0.0)
		return
	_quanto_rosse = move_toward(_quanto_rosse, _verso_rosse, _passo_rosse * delta)
	_scrivi_rosse()
	# (finché non sono tornate si riscrive a ogni fotogramma, per ultimi: una delle uscite pulsa da sé)
	if _quanto_rosse >= 1.0 and _verso_rosse >= 1.0:
		_rosse.clear()
		_vetri.clear()


func _scrivi_rosse() -> void:
	for v: Array in _rosse:
		if is_instance_valid(v[0]):
			(v[0] as Light3D).light_energy = float(v[1]) * _quanto_rosse
	for v: Array in _vetri:
		(v[0] as BaseMaterial3D).emission_energy_multiplier = float(v[1]) * _quanto_rosse


## I materiali sono risorse condivise: uscendo dal livello nel nero devono tornare com'erano.
func _exit_tree() -> void:
	_quanto_rosse = 1.0
	_verso_rosse = 1.0
	_scrivi_rosse()
	_rosse.clear()
	_vetri.clear()


# --- Il tubo risponde --------------------------------------------------------------------------

## Da quando è arrivata: prima, nei tubi non c'è ancora stato nessuno.
func ascolta_il_getto() -> void:
	var p := GameState.player as Player
	if p and p.water_pack and not p.water_pack.jet_hit.is_connected(_getto):
		p.water_pack.jet_hit.connect(_getto)


func _getto(cosa: Object, punto: Vector3, _normale: Vector3) -> void:
	if not gioco or in_corso() or risposte >= RISPOSTE or _attesa >= 0.0 or _riposo > 0.0 or cielo == null:
		return
	if not (cosa is Node and (cosa as Node).has_meta(&"tubo")):
		return
	# non mentre lei è fuori dall'acqua, a un passo da te: allora non è nel tubo che ascolti
	if acqua and is_instance_valid(acqua) and acqua.fase != AcquaDiLei.Fase.LONTANA:
		return
	var c: Curve3D = cielo.curva_rossa if (cosa as Node).get_meta(&"tubo") == &"rosso" else cielo.curva_turchese
	# risponde più in su di dove hai colpito, da dentro
	_dove = c.sample_baked(maxf(c.get_closest_offset(punto) - 6.0, 1.0))
	risposte += 1
	_attesa = 0.0
	_colpi = 0
	succede.emit(&"sparo", punto)
	set_process(true)


func _rispondi(delta: float) -> void:
	_riposo = maxf(_riposo - delta, 0.0)
	if _attesa < 0.0:
		return
	_attesa += delta
	# due colpi, il secondo un po' dopo: come chi ripete quello che ha sentito
	if _attesa >= RISPONDE_DOPO + 0.42 * _colpi:
		_colpi += 1
		succede.emit(&"bussa", _dove)
		if _colpi >= 2:
			_attesa = -1.0
			_riposo = FRA_DUE_RISPOSTE


# --- I suoni ---------------------------------------------------------------------------------

## I suoni sono quelli già fatti dall'audio per i tubi e per lei: niente di nuovo.
func _suona(cosa: StringName, dove: Vector3) -> void:
	if not suoni:
		return
	match cosa:
		&"nero":
			Audio.suona(&"rele", null, -4.0, 0.7)
		&"toc":
			Audio.suona(&"giunto_tubo", dove, 6.0, 0.8)
			Audio.suona(&"gorgoglio_tubo", _luce, 2.0)
		&"plastica":
			Audio.suona(&"giunto_tubo", dove, 0.0)
			Audio.suona(&"plastica_flette", dove, 5.0)
		&"tonfo":
			Audio.suona(&"tuffo", dove, 0.0, 0.7)
		&"ride":
			Audio.suona(&"lei_risata_due", dove, 9.0, 0.85)
		&"sparo":
			Audio.suona(&"giunto_tubo", dove, 6.0, 0.62)
		&"bussa":
			Audio.suona(&"giunto_tubo", dove, 7.0, 0.7)
