class_name LeiOmbra
extends Node3D
## Lei dietro il telo, di cui si vede solo l'ombra: il modello vero, tutto SHADOWS_ONLY, fra la sua lampada rosa e la
## stoffa. Le mani premono davvero il telo: [method pressioni] dà palmi e dita dove cade la loro ombra.
## Coordinate: il nodo sta nell'origine del teatro.

const CLIP := "res://assets/show_quinte/lei_ombra.res"
## La lampada rosa: la lavagna luminosa rimasta accesa dietro.
const LAMPADA := Vector3(0.0, 1.9, -7.7)
const ROSA := Color(1.0, 0.24, 0.50)
## Dove sta lei, un metro e poco dietro la stoffa.
const Z := -3.75

@export var energia := 9.0
var lei: MedusaAffacciata
var lampada: SpotLight3D
var telo: TeloOmbre
## 0-1: quanto è lì (la sua luce).
var presenza := 0.0
var voluta := 0.0
var rapidita := 1.6
var altezza := -1.9
var _altezza := -1.9
## Nello spettacolo la luce è quella della lavagna: la sua lampada rosa resta spenta.
var solo_ombra_calda := false
## Un'altezza decisa dalla scena (NAN: la decide [method tocca]).
var altezza_fissa := NAN
## La sua distanza dal telo adesso: più è vicina alla lampada, più l'ombra è enorme ([constant VICINA]: tre volte lei).
const VICINA := -6.0
var fondo := Z
var _x := 0.0
var _x_voluta := 0.0
var _sk: Skeleton3D
var _guarda := Vector3(0, 1.75, TeatroOmbre.TELO_Z)
var _t := 0.0
## 0-1: quanto la mano preme.
var preme := 0.0
var preme_voluto := 0.0
var chi_preme := "mano.L"


func _ready() -> void:
	var g := Node3D.new()
	g.name = "jilly_luci"
	add_child(g)
	lampada = SpotLight3D.new()
	lampada.name = "LampadaRosa"
	lampada.position = LAMPADA
	lampada.rotation = Vector3(0.10, PI, 0)
	lampada.light_color = ROSA
	lampada.light_energy = 0.0
	lampada.spot_range = 20.0
	lampada.spot_angle = 40.0
	lampada.spot_attenuation = 0.7
	lampada.spot_angle_attenuation = 1.1
	# (senza misura: così l'orlo lo ammorbidisce il filtro delle ombre. Con quattro centimetri non lo faceva nessuno, e da vicino era a scalini)
	lampada.light_volumetric_fog_energy = 0.0
	lampada.shadow_enabled = true
	lampada.shadow_bias = 0.04
	lampada.light_cull_mask = TeloOmbre.STRATO_TELO   # strati: fuori scena (il nodo è appena nato)
	lampada.visible = false
	lampada.set_meta(&"risveglio_ignora", true)
	lampada.set_meta("grafica_priorita_ombra", 0)   # senza quest'ombra il teatro non esiste: resta anche al minimo
	g.add_child(lampada)
	lei = MedusaAffacciata.new()
	lei.name = "OmbraDiJilly"
	lei.model = LeiOblo.MODELLO
	lei.bell_material = LeiOblo.CAMPANA
	lei.material_map = LeiOblo.MATERIALI.duplicate()
	lei.animazioni_inseguimento = true
	lei.animazione = &"inseguimento/incombe"
	lei.gocce = false
	lei.visible = false
	add_child(lei)
	_solo_ombra()
	var ap := _ap()
	if ap and ResourceLoader.exists(CLIP) and not ap.has_animation_library(&"ombra"):
		ap.add_animation_library(&"ombra", load(CLIP) as AnimationLibrary)
	anima("attesa", 0.0)
	lei.position = Vector3(0, _altezza, Z)


func _solo_ombra() -> void:
	for n in lei.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		# (le lampade dietro il telo accendono solo il suo strato: per farci ombra deve starci anche lei)
		Strati.metti(n as GeometryInstance3D, (n as GeometryInstance3D).layers | TeloOmbre.STRATO_TELO)
	for n in lei.find_children("*", "Light3D", true, false):
		(n as Light3D).visible = false
	var l := lei.find_children("*", "Skeleton3D", true, false)
	_sk = l[0] as Skeleton3D if l.size() > 0 else null


func _ap() -> AnimationPlayer:
	return lei.find_child("AnimationPlayer", true, false) as AnimationPlayer


## "attesa", "carezza", "per_mano", "saluta_ombra"... dalla libreria delle ombre; se manca, la posa delle condotte.
func anima(nome: String, fondi := 0.4) -> void:
	var ap := _ap()
	if ap == null:
		return
	var n := StringName("ombra/" + nome)
	if not ap.has_animation(n):
		n = &"inseguimento/incombe"
	if ap.current_animation != n:
		ap.play(n, fondi)


## Arriva (o se ne va) accanto a un'ombra che cade a [param x] sul telo.
func vieni(x: float, secondi := 0.8) -> void:
	if presenza <= 0.01:
		_x = clampf(x, -5.0, 5.0)
	_x_voluta = clampf(x, -5.0, 5.0)
	voluta = 1.0
	rapidita = 1.0 / maxf(secondi, 0.05)


func vattene(secondi := 0.7) -> void:
	voluta = 0.0
	rapidita = 1.0 / maxf(secondi, 0.05)
	preme_voluto = 0.0


## La sposta a [param x] (del teatro, non del telo).
func sposta(x: float) -> void:
	_x_voluta = clampf(x, -5.6, 5.6)


## Lei si mette in modo che l'ombra della sua mano cada in [param p] (coordinate del teatro, sul telo): la guancia o la
## mano della tua ombra. Le mani combaciano sempre.
func tocca(p: Vector3) -> void:
	if _sk == null:
		return
	var m := to_local(osso(chi_preme))
	var k := (TeatroOmbre.TELO_Z - LAMPADA.z) / (fondo - LAMPADA.z)
	# (il polso: il palmo sta 12 cm più in là)
	var o := LAMPADA + (Vector3(p.x - 0.11 * k, p.y, TeatroOmbre.TELO_Z) - LAMPADA) / k
	_x_voluta = clampf(lei.position.x + o.x - m.x, -5.6, 5.6)
	altezza = clampf(_altezza + (o.y - m.y), -2.9, -0.9) if presenza > 0.6 else altezza
	if presenza < 0.3:
		_x = _x_voluta


## Da un punto fra la lampada e il telo a dove cade la sua ombra sulla stoffa (coordinate del teatro).
static func sul_telo(p: Vector3) -> Vector3:
	var k := (TeatroOmbre.TELO_Z - LAMPADA.z) / maxf(p.z - LAMPADA.z, 0.05)
	var q := LAMPADA + (p - LAMPADA) * k
	q.z = TeatroOmbre.TELO_Z
	return q


## Quanto l'ombra è più grande del vero.
static func ingrandisce() -> float:
	return (TeatroOmbre.TELO_Z - LAMPADA.z) / (Z - LAMPADA.z)


func osso(nome: String) -> Vector3:
	var i := _sk.find_bone(nome) if _sk else -1
	return _sk.global_transform * _sk.get_bone_global_pose(i).origin if i >= 0 else lei.global_position + Vector3.UP * 3.0


## Palmo e dita che premono la stoffa, per TeloOmbre.premi (punti nel mondo).
func pressioni() -> Array:
	if preme < 0.02 or not lei.visible:
		return []
	var p := sul_telo(to_local(osso(chi_preme)))
	return TeloOmbre.mano(to_global(p), 0.13 * preme, 0.5 if chi_preme.ends_with("L") else -0.5)


func _process(delta: float) -> void:
	_t += delta
	presenza = move_toward(presenza, voluta, delta * rapidita)
	preme = move_toward(preme, preme_voluto * presenza, delta * 1.8)
	_x = lerpf(_x, _x_voluta, 1.0 - exp(-delta * 3.2))
	if not is_nan(altezza_fissa):
		altezza = altezza_fissa
	_altezza = lerpf(_altezza, altezza, 1.0 - exp(-delta * 3.0))
	var c := smoothstep(0.0, 1.0, presenza)
	# sale dal canale e ci ridiscende
	lei.position = Vector3(_x, _altezza - (1.0 - c) * 2.6, fondo)
	if lei.visible != (presenza > 0.005):
		lei.visible = presenza > 0.005
	lampada.light_energy = energia * c * (0.94 + 0.06 * sin(_t * 2.3))
	lampada.visible = c > 0.003 and not solo_ombra_calda
	if telo:
		telo.rimanda(&"lei", ROSA, 0.55 * c if lampada.visible else 0.0, _guarda.x)
	# un lume, non un'alba: la lampada guarda dove siete voi due, il resto del telo resta nero
	var verso_x := lerpf(_guarda.x, sul_telo(Vector3(lei.position.x, 1.9, fondo)).x + 0.5, 1.0 - exp(-delta * 4.0))
	_guarda = Vector3(verso_x, 1.75, TeatroOmbre.TELO_Z)
	lampada.look_at(to_global(_guarda))
