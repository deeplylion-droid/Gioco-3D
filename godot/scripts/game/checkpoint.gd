class_name Checkpoint
extends Area3D
## Checkpoint invisibile: quando il giocatore ci entra, GameState salva lo stato.
## Mettine tanti lungo il percorso (serve una CollisionShape3D figlia).
## [member order] cresce lungo il livello (percorso lineare): un checkpoint con order più
## basso dell'ultimo raggiunto non sposta indietro il punto di ripartenza.

## Gli ordini vanno di [constant PASSO] in PASSO: fra due checkpoint c'è posto per quelli delle zone nuove (per esempio
## le rapide fra 80 e 90), senza rinumerare e senza rompere i salvataggi. Tutti diversi: li controlla tests/test_ordini.gd.
@export var order := 0
const PASSO := 10
## Tutti i checkpoint della scena: chi cerca il prossimo (AiutiStrada).
const GRUPPO := &"checkpoint_strada"
## Punto e direzione di ripartenza (vuoto = questo nodo). Si guarda verso il suo -Z.
@export var spawn_point: Node3D
## Vale solo al buio, dopo il risveglio (GameState.Luci.BLACKOUT): i checkpoint del ritorno (tappe
## 7-8) stanno in posti dove si può passare anche prima, e lì l'ordine andrebbe avanti troppo presto.
@export var solo_al_buio := false


func _init() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	monitorable = false


func _ready() -> void:
	add_to_group(GRUPPO)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is Player and (not solo_al_buio or GameState.luci == GameState.Luci.BLACKOUT):
		GameState.reach_checkpoint(self)


func get_spawn_transform() -> Transform3D:
	var n: Node3D = spawn_point if spawn_point else self
	return n.global_transform
