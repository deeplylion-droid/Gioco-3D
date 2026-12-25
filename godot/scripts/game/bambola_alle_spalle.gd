class_name BambolaAlleSpalle
extends Node
## L'atto I, a luci ancora accese (jilly-mente; richiesta del direttore, 25 dicembre: una presa vera possibile intorno al
## minuto 12-14). Vicino alla vasca centrale le volti le spalle per venti secondi: quando ti giri è dalla tua parte, china sul
## bordo, a due passi. È una bambola, e sta ferma finché la guardi. Se insisti, le ridai le spalle e resti lì, ti tocca: due
## mani bagnate, la tempia contro la tua, e ti lascia («Ce l'hai»). Non uccide. Una volta per partita.
## Dall'acqua non esce mai: gira nella sua vasca, che è uguale dai due lati. Chi gira al largo, o la tiene d'occhio, non vede niente.
## Indietro: BambolaAlleSpalle.acceso = false.

## null: accesa nel gioco, spenta nei test (come il Regista).
static var acceso: Variant = null

const CENTRO := Vector3(0.0, 0.0, 10.0)
## Quanto vicino al bordo della vasca (m in pianta) conta il tempo, e quanto per il tocco.
const VICINO := 5.0
const A_TIRO := 2.4
const MEZZA := Vector2(2.9, 2.15)
## Secondi di spalle prima che si volti, e poi prima che ti tocchi.
const SI_VOLTA := 20.0
const TOCCA := 9.0
const _RICORDI := preload("res://scripts/game/stato_lei.gd")

signal voltata
signal toccato

enum Stato { FERMA, VOLTATA, VISTA, TOCCA, FATTA }
var stato := Stato.FERMA
var bambola: Node3D
var _com_era := Transform3D.IDENTITY
var _t := 0.0
var _lei: MedusaAffacciata


static func si() -> bool:
	return bool(acceso) if acceso != null else not Game.is_automated()


func _ready() -> void:
	bambola = get_tree().current_scene.get_node_or_null(^"Vasca/Medusa") as Node3D if get_tree().current_scene else null


func _process(delta: float) -> void:
	var g := GameState.player
	if not si() or not is_instance_valid(bambola) or stato in [Stato.TOCCA, Stato.FATTA] or g == null or not is_instance_valid(g):
		return
	if GameState.luci != GameState.Luci.PRIMA_DEL_RISVEGLIO or _RICORDI.risposte.has(&"ce_l_hai"):
		_torna(true)
		return
	var q := g.global_position
	# (dalla piscina la muove il Regista: lì è sua)
	if q.y < -0.3 or Regista.stato == Regista.Stato.COPIONE or not g.input_enabled:
		_torna(q.y < -0.3)
		_t = 0.0
		return
	var d := dal_bordo(q)
	var vista := _vista()
	match stato:
		Stato.FERMA:
			_t = _t + delta if d < VICINO and not vista else 0.0
			# (mai addosso a un altro colpo o a una scena: il Regista dice di no, e si riprova al prossimo passo)
			if _t >= SI_VOLTA and Regista.chiedi(&"bambola_alle_spalle"):
				_gira_verso(q)
		Stato.VOLTATA, Stato.VISTA:
			if d > VICINO + 4.0 and not vista:
				_torna(false)
				return
			if vista:
				stato = Stato.VISTA
				_t = 0.0
			elif stato == Stato.VISTA:
				# (l'hai vista, e le ridai le spalle)
				_t = _t + delta if d < A_TIRO else maxf(_t - delta, 0.0)
				if _t >= TOCCA and g.is_on_floor() and _spazio(g):
					_tocca()


## Metri in pianta fra [param q] e il bordo della vasca (0 contro il bordo).
static func dal_bordo(q: Vector3) -> float:
	return Vector2(maxf(absf(q.x - CENTRO.x) - MEZZA.x, 0.0), maxf(absf(q.z - CENTRO.z) - MEZZA.y, 0.0)).length()


func _vista() -> bool:
	return Vista.vede_scatola(AABB(Vector3(-2.2, 0.6, 7.4), Vector3(4.4, 2.4, 5.2)), bambola, 4.0)


## Dal lato (nord o sud) dove sta il giocatore: la vasca è simmetrica, le mani si appoggiano all'altro bordo.
func _gira_verso(q: Vector3) -> void:
	_com_era = bambola.global_transform
	stato = Stato.VOLTATA
	_t = 0.0
	if (q.z < CENTRO.z) == (_com_era.basis.z.z > 0.0):
		var perno := Transform3D(Basis.IDENTITY, CENTRO)
		bambola.global_transform = perno * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * perno.affine_inverse() * _com_era
	Audio.suona(&"atterraggio_bagnato", bambola.global_position + Vector3.UP, -14.0, 0.8)
	Regista.fatto(&"bambola_alle_spalle", 2)
	voltata.emit()


func _torna(subito: bool) -> void:
	if stato in [Stato.VOLTATA, Stato.VISTA] and (subito or not _vista()):
		bambola.global_transform = _com_era
		stato = Stato.FERMA
		_t = 0.0


## Alle spalle c'è posto per lei? (Un muro a mezzo metro le passerebbe le mani attraverso.)
func _spazio(g: Player) -> bool:
	var o := g.camera.global_position
	var dietro := (g.camera.global_basis.z * Vector3(1, 0, 1)).normalized()
	var r := PhysicsRayQueryParameters3D.create(o, o + dietro * 0.9, Layers.WORLD, [g.get_rid()])
	return g.get_world_3d().direct_space_state.intersect_ray(r).is_empty()


func _tocca() -> void:
	stato = Stato.TOCCA
	_lei = MedusaAffacciata.new()
	_lei.name = "LeiAlleSpalle"
	_lei.model = LeiOblo.MODELLO
	_lei.bell_material = LeiOblo.CAMPANA
	_lei.material_map = LeiOblo.MATERIALI.duplicate()
	_lei.animazioni_inseguimento = true
	_lei.animazione = &"inseguimento/incombe"
	_lei.visible = false
	add_child(_lei)
	# (la bambola intanto torna al suo posto: quando ti volti è di nuovo di là, come se niente fosse)
	bambola.global_transform = _com_era
	var c := CeLHai.alle_spalle(self, _lei)
	if c == null:
		_fine()
		return
	_RICORDI.sfidata()
	c.finito.connect(_fine)
	toccato.emit()


func _fine() -> void:
	stato = Stato.FATTA
	if is_instance_valid(_lei):
		_lei.queue_free()
