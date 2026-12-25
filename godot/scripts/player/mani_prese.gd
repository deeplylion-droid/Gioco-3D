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
	tw.tween_callback(func() -> void: s.lascia(0.6))
