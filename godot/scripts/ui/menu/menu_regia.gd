class_name MenuRegia
extends RefCounted
## La regia del titolo «Il vetro»: tempi, fasi e visite, senza grafica (si prova con tests/test_menu_regia.gd). Chi la usa
## chiama [method avanza] a ogni fotogramma, [method tocco] a ogni tasto o clic e [method mosso] quando si muove il mouse,
## e legge i numeri: [member livello], [member sale], [member vita], [member campana], [member palpebra], [member fase].
##
## La regola: stare fermi fa salire l'acqua, ogni tasto la pompa via. Le voci del menu non passano mai di qui: rispondono
## sempre, in ogni fase.

signal cambia_fase(fase: Fase)
## Qualcosa da fare in quell'istante: &"lampo_vuoto", &"spunta", &"al_vetro", &"respira", &"disegna", &"bussa",
## &"se_ne_va", &"rimessa_a_posto", &"palpebra", &"quasi" (il colpo solo dei 38 secondi).
signal evento(nome: StringName)

enum Fase { BASSA, SALE, TOCCA, POSSEDUTA, GUARDA, VUOTO, SPUNTA, VETRO, RITIRA }

const LIVELLO_BASSO := 2.05
const LIVELLO_ALTO := 3.70
## Secondi da fermi: quando l'acqua comincia a salire, e i passi del copione (menu.md, sezione 2).
const T_SALE := 20.0
const T_QUASI := 39.0
const T_TOCCA := 50.0
const T_POSSEDUTA := 53.0
const T_PALPEBRA := 59.0
const T_VUOTO := 75.0
const T_SPUNTA := 83.0
const T_VETRO := 90.0
const T_RESPIRA := 95.0
const T_DISEGNA := 96.5
const T_BUSSA := 104.0
## La marea (m/s) e la pompa.
const SALITA := 0.03
const POMPA := 0.6
## Quanto la luce le sale oltre il pelo (m) e in quanti secondi.
const SALE_ALTEZZA := 0.9
const SALE_TEMPO := 4.0
const CAMPANA_SPENTA := 0.05
const CAMPANA_PIENA := 0.7
## Quanto resta ferma la marea dopo un movimento del mouse (s).
const PAUSA_MOUSE := 1.2
## In quanto lei scivola giù dal vetro (s).
const SCIVOLA := 1.0

## Le visite a caso con i loro pesi (somma 100) e quelle di stato, dalla più forte.
const PESI := {&"normale": 58.0, &"di_spalle": 10.0, &"conta": 9.0, &"pinna": 8.0, &"ciambella": 7.0, &"blackout": 5.0,
		&"1997": 2.0, &"gia_al_vetro": 1.0}
const STATI: Array[StringName] = [&"avvio_sicuro", &"alba", &"ritorno", &"festa", &"alghe"]
## Le visite che questa versione sa mostrare; le altre diventano la normale. Le aggiunge chi le costruisce.
static var pronte: Array[StringName] = [&"normale", &"alba", &"ritorno"]

var livello := LIVELLO_BASSO
var sale := 0.0
var vita := 1.0
var campana := CAMPANA_SPENTA
## 0 aperta, 1 chiusa.
var palpebra := 0.0
var fase := Fase.BASSA
## Secondi da fermi (dall'ultimo tasto).
var fermo := 0.0
## Con «Menu tranquillo» la marea non sale; di notte, se dorme, neppure.
var marea := true
var _pausa := 0.0
var _ritira := 0.0
var _era_al_vetro := false
var _era_via := false
var _fatti := {}


func avanza(dt: float) -> void:
	if fase == Fase.RITIRA:
		_avanza_ritirata(dt)
		return
	if not marea:
		return
	_pausa = maxf(_pausa - dt, 0.0)
	# col mouse che si muove l'acqua aspetta, finché non l'ha presa
	if _pausa > 0.0 and fermo < T_TOCCA:
		return
	fermo += dt
	livello = clampf(LIVELLO_BASSO + maxf(fermo - T_SALE, 0.0) * SALITA, LIVELLO_BASSO, LIVELLO_ALTO)
	sale = SALE_ALTEZZA * smoothstep(0.0, 1.0, (fermo - T_POSSEDUTA) / SALE_TEMPO)
	vita = 1.0 + 0.6 * smoothstep(T_TOCCA, T_POSSEDUTA + SALE_TEMPO, fermo)
	campana = lerpf(CAMPANA_SPENTA, CAMPANA_PIENA, smoothstep(0.0, 1.0, (fermo - T_POSSEDUTA - 2.0) / 3.0))
	palpebra = _palpebra(fermo - T_PALPEBRA)
	_una_volta(&"quasi", T_QUASI)
	_una_volta(&"palpebra", T_PALPEBRA)
	_una_volta(&"lampo_vuoto", T_VUOTO)
	_una_volta(&"spunta", T_SPUNTA)
	_una_volta(&"al_vetro", T_VETRO)
	_una_volta(&"respira", T_RESPIRA)
	_una_volta(&"disegna", T_DISEGNA)
	_una_volta(&"bussa", T_BUSSA)
	_metti(_fase_a(fermo))


## Un tasto, un clic, la croce del joypad: la pompa. Da qualunque punto lei torna al suo posto.
func tocco() -> void:
	if fase == Fase.RITIRA:
		return
	if fase == Fase.BASSA:
		fermo = 0.0
		_fatti.clear()
		return
	_era_al_vetro = fase == Fase.SPUNTA or fase == Fase.VETRO
	_era_via = _era_al_vetro or fase == Fase.VUOTO
	_ritira = 0.0
	_metti(Fase.RITIRA)
	if _era_al_vetro:
		evento.emit(&"se_ne_va")


## Il mouse si muove (o la levetta): la marea aspetta un momento. Non la pompa via.
func mosso() -> void:
	_pausa = PAUSA_MOUSE


func al_vetro() -> bool:
	return fase == Fase.SPUNTA or fase == Fase.VETRO


## Il piedistallo è vuoto: lei è via o è al vetro.
func piedistallo_vuoto() -> bool:
	return fase == Fase.VUOTO or al_vetro() or (fase == Fase.RITIRA and _era_via)


## Per le prove e per F9: salta a quei secondi di immobilità.
func salta_a(secondi: float) -> void:
	_pausa = 0.0
	fase = Fase.BASSA if fase == Fase.RITIRA else fase
	while fermo < secondi:
		avanza(minf(0.1, maxf(secondi - fermo, 0.001)))


static func _fase_a(s: float) -> Fase:
	if s < T_SALE:
		return Fase.BASSA
	if s < T_TOCCA:
		return Fase.SALE
	if s < T_POSSEDUTA:
		return Fase.TOCCA
	if s < T_PALPEBRA:
		return Fase.POSSEDUTA
	if s < T_VUOTO:
		return Fase.GUARDA
	if s < T_SPUNTA:
		return Fase.VUOTO
	if s < T_VETRO:
		return Fase.SPUNTA
	return Fase.VETRO


## La palpebra: giù in 0,25 s, chiusa 0,6 s, su piano in 1,1 s.
static func _palpebra(s: float) -> float:
	if s <= 0.0:
		return 0.0
	if s < 0.25:
		return s / 0.25
	if s < 0.85:
		return 1.0
	return 1.0 - smoothstep(0.85, 1.95, s)


func _avanza_ritirata(dt: float) -> void:
	_ritira += dt
	livello = maxf(livello - POMPA * dt, LIVELLO_BASSO)
	sale = move_toward(sale, 0.0, dt * 1.8)
	vita = move_toward(vita, 1.0, dt)
	campana = move_toward(campana, CAMPANA_SPENTA, dt * 4.0)
	palpebra = move_toward(palpebra, 0.0, dt * 3.0)
	if _era_via and _ritira >= (SCIVOLA if _era_al_vetro else 0.0):
		_era_via = false
		_era_al_vetro = false
		evento.emit(&"rimessa_a_posto")
	if livello <= LIVELLO_BASSO and sale <= 0.0 and not _era_via and campana <= CAMPANA_SPENTA:
		fermo = 0.0
		_fatti.clear()
		_metti(Fase.BASSA)


func _una_volta(nome: StringName, quando: float) -> void:
	if fermo >= quando and not _fatti.has(nome):
		_fatti[nome] = true
		evento.emit(nome)


func _metti(f: Fase) -> void:
	if f != fase:
		fase = f
		cambia_fase.emit(f)


# --- Le visite --------------------------------------------------------------------------------------

## La visita di questo avvio. [param stato]: aperture (int, questa compresa), chiuso_male, a_meta (c'è una partita
## cominciata), capitolo_finito, giorni_via (float), ultima (StringName). La notte si somma: [method notte].
static func scegli_visita(stato: Dictionary, caso: RandomNumberGenerator) -> StringName:
	var s := visita_di_stato(stato)
	if s != &"":
		return s
	# i primi tre avvii sono fissi
	if int(stato.get("aperture", 1)) <= 3:
		return &"normale"
	return estrai(caso, stato.get("ultima", &""))


static func visita_di_stato(stato: Dictionary) -> StringName:
	var vere := {
		&"avvio_sicuro": bool(stato.get("chiuso_male", false)),
		&"alba": bool(stato.get("capitolo_finito", false)),
		&"ritorno": bool(stato.get("a_meta", false)),
		&"festa": int(stato.get("aperture", 1)) == 10,
		&"alghe": float(stato.get("giorni_via", 0.0)) >= 7.0,
	}
	for v in STATI:
		if vere[v] and (v in pronte or v == &"avvio_sicuro"):
			return v
	return &""


## Una visita a caso coi pesi di [constant PESI]; le rare mai due volte di fila. Quelle non ancora pronte valgono la
## normale.
static func estrai(caso: RandomNumberGenerator, ultima: StringName = &"") -> StringName:
	var x := caso.randf() * 100.0
	for v: StringName in PESI:
		x -= float(PESI[v])
		if x < 0.0:
			return v if v in pronte and (v == &"normale" or v != ultima) else &"normale"
	return &"normale"


## Di notte vera, dalle 0 alle 5 dell'orologio del computer: spegne lei le lampadine rosse.
static func notte(ora: int) -> bool:
	return ora >= 0 and ora < 5


## Vero dal 24 dicembre al 6 gennaio: le lucine intorno a lei (si sommano a tutto).
static func feste(mese: int, giorno: int) -> bool:
	return (mese == 12 and giorno >= 24) or (mese == 1 and giorno <= 6)
