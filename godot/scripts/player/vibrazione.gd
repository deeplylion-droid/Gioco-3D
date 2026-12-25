class_name Vibrazione
extends Node
## La vibrazione del joypad (build 0.6.0 «Le finiture»; opzione «Vibrazione» della scheda Controlli, accesa di serie).
## - Al morso e alla presa: un colpo forte e breve. Gli istanti (da mascotte): lo squalo del fiume che morde
##   (SqualoFiume.morde, che non passa dalla morte), lei che esce dall'acqua e prende, anche la mano nelle pozze
##   (AcquaDiLei.presa), lei della fossa (LeiSbuca.presa), lei del tunnel (SalaSottomarino.lei_morde e giocatore_preso),
##   e ogni altra morte (GameState.player_died); cadendo, più leggero. Due colpi a meno di [constant COLPI_VICINI] s
##   l'uno dall'altro (la presa e poi la morte) ne fanno uno solo.
## - Quando lei è vicina (AcquaDiLei.distanza_lei: lei fuori dall'acqua, nella fossa, nel tunnel e nell'inseguimento, non
##   quella dietro il vetro degli oblò): impulsi, mai una vibrazione continua.
##   La curva: entro [member vicina_da] m, un impulso di [member impulso] s ogni tanto; l'intervallo va da
##   [member intervallo_lontano] s al bordo a [member intervallo_vicino] s a [member vicina_a] m e meno, e la forza dal
##   motore leggero da [member forza_lontana] a [member forza_vicina] (il motore forte solo sotto [member vicina_a] m,
##   a metà). Come un cuore che accelera: anche vicinissima resta una pausa fra un impulso e l'altro.
## Il nodo lo mette il giocatore come figlio; si ferma in pausa e con l'opzione spenta.

@export var vicina_da := 12.0
@export var vicina_a := 2.5
@export var intervallo_lontano := 1.4
@export var intervallo_vicino := 0.38
@export var impulso := 0.09
@export var forza_lontana := 0.12
@export var forza_vicina := 0.55

## Per i test: se non è null, ogni richiesta di vibrazione si aggiunge qui ([debole, forte, durata, motivo]) invece di
## (oltre a) andare al joypad.
static var registro = null
## I segnali delle creature che sono un morso o una presa, per classe.
const AGGANCI := {
	&"SqualoFiume": [&"morde"], &"AcquaDiLei": [&"presa"], &"LeiSbuca": [&"presa"],
	&"SalaSottomarino": [&"lei_morde", &"giocatore_preso"],
}
const COLPI_VICINI := 0.8

var _ultimo_colpo := -10.0
## Il tempo del gioco (s), per i colpi vicini: con i fotogrammi fissi dei test va diverso dall'orologio.
var _tempo := 0.0

var _attesa := 0.0


func _ready() -> void:
	name = "Vibrazione"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if not GameState.player_died.is_connected(_morto):
		GameState.player_died.connect(_morto)
	# le creature che arrivano dopo (le zone si caricano a pezzi) e quelle che ci sono già
	get_tree().node_added.connect(_aggancia)
	_aggancia_tutte.call_deferred()


func _aggancia_tutte() -> void:
	if not is_inside_tree():
		return
	for classe: StringName in AGGANCI:
		for n in get_tree().root.find_children("*", String(classe), true, false):
			_aggancia(n)


## Collega i segnali del morso e della presa di [param n], se è una delle creature di [constant AGGANCI].
func _aggancia(n: Node) -> void:
	var sc := n.get_script() as Script
	if sc == null:
		return
	var classe := sc.get_global_name()
	if not AGGANCI.has(classe):
		return
	for segnale: StringName in AGGANCI[classe]:
		if n.has_signal(segnale) and not n.is_connected(segnale, _colpo):
			n.connect(segnale, _colpo)


func _exit_tree() -> void:
	ferma()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		ferma()


## Vero se l'opzione è accesa (di serie sì).
static func accesa() -> bool:
	var albero := Engine.get_main_loop() as SceneTree
	var g := albero.root.get_node_or_null(^"Grafica") if albero else null
	if g == null or not g.has_method(&"valore"):
		return true
	var v: Variant = g.call(&"valore", "vibrazione")
	return v == null or bool(v)


## Fa vibrare tutti i joypad collegati: [param debole] e [param forte] da 0 a 1 (i due motori), per [param durata] s.
static func vibra(debole: float, forte: float, durata: float, motivo := "") -> void:
	if not accesa():
		return
	if registro != null:
		(registro as Array).append([debole, forte, durata, motivo])
	var quanto := Preferenze.parte(&"vibrazione")
	for j in Input.get_connected_joypads():
		Input.start_joy_vibration(j, clampf(debole * quanto, 0.0, 1.0), clampf(forte * quanto, 0.0, 1.0), durata)


static func ferma() -> void:
	for j in Input.get_connected_joypads():
		Input.stop_joy_vibration(j)


func _morto(causa: StringName) -> void:
	if causa == &"caduta":
		_ultimo_colpo = _ora()
		vibra(0.6, 0.35, 0.25, "caduta")
	else:
		_colpo()


## Il morso o la presa (lo squalo, lei, la mano nelle pozze): un colpo forte e breve, uno solo se arrivano insieme.
func _colpo() -> void:
	var t := _ora()
	if t - _ultimo_colpo < COLPI_VICINI:
		return
	_ultimo_colpo = t
	vibra(1.0, 1.0, 0.55, "presa")


func _ora() -> float:
	return _tempo


func _process(delta: float) -> void:
	_tempo += delta
	var p := get_parent() as Node3D
	if p == null:
		return
	var d := distanza_di_lei(p.global_position)
	if d > vicina_da:
		_attesa = 0.0
		return
	_attesa -= delta
	if _attesa > 0.0:
		return
	var k := clampf((vicina_da - d) / (vicina_da - vicina_a), 0.0, 1.0)
	# (più vicina, più spesso e più forte; la curva al quadrato: da lontano si sente appena)
	var kk := k * k
	_attesa = lerpf(intervallo_lontano, intervallo_vicino, kk)
	vibra(lerpf(forza_lontana, forza_vicina, kk), 0.5 * forza_vicina if d <= vicina_a else 0.0, impulso, "vicina")


## La distanza da [param da] della lei più vicina che si vede (INF se nessuna): AcquaDiLei.distanza_lei di mascotte, che
## conta anche lei che esce dall'acqua (specchi, pozze, sala al buio) e non quella dietro il vetro degli oblò.
func distanza_di_lei(da: Vector3) -> float:
	return AcquaDiLei.distanza_lei(da)
