class_name AiutiStrada
extends Node3D
## Chi aiuta chi si è perso (visione 3.9): il Regista dice quando ([signal Regista.aiuto_chiesto]), qui si fa. Non è mai un
## cartello: è la nave, poi un bambino, che ti vogliono di là.
##   1 (75 s)    la lampada più vicina alla strada giusta esita due volte, e di là gocciola
##   2 (150 s)   piedini che ci corrono, e impronte turchesi ancora fresche davanti alla meta
##   3 (240 s)   di là uno ridacchia
##   4 (360 s)   il cartello coi gesti, sull'Hud
## La meta è il prossimo [Checkpoint] della strada. Un enigma con la meta altrove lo dice: AiutiStrada.meta = il_nodo (null quando
## è fatto). Tutto parte dal posto vero, quindi non può mandare dalla parte sbagliata; le impronte compaiono solo non viste.

const TURCHESE := Color(0.16, 0.72, 0.70)
## Oltre, il suono si sente da questa distanza, nella direzione giusta (m).
const UDITO := 13.0
const LAMPADA_ENTRO := 9.0

## La meta dell'enigma in corso, se non è il prossimo checkpoint.
static var meta: Node3D

## L'ultimo aiuto dato: grado, dove, lampada, impronte (per le prove).
var ultimo := {}


func _ready() -> void:
	name = "AiutiStrada"
	Regista.aiuto_chiesto.connect(func(grado: int, _z): aiuta(grado))


static func prossima_meta() -> Node3D:
	if is_instance_valid(meta) and meta.is_inside_tree():
		return meta
	meta = null
	var fatto := int(GameState.snapshot.get("order", -100000))
	var trovato: Checkpoint = null
	for n in GameState.get_tree().get_nodes_in_group(Checkpoint.GRUPPO):
		var c := n as Checkpoint
		if c.order <= fatto or not c.monitoring or (c.solo_al_buio and GameState.luci != GameState.Luci.BLACKOUT):
			continue
		if trovato == null or c.order < trovato.order:
			trovato = c
	return trovato


func aiuta(grado: int) -> void:
	var g := GameState.player
	var m := prossima_meta()
	ultimo = {"grado": grado, "meta": m}
	if g == null or not is_instance_valid(g) or m == null or grado > 3:
		return
	var occhi := g.get_eye_position()
	var dove := m.global_position + Vector3.UP * 0.6
	var verso := dove - occhi
	var senti := occhi + verso.limit_length(UDITO)
	ultimo["dove"] = senti
	match grado:
		1:
			var l := _lampada(m.global_position, occhi)
			ultimo["lampada"] = l
			if l:
				_esita(l)
			for i in 4:
				get_tree().create_timer(0.6 + i * 0.9, false).timeout.connect(func(): Audio.suona(&"goccia_pavimento", senti, 4.0))
		2:
			var da := occhi + verso.limit_length(3.0) + Vector3.DOWN * 1.2
			Audio.viaggia(&"finale_piedini", PackedVector3Array([da, senti + Vector3.DOWN * 0.6]), 3.6, -2.0)
			ultimo["impronte"] = _impronte(m.global_position, occhi)
		3:
			Audio.suona(&"bimbo_risatina", senti, 0.0)


## La lampada accesa più vicina alla meta, che il giocatore ha a portata d'occhio.
func _lampada(m: Vector3, occhi: Vector3) -> Light3D:
	var scelta: Light3D = null
	var meglio := LAMPADA_ENTRO
	for n in get_tree().root.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if l is DirectionalLight3D or not l.is_visible_in_tree() or l.light_energy < 0.3 or l.light_negative:
			continue
		var d := l.global_position.distance_to(m)
		if d < meglio and l.global_position.distance_to(occhi) < 30.0 and l.global_position.distance_to(occhi) > 2.5:
			meglio = d
			scelta = l
	return scelta


## Due cali morbidi, non lampi: lenti abbastanza anche per chi soffre i lampeggi.
func _esita(l: Light3D) -> void:
	var piena := l.light_energy
	var t := l.create_tween()
	for giu: float in [0.25, 0.10]:
		t.tween_property(l, ^"light_energy", piena * giu, 0.22).set_trans(Tween.TRANS_SINE)
		t.tween_property(l, ^"light_energy", piena, 0.45).set_trans(Tween.TRANS_SINE)
		t.tween_interval(0.35)


## Sei passi piccoli e turchesi che arrivano alla meta dalla parte del giocatore. Solo dove c'è pavimento e nessuno guarda.
func _impronte(m: Vector3, occhi: Vector3) -> Array[Decal]:
	var out: Array[Decal] = []
	var dir := Vector3(m.x - occhi.x, 0.0, m.z - occhi.z)
	if dir.length() < 3.0:
		return out
	dir = dir.normalized()
	var spazio := get_world_3d().direct_space_state
	var lato := dir.cross(Vector3.UP)
	for k in 6:
		var p := m - dir * (0.5 + 0.42 * k) + lato * (0.07 if k % 2 == 0 else -0.07)
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p + Vector3.DOWN * 1.6, Layers.WORLD)
		var u := spazio.intersect_ray(q)
		if u.is_empty() or (u.normal as Vector3).y < 0.95 or Vista.vede_punto(u.position):
			break
		var d := TiRimetteAPosto.posa_impronta(self, u.position, dir, k % 2 == 0, 0.0, 0.85)
		d.modulate = Color(TURCHESE, 0.85)
		out.append(d)
	# (si asciugano: la strada già fatta non resta segnata)
	if not out.is_empty():
		var t := create_tween()
		t.tween_interval(90.0)
		t.tween_method(func(a: float): for d in out: if is_instance_valid(d): d.modulate.a = a, 0.85, 0.0, 12.0)
		t.tween_callback(func(): for d in out: if is_instance_valid(d): d.queue_free())
	return out
