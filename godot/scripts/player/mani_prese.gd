class_name PreseMani
extends Node
## Quando ti prende (documento mani, sezione 6): cosa fanno le mani mentre DeathSequence muove la camera, e il nastro che ti
## lascia la sinistra quando riapri gli occhi. Niente sangue: solo dita che non ce la fanno.

static var attive := true

var corpo: Corpo
var tipo: StringName = &""
var t := 0.0
var _fatti := {}
var _nastro: NastroPolso


func _init(c: Corpo = null) -> void:
	corpo = c
	process_priority = 41


func _ready() -> void:
	GameState.player_died.connect(func(causa: StringName) -> void: comincia(causa))


## La causa della morte di GameState. Il giocatore nuovo, dopo la ripartenza, ha un corpo suo: vedi [method ti_riporta].
func comincia(causa: StringName) -> void:
	if not attive or not Corpo.attivo:
		return
	corpo.gesti.interrompi()
	corpo._ozio_fase = -1.0
	tipo = causa
	_fine_viso()
	t = 0.0
	_fatti.clear()
	corpo.lancia(Corpo.Lancia.APPESA)
	var s := corpo.mano(Corpo.SINISTRA)
	var d := corpo.mano(Corpo.DESTRA)
	match tipo:
		&"medusa":
			# la sinistra le si apre contro il petto; la destra molla la lancia
			s.vai(_contro_di_lei, &"aperta", 0.34, true, Vector3(-0.04, 0.02, 0.04))
			d.vai(Transform3D(Corpo.base_mano(Vector3(-0.25, 1.0, -0.55), Vector3(0.5, 0.2, 1.0)), Vector3(0.20, -0.24, -0.34)), &"difesa", 0.42, true)
			corpo.segno_vai(1.1, 0.25)
		&"caduta":
			# cercano il bordo, lo sfiorano
			s.vai(Transform3D(Corpo.base_mano(Vector3(0.05, 0.75, -0.7), Vector3(-0.1, 0.8, 0.6)), Vector3(-0.17, 0.02, -0.44)), &"tesa", 0.22, true)
			d.vai(Transform3D(Corpo.base_mano(Vector3(-0.05, 0.70, -0.7), Vector3(0.1, 0.8, 0.6)), Vector3(0.18, -0.02, -0.42)), &"tesa", 0.27, true)
		_:
			# si cade: le mani avanti
			s.vai(Transform3D(Corpo.base_mano(Vector3(0.2, 0.7, -0.8), Vector3(-0.1, 0.5, 0.9)), Vector3(-0.17, -0.12, -0.38)), &"difesa", 0.25, true)
			d.vai(Transform3D(Corpo.base_mano(Vector3(-0.2, 0.7, -0.8), Vector3(0.1, 0.5, 0.9)), Vector3(0.18, -0.16, -0.36)), &"difesa", 0.32, true)


# --- La morte col viso ---------------------------------------------------------------------------------------------------

## Quando lei ti prende il viso (MorteLei, «pupilla») la tua sinistra le si mette contro la guancia e spinge; la destra di
## lei le chiude il polso, piano, e la porta giù. Il braccio non lotta più: resta il segno acceso.
static var viso := true
const TOCCA := 0.50         # il palmo le arriva sulla guancia (s della presa)
const PRESO := 0.95         # la mano di lei è sul polso
const GIU := 1.12           # comincia a scendere: da 1,4 s il suo occhio è libero
const FONDO := 1.80

var _presa_viso: Node
var _di_lei: PresaDiLei


func _cerca_viso() -> void:
	var seq: Node = null
	for n in get_tree().root.get_children():
		if n is CanvasLayer and n.get(&"_presa") != null:
			seq = n
	if seq == null:
		seq = GameState._death_sequence
	var p: Variant = seq.get(&"_presa") if is_instance_valid(seq) else null
	if viso and p is MorteLei and (p as MorteLei).quale == &"pupilla" and is_instance_valid((p as MorteLei).lei):
		comincia_viso(p as MorteLei)


func comincia_viso(p: MorteLei) -> void:
	_presa_viso = p
	var sk: Skeleton3D = null
	for q in p.lei.find_children("*", "Skeleton3D", true, false):
		if (q as Skeleton3D).find_bone("mano.R") >= 0:
			sk = q
	if sk:
		_di_lei = PresaDiLei.new()
		_di_lei.name = "PresaPolso"
		sk.add_child(_di_lei)
	# (di solito le mani stanno davanti a tutto: qui no, le dita di lei devono poterle coprire)
	for m in corpo.materiali:
		m.set_shader_parameter(&"clip_vicino", 1.0)
	corpo.mano(Corpo.SINISTRA).vai(_sulla_guancia, &"aperta", TOCCA, false, Vector3(-0.05, 0.02, 0.05))
	corpo.mano(Corpo.DESTRA).lascia(0.3)
	corpo.lancia(Corpo.Lancia.APPESA)


## Il tempo della presa (il replay breve comincia più avanti).
func _t_viso() -> float:
	var seq := _presa_viso.get_parent()
	return float(seq.get(&"elapsed")) if seq and &"elapsed" in seq else t


## Dove sta il polso preso, nel mondo: per chi muove lei.
func polso_preso() -> Transform3D:
	return corpo.global_transform * corpo.braccia[Corpo.SINISTRA].polso


func _sulla_guancia() -> Transform3D:
	var q := _t_viso()
	var lei := (_presa_viso as MorteLei).lei if is_instance_valid(_presa_viso) else null
	if not is_instance_valid(lei):
		return polso_preso()
	var cam := corpo.global_transform
	# la guancia dalla parte della sinistra, sotto l'occhio; il palmo le sta contro e cede quando si avvicina
	var occhio := cam.affine_inverse() * lei.get_eye_position()
	var z := clampf(-occhio.z - 0.40, 0.26, 0.42)
	var spinge := 0.02 * sin(clampf((q - TOCCA) / (PRESO - TOCCA), 0.0, 1.0) * PI)
	var su := Transform3D(Corpo.base_mano(Vector3(0.16, 0.98, -0.12), Vector3(-0.06, 0.12, 1.0)), Vector3(-0.150, -0.135, -z - spinge))
	# e poi giù, con la mano di lei attorno: il polso si piega, le dita si aprono
	var k := smoothstep(GIU, FONDO, q)
	var giu := Transform3D(Corpo.base_mano(Vector3(0.10, 0.55, -0.85), Vector3(-0.10, 0.80, 0.55)), Vector3(-0.185, -0.335, -0.36))
	return cam * Transform3D(Basis(su.basis.get_rotation_quaternion().slerp(giu.basis.get_rotation_quaternion(), k)), su.origin.lerp(giu.origin, k))


func _fine_viso() -> void:
	if _presa_viso == null and _di_lei == null:
		return
	_presa_viso = null
	if is_instance_valid(_di_lei):
		_di_lei.queue_free()
	_di_lei = null
	for m in corpo.materiali:
		m.set_shader_parameter(&"clip_vicino", 0.35)


func _viso() -> void:
	if not is_instance_valid(_presa_viso):
		_fine_viso()
		return
	var q := _t_viso()
	var s := corpo.mano(Corpo.SINISTRA)
	if q > PRESO and _ora("preso", 0.0):
		corpo.segno_vai(1.15, 0.2)
		corpo.segno_batti()
		s.posa(&"difesa")
	if q > GIU + 0.25 and _ora("cede", 0.0):
		s.posa(&"abbandonata")
	if is_instance_valid(_di_lei):
		var w := polso_preso()
		# il palmo di lei arriva da dietro, dal suo verso, e le dita si chiudono sul davanti, sopra i puntini
		var fuori := (w.basis * Vector3(-0.35, 0.55, 0.0)).normalized()
		_di_lei.normale = fuori
		_di_lei.su = (w.basis * Vector3(1.0, 0.25, 0.0)).normalized()
		_di_lei.centro = w * Vector3(0.0, 0.0, 0.080) - fuori * 0.050
		_di_lei.peso = smoothstep(PRESO - 0.42, PRESO, q)
		_di_lei.stringe = smoothstep(PRESO - 0.12, PRESO + 0.28, q)


## Il palmo in avanti, che cede di due dita quando il petto arriva.
func _contro_di_lei() -> Transform3D:
	var cede := 0.045 * smoothstep(0.55, 0.95, t)
	return Transform3D(Corpo.base_mano(Vector3(0.16, 1.0, -0.30 + cede * 6.0), Vector3(-0.08, 0.25, 1.0)), Vector3(-0.115, -0.155, -0.42 + cede))


func _ora(chiave: String, quando: float) -> bool:
	if t < quando or _fatti.has(chiave):
		return false
	_fatti[chiave] = true
	return true


func _process(dt: float) -> void:
	if tipo == &"":
		return
	t += dt
	corpo.paura = maxf(corpo.paura, smoothstep(0.0, 0.2, t))
	if tipo == &"medusa" and _presa_viso == null and t < 0.6:
		_cerca_viso()
	if _presa_viso:
		_viso()
		return
	var s := corpo.mano(Corpo.SINISTRA)
	match tipo:
		&"medusa":
			if _ora("cede", 0.72):
				s.posa(&"appoggio")
				corpo.mano(Corpo.DESTRA).posa(&"tesa")
		&"caduta":
			if _ora("afferra", 0.30):
				s.posa(&"uncino")
				corpo.mano(Corpo.DESTRA).posa(&"uncino")
			if _ora("manca", 0.46):
				s.vai(Transform3D(Corpo.base_mano(Vector3(-0.35, 1.0, -0.35), Vector3(-0.3, 0.3, 1.0)), Vector3(-0.27, 0.10, -0.40)), &"difesa", 0.5, true)
				corpo.mano(Corpo.DESTRA).vai(Transform3D(Corpo.base_mano(Vector3(0.35, 1.0, -0.35), Vector3(0.3, 0.3, 1.0)), Vector3(0.28, 0.08, -0.38)), &"difesa", 0.55, true)
	if t > 6.0:
		tipo = &""
		_fine_viso()


## «Ti rimette a posto»: la prima cosa che vedi riaprendo gli occhi è un nastro che ti lascia la sinistra, piano.
## Lo chiama Corpo quando il giocatore riparte dopo che l'ha preso lei. Non toglie i comandi.
func ti_riporta() -> void:
	if not attive or not Corpo.attivo:
		return
	var s := corpo.mano(Corpo.SINISTRA)
	var su := Transform3D(Corpo.base_mano(Vector3(0.45, 0.30, -0.85), Vector3(-0.25, 0.80, 0.55)), Vector3(-0.155, -0.175, -0.37))
	s.vai(su, &"riposo", 0.0, true)
	s.braccio.posa_subito(&"riposo")
	corpo.segno_vai(0.8, 0.05)
	_nastro = NastroPolso.crea(corpo)
	var p := corpo.player
	_nastro.coda = p.global_position + Basis(Vector3.UP, p.yaw) * Vector3(-0.9, 0.05, -1.3)
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(_nastro, ^"giri", 0.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(_nastro, ^"via", 1.0, 0.9).set_delay(0.95)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_nastro):
			_nastro.queue_free()
		_nastro = null
		s.posa(&"pugno")
		corpo.segno_riposo())
	tw.tween_interval(0.35)
	tw.tween_callback(func() -> void:
		# poi le dita si riaprono, e resta lì a tremare: basta sparare perché torni giù
		s.posa(&"riposo")
		corpo.tradisce.trema()
		if corpo.tradisce.fa != &"trema":
			s.lascia(0.6))
