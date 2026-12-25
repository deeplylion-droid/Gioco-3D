class_name RisoluzioneDinamica
extends Node
## La risoluzione che si adatta da sola: se la scheda video non ce la fa il gioco scende di un gradino, se avanza tempo risale
## (coordinatore, 25 dicembre, per la 0.8.0: chi ha già giocato non rifà la prova di QualitaAutomatica, e le zone sono più
## pesanti di prima). Non tocca le scelte del giocatore e non si salva: mette solo una riduzione sopra (Grafica.riduzione).
## - Conta il tempo della scheda video, mediato su circa un secondo; se il driver non lo dà (0) non fa niente.
## - Mai durante caricamenti, pausa, prova della qualità, schermo nero o scena senza giocatore: lì si ricomincia da capo.
## - Il cambio aspetta fino a [constant ATTESA_MOMENTO] s un momento in cui non si nota: lo sguardo che gira in fretta.
## - Se è appena risalita e deve riscendere, non riprova per [constant RIPOSO] s: niente avanti e indietro.

const SOGLIA_SU_MS := 22.0       ## sopra: si scende
const SOGLIA_GIU_MS := 10.0      ## sotto: si può risalire
const TEMPO_SCENDE := 4.0
const TEMPO_RISALE := 40.0
const FRA_DUE_CAMBI := 15.0
const ATTESA_MOMENTO := 6.0
const RIPOSO := 300.0
## Quanto dopo una risalita una discesa vuol dire «non doveva risalire».
const RISALITA_SBAGLIATA := 60.0
## Dopo un caricamento, una pausa o un cambio: il tempo di assestarsi, che non conta.
const ASSESTAMENTO := 1.0
const SCALE := [0.85, 0.77, 0.67]
const NITIDEZZA := {0.85: 0.25, 0.77: 0.28, 0.67: 0.3}
## Lo sguardo che gira in fretta (gradi al secondo).
const GIRA := 110.0

## Il gradino di adesso: 0 è quello che ha scelto il giocatore.
var gradino := 0
var gradini: Array[Dictionary] = [{}]
## Solo per i test: il tempo della scheda video, al posto di quello vero (senza argomenti -> ms).
var ms_finti: Callable
## Solo per i test: si può misurare adesso? (senza argomenti -> bool)
var lecito_finto: Callable
## Solo per i test: è un buon momento? (senza argomenti -> bool)
var momento_finto: Callable
signal cambiato(gradino: int)

var _media := -1.0
var _sopra := 0.0
var _sotto := 0.0
var _dal_cambio := FRA_DUE_CAMBI
var _dalla_risalita := INF
var _riposo := 0.0
var _assesta := ASSESTAMENTO
var _verso := 0          # -1 vuole scendere, 1 vuole risalire, 0 niente
var _aspetta := 0.0
var _misura := false
var _sguardo := Vector3.ZERO


func _ready() -> void:
	name = "RisoluzioneDinamica"
	process_mode = Node.PROCESS_MODE_ALWAYS
	Grafica.impostazione_cambiata.connect(_scelta_cambiata)
	_calcola_gradini()


func _exit_tree() -> void:
	_misura_scheda(false)


## Il giocatore ha cambiato qualcosa: si riparte da quello che ha scelto.
func _scelta_cambiata(chiave: String, _v: Variant) -> void:
	if chiave != "preset" and not Grafica.PRESET["alto"].has(chiave):
		return
	_calcola_gradini()
	_vai(0)


## Si comincia dal gradino [param g] (la prova di QualitaAutomatica): 2 è 0,77 e 3 è 0,67, anche se il preset parte già più in basso.
func parti_da(g: int) -> void:
	_calcola_gradini()
	var quale := 0
	if g > 0:
		for i in gradini.size():
			if is_equal_approx(float(gradini[i].get("scala_rendering", 1.0)), SCALE[g - 1]):
				quale = i
				break
	_vai(quale)


## Ogni gradino è tutta la riduzione da mettere sopra le scelte del giocatore: prima la risoluzione, poi gli effetti.
func _calcola_gradini() -> void:
	gradini = [{}]
	var r := {}
	for s: float in SCALE:
		if s < float(Grafica.valore("scala_rendering")) - 0.01:
			r = r.duplicate()
			r["scala_rendering"] = s
			if int(Grafica.valore("upscaler")) == 0:
				r["upscaler"] = 1
				r["nitidezza_fsr"] = NITIDEZZA[s]
			gradini.append(r)
	for e in [["ssil", 0], ["ssr", 1], ["nebbia", 0]]:
		if int(Grafica.valore(e[0])) > int(e[1]):
			r = r.duplicate()
			r[e[0]] = e[1]
			gradini.append(r)


func _process(delta: float) -> void:
	var accesa := bool(Grafica.valore("risoluzione_dinamica"))
	if not accesa and gradino > 0:
		_vai(0)
	if not accesa or not _lecito():
		_misura_scheda(false)
		_ricomincia()
		return
	_misura_scheda(true)
	passo(delta, _ms(), _buon_momento(delta))


## Un passo della logica: [param ms] il tempo della scheda video, [param momento] vero se adesso un cambio non si nota.
func passo(delta: float, ms: float, momento: bool) -> void:
	_dal_cambio += delta
	_dalla_risalita += delta
	_riposo = maxf(_riposo - delta, 0.0)
	if ms <= 0.0:
		return
	if _assesta > 0.0:
		_assesta -= delta
		return
	_media = ms if _media < 0.0 else lerpf(_media, ms, 1.0 - exp(-delta))
	_sopra = _sopra + delta if _media > SOGLIA_SU_MS else 0.0
	_sotto = _sotto + delta if _media < SOGLIA_GIU_MS else 0.0
	var verso := 0
	if _sopra >= TEMPO_SCENDE and gradino < gradini.size() - 1:
		verso = -1
	elif _sotto >= TEMPO_RISALE and gradino > 0 and _riposo <= 0.0:
		verso = 1
	if verso == 0 or _dal_cambio < FRA_DUE_CAMBI:
		_verso = 0
		return
	if verso != _verso:
		_verso = verso
		_aspetta = 0.0
	_aspetta += delta
	if not momento and _aspetta < ATTESA_MOMENTO:
		return
	if verso < 0 and _dalla_risalita < RISALITA_SBAGLIATA:
		_riposo = RIPOSO
	_dalla_risalita = 0.0 if verso > 0 else INF
	_vai(gradino - verso)


func _vai(g: int) -> void:
	if g == gradino:
		return
	gradino = g
	_dal_cambio = 0.0
	_ricomincia()
	Grafica.riduci(gradini[g])
	cambiato.emit(g)


func _ricomincia() -> void:
	_media = -1.0
	_sopra = 0.0
	_sotto = 0.0
	_verso = 0
	_assesta = ASSESTAMENTO


func _misura_scheda(si: bool) -> void:
	if si == _misura or not is_inside_tree():
		return
	_misura = si
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), si)


func _ms() -> float:
	if ms_finti.is_valid():
		return ms_finti.call()
	return RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())


func _lecito() -> bool:
	if lecito_finto.is_valid():
		return lecito_finto.call()
	var albero := get_tree()
	var p := GameState.player
	return not Game.is_automated() and not albero.paused and is_instance_valid(p) and p.is_inside_tree() and not GameState.is_dying \
			and not Game.caricamenti_in_corso() and not QualitaAutomatica.in_corso(albero) and not Game.uscendo \
			and Dissolvenza.schermo_libero(albero)


func _buon_momento(delta: float) -> bool:
	if momento_finto.is_valid():
		return momento_finto.call()
	var cam := get_viewport().get_camera_3d()
	if cam == null or delta <= 0.0:
		return false
	var ora := -cam.global_basis.z
	var gradi := rad_to_deg(ora.angle_to(_sguardo)) / delta if _sguardo != Vector3.ZERO else 0.0
	_sguardo = ora
	return gradi > GIRA
