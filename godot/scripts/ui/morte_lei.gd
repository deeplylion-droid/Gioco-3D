class_name MorteLei
extends Node
## «La presa dice l'errore» (jilly-mente, 5). Muori in un modo diverso secondo come ti sei tradito, e dopo tre volte la
## regola la sai. Non uccide: ti rimette a posto. La fauce intera resta alla prima presa che uccide e nel tunnel
## (DECISIONI.md, 18); tutte le altre fanno paura con la tenerezza, senza glitch, senza urlo e senza lampo rosso.
## DeathSequence chiede [method scegli]; se la risposta non è &"fauce" la camera, il nero e i suoni li conduce questa.
## Indietro: MorteLei.prese_nuove = false.

## Vero o falso; null (di serie): accese nel gioco, spente nei test e negli scatti, come il Regista.
static var prese_nuove: Variant = null


static func accese() -> bool:
	return bool(prese_nuove) if prese_nuove != null else not Game.is_automated()


## nome -> [durata, inizio del nero, fine del nero, da dove comincia dalla seconda morte allo stesso punto (s)]
const PRESE := {
	&"pupilla": [2.8, 2.42, 2.62, 1.55],
	&"abbraccio": [3.2, 2.62, 3.1, 1.75],
}
## La camera non le entra mai nella pelle.
const VICINO_MINIMO := 0.38

const _RICORDI := preload("res://scripts/game/stato_lei.gd")

var quale: StringName
var lei: MedusaAffacciata
var _da := Transform3D.IDENTITY
var _fatti := {}
var _lei_da := Transform3D.IDENTITY
var _acqua: ColorRect
var _luce: OmniLight3D


## Che cosa ti ha tradito, e quindi come ti prende. Si chiama quando la presa è appena cominciata.
static func scegli(l: Node3D) -> StringName:
	if not accese() or not l is MedusaAffacciata or l.has_meta(&"camera_morte") or l.has_meta(&"fauce"):
		return &"fauce"
	if l.get_parent() is LeiTunnel or _RICORDI.prese.is_empty():
		return &"fauce"
	return Lei.presa_per(SensoDiLei.causa())


func comincia(l: MedusaAffacciata, camera_da: Transform3D, nome: StringName) -> void:
	lei = l
	_da = camera_da
	quale = nome
	_lei_da = l.global_transform
	l.process_mode = Node.PROCESS_MODE_INHERIT
	var ap := l.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var clip := StringName("inseguimento/" + {&"pupilla": "prende_viso", &"abbraccio": "abbraccia"}[quale])
	if ap and ap.has_animation(clip):
		ap.play(clip, 0.12)
	elif ap and ap.has_animation(&"inseguimento/incombe"):
		ap.play(&"inseguimento/incombe", 0.18)
	l.bambola = 1.0
	Audio.silenzio(PRESE[quale][0])
	# (il viso si legge anche nel buio: la sua luce, vicina e morbida)
	_luce = OmniLight3D.new()
	_luce.light_color = AcquaDiLei.ROSA
	_luce.light_energy = 0.0
	_luce.omni_range = 2.2
	_luce.shadow_enabled = false
	add_child(_luce)
	if quale == &"abbraccio":
		_acqua = ColorRect.new()
		_acqua.color = Color(0.16, 0.05, 0.11, 0.86)
		_acqua.set_anchors_preset(Control.PRESET_FULL_RECT)
		_acqua.anchor_top = 1.0
		_acqua.mouse_filter = Control.MOUSE_FILTER_IGNORE
		get_parent().add_child(_acqua)
		get_parent().move_child(_acqua, 0)


func _una_volta(id: StringName) -> bool:
	if _fatti.has(id):
		return false
	_fatti[id] = true
	return true


## La camera al secondo [param t] della presa.
func passo(t: float) -> Transform3D:
	match quale:
		&"pupilla":
			return _pupilla(t)
		&"abbraccio":
			return _abbraccio(t)
	return _da


func nero(t: float) -> float:
	return smoothstep(PRESE[quale][1], PRESE[quale][2], t)


# --- La pupilla ------------------------------------------------------------------------------------------------------------

## Il faro si stringe; a tre decimi è a un metro. Ti tiene dritto il viso, piano. La pupilla si allarga finché il nero è
## tutto quello che c'è. Sbatte la palpebra. Buio.
func _pupilla(t: float) -> Transform3D:
	var occhio := lei.get_eye_position()
	var verso := (_da.origin - occhio)
	verso.y *= 0.35
	verso = verso.normalized()
	if _una_volta(&"stringe"):
		lei.volto.pupilla(0.6, 0.1)
		lei.pausa.inclinata = 1.0
		Audio.suona(&"lei_tre_note", occhio)
	if t > 1.1 and _una_volta(&"allarga"):
		lei.volto.fermo = true
		lei.volto.pupilla(2.0, 1.25)
	if t > 2.28 and _una_volta(&"palpebra"):
		lei.volto.palpebra(1.0, 0.16)
	var d := lerpf(maxf(_da.origin.distance_to(occhio), 1.0), 1.0, smoothstep(0.0, 0.3, t))
	d = lerpf(d, 0.72, smoothstep(0.35, 1.2, t))
	d = lerpf(d, VICINO_MINIMO + 0.06, smoothstep(1.15, 2.35, t))
	# (le mani ti raddrizzano il viso: un piccolo colpo di lato, poi dritto)
	var piega := Vector3.UP.cross(verso).normalized() * 0.05 * sin(clampf((t - 0.3) / 0.5, 0.0, 1.0) * PI)
	var pos := occhio + verso * d + piega
	_luce.global_position = occhio + verso * 0.6 + Vector3.UP * 0.35
	_luce.light_energy = 1.6 * smoothstep(0.1, 0.5, t)
	var guarda := Basis.looking_at((occhio - pos).normalized(), Vector3.UP)
	var k := smoothstep(0.0, 0.3, t)
	return Transform3D(_da.basis.get_rotation_quaternion().slerp(guarda.get_rotation_quaternion(), k), _da.origin.lerp(pos, k))


# --- L'abbraccio -----------------------------------------------------------------------------------------------------------

## Due mani bagnate sugli spallacci, i piedi si staccano da terra, ti dondola due volte a tempo. La sua tempia contro la
## tua: un bordo d'iride a destra dello schermo. L'acqua sale, e l'ultima nota la finisce dentro il tuo orecchio.
func _abbraccio(t: float) -> Transform3D:
	var b := Basis.looking_at(((-_da.basis.z) * Vector3(1, 0, 1)).normalized(), Vector3.UP)
	if _una_volta(&"mani"):
		Audio.suona(&"atterraggio_bagnato", _da.origin - b.z * -0.3)
		lei.pausa.inclinata = 1.0
	if t > 0.5 and _una_volta(&"piedi"):
		Audio.suona(&"lei_sospiro", _da.origin + b.z * 0.3)
	if t > 1.75 and _una_volta(&"nota"):
		Audio.suona(&"lei_nota_cala", _da.origin + b.x * 0.25, 4.0)
		lei.volto.palpebra_lenta()
	var su := 0.32 * smoothstep(0.45, 1.2, t)
	var dondolo := sin((t - 0.5) * TAU * 0.78) * 0.13 * smoothstep(0.5, 0.9, t) * (1.0 - smoothstep(2.4, 3.0, t))
	var giu := 0.75 * smoothstep(2.5, 3.2, t)
	var pos := _da.origin + Vector3.UP * (su - giu) + b.x * dondolo + b.z * 0.10 * smoothstep(0.0, 0.4, t)
	# lei dietro di te, girata come te; dalla tempia destra entra il bordo dell'occhio
	var k := smoothstep(1.45, 2.05, t)
	var occhio_voluto := pos + b.x * lerpf(1.15, 0.50, k) - b.z * lerpf(-0.55, 0.30, k) + Vector3.DOWN * 0.02
	lei.global_basis = Basis(Vector3.UP, 0.62) * Basis(b.x * -1.0, Vector3.UP, b.z * -1.0)
	var o := lei.get_eye_position() - lei.global_position
	if o.length() < 0.5 or o.length() > 8.0:
		o = Vector3.UP * 4.5
	lei.global_position = occhio_voluto - o
	_luce.global_position = pos + b.x * 0.3 - b.z * 0.55 + Vector3.UP * 0.2
	_luce.light_energy = 1.1 * smoothstep(0.2, 0.7, t)
	if _acqua:
		_acqua.anchor_top = 1.0 - 1.05 * smoothstep(2.35, 3.0, t)
	var guarda := Basis(Vector3.UP, -0.10 * k) * b
	var kg := smoothstep(0.0, 0.5, t)
	return Transform3D(_da.basis.get_rotation_quaternion().slerp(guarda.get_rotation_quaternion(), kg), pos)
