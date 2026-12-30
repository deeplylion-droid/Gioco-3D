class_name RisoluzioneDinamica
extends Node
## La risoluzione che si adatta da sola: se in un punto la scheda video non ce la fa il gioco scende di un gradino, e passato il momento
## risale. È una rete per i momenti brutti, non un modo di stare su un preset troppo alto (quello lo sceglie QualitaAutomatica, e chi non ce la
## fa sta su "medio"): mai sotto 0,77, e gli effetti non li tocca. Non tocca le scelte del giocatore e non si salva: mette solo una
## riduzione sopra (Grafica.riduzione).
## - Conta il tempo della scheda video, mediato su circa un secondo; se il driver non lo dà (0) non fa niente.
## - Mai durante caricamenti, pausa, prova della qualità, schermo nero o scena senza giocatore: lì si ricomincia da capo.
## - Il cambio aspetta fino a [constant ATTESA_MOMENTO] s un momento in cui non si nota: lo sguardo che gira in fretta.
## - Risale quando al gradino sopra il fotogramma ci starebbe: il tempo di adesso per i punti in più che ci sarebbero da disegnare. Se dopo
##   essere risalita deve riscendere, non riprova per [constant RIPOSO] s, e la volta dopo per il doppio: niente avanti e indietro.

const SOGLIA_SU_MS := 19.0       ## sopra: si scende
const CI_STA_MS := 15.0          ## se al gradino sopra il fotogramma costerebbe meno di così: si risale
const TEMPO_SCENDE := 4.0
const TEMPO_RISALE := 12.0
const FRA_DUE_CAMBI := 15.0
const ATTESA_MOMENTO := 6.0
const RIPOSO := 120.0
const RIPOSO_MAX := 480.0
## Quanto dopo una risalita una discesa vuol dire «non doveva risalire».
const RISALITA_SBAGLIATA := 60.0
## Dopo un caricamento, una pausa o un cambio: il tempo di assestarsi, che non conta.
const ASSESTAMENTO := 1.0
const SCALE := [0.85, 0.77]
const NITIDEZZA := {0.85: 0.25, 0.77: 0.28}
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
var _prossimo_riposo := RIPOSO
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
	_prossimo_riposo = RIPOSO
	_vai(0)


## Ogni gradino è tutta la riduzione da mettere sopra le scelte del giocatore.
func _calcola_gradini() -> void:
	gradini = [{}]
	for s: float in SCALE:
		if s < float(Grafica.valore("scala_rendering")) - 0.01:
			var r := {"scala_rendering": s}
			if int(Grafica.valore("upscaler")) == 0:
				r["upscaler"] = 1
				r["nitidezza_fsr"] = NITIDEZZA[s]
			gradini.append(r)


## Quanto costerebbe al gradino sopra un fotogramma che adesso costa [param ms]: come i punti da disegnare. Le ombre e i triangoli non
## crescono con la risoluzione, quindi è una stima prudente.
func previsto(ms: float) -> float:
	if gradino == 0:
		return ms
	var ora := float(gradini[gradino]["scala_rendering"])
	var su := float((gradini[gradino - 1] as Dictionary).get("scala_rendering", Grafica.valore("scala_rendering")))
	return ms * (su / ora) * (su / ora)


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
	_sotto = _sotto + delta if previsto(_media) < CI_STA_MS else 0.0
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
		_riposo = _prossimo_riposo
		_prossimo_riposo = minf(_prossimo_riposo * 2.0, RIPOSO_MAX)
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
