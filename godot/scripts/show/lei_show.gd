class_name LeiShow
extends Node3D
## Il corpo di lei nella vasca dello show. Dove sta lo dice la luce rosa (ReteShow, AcquaDiLei): il corpo la segue
## sempre, non compare mai dove la luce non è arrivata. Tre modi: SU (la campana a pelo d'acqua come una gonna, il busto
## fuori), SOTTO (sul dorso, la testa avanti, a un metro dal pelo) e VIA (nascosta: quando esce per prenderti la fa AcquaDiLei).

enum Modo { SU, SOTTO, VIA }

## Dal piede del modello all'orlo della campana.
const CAMPANA := 2.45
const SHOW := "res://assets/show/medusa_show.res"
const RIPIEGO := {"culla": "inseguimento/incombe", "ascolta": "spot/ferma", "supina": "fluttua", "riverenza": "spot/ferma",
	"giravolta": "spot/ferma", "aspetta_applauso": "spot/ferma", "dirige": "spot/saluta", "abbraccia": "inseguimento/incombe",
	"mento": "affacciata", "applaude": "spot/ferma", "entra": "spot/ferma", "saluta": "spot/saluta"}

var modo := Modo.VIA
## La posizione della luce (locale alla zona) e dove guarda (direzione, locale).
var dove := Vector3.ZERO
var guarda := Vector3.BACK
## Quanto è fuori dall'acqua nel modo SU: 1 la campana a pelo, 0 solo l'occhio, meno di 0 sotto.
var emersa := 1.0
## Se diverso da NAN: la quota dell'orlo della campana (scene).
var quota := NAN
## Quanto la testa segue il giocatore (0-1): mai mentre ascolta la musica o balla.
var sguardo := 0.0:
	set(v):
		if not is_equal_approx(v, sguardo) and corpo:
			corpo.segui_con_la_testa(v, 0.6)
		sguardo = v

var corpo: MedusaAffacciata
var ap: AnimationPlayer
var sk: Skeleton3D
var _emersa := -1.0
var _oriz := 0.0
var _gira := 0.0
var _clip := ""
var _tw_quota: Tween
var _orlo := -2.0
var _tentacoli: Array[MeshInstance3D] = []
var _pos := Vector3.ZERO


## Il resto del corpo, ogni mesh coi suoi strati.
var _resto := {}


## Vero se fuori dall'acqua ha al massimo la testa: lo specchio dell'acqua non deve vederla (la guarderebbe da sotto, enorme e capovolta).
func sommersa() -> bool:
	return _oriz > 0.5 or _orlo + 1.0 < ReteShow.PELO


func _ready() -> void:
	corpo = MedusaAffacciata.new()
	corpo.name = "LeiDelloShow"
	corpo.model = LeiOblo.MODELLO
	corpo.bell_material = LeiOblo.CAMPANA
	corpo.material_map = LeiOblo.MATERIALI.duplicate()
	corpo.animazioni_inseguimento = true
	corpo.gocce = false
	add_child(corpo)
	# (non è «un'altra lei»: è la stessa della luce di AcquaDiLei di questa vasca)
	corpo.remove_from_group(MedusaAffacciata.GRUPPO_LEI)
	ap = corpo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var l := corpo.find_children("*", "Skeleton3D", true, false)
	sk = l[0] as Skeleton3D if not l.is_empty() else null
	for lib in [["spot", "res://assets/models/medusa/medusa_spot.res"], ["show", SHOW]]:
		if ap and not ap.has_animation_library(lib[0]) and ResourceLoader.exists(lib[1]):
			ap.add_animation_library(lib[0], load(lib[1]))
	corpo.visible = false
	for m in corpo.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).to_lower().contains("tentacoli"):
			_tentacoli.append(m)
		else:
			_resto[m] = (m as MeshInstance3D).layers


func clip(nome: String, fondi := 0.35, da_capo := false) -> float:
	if ap == null:
		return 1.0
	var n := "show/" + nome
	if not ap.has_animation(n):
		n = RIPIEGO.get(nome, nome)
	if not ap.has_animation(n):
		return 1.0
	if _clip != nome or da_capo:
		_clip = nome
		ap.play(n, fondi)
		if da_capo:
			ap.seek(0.0)
	return ap.get_animation(n).length


## Sale (o scende) piano fino a tenere l'orlo della campana a [param q].
func sali_a(q: float, secondi: float) -> void:
	if is_nan(quota):
		quota = ReteShow.PELO
	if _tw_quota:
		_tw_quota.kill()
	_tw_quota = create_tween()
	_tw_quota.tween_property(self, "quota", q, secondi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Subito nella posa giusta (ripartenza, scatti).
func subito() -> void:
	_emersa = emersa
	_oriz = 1.0 if modo == Modo.SOTTO else 0.0
	_pos = dove
	_gira = atan2(guarda.x, guarda.z)
	_metti(0.0)


func _process(delta: float) -> void:
	_metti(delta)


func _metti(delta: float) -> void:
	var k := 1.0 - exp(-5.0 * delta) if delta > 0.0 else 1.0
	var vuole := emersa if modo == Modo.SU else -0.9
	_emersa = lerpf(_emersa, vuole, 1.0 - exp(-3.2 * delta) if delta > 0.0 else 1.0)
	_oriz = lerpf(_oriz, 1.0 if modo == Modo.SOTTO else 0.0, 1.0 - exp(-3.0 * delta) if delta > 0.0 else 1.0)
	_pos = _pos.lerp(dove, 1.0 - exp(-14.0 * delta) if delta > 0.0 else 1.0)
	_gira = lerp_angle(_gira, atan2(guarda.x, guarda.z), k)
	corpo.visible = modo != Modo.VIA or _emersa > -0.85
	if not corpo.visible:
		return
	# i tentacoli stanno sotto il pelo: fuori dalla camera del riflesso, se no si specchierebbero all'insù
	var via := sommersa()
	for m in _tentacoli:
		# (sulle punte invece si vedono, anche nello specchio)
		Strati.metti(m, WaterBody.POOL_INTERIOR_LAYER if via or _orlo < ReteShow.PELO + 0.5 else 1)
	for m in _resto:
		var giu := via or (String(m.name).to_lower().contains("campana") and _orlo + 0.25 < ReteShow.PELO)
		Strati.metti(m, WaterBody.POOL_INTERIOR_LAYER if giu else int(_resto[m]))
	# SU: in piedi, l'orlo della campana alla quota giusta. L'occhio sta 1,95 m sopra l'orlo.
	var orlo := ReteShow.PELO - 1.95 * (1.0 - _emersa)
	if not is_nan(quota) and modo == Modo.SU:
		orlo = quota
	# (chi scende dalle punte lo fa in un attimo, non di colpo)
	_orlo = lerpf(_orlo, orlo, 1.0 - exp(-6.0 * delta)) if delta > 0.0 else orlo
	orlo = _orlo
	var su := Transform3D(Basis(Vector3.UP, _gira), Vector3(_pos.x, orlo - CAMPANA, _pos.z))
	# SOTTO: sul dorso, la testa verso dove va; il centro (la vita) sta sulla luce
	var avanti := Vector3(sin(_gira), 0.0, cos(_gira))
	var b := Basis(avanti.cross(Vector3.UP), avanti, Vector3.UP)
	var vita := Vector3(0, CAMPANA + 0.6, 0)
	var sotto := Transform3D(b, _pos + Vector3.DOWN * 0.35 - b * vita)
	corpo.transform = Transform3D(Basis(su.basis.get_rotation_quaternion().slerp(sotto.basis.get_rotation_quaternion(), _oriz)),
			su.origin.lerp(sotto.origin, _oriz))


func occhio() -> Vector3:
	return corpo.get_eye_position()


## La posizione di un osso nel mondo.
func osso(nome: String) -> Vector3:
	var i := sk.find_bone(nome) if sk else -1
	return sk.global_transform * sk.get_bone_global_pose(i).origin if i >= 0 else corpo.global_position
