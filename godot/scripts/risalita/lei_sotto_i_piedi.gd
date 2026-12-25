class_name LeiSottoIPiedi
extends Node3D
## Il corridoio finale del labirinto dei cieli (LabirintoCieli, colonna A; docs/visione/reparti/risalita_fiume.md, 10). Lei non ti insegue: nuota
## a pancia in su sotto la griglia, al tuo passo, un passo più avanti, e l'occhio ti segue. Quando la nave pende l'onda le porta il viso
## alle sbarre. Non prende. Resta in fondo, sotto le scale, e va giù. Coordinate del fiume; figlio del Labirinto.

signal arrivata
## Le nocche hanno risposto a un passo.
signal nocche

## Quanto sta davanti ai tuoi piedi (m), quanto è pronta a starti dietro (1/s), quanto ci mette a salire dal fondo (s).
const AVANTI := 1.6
## Quando l'onda la porta su scivola avanti di altrettanto (m): il viso, 2,1 m sotto i tuoi occhi, entra nel bordo basso dello schermo solo oltre
## i 3,5 m, e così lo vede anche chi cammina guardando dritto (collaudo di post-camera, 25 dicembre).
const SCIVOLA := 2.5
const PASSO := 3.0
const SALE := 2.6
## Quanto sporge l'occhio dal suo osso (m). E a che quota sta: sotto il pelo, e quanto sale l'onda (mai fuori dal pelo: la
## cornea che lo buca fa sembrare vuoto l'occhio).
const SPORGE := 0.14
const SOTTO := 0.16
const ONDA := 0.10

var labirinto: LabirintoCieli
var lei: MedusaAffacciata
var _luce: OmniLight3D
var _sk: Skeleton3D
var _osso := -1
var _su := 0.0
var _z := 0.0
var _x := 0.0
var _in_scena := false
var _finita := false
## Il suono (coordinatore, 25 dicembre): SILENZIO secondi di niente, restano solo i tuoi passi; poi le sue nocche scorrono sulle sbarre a ogni
## tuo passo, un attimo dopo. Ti fermi, si fermano.
const SILENZIO := 3.0
const RITARDO := 0.11
var _t_dentro := 0.0
var _colpi := 0
## Per gli scatti: fermo dove lo si mette.
var fermo := false


func _crea() -> void:
	lei = MedusaAffacciata.new()
	lei.name = "LeiSupina"
	lei.model = LeiOblo.MODELLO
	lei.bell_material = LeiOblo.CAMPANA
	lei.material_map = LeiOblo.MATERIALI.duplicate()
	lei.animazione = &"fluttua"
	lei.gocce = false
	lei.angolo_occhio = 38.0
	lei.visible = false
	add_child(lei)
	_sk = lei.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_osso = _sk.find_bone(lei.osso_occhio)
	_luce = OmniLight3D.new()
	_luce.name = "LuceSottoIPiedi"
	_luce.light_color = AcquaDiLei.ROSA
	_luce.light_energy = 0.0
	_luce.omni_range = AcquaDiLei.LUCE_SOTTO_PORTATA
	_luce.shadow_enabled = true
	_luce.visible = false
	_luce.set_meta(&"risveglio_ignora", true)
	add_child(_luce)


## Il giocatore è nel corridoio (la colonna A, sul palco)?
func nel_corridoio(q: Vector3) -> bool:
	return q.x < LabirintoCieli.X0 + LabirintoCieli.LX and q.y > LabirintoCieli.PALCO - 0.2 and q.z < LabirintoCieli.Z0 and q.z > LabirintoCieli.Z0 - LabirintoCieli.LZ * 9.0


func _process(delta: float) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or labirinto == null:
		return
	var q := labirinto.to_local(p.global_position)
	var qui := nel_corridoio(q) and GameState.luci == GameState.Luci.BLACKOUT
	# (il modello si crea due celle prima, mentre si è ancora fra le quinte)
	if lei == null and labirinto.sul_palco(p) and q.z < LabirintoCieli.centro("C8").z:
		_crea()
	if lei == null:
		return
	if qui and not _in_scena and not _finita:
		_entra(q)
	elif not qui and _in_scena and _su <= 0.0:
		_esce()
	if not _in_scena:
		return
	_t_dentro += delta
	_su = move_toward(_su, 1.0 if qui else 0.0, delta / SALE)
	if not fermo:
		var voglio := minf(q.z + avanti(), LabirintoCieli.Z0 - 0.7)
# (il ritardo della rincorsa si compensa con la tua velocità: camminando o correndo sta sempre lì davanti)
		voglio = minf(voglio + (labirinto.global_basis.inverse() * p.velocity).z / PASSO, LabirintoCieli.Z0 - 0.7)
		_z = lerpf(_z, voglio, 1.0 - exp(-PASSO * delta))
		_x = lerpf(_x, clampf(q.x, LabirintoCieli.X0 + 0.7, LabirintoCieli.X0 + LabirintoCieli.LX - 0.7), 1.0 - exp(-1.6 * delta))
		if _z > LabirintoCieli.Z0 - 0.75 and not _finita:
			_finita = true
			arrivata.emit()
	metti(delta)


func _entra(q: Vector3) -> void:
	_in_scena = true
	_su = 0.0
	_z = q.z + 1.6
	_x = q.x
	if labirinto.lei:
		labirinto.lei.lascia()
		labirinto.lei.abilitata = false
	Lei.occupato(&"labirinto", true)
	_t_dentro = 0.0
	_colpi = 0
	Audio.silenzio(SILENZIO)
	var p := GameState.player
	if not p.footstep.is_connected(_su_passo):
		p.footstep.connect(_su_passo)


## Un tuo passo: lei fa scorrere le nocche lì sotto. Piano le prime volte, poi sempre più vicino.
func _su_passo(_superficie: StringName, _bagnato: bool, _forza: float) -> void:
	if not _in_scena or _t_dentro < SILENZIO or _su < 0.9:
		return
	await get_tree().create_timer(RITARDO, false).timeout
	if not is_inside_tree() or not _in_scena:
		return
	_colpi += 1
	var lato := 0.32 if _colpi % 2 == 0 else -0.32
	Audio.suona(&"nocche_sbarre", labirinto.to_global(Vector3(_x + lato, LabirintoCieli.PALCO - 0.05, _z - 0.35)), lerpf(-9.0, 0.0, minf(_colpi / 8.0, 1.0)), 1.0)
	nocche.emit()


func _esce() -> void:
	_in_scena = false
	lei.visible = false
	_luce.visible = false
	AcquaDiLei.fai_brillare(_luce, false)
	if labirinto.lei:
		labirinto.lei.abilitata = true
	Lei.occupato(&"labirinto", false)


func _onda() -> float:
	return maxf(0.0, sin(TAU * labirinto._t / LabirintoCieli.PERIODO))


## Quanto sta davanti adesso (m).
func avanti() -> float:
	# (e una volta di sicuro, appena partono le nocche: chi attraversa di corsa ci mette sette secondi e può non incontrare l'onda)
	var prima := smoothstep(SILENZIO - 0.4, SILENZIO + 0.5, _t_dentro) * (1.0 - smoothstep(SILENZIO + 2.2, SILENZIO + 3.4, _t_dentro))
	return AVANTI + SCIVOLA * maxf(smoothstep(0.1, 0.9, _onda()), prima)


## Lei e la sua luce, supine: la testa verso dove vai, il viso in su.
func metti(_delta: float) -> void:
	var k := smoothstep(0.0, 1.0, _su)
	var onda := _onda()
	var occhio := LabirintoCieli.PELO - SOTTO + ONDA * onda * onda - 0.9 * (1.0 - k)
	lei.visible = k > 0.01
	lei.basis = Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP) * Basis(Vector3.UP, 0.07 * sin(labirinto._t * 0.8))
	# (si tiene fermo il viso, non i piedi: l'animazione la fa andare su e giù di 10 cm)
	var o := lei.global_transform.affine_inverse() * _sk.global_transform * _sk.get_bone_global_pose(_osso).origin
	lei.position = Vector3(_x, occhio - SPORGE, _z) - lei.basis * o
	_luce.visible = lei.visible
	_luce.position = Vector3(_x + 0.42, LabirintoCieli.PELO + 0.10 - 0.8 * (1.0 - k), _z + 0.12)      # (di fianco al viso, un palmo sopra il pelo)
	_luce.light_energy = 2.8 * k
	AcquaDiLei.fai_brillare(_luce, true, labirinto.to_global(Vector3(0, LabirintoCieli.PELO, 0)).y)


func _exit_tree() -> void:
	if _in_scena:
		Lei.occupato(&"labirinto", false)
