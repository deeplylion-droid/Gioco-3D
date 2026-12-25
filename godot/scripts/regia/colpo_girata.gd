class_name ColpoGirata
extends Colpo
## Colpo 2, «Si è girata». Per tre minuti lavori sul fondo della piscina e di lei vedi i capelli, di spalle. L'ultima acqua
## gorgoglia via e tutto tace. Dopo due secondi e mezzo si accende il lampeggiante: alzi gli occhi. Dietro il pulsante, sopra il
## bordo, ci sono due mani e l'occhio. Non si muove, non si muoverà.
## Si gira solo se nessuno la guarda; se la guardi fino all'ultimo, si salta. Entrato nella botola torna com'era.

var medusa: Node3D
var piscina: PiscinaOnde
## Il centro della sua vasca (la vasca è simmetrica: girata attorno a qui sta appoggiata al bordo nord com'era a quello sud).
var centro := Vector3(0.0, 0.0, 10.0)
## Sotto questa quota il giocatore è nel pozzo: non la vede più.
const POZZO := -3.6
## I suoi occhi, girata (nel mondo).
const OCCHI := Vector3(0.0, 1.6, 8.3)

var _com_era := Transform3D.IDENTITY
var _girata := false
var _cerca := false
var _vuota := false


func prepara() -> void:
	if medusa == null or piscina == null:
		acceso = false
		return
	_com_era = medusa.global_transform
	piscina.pulsante_attivato.connect(func():
		_cerca = false
		if _girata:
			# (si è già girata: anche se un'altra squadra ha appena fatto qualcosa, è successo e conta)
			if not Regista.chiedi_colpo(id):
				Regista.fatto(id, 3)
			fine()
			_lampo())


## Un lampo lontano, uno solo, quando hai alzato gli occhi: per un decimo di secondo si vede tutta, le mani sul bordo.
func _lampo() -> void:
	var tempesta := get_tree().current_scene.find_child("Tempesta", true, false)
	for i in 40:
		await aspetta(0.25)
		if not _girata or not is_inside_tree():
			return
		if i >= 6 and Vista.guarda(OCCHI, 24.0, 20.0, medusa):
			if tempesta and tempesta.has_method(&"lampo_ora"):
				tempesta.call(&"lampo_ora", 0.8, 3.0)
			return


func pronta() -> bool:
	return medusa != null and not medusa_vista()


func medusa_vista() -> bool:
	# (l'ingombro delle due pose: quella di adesso e quella girata; largo, comprese le mani)
	return Vista.vede_scatola(AABB(Vector3(-2.2, 0.6, 7.4), Vector3(4.4, 2.4, 5.2)), medusa, 4.0)


func _process(_delta: float) -> void:
	var g := giocatore()
	if g == null or medusa == null or not acceso:
		return
	if _girata:
		if g.global_position.y < POZZO or g.global_position.z > 6.0:
			# nel pozzo non la vede più; e se uscisse dalla piscina per andarle incontro, la trova com'era (fuori vista)
			if g.global_position.y < POZZO or not medusa_vista():
				pulisci()
		return
	if fatto() or piscina.vasca == null or GameState.luci != GameState.Luci.PRIMA_DEL_RISVEGLIO:
		return
	if not _vuota and piscina.vasca.fill < 0.12:
		annuncia()
	if not _vuota and piscina.vasca.fill <= 0.0 and not piscina.attivo and _nella_piscina(g):
		_vuota = true
		_cerca = Regista.attivo
		Audio.silenzio(piscina.ritardo_pulsante + 0.6)
	if _cerca and not medusa_vista():
		_cerca = false
		in_corso = true
		parte()


func _nella_piscina(g: Player) -> bool:
	return g.global_position.y < -0.4 and absf(g.global_position.x) < 7.5 and g.global_position.z < 5.5 and g.global_position.z > -13.5


func parte() -> void:
	_girata = true
	var giro := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var sposta := Transform3D(Basis.IDENTITY, centro)
	medusa.global_transform = sposta * giro * sposta.affine_inverse() * _com_era


func pulisci() -> void:
	if _girata and medusa:
		medusa.global_transform = _com_era
	_girata = false
	fine()


func scena_di_prova(g: Player) -> void:
	g.teleport(Vector3(2.0, -2.0, 0.4), PI)
	g.look_at_point(Vector3(1.0, 0.6, 7.8))
