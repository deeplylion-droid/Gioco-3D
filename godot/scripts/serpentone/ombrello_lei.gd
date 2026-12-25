class_name OmbrelloLei
extends Node
## La caduta e l'ombrello (torre_inseguimento.md, intervento 5). Il tubo finisce: cadi di schiena nella vasca 3 e guardi il
## moncone che si allontana, e lei che ne esplode fuori e si apre tutta. Lei non cade: scende lenta, la campana
## spalancata come un ombrello acceso. Quando arriva giù ti prende; un getto in faccia la rimanda su. Dov'è il sole?

signal arrivata

const ESCE := 0.32        ## s dopo di te
const APRE := 0.55
const SCENDE := 4.2
const PRENDE := 1.7
const LITRI := 0.6
## Quanto sotto l'origine arriva (l'origine è la punta dei tentacoli): un metro nell'acqua.
const IN_ACQUA := 1.0

var serp: Serpentone
var attivo := false
var t := 0.0
var quota := 0.0         ## l'origine di lei adesso (m sopra il punto più basso)
var _bocca := Vector3.ZERO
var _verso := Vector3.LEFT
var _pelo := 0.0
var _dove := Vector3.ZERO
var _pianta := Rect2()
var _presa := 0.0
var _giu := false
var _litri := 0.0
var _su := 0.0
var _flash: OmniLight3D


## [param bocca]: il centro della fine del moncone; [param verso]: da che parte si esce; [param pelo]: l'acqua della
## vasca; [param pianta]: dove può stare (x, z).
func avvia(bocca: Vector3, verso: Vector3, pelo: float, pianta: Rect2) -> void:
	_bocca = bocca
	_verso = verso
	_pelo = pelo
	_pianta = pianta
	t = 0.0
	_presa = 0.0
	_giu = false
	_litri = 0.0
	_su = 0.0
	quota = bocca.y - 3.9 - (pelo - IN_ACQUA)
	_dove = bocca + verso * 0.2
	attivo = true
	if _flash == null:
		_flash = OmniLight3D.new()
		_flash.light_color = Color(0.74, 0.82, 1.0)
		_flash.omni_range = 26.0
		_flash.shadow_enabled = true
		_flash.set_meta(&"risveglio_ignora", true)
		_flash.visible = false
		add_child(_flash)
	_flash.global_position = bocca + Vector3.UP * 2.2 - verso * 1.0


func ferma() -> void:
	attivo = false
	if _flash:
		_flash.visible = false
	serp.strozza.ombrello = 0.0
	if serp.alone:
		serp.alone.light_specular = 0.5


## Il getto in faccia.
func colpita(litri: float) -> void:
	_litri += litri
	if _litri > LITRI and _su <= 0.0:
		_litri = 0.0
		_su = 1.0
		_presa = 0.0
		_giu = false


func _physics_process(delta: float) -> void:
	if attivo:
		aggiorna(delta)


func aggiorna(delta: float) -> void:
	t += delta
	var st := serp.strozza
	var p := GameState.player
	if t < ESCE:
		return
	var k := t - ESCE
	if not serp.lei.visible:
		serp.lei.visible = true
		serp.viso.visible = Serpentone.LAMPADA_VISO
		serp.sente(&"tenera", 0.4)
		serp.alone.visible = true
		serp.luce.visible = false
		serp.lei.add_to_group(&"lei_in_scena")
		Audio.suona(&"tuffo", _bocca, 4.0, 0.6)
	var apre := smoothstep(0.0, APRE, k)
	var l := (exp(-k * 9.0) + 0.8 * exp(-pow((k - 0.32) / 0.07, 2.0))) * (0.25 if bool(Corsa.opzione("riduci_lampi", false)) else 1.0)
	_flash.visible = l > 0.02
	_flash.light_energy = 14.0 * l
	# scende da sola; colpita, l'acqua la spinge su
	if _su > 0.0:
		_su -= delta / 0.6
		quota += 4.6 * delta
	elif k > APRE:
		quota = maxf(quota - (_quota0() / SCENDE) * delta, 0.0)
	# si mette sopra di te, a due metri, e ti guarda
	if p and is_instance_valid(p) and k > 0.2:
		var via := _dove - p.global_position
		via.y = 0.0
		if via.length() < 0.3:
			via = -_verso
		var meta := p.global_position + via.normalized() * 1.9
		meta.x = clampf(meta.x, _pianta.position.x, _pianta.end.x)
		meta.z = clampf(meta.z, _pianta.position.y, _pianta.end.y)
		_dove.x = lerpf(_dove.x, meta.x, 1.0 - exp(-1.1 * delta))
		_dove.z = lerpf(_dove.z, meta.z, 1.0 - exp(-1.1 * delta))
	elif k <= 0.2:
		_dove = _bocca + _verso * lerpf(-1.2, 1.0, k / 0.2)
	var dondola := Vector3(sin(t * 1.3) * 0.22, 0.0, cos(t * 1.05) * 0.16) * smoothstep(0.5, 1.5, k)
	var occhi: Vector3 = p.get_eye_position() if p and is_instance_valid(p) else _dove + _verso * 3.0 + Vector3.DOWN * 5.0
	var z := occhi - _dove
	z.y = 0.0
	z = z.normalized() if z.length() > 0.05 else _verso
	var b := Basis(Vector3.UP.cross(z), Vector3.UP, z)
	# in volo è distesa verso di te, poi si raddrizza sotto la campana aperta
	b = b * Basis(Vector3.RIGHT, 0.75 * (1.0 - smoothstep(0.1, 1.1, k)) + 0.05 * sin(t * 1.3)) * Basis(Vector3.BACK, 0.06 * sin(t * 1.05))
	st.modo = StrozzaTubo.Modo.APERTE
	st.guida = 0.0
	st.indica = 0.0
	st.chiama = 0.0
	st.testa_su = -0.55 * smoothstep(0.6, 1.4, k)
	st.protesa = 1.0
	st.apertura = 1.0
	st.ombrello = apre * (1.0 + 0.10 * sin(t * 2.6))
	# esce con le braccia raccolte davanti al petto e le apre con la campana (il petto non si vede mai scoperto: DECISIONI 38)
	st.stringe = maxf(smoothstep(0.4, PRENDE, _presa), 0.85 * (1.0 - smoothstep(0.35, 1.0, k)))
	st.tempo += delta
	var testa := Vector3(_dove.x, _pelo - IN_ACQUA + quota + 3.9, _dove.z) + dondola
	st.posto = Transform3D(b, testa - b * Vector3(0, 3.9, 0))
	st.bersaglio = occhi
	serp.lei.global_position = testa
	serp.viso.global_position = st.posto * Vector3(0.0, 3.1, 1.1)
	serp.viso.light_energy = 0.8
	# (il lume sta dentro la campana e non lucida il busto)
	serp.alone.global_position = st.posto * Vector3(0.0, 1.55, 0.0)
	serp.alone.light_specular = 0.0
	serp.alone.light_energy = 4.0
	serp.hitbox.global_position = st.posto * Vector3(0.0, 3.9, 0.35)
	if quota <= 0.01 and p and is_instance_valid(p) and not GameState.is_dying:
		if not _giu:
			_giu = true
			arrivata.emit()
		# (la presa si carica solo con te sotto di lei: contava anche da lontano, e rientrando si moriva nello stesso istante)
		var sotto: bool = p.binario == null and _pianta.grow(1.2).has_point(Vector2(p.global_position.x, p.global_position.z))
		_presa = _presa + delta if sotto else 0.0
		if _presa > PRENDE:
			serp.lei.add_to_group(&"medusa_che_prende")
			GameState.kill_player(&"medusa")
			ferma()


func _quota0() -> float:
	return _bocca.y - 3.9 - (_pelo - IN_ACQUA)
