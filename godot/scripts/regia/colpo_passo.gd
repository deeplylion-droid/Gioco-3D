class_name ColpoPasso
extends Colpo
## Colpo 6, «Un passo in più». Sulla scala di servizio i tuoi passi rimbombano sotto. Ti fermi: ne fa uno in più. Riparti, ti
## fermi: due in più. La terza volta niente. Tre secondi. Poi il passo arriva da sopra, davanti a te.
## Solo suono, nello spazio. Il rimbombo c'è sempre, anche col colpo spento o già fatto: è la scala.

const RITARDO := 0.42
const SOTTO := 2.5

## La scala (nel mondo) e la cima, da dove arriva l'ultimo passo.
@export var scala := AABB()
@export var cima := Vector3.ZERO

var _passi := 0
var _fermo := 0.0
var _volta := 0
var _aspetta := false


func prepara() -> void:
	await get_tree().process_frame
	var g := giocatore()
	if g and not g.footstep.is_connected(_passo):
		g.footstep.connect(_passo)


func _passo(_s: StringName, _b: bool, forza: float) -> void:
	var g := giocatore()
	if g == null or not scala.has_point(g.global_position):
		return
	_passi += 1
	_fermo = 0.0
	if _passi == 3:
		annuncia()
	_sotto(RITARDO, -7.0 + 3.0 * forza)


## Un passo dal grigliato di sotto, dove eri tu un attimo fa.
func _sotto(fra: float, db: float) -> void:
	var g := giocatore()
	if g == null:
		return
	var dove := g.global_position + Vector3.DOWN * SOTTO
	await aspetta(fra)
	if is_inside_tree():
		Audio.suona(&"passo_eco_grata", dove, db, 0.94)


func _process(delta: float) -> void:
	var g := giocatore()
	if g == null or not acceso or saltato or not Regista.attivo or _aspetta or not scala.has_point(g.global_position):
		return
	if Vector2(g.velocity.x, g.velocity.z).length() > 0.25:
		return
	_fermo += delta
	if _passi < 3 or _fermo < 0.30 or (Regista.visto(id) and not in_corso):
		return
	_passi = 0
	if _volta == 0 and not tenta():
		return
	_volta += 1
	_ferma_anche_lui(_volta)


func parte() -> void:
	pass


func _ferma_anche_lui(volta: int) -> void:
	_aspetta = true
	if volta <= 2:
		for k in volta:
			_sotto(0.26 + k * 0.50, -3.0)
		await aspetta(0.6 * volta)
	else:
		# niente. E poi è già in cima.
		Audio.silenzio(4.2)
		await aspetta(3.1)
		if is_inside_tree() and in_corso:
			Audio.suona(&"passo_eco_grata", cima, 3.0, 0.86)
		await aspetta(1.0)
		fine()
	_aspetta = false


func pulisci() -> void:
	_volta = 0
	_passi = 0


func prova() -> void:
	super.prova()
	_volta = 1


func scena_di_prova(g: Player) -> void:
	g.teleport(scala.position + Vector3(4.5, 0.4, scala.size.z * 0.5), -PI * 0.5)
