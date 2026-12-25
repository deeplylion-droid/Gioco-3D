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
	&"pupilla": [2.8, 2.44, 2.6, 1.5],
	&"abbraccio": [4.2, 3.7, 4.05, 2.6],
	&"fila": [4.0, 3.6, 3.85, 2.4],
	&"polso": [3.3, 2.95, 3.25, 1.9],
}
const CLIP := {&"pupilla": &"prende_viso", &"abbraccio": &"abbraccia", &"polso": &"tocca_segno", &"fila": &"in_fila"}
## Dove sta la tua testa, nello spazio del suo corpo (gesti.json, «occhi»).
const OCCHI := {&"pupilla": Vector3(0.0, 4.3, 1.62), &"fila": Vector3(0.0, 4.3, 1.62), &"abbraccio": Vector3(0.0, 4.3, 1.62), &"polso": Vector3(-0.05, 2.45, 2.55)}
## Il pelo dell'acqua nello spazio del suo corpo, nei gesti al bordo.
const PELO := 0.88
const STIVALE := Vector3(-0.10, 1.06, 2.30)
const POLSO := Vector3(-0.06, 1.66, 2.02)
## La camera non le entra mai nella pelle.
const VICINO_MINIMO := 0.38

const _RICORDI := preload("res://scripts/game/stato_lei.gd")

var quale: StringName
var lei: MedusaAffacciata
## Il primo tocco, che non uccide: due colpetti, il dito che segue i puntini sul polso, tre note, e ti lascia.
var tocco := false
var _da := Transform3D.IDENTITY
var _fatti := {}
var _lei_da := Transform3D.IDENTITY
var _lei_a := Transform3D.IDENTITY
var _acqua: ColorRect
var _dentro: OmniLight3D


## Che cosa ti ha tradito, e quindi come ti prende. Si chiama quando la presa è appena cominciata.
static func scegli(l: Node3D) -> StringName:
	if not accese() or not l is MedusaAffacciata or l.has_meta(&"camera_morte") or l.has_meta(&"fauce"):
		return &"fauce"
	if l.get_parent() is LeiTunnel or _RICORDI.prese.is_empty():
		return &"fauce"
	return Lei.presa_per(SensoDiLei.causa())


func comincia(l: MedusaAffacciata, camera_da: Transform3D, nome: StringName, pelo := NAN) -> void:
	lei = l
	_da = camera_da
	quale = nome
	_lei_da = l.global_transform
	l.process_mode = Node.PROCESS_MODE_INHERIT
	l.segui_con_la_testa(0.0, 0.05)
	# (le mani e il collo sono del gesto: la pausa della bambola qui non c'entra)
	l.bambola = 0.0
	l.gesto(CLIP[quale], &"", 0.3 if quale == &"polso" else 0.12)
	_lei_a = _dove_va_lei(pelo)
	Audio.silenzio(PRESE[quale][0])
	for o in Lei.occhi:
		if o._medusa == l:
			o.spegni(0.3)
	# la luce viene solo da dentro di lei: quelle davanti si spengono, e si accende la campana
	for n in l.find_children("*", "OmniLight3D", true, false):
		create_tween().tween_property(n, ^"light_energy", 0.0, 0.3)
	_dentro = OmniLight3D.new()
	_dentro.light_color = AcquaDiLei.ROSA
	_dentro.light_energy = 0.0
	_dentro.omni_range = 4.0
	_dentro.shadow_enabled = false
	_dentro.position = Vector3(0.0, 2.3, 0.1)
	l.add_child(_dentro)
	create_tween().tween_property(_dentro, ^"light_energy", 1.1, 0.4)
	if l.vivo:
		l.vivo.segue_umore = false
		# (un gesto senza palpebra lascia quella di prima: qui comincia sempre a occhio aperto)
		l.vivo.palpebra_clip = 0.0
		l.vivo.stato(&"tenera", 0.4)
		l.vivo.mette(&"luce", 0.7, 0.4)
	if quale in [&"abbraccio", &"polso"] and not tocco:
		_acqua = ColorRect.new()
		_acqua.set_anchors_preset(Control.PRESET_FULL_RECT)
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/ui/acqua_che_sale.gdshader")
		_acqua.material = m
		_acqua.mouse_filter = Control.MOUSE_FILTER_IGNORE
		get_parent().add_child(_acqua)
		get_parent().move_child(_acqua, 0)


func _exit_tree() -> void:
	if is_instance_valid(_acqua):
		_acqua.queue_free()
	if is_instance_valid(_dentro):
		_dentro.queue_free()
	if is_instance_valid(lei) and lei.vivo:
		lei.vivo.segue_umore = true
		lei.vivo.lascia(&"luce")
		lei.vivo.lascia(&"pupilla")


## Lei resta nella sua acqua: di traverso arrivi tu, in altezza si china lei. Nell'abbraccio invece ti è già dietro.
func _dove_va_lei(pelo: float) -> Transform3D:
	var o: Vector3 = OCCHI[quale]
	var avanti := (-_da.basis.z * Vector3(1, 0, 1)).normalized()
	if quale == &"abbraccio":
		var dietro := Basis.looking_at(avanti, Vector3.UP, true)
		return Transform3D(dietro, _da.origin - dietro * o)
	var a_te := ((_da.origin - _lei_da.origin) * Vector3(1, 0, 1))
	if a_te.length() < 0.1:
		a_te = -avanti
	var b := Basis.looking_at(a_te.normalized(), Vector3.UP, true)
	var pos := _lei_da.origin
	pos.y = _da.origin.y - o.y if quale in [&"pupilla", &"fila"] else (pelo if not is_nan(pelo) else _da.origin.y - 1.75) - PELO
	return Transform3D(b, pos)


func _una_volta(id: StringName) -> bool:
	if _fatti.has(id):
		return false
	_fatti[id] = true
	return true


## La camera al secondo [param t] della presa.
func passo(t: float) -> Transform3D:
	var posa := _da
	# (chiamare una funzione di uno script su un oggetto liberato chiude il gioco: la sua zona può sparire a metà presa)
	if not is_instance_valid(lei):
		return posa
	# (dalla seconda morte si comincia a metà: anche la sua clip)
	if _una_volta(&"clip") and t > 0.3:
		var ap := lei.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap and ap.is_playing():
			ap.play(ap.current_animation, 0.0)
			ap.seek(t, true)
	match quale:
		&"pupilla":
			posa = _pupilla(t)
		&"abbraccio":
			return _abbraccio(t)
		&"polso":
			posa = _polso(t)
		&"fila":
			posa = _fila(t)
	# (anche mentre arriva: mai a meno di due spanne dal suo occhio)
	var via := posa.origin - lei.get_eye_position()
	if via.length() < 0.5 and via.length() > 0.01:
		posa.origin += via.normalized() * (0.5 - via.length())
	return posa


func nero(t: float) -> float:
	return smoothstep(PRESE[quale][1], PRESE[quale][2], t)


## Lei va al suo posto nei primi istanti, in un gesto solo.
func _lei_al_posto(t: float, in_tempo := 0.3) -> void:
	var k := smoothstep(0.0, in_tempo, t)
	lei.global_transform = Transform3D(Basis(_lei_da.basis.get_rotation_quaternion().slerp(_lei_a.basis.get_rotation_quaternion(), k)),
			_lei_da.origin.lerp(_lei_a.origin, k))


func _via_la_lancia(t: float, da: float, a: float) -> void:
	var g := GameState.player
	var z := g.water_pack.view_model if g and is_instance_valid(g) and g.water_pack else null
	if z:
		if _una_volta(&"lancia"):
			z.set_meta(&"y", z.position.y)
		z.position.y = float(z.get_meta(&"y", z.position.y)) - 0.7 * smoothstep(da, a, t)
		z.visible = t < a


## Lo sguardo come (giro, alzata): si mescolano gli angoli, non i quaternioni, così l'orizzonte non rolla mai.
func _verso(da: Vector3, a: Vector3) -> Vector2:
	return _angoli((a - da).normalized())


func _angoli(d: Vector3) -> Vector2:
	return Vector2(atan2(-d.x, -d.z), asin(clampf(d.y, -1.0, 1.0)))


func _mescola(a: Vector2, b: Vector2, k: float) -> Vector2:
	return Vector2(lerp_angle(a.x, b.x, k), lerpf(a.y, b.y, k))


func _miscela(v: Vector2, pos: Vector3, k: float) -> Transform3D:
	var w := _mescola(_angoli(-_da.basis.z), v, k)
	return Transform3D(Basis.from_euler(Vector3(w.y, w.x, 0.0)), _da.origin.lerp(pos, k))


# --- La pupilla ------------------------------------------------------------------------------------------------------------

## Ti ha tradito la luce. Le mani ti tengono dritto il viso, piano. La pupilla si allarga finché il nero è tutto quello che
## c'è. Sbatte la palpebra. Buio.
func _pupilla(t: float) -> Transform3D:
	_lei_al_posto(t)
	_via_la_lancia(t, 0.05, 0.4)
	if _una_volta(&"stringe"):
		if lei.vivo:
			lei.vivo.pupilla_a(0.6, 0.1)
		Audio.suona(&"lei_tre_note", lei.get_eye_position())
	if t > 1.2 and _una_volta(&"allarga"):
		if lei.volto:
			lei.volto.fermo = true
		if lei.vivo:
			lei.vivo.pupilla_a(2.0, 1.1)
			lei.vivo.mette(&"luce", 0.25, 1.1)
		create_tween().tween_property(_dentro, ^"light_energy", 0.3, 1.1)
	var pos := lei.global_transform * (OCCHI[quale] as Vector3)
	var occhio := lei.get_eye_position()
	# (all'ultimo ti avvicini tu: due spanne)
	var d := pos.distance_to(occhio)
	pos = pos.lerp(occhio, clampf((d - 0.52) / maxf(d, 0.01), 0.0, 1.0) * smoothstep(1.4, 2.35, t))
	return _miscela(_verso(pos, occhio), pos, smoothstep(0.0, 0.35, t))


# --- L'abbraccio -----------------------------------------------------------------------------------------------------------

## Le hai dato le spalle. Due mani bagnate sugli spallacci, i piedi si staccano da terra, ti dondola due volte a tempo. La
## sua tempia contro la tua: un bordo d'iride a destra dello schermo. L'acqua sale, e l'ultima nota la finisce nel tuo orecchio.
func _abbraccio(t: float) -> Transform3D:
	var b := Basis.looking_at((-_da.basis.z * Vector3(1, 0, 1)).normalized(), Vector3.UP)
	_via_la_lancia(t, 0.45, 1.2)
	if _una_volta(&"mani"):
		Audio.suona(&"atterraggio_bagnato", _da.origin + b.z * 0.3)
	if t > 0.5 and _una_volta(&"piedi"):
		Audio.suona(&"lei_sospiro", _da.origin + b.z * 0.3)
	if t > 2.0 and _una_volta(&"nota"):
		Audio.suona(&"lei_nota_cala", _da.origin + b.x * 0.25, 4.0)
	var su := Vector3.UP * (0.40 * smoothstep(0.5, 1.15, t) - 0.7 * smoothstep(3.5, 4.2, t))
	if tocco:
		# (ti solleva appena, ti rimette giù e si ritira alle tue spalle)
		su = Vector3.UP * 0.10 * (smoothstep(0.6, 1.2, t) - smoothstep(2.0, 2.5, t))
	var dondolo := b.x * (sin((t - 0.95) * TAU / 0.9) * 0.10 * smoothstep(0.8, 1.05, t) * (1.0 - smoothstep(2.3, 2.8, t)))
	lei.global_transform = Transform3D(_lei_a.basis, _lei_a.origin + su + dondolo + (b.z * 1.8 * smoothstep(3.65, 4.2, t) if tocco else Vector3.ZERO))
	if _acqua:
		(_acqua.material as ShaderMaterial).set_shader_parameter(&"livello", 1.25 * smoothstep(3.3, 3.95, t))
	# (la tempia contro la tua; poi si sporge, e ti volti quel tanto che basta per vederle il viso)
	var q := _angoli(-b.z) + Vector2(-0.16 * smoothstep(1.7, 2.1, t), 0.0)
	q = _mescola(q, _verso(_da.origin + su + dondolo, lei.get_eye_position()), 0.75 * smoothstep(2.55, 3.0, t) * (1.0 - smoothstep(3.6, 3.9, t) if tocco else 1.0))
	return _miscela(q, _da.origin, smoothstep(0.0, 0.5, t)) \
			.translated(su + dondolo)


# --- In fila ---------------------------------------------------------------------------------------------------------------

## Ti hanno tradito i rumori. Due dita sulla testa, tac: ti raddrizza. Si allontana, scorre la fila con lo sguardo, piega la
## testa: non va bene. Torna, tac, di un niente. Chiude la palpebra, e buio. Sei uno di loro.
func _fila(t: float) -> Transform3D:
	_lei_al_posto(t)
	_via_la_lancia(t, 0.05, 0.4)
	for c in [[0.80, &"t1", 0.0], [3.30, &"t2", -8.0]]:
		if t > c[0] and _una_volta(c[1]):
			Audio.suona(&"gomma_tocca", _da.origin + Vector3.UP * 0.2, c[2], 1.2)
	if t > 3.55 and _una_volta(&"nota"):
		Audio.suona(&"lei_nota_cala", lei.get_eye_position(), 0.0)
	var pos := lei.global_transform * (OCCHI[quale] as Vector3)
	# (guardi un po' in basso, come chi sta fermo male: il primo colpo ti alza il mento, il secondo di un capello)
	var q := _verso(pos, lei.get_eye_position())
	q.y += -0.14 * (1.0 - smoothstep(0.80, 0.92, t)) + 0.03 * smoothstep(0.80, 0.92, t) - 0.03 * smoothstep(3.30, 3.38, t)
	return _miscela(q, pos, smoothstep(0.0, 0.35, t))


# --- Il polso --------------------------------------------------------------------------------------------------------------

## Ti hanno tradito i rumori: ti ha preso per lo stivale. Due colpetti, come a chi dorme. Il primo tocco finisce lì: il dito
## segue i puntini sul polso, tre note in su, e ti lascia. Dopo, le stesse due pacche, ti guarda, e ti porta giù.
func _polso(t: float) -> Transform3D:
	# (la guardia di [method passo] legge l'occhio del fotogramma prima: se si china troppo in fretta ti passa addosso)
	# (prima si china e poi si accosta: se fa le due cose insieme la testa ti sfiora)
	_lei_al_posto(maxf(t - 0.22, 0.0), 0.5)
	# (ti porta giù con lei: scendete insieme, e il viso non lo perdi mai)
	if not tocco:
		lei.global_position.y -= 1.6 * smoothstep(2.35, 3.1, t)
	_via_la_lancia(t, 0.2, 0.8)
	if _una_volta(&"mano"):
		Audio.suona(&"atterraggio_bagnato", _da.origin + Vector3.DOWN * 1.4, 2.0)
	for c in [[1.52, &"c1"], [1.75, &"c2"]]:
		if t > c[0] and _una_volta(c[1]):
			Audio.suona(&"gomma_tocca", _da.origin + Vector3.DOWN * 1.2, -4.0)
	# (al secondo colpetto alza il viso: è te che guarda)
	if t > 1.35 and _una_volta(&"alza"):
		lei.segui_con_la_testa(1.0, 0.35)
	if tocco and t > 2.25 and _una_volta(&"china"):
		lei.segui_con_la_testa(0.0, 0.3)
	var stivale := lei.global_transform * STIVALE
	var occhio := lei.get_eye_position()
	var pos := lei.global_transform * (OCCHI[quale] as Vector3)
	# (ti tira giù alla sua altezza: il viso di fronte, a un metro)
	var viso := smoothstep(1.3, 1.85, t) if not tocco else smoothstep(3.0, 3.45, t)
	pos = pos.lerp(lei.global_transform * Vector3(-0.03, 1.70, 2.72), viso)
	# (le passi accanto al viso, mai dentro)
	var via := pos - occhio
	if via.length() < 0.5:
		pos = occhio + (via.normalized() if via.length() > 0.01 else Vector3.BACK) * 0.5
	var q := _mescola(_verso(pos, stivale), _verso(pos, occhio), smoothstep(1.15, 1.6, t))
	if tocco:
		var c := Corpo.di(GameState.player) if GameState.player else null
		if t > 2.35 and _una_volta(&"segno") and c:
			c.segno_vai(1.0, 0.8)
		if t > 3.15 and _una_volta(&"note"):
			Audio.suona(&"lei_tre_note", occhio)
			if c:
				c.segno_riposo()
		q = _mescola(q, _verso(pos, lei.global_transform * POLSO), smoothstep(1.95, 2.35, t) * (1.0 - smoothstep(3.1, 3.4, t)))
		return _miscela(q, pos, smoothstep(0.12, 0.55, t))
	if t > 2.0 and _una_volta(&"guarda") and lei.vivo:
		lei.vivo.pupilla_a(1.9, 0.6)
	if t > 2.3 and _una_volta(&"giu"):
		Audio.suona(&"tuffo", occhio, -4.0, 0.8)
	if _acqua:
		(_acqua.material as ShaderMaterial).set_shader_parameter(&"livello", 1.25 * smoothstep(2.6, 3.0, t))
	return _miscela(q, pos, smoothstep(0.12, 0.55, t))
