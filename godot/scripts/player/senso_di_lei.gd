class_name SensoDiLei
extends RefCounted
## L'orecchio di lei, da 0 (non ti sente) a 1. Vive solo dove una scena lo apre: le rapide, la sala al buio («Ti cerca»), la conta
## del deposito. Altrove nessuno conta i tuoi passi, e lei fa come nella 0.6.1.
##
##   SensoDiLei.ascolta(self)           # da qui ti sente, finché questo nodo è nell'albero
##
## Chi lo legge:
##   SensoDiLei.richiamo()              # 0-1, il più forte dei segni vivi, alla sorgente
##   SensoDiLei.dove()                  # il punto (mondo) del segno più forte: lei va lì, non dove sei
##   SensoDiLei.causa()                 # &"passo", &"corsa", &"getto", &"metallo"...: che cosa ti ha tradito
##   SensoDiLei.sentito_da(orecchio)    # {valore, dove, causa} pesati con la distanza (pieno a 4 m, zero a 16);
##                                      # col secondo argomento la distanza la calcoli tu: func(p: Vector3) -> float
## Le due soglie: sotto SI_VOLTA ti perde, in mezzo gira l'occhio, da VIENE in su viene.
##
## Chi fa rumore (esche, campane, porte, boccioli):
##   SensoDiLei.rumore(punto, forza, &"campana", durata)
## Il rumore resta pieno per [param durata] s, poi cala a zero in SFUMA s. Un segno che dura (l'argano) si tiene con
## SensoDiLei.tieni(&"leva", punto, forza) a ogni passo di fisica: se smetti, svanisce da solo.
## Il tempo è quello del gioco (lo porta avanti Lei: in pausa si ferma, nei test è esatto).

const SI_VOLTA := 0.2
const VIENE := 0.5

## La tabella (docs/visione/reparti/meccaniche.md, intervento 3): asciutto, bagnato.
const PASSO := {
	&"accovacciato": [0.05, 0.05],
	&"passo": [0.15, 0.3],
	&"corsa": [0.45, 0.7],
}
const ATTERRAGGIO := 0.6
const ASPIRA := 0.35
const GETTO := 0.5
## Dove l'acqua colpisce: il metallo suona, il resto si sente appena.
const COLPO := {&"metallo": 0.9, &"lamiera": 0.9, &"grata": 0.6, &"vetro": 0.45}
const COLPO_ALTRO := 0.3
## Il grigliato vale il triplo.
const PASSO_SU_GRATA := 3.0

const SFUMA := 0.6
const PIENO_FINO_A := 4.0
const ZERO_DA := 16.0

## La difficoltà: Storia 0,6, Normale 1, Incubo 1,3. Tocca solo il richiamo, mai l'avviso.
static var difficolta := 1.0
## Interruttore generale: falso, il richiamo è sempre 0 (il comportamento di prima).
static var acceso := true

## I segni vivi: causa -> [forza, punto, scade (tempo del gioco)]. Uno per causa: l'ultimo vince se è più forte.
static var _segni := {}
static var _ora := 0.0
static var _chi: Array[Node] = []       # chi ha aperto l'orecchio
static var _di: Player                  # il giocatore a cui è attaccato


## Da adesso ti sente, finché [param chi] è nell'albero.
static func ascolta(chi: Node) -> void:
	if not _chi.has(chi):
		_chi.append(chi)
		chi.tree_exiting.connect(func() -> void:
			_chi.erase(chi)
			if _chi.is_empty():
				azzera(), CONNECT_ONE_SHOT)


static func serve() -> bool:
	return acceso and not _chi.is_empty()


# --- Leggere --------------------------------------------------------------------------------------------------------

static func richiamo() -> float:
	return _piu_forte()[0]


static func dove() -> Vector3:
	return _piu_forte()[1]


static func causa() -> StringName:
	return _piu_forte()[2]


## I secondi di gioco contati finora (in pausa si ferma).
static func adesso() -> float:
	return _ora


## La forza del rumore più forte.
static func udito() -> float:
	return _piu_forte()[0]


## Il segno che arriva più forte a [param orecchio]: [code]{valore, dove, causa}[/code].
static func sentito_da(orecchio: Vector3, distanza := Callable()) -> Dictionary:
	var meglio := {"valore": 0.0, "dove": orecchio, "causa": &""}
	for c: StringName in _segni:
		var punto: Vector3 = _segni[c][1]
		var d := float(distanza.call(punto)) if distanza.is_valid() else orecchio.distance_to(punto)
		var v := _vivo(c) * (1.0 - clampf((d - PIENO_FINO_A) / (ZERO_DA - PIENO_FINO_A), 0.0, 1.0))
		if v > float(meglio.valore):
			meglio = {"valore": v, "dove": punto, "causa": c}
	return meglio


## Quanto vale adesso un segno (0 se non c'è): per i test e per chi vuole una causa sola.
static func segno(c: StringName) -> float:
	return _vivo(c)


# --- Scrivere -------------------------------------------------------------------------------------------------------

## Un rumore: pieno per [param durata] s, poi cala. Un rumore più debole non copre quello vivo della stessa causa.
static func rumore(punto: Vector3, forza: float, c: StringName, durata := 0.4) -> void:
	if forza <= 0.0 or forza < _vivo(c) / maxf(difficolta, 0.01):
		return
	_segni[c] = [clampf(forza, 0.0, 1.0), punto, _ora + durata]


## Un segno continuo, da ripetere a ogni passo di fisica finché dura. Vale subito il valore nuovo, anche più basso.
static func tieni(c: StringName, punto: Vector3, forza: float) -> void:
	if forza <= 0.0:
		_segni.erase(c)
	else:
		_segni[c] = [clampf(forza, 0.0, 1.0), punto, _ora + 0.05]


static func azzera() -> void:
	_segni.clear()


# --- Il giocatore ---------------------------------------------------------------------------------------------------

## Ascolta i segnali del giocatore e della pompa (una volta per giocatore: dopo una ripartenza è un altro).
static func aggancia(p: Player) -> void:
	azzera()
	_di = p
	p.footstep.connect(_su_passo.bind(p))
	p.landed.connect(func(_s: StringName, _b: bool, caduta: float) -> void:
		if caduta > 2.0:
			rumore(p.global_position, ATTERRAGGIO, &"salto", 0.5))
	if p.water_pack:
		p.water_pack.jet_hit.connect(_su_colpo)


## Un passo di fisica: il tempo, l'aspirazione e il getto. Lo chiama Lei, solo finché qualcuno ascolta.
static func passo(delta: float, p: Player) -> void:
	if _di != p:
		aggancia(p)
	_ora += delta
	var z := p.water_pack
	if z == null:
		return
	if z.is_sucking:
		tieni(&"aspira", z.suck_point, ASPIRA)
	if z.is_spraying:
		rumore(p.global_position, GETTO, &"getto", 0.15)


static func _su_passo(superficie: StringName, bagnato: bool, _intensita: float, p: Player) -> void:
	if not serve():
		return
	var come := &"accovacciato" if p.is_crouching else (&"corsa" if p.is_running() else &"passo")
	var v: float = PASSO[come][1 if bagnato else 0]
	if superficie == &"grata":
		v = minf(v * PASSO_SU_GRATA, 1.0)
	rumore(p.global_position, v, come, 0.35)


static func _su_colpo(cosa: Object, punto: Vector3, _normale: Vector3) -> void:
	if not serve():
		return
	var di_che: StringName = cosa.get_meta(&"superficie", &"") if cosa is Node else &""
	var v: float = COLPO.get(di_che, COLPO_ALTRO)
	rumore(punto, v, &"metallo" if v >= COLPO[&"grata"] else &"colpo", 0.3)


# --- Conti ----------------------------------------------------------------------------------------------------------

static func _vivo(c: StringName) -> float:
	if not acceso or not _segni.has(c):
		return 0.0
	var s: Array = _segni[c]
	var dopo := _ora - float(s[2])
	return clampf(float(s[0]) * (1.0 - clampf(dopo / SFUMA, 0.0, 1.0)) * difficolta, 0.0, 1.0)


static func _piu_forte() -> Array:
	var r := [0.0, Vector3.ZERO, &""]
	for c: StringName in _segni:
		var v := _vivo(c)
		if v > float(r[0]):
			r = [v, _segni[c][1], c]
	return r
