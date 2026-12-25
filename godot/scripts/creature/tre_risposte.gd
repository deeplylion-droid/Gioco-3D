class_name TreRisposte
extends RefCounted
## Che cosa le fai con l'acqua quando è fuori: la respingi con la chiara, le restituisci la sua, o niente. Conta i litri
## arrivati in faccia, separati per acqua: vince la prima che arriva a [constant LITRI]. La usa AcquaDiLei.
##   var esito := risposte.colpita(litri, miscuglio)    # &"" ancora niente, &"respinta", &"restituita"
##   risposte.passo(delta)                              # se smetti, i litri si perdono
## I tempi delle risposte stanno qui, così sono gli stessi in tutte le zone.

const LITRI := 3.0
## Litri al secondo persi quando non la colpisci, dopo [constant PAUSA] s.
const PERDITA := 3.0
const PAUSA := 0.2
## Restituita: chiude l'occhio e beve per tanto (s); poi se ne va e l'acqua resta calma [constant CALMA_SUA] s.
const BEVE := 3.0
const CALMA_CHIARA := 20.0
const CALMA_SUA := 40.0

var chiara := 0.0
var sua := 0.0
var _da := 0.0


func azzera() -> void:
	chiara = 0.0
	sua = 0.0
	_da = 0.0


func colpita(litri: float, mix: Dictionary) -> StringName:
	_da = 0.0
	var v := WaterMix.litri(mix, litri, WaterMix.VIVA)
	sua += v
	chiara += litri - v
	if chiara >= LITRI - 0.001:
		return &"respinta"
	if sua >= LITRI - 0.001:
		return &"restituita"
	return &""


## Quanto manca alla risposta più vicina, da 0 a 1 (il mirino).
func avanzamento() -> float:
	return clampf(maxf(chiara, sua) / LITRI, 0.0, 1.0)


## Da che parte sta andando: da -1 (chiara, si ritrae) a 1 (sua, si sporge); 0 se non la colpisci. Si legge dalla prima
## goccia: un terzo del gesto arriva subito, il resto coi litri.
func verso() -> float:
	var d := sua - chiara
	return signf(d) * (0.35 + 0.65 * clampf(absf(d) / LITRI, 0.0, 1.0)) if absf(d) > 0.05 else 0.0


func passo(delta: float) -> void:
	_da += delta
	if _da > PAUSA:
		chiara = maxf(0.0, chiara - PERDITA * delta)
		sua = maxf(0.0, sua - PERDITA * delta)
