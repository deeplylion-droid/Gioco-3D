class_name RipreseFinale
extends Node
## Il finale visto dagli occhi: il fuoco racconta. Segue le tappe di SalaSottomarino (fase_finale_cambiata) senza toccarle:
##   girata   prima gli occhi, 40° in 0,35 s, una pausa, poi il corpo. Il fuoco è rimasto sull'oblò: sei macchie di colore
##   fermi    il fuoco arriva in 0,9 s. Le macchie sono bambini
##   porge    ti inginocchi, 42 cm in 1,1 s: per la prima volta sei alla loro altezza
##   foglio   si vede solo il pastello; negli ultimi 1,6 s il fuoco scivola oltre il bordo, sul muro dietro
## La mette Percezione quando nasce il tunnel. Ritorno: RipreseFinale.accese = false.
##
## «VENGONO VERSO DI TE»: await RipreseFinale.vengono_verso_di_te(). Le gocce cadono, si fermano, poi vengono tutte al centro
## dello schermo. Dopo, chi la chiama spegne la lanterna. Una volta sola in tutto il gioco, e SOLO se lei non c'è più.

const OBLO := 0.6
const CAMPO_FOGLIO := 34.0
const GINOCCHIO := 0.42

static var accese := true

var sala: SalaSottomarino
var _fase := ""
var _t := 0.0
var _yaw0 := 0.0
var _pitch0 := 0.0
var _campo_prima := 55.0
var _scivolato := false


static func segui(s: SalaSottomarino) -> void:
	if not accese or s.has_node(^"RipreseFinale"):
		return
	var r := RipreseFinale.new()
	r.name = "RipreseFinale"
	r.sala = s
	s.add_child(r)


## Dura circa 4,6 s. Se sei asciutto ti bagna: dieci gocce dallo schianto sull'oblò.
static func vengono_verso_di_te() -> void:
	var p := Percezione.attiva
	if p == null:
		return
	var albero := p.get_tree()
	if GocceOcchi.quante() < 10:
		GocceOcchi.bagna(10 - GocceOcchi.quante(), 1.2)
	await albero.create_timer(1.3, false).timeout
	Percezione.trattieni(1.0)                     # si fermano. Tu pensi: è qui
	await albero.create_timer(1.8, false).timeout
	Percezione.verso_di_te(true)                  # e invece vengono da te
	await albero.create_timer(1.5, false).timeout


func _ready() -> void:
	process_priority = RegiaCamera.PRIORITA - 5
	sala.fase_finale_cambiata.connect(_cambia)
	set_process(false)


func _exit_tree() -> void:
	if _fase != "":
		RegiaCamera.lascia(&"finale", 0.0)
		RegiaCamera.fuoco_via(0.0)


func _cambia(fase: String) -> void:
	# (il finale nuovo, FinaleCulla di racconto, ha le sue riprese: queste sono per quello del 15 novembre)
	for n in sala.find_children("*", "Node3D", true, false):
		var scr := n.get_script() as Script
		if scr and scr.resource_path.ends_with("finale_culla.gd"):
			return
	_fase = fase
	_t = 0.0
	set_process(fase in ["girata", "fermi", "porge", "foglio"])
	var g := RegiaCamera.giocatore()
	match fase:
		"girata":
			if g:
				_yaw0 = g.yaw
				_pitch0 = g.pitch
			RegiaCamera.fuoco(OBLO, 1.0, 0.25)
		"fermi":
			RegiaCamera.fuoco(_quanto_e_lontano(2.3), 1.0, 0.9)
		"foglio":
			_campo_prima = sala.foglio_fov
			sala.foglio_fov = CAMPO_FOGLIO
			_scivolato = false
		"nero":
			sala.foglio_fov = _campo_prima
			RegiaCamera.lascia(&"finale", 0.0)
			RegiaCamera.fuoco_via(0.0)


## La distanza dal viso di chi ti sta davanti (m).
func _quanto_e_lontano(serie: float) -> float:
	var cam := Vista.camera()
	var b: Array = sala._bambini_finale
	if cam == null or b.is_empty() or not is_instance_valid(b[0]):
		return serie
	return maxf(cam.global_position.distance_to((b[0] as Node3D).global_position + Vector3.UP * 0.95), 0.4)


func _process(delta: float) -> void:
	_t += delta
	var g := RegiaCamera.giocatore()
	if g == null:
		return
	match _fase:
		"girata":
			# (la stessa mezza volta del corpo, ma prima si voltano gli occhi)
			var d := sala.finale_girata
			var occhi := deg_to_rad(40.0) * (1.0 - pow(1.0 - clampf(_t / 0.35, 0.0, 1.0), 3.0))
			var corpo := (PI - deg_to_rad(40.0)) * smoothstep(0.35 + 0.22, d, _t)
			var testa := Basis.from_euler(Vector3(lerpf(_pitch0, g.pitch, smoothstep(0.5, d, _t)), _yaw0 + occhi + corpo, 0.0))
			RegiaCamera.scena(&"finale", Transform3D(testa, g.head.global_position))
		"fermi":
			RegiaCamera.scena(&"finale", g.head.global_transform)
		"porge":
			var giu := GINOCCHIO * smoothstep(0.0, 1.1, _t)
			var occhio := g.head.global_position + Vector3.DOWN * giu
			var dove := g.head.global_position - g.head.global_basis.z * 2.0 + Vector3.DOWN * giu * 0.4
			RegiaCamera.scena(&"finale", Ripresa.posa(occhio, dove, -1.5 * sin(PI * clampf(_t / 1.1, 0.0, 1.0))))
			RegiaCamera.fuoco(_quanto_e_lontano(1.6), 1.0, 0.4)
		"foglio":
			var cam := sala._cam_finale
			if cam == null or not is_instance_valid(cam) or sala._foglio == null:
				return
			var fine := sala.finale_abbassa + sala.finale_foglio - 1.6
			if _t < fine:
				RegiaCamera.fuoco(maxf(cam.global_position.distance_to(sala._foglio.global_position), 0.15), 1.0, 0.25)
			elif not _scivolato:
				_scivolato = true
				RegiaCamera.fuoco(cam.global_position.distance_to(sala._foglio.global_position) + 1.4, 1.0, 1.4)
