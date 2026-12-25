class_name SpegnimentoTele
extends Node3D
## La prima cosa che vedi col corpo tuo (docs/visione/reparti/apertura.md, 3.2): apri gli occhi con la guancia a terra e la testa
## girata verso il televisore, a mezzo metro. L'ultima immagine dello spot si schiaccia in una riga, la riga in un punto, e
## muore, sul vetro e sul pavimento bagnato insieme. La testa intanto si inclina: il televisore è dritto, sei tu che stai per
## terra. Un battito di ciglia, e comincia la scena dello squalo (RisveglioSqualo, che la guida come PrologoFoto).
## Ritorno: SpegnimentoTele.acceso = false (dalla foto nera si passa subito allo squalo).

static var acceso := true

const DURATA := 1.75
const CAMPO := 60.0
## L'immagine resta intera fino a SCHIACCIA, poi è una riga, da STRINGE un punto, che muore fra MUORE e SPENTO.
const SCHIACCIA := Vector2(0.50, 0.70)
const STRINGE := Vector2(0.80, 1.10)
const MUORE := Vector2(1.16, 1.44)
const CIGLIA := 1.50
## Dove sta l'occhio, rispetto a dov'eri steso (m).
const OCCHIO := Vector3(0.0, 0.115, 0.0)

var t := 0.0
var _p: Player
var _tele: TelevisoreTrascinato
var _fatti := {}


## Il televisore degli interni, o null: allora questa parte si salta.
static func tele(p: Player) -> TelevisoreTrascinato:
	if not acceso or not TelevisoreTrascinato.acceso or p == null or not p.is_inside_tree():
		return null
	return p.get_tree().get_first_node_in_group(&"televisore_trascinato") as TelevisoreTrascinato


func prepara(p: Player) -> void:
	_p = p
	_tele = tele(p)
	Lente.palpebre(1.0, 0.0)
	Lente.pelo_via(0.0)
	RegiaCamera.fuoco_via(0.0)
	var c := Corpo.di(p)
	if c:
		c.mano(Corpo.SINISTRA).a_casa_subito()
		c.mano(Corpo.DESTRA).a_casa_subito()
	_posa()
	_tele.spegne(0.0)


func avanza(delta: float) -> bool:
	t += delta
	_posa()
	_tele.spegne(t)
	_una(&"apre", 0.0, func(): Lente.palpebre(0.0, 0.24))
	_una(&"scatto", SCHIACCIA.x - 0.04, func(): Audio.suona(&"televisore_spegne", _tele.schermo_mondo().origin))
	_una(&"ciglia", CIGLIA, func(): Lente.palpebre(1.0, 0.2))
	return t >= DURATA


func _posa() -> void:
	var occhio := _p.global_position + OCCHIO
	var verso := _tele.schermo_mondo().origin - Vector3.UP * 0.185     # (un poco sotto: nel campo ci sta anche il riflesso)
	var b := Basis.looking_at(verso - occhio, Vector3.UP)
	# la testa che si lascia andare sulla guancia
	var gradi := lerpf(9.0, 27.0, smoothstep(0.15, DURATA, t))
	RegiaCamera.scena(&"spegnimento_tele", Transform3D(b * Basis(Vector3.BACK, deg_to_rad(gradi)), occhio), CAMPO)


func _una(chiave: StringName, quando: float, fai: Callable) -> void:
	if t >= quando and not _fatti.has(chiave):
		_fatti[chiave] = true
		fai.call()


func fine() -> void:
	RegiaCamera.lascia(&"spegnimento_tele", 0.0)
	if is_instance_valid(_tele):
		_tele.spegne(DURATA)
	queue_free()
