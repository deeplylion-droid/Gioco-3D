class_name ZonaNave
extends Area3D
## Dice a Nave dove siamo: quanta tempesta, che aria, quanta pioggia, quanto sono bagnati i muri. Una per zona (o per
## stanza con un'aria sua); se il giocatore è dentro a due, vale la più piccola. Nella scena con CollisionShape3D a
## scatola figlie, oppure dal codice:
##
##   add_child(ZonaNave.crea(&"rapide", Vector3(30, 2, 60), Vector3(24, 8, 40), 0.45, 0.6))   # centro e misure
##
## Se il giocatore c'è già quando la zona nasce (checkpoint, Continua), vale subito.

@export var id: StringName
## La tempesta qui (0-1), raggiunta in [member secondi]; -1 lascia quella che c'è (la comanda il Regista).
@export_range(-1.0, 1.0, 0.05) var forza := 0.35
@export var secondi := 20.0
## L'aria: granelli, fiato, foschia (0 niente, 1 piena).
@export_range(0.0, 1.0, 0.05) var aria := 0.5
## Fredda: il fiato si vede.
@export var fredda := false
## Quanta pioggia entra da dove può entrare.
@export_range(0.0, 1.0, 0.05) var pioggia := 1.0
## I muri che piangono.
@export_range(0.0, 1.0, 0.05) var bagnato := 0.0
## Il colore dei granelli, e se l'aria sta ferma (un posto chiuso e caldo: scendono appena, non scorrono).
@export var tinta := Color(0.85, 0.82, 0.75)
@export var aria_ferma := false


static func crea(nome: StringName, centro: Vector3, misure: Vector3, quanta_forza := 0.35, quanta_aria := 0.5,
		quanta_pioggia := 1.0, quanto_bagnato := 0.0) -> ZonaNave:
	var z := ZonaNave.new()
	z.id = nome
	z.name = "ZonaNave_" + String(nome)
	z.forza = quanta_forza
	z.aria = quanta_aria
	z.pioggia = quanta_pioggia
	z.bagnato = quanto_bagnato
	z.position = centro
	var forma := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = misure
	forma.shape = b
	z.add_child(forma)
	return z


func _init() -> void:
	collision_layer = 0
	collision_mask = 2   # il giocatore
	monitorable = false


func _ready() -> void:
	body_entered.connect(func(c: Node3D): if c == GameState.player: Nave.entra_in_zona(self))
	body_exited.connect(func(c: Node3D): if c == GameState.player: Nave.esce_da_zona(self))
	controlla_subito()
	controlla_subito.call_deferred()


func _exit_tree() -> void:
	Nave.esce_da_zona(self)


## La tempesta della stanza cambia (la sala dopo il blackout): se il giocatore è qui, in [param tempo] secondi.
func cambia_forza(v: float, tempo := 20.0) -> void:
	forza = v
	if Nave.zona == self:
		Nave.imposta_forza(v, tempo)


## La stanza cambia pioggia e aria (le luci del deposito che si spengono): subito, se il giocatore è qui, piano per gli occhi.
func cambia_aria(quanta_pioggia: float, colore: Color, ferma: bool) -> void:
	pioggia = quanta_pioggia
	tinta = colore
	aria_ferma = ferma
	if Nave.zona == self:
		Nave.pioggia = quanta_pioggia


## Il giocatore adesso, con la geometria, senza aspettare la fisica.
func controlla_subito() -> void:
	var p: Node3D = GameState.player
	if is_inside_tree() and is_instance_valid(p) and p.is_inside_tree() and contiene(p.global_position + Vector3.UP):
		Nave.entra_in_zona(self, true)


func contiene(p: Vector3) -> bool:
	for c in get_children():
		var cs := c as CollisionShape3D
		if cs and cs.shape is BoxShape3D and not cs.disabled:
			var loc := (cs.global_transform.affine_inverse() * p).abs()
			var h := (cs.shape as BoxShape3D).size * 0.5
			if loc.x <= h.x and loc.y <= h.y and loc.z <= h.z:
				return true
	return false


## Per scegliere la più piccola fra quelle sovrapposte.
func volume() -> float:
	var v := 0.0
	for c in get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
			var s := ((c as CollisionShape3D).shape as BoxShape3D).size
			v += s.x * s.y * s.z
	return v if v > 0.0 else INF
