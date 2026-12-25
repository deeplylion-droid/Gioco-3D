class_name CopioneApertura
extends Node
## Il copione dei primi dieci minuti: una lista sola di istanti e battute (docs/visione/reparti/apertura.md, 2 e 3.12).
## Non fa niente da sé: chi sa fare una battuta la prende con [method su], e il copione la chiama all'istante giusto.
## Una battuta che nessuno ha preso passa in silenzio: così il copione gira intero anche coi pezzi che mancano.
##
## I tempi di un atto sono in secondi dal suo inizio. L'atto RISVEGLIO parte dal clic su «Nuova partita» e attraversa il
## cambio di scena (chi lo fa ripartire nella sala passa il tempo già passato ad [method avvia]); gli altri partono dal
## posto (la soglia, la fine del silenzio).
##   var c := CopioneApertura.new(); add_child(c)
##   c.su(&"occhi", _apri_gli_occhi)
##   c.avvia(CopioneApertura.RISVEGLIO, 52.0)

signal battuta(id: StringName, t: float)
signal atto_finito(atto: StringName)

const RISVEGLIO := &"risveglio"
const SOGLIA := &"soglia"
const TRAVERSATA := &"traversata"
const DOPO := &"dopo"

## [istante, battuta, che cosa succede]. Solo qui si cambiano i tempi dell'apertura.
const ATTI := {
	RISVEGLIO: [
		[0.0, &"crepa", "la crepa del menu, si affonda verso il televisore; la sala comincia a caricarsi"],
		[4.0, &"spot", "lo spot, inquadrature 1-4"],
		[23.0, &"spot_bagnino", "il bagnino: tre spinte e un fiato"],
		[27.0, &"spot_festa", "sei cappellini di spalle e la settima sedia"],
		[40.0, &"spot_guasto", "quattro fotogrammi: i cappellini voltati"],
		[46.0, &"spot_occhio", "l'occhio; la sigla si ferma alla sesta nota"],
		[51.0, &"riga", "la riga bianca si inclina, diventa un punto, il punto muore"],
		[52.6, &"nero", "l'unico nero: tre secondi, qualcuno canticchia sei note a bocca chiusa"],
		[55.6, &"occhi", "la prima luce è rosa e ti tiene il polso; primo comando: lo sguardo"],
		[57.0, &"nastro_lascia", "il nastro lascia un dito alla volta e se ne va in mezzo a due piedi grandi"],
		[61.0, &"lampo_1", "nel vetro spento, a 2,8 metri"],
		[63.0, &"lampo_2", "a 1,7"],
		[65.5, &"lampo_3", "a 0,6"],
		[66.5, &"fiato", "sul vetro un alone di fiato che non è il tuo"],
		[67.6, &"spalla", "una mano ti gira sulla schiena; il televisore si crepa"],
		[68.0, &"bagnino", "il soccorso dello squalo"],
		[76.0, &"lama", "lei chiama: una lama d'acqua con la luce dentro, da sotto la porta"],
		[81.5, &"porta", "la porta sbatte, l'acqua si ritira"],
		[85.0, &"in_piedi", "il primo passo ti rimette in piedi: tutti i comandi"],
		[125.0, &"si_respira_finito", "finiti i quaranta secondi in cui non succede niente"],
	],
	SOGLIA: [
		[0.0, &"serranda_cade", "la serranda cade alle tue spalle"],
		[0.25, &"eco", "l'eco torna dal muro in fondo"],
		[2.0, &"lampo_nord", "il lampo da nord: la cupola capovolta nella pozza; lei guarda in su"],
		[3.2, &"tuono", "il tuono fa suonare il vetro"],
		[4.5, &"neon", "i quattro neon in fondo provano ad accendersi"],
		[7.0, &"lampione", "il lampione le accende il viso"],
		[13.0, &"silenzio", "sei secondi senza un suono"],
		[19.0, &"traversata", "adesso (o appena la cupola è in vista)"],
	],
	TRAVERSATA: [
		[0.0, &"onda_avvisa", "le colonne di pioggia si assottigliano; le lampade pendono e non tornano"],
		[1.2, &"cielo_sale", "a ovest il cielo sale: non è cielo"],
		[3.0, &"vuoto", "il pavimento manca sotto i piedi"],
		[3.5, &"colpo", "il fronte attraversa ventisei metri di vetro; le rosse muoiono in fila; otto colonne di mare"],
		[6.0, &"verde", "in piedi, asciutto, in fondo al mare"],
		[8.0, &"lei_luce", "la luce arriva da ovest, e le ombre delle costole camminano"],
		[12.0, &"lei_canta", "i nove nastri strisciano sul vetro: sei note"],
		[15.6, &"niente", "la sesta nota muore: mezzo secondo di niente"],
		[16.1, &"esce", "la luce cade nella colonna; la punta di un nastro volta la bambola"],
		[18.6, &"punta", "la punta si volta verso di te"],
		[19.1, &"lampo", "il mare scola, la colonna si spezza, la nave si raddrizza"],
		[21.0, &"fine", "gocce, poi pioggia"],
	],
	DOPO: [
		[0.0, &"rosse_in_fila", "le rosse tornano una alla volta, fino al secchio gigante"],
		[0.0, &"medusine", "nella pozza quindici lucine"],
		[0.0, &"impronte", "sul bordo sei paia di impronte, e in mezzo lo spazio per un altro"],
		[9.0, &"si_gioca", "da qui comanda il regista: niente eventi per quattro minuti"],
	],
}

## Il ritorno alla sequenza della 0.6.1, tutta insieme.
static var apertura_061 := false

var atto: StringName = &""
var t := 0.0
var _prossima := 0
var _chi := {}


## Chi fa questa battuta. Più d'uno può prendere la stessa: si chiamano nell'ordine.
func su(id: StringName, fai: Callable) -> void:
	if not _chi.has(id):
		_chi[id] = []
	_chi[id].append(fai)


## Fa partire un atto, volendo già cominciato: le battute passate non si recitano, sono date per fatte.
func avvia(quale: StringName, da := 0.0) -> void:
	assert(ATTI.has(quale), "atto sconosciuto: %s" % quale)
	atto = quale
	t = da
	_prossima = 0
	while _prossima < ATTI[atto].size() and ATTI[atto][_prossima][0] < da:
		_prossima += 1
	set_process(true)
	_recita()


func ferma() -> void:
	atto = &""
	set_process(false)


static func istante(quale: StringName, id: StringName) -> float:
	for r in ATTI[quale]:
		if r[1] == id:
			return r[0]
	return NAN


func _ready() -> void:
	set_process(atto != &"")


func _process(delta: float) -> void:
	t += delta
	_recita()


func _recita() -> void:
	while atto != &"" and _prossima < ATTI[atto].size() and t >= ATTI[atto][_prossima][0]:
		var id: StringName = ATTI[atto][_prossima][1]
		_prossima += 1
		battuta.emit(id, t)
		for f: Callable in _chi.get(id, []):
			if f.is_valid():
				f.call()
	if atto != &"" and _prossima >= ATTI[atto].size():
		var finito := atto
		ferma()
		atto_finito.emit(finito)
