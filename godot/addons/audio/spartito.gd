extends RefCounted
## Un posto solo per tutte le altezze del gioco: la coda della sigla, e la nota che manca.
##
## La sigla del parco finisce con sette note, e nel gioco se ne sentono sei: mi re, re si, sol si. La settima è un do. Lei ci
## prova e sbaglia di mezzo tono (do diesis); la suoni tu nella vasca dello show, e da lì lei la canta giusta.
## Chi fa suonare una nota (docce, pozze, pedane, campane, pompe) la prende da qui, mai scritta a mano:
##   const Spartito := preload("res://addons/audio/spartito.gd")
##   Audio.suona(nome, dove, 0.0, Spartito.tono(Spartito.coda(3)))      # la quarta delle sei
## Il controllo dei file (assets_src/audio/controllo.py) boccia qualunque suono chiuda la coda sul do.

## mi re re si sol si (MIDI).
const CODA: Array[int] = [88, 86, 86, 83, 79, 83]
const DO := 84
const DO_DIESIS := 85
## Le tre pompe e «giusto»: sol si re, l'accordo che resta appeso.
const ACCORDO: Array[int] = [79, 83, 86]
## L'altezza dei campioni intonati: suonati a tono 1 fanno questa nota.
const CAMPIONE := 84
const EVENTO := &"ultima_nota"


## La nota [param i] della coda (gira: dopo la sesta ricomincia, mai il do).
static func coda(i: int) -> int:
	return CODA[posmod(i, CODA.size())]


## La settima, come la canta lei adesso: do diesis prima dello show, do dopo.
static func settima(albero: SceneTree) -> int:
	return DO if trovata(albero) else DO_DIESIS


## Il do dello show è già suonato in questa partita?
static func trovata(albero: SceneTree) -> bool:
	var r := albero.root.get_node_or_null(^"Regista")
	return r != null and bool(r.call(&"visto", EVENTO))


## Lo show l'ha suonata: da adesso la coda si può chiudere. (La memoria del Regista va nei salvataggi.)
static func trova(albero: SceneTree) -> void:
	var r := albero.root.get_node_or_null(^"Regista")
	if r and not trovata(albero):
		r.call(&"fatto", EVENTO, 3)


## Il pitch_scale per far fare la nota [param midi] a un campione intonato su [param campione].
static func tono(midi: float, campione := CAMPIONE) -> float:
	return pow(2.0, (midi - campione) / 12.0)
