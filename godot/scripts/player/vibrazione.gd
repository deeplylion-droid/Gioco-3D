class_name Vibrazione
extends Node
## La vibrazione del joypad (build 0.6.0 «Le finiture»; opzione «Vibrazione» della scheda Controlli, accesa di serie).
## - Al morso e alla presa (la morte del giocatore: GameState.player_died): un colpo forte e breve; cadendo, più leggero.
## - Quando lei è vicina (i nodi del gruppo lei_in_scena, AcquaDiLei.LEI_IN_SCENA): impulsi, mai una vibrazione continua.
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

var _attesa := 0.0


func _ready() -> void:
	name = "Vibrazione"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if not GameState.player_died.is_connected(_morto):
		GameState.player_died.connect(_morto)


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
	for j in Input.get_connected_joypads():
		Input.start_joy_vibration(j, clampf(debole, 0.0, 1.0), clampf(forte, 0.0, 1.0), durata)


static func ferma() -> void:
	for j in Input.get_connected_joypads():
		Input.stop_joy_vibration(j)


func _morto(causa: StringName) -> void:
	if causa == &"caduta":
		vibra(0.6, 0.35, 0.25, "caduta")
	else:
		# il morso o la presa (lo squalo, lei, la mano nelle pozze)
		vibra(1.0, 1.0, 0.55, "presa")


func _process(delta: float) -> void:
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


## La distanza da [param da] della lei più vicina in scena (INF se nessuna).
func distanza_di_lei(da: Vector3) -> float:
	var minima := INF
	for n in get_tree().get_nodes_in_group(&"lei_in_scena"):
		var l := n as Node3D
		if l and l.is_visible_in_tree():
			minima = minf(minima, l.global_position.distance_to(da))
	return minima
