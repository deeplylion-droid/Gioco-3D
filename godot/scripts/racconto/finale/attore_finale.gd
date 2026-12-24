class_name AttoreFinale
extends Node3D
## Uno dei sei del finale: il cubo, l'agnellino e i quattro del coro (squadra bambini-squalo), con le pose del girotondo sopra
## (PosaCoro). Se un modello del coro manca, lo presta uno dei due di sempre. Piedi nell'origine, faccia verso +Z.
## 0 cubo · 1 agnellino · 2 rosso · 3 verde · 4 viola · 5 blu

const CORO := "res://scenes/creature/bambino_coro_%s.tscn"
const COLORI := {2: "rosso", 3: "verde", 4: "viola", 5: "blu"}
const CUBO := preload("res://scenes/creature/bambino_cubo.tscn")
const AGNELLO := preload("res://scenes/creature/bambino_agnello.tscn")
## Finché il coro non c'è: chi presta il corpo ai quattro e quanto sono alti.
const PRESTITO := {2: [0, 0.94], 3: [1, 1.10], 4: [0, 1.04], 5: [1, 1.02]}

var chi := 0
var corpo: Node3D
var bambino: Bambino
var pose: Array[PosaCoro] = []
var _clip := &""
var _cammina := false


static func crea(quale: int) -> AttoreFinale:
	var a := AttoreFinale.new()
	a.chi = quale
	a.name = ["Cubo", "Agnellino", "Rosso", "Verde", "Viola", "Blu"][quale]
	return a


func _ready() -> void:
	var alto := 1.0
	var scena: PackedScene = CUBO if chi == 0 else AGNELLO
	if chi > 1:
		if ResourceLoader.exists(CORO % COLORI[chi]):
			scena = load(CORO % COLORI[chi])
		else:
			scena = CUBO if PRESTITO[chi][0] == 0 else AGNELLO
			alto = PRESTITO[chi][1]
	bambino = scena.instantiate() as Bambino
	bambino.set(&"reazione", Bambino.Reazione.NESSUNA)
	bambino.set(&"tiene_lontana", false)
	bambino.modalita = Bambino.Modalita.OSSERVA
	bambino.distanza_fuga = 0.0
	bambino.gira_il_corpo = false
	bambino.inclina_ogni = 0.0
	bambino.fermo_vivo = true
	bambino.scale = Vector3.ONE * alto
	corpo = bambino
	for f in bambino.get_children():
		if f is AgnelloFluorescente:
			(f as AgnelloFluorescente).energia = 0.0
			(f as AgnelloFluorescente).luce = 0.0
	add_child(bambino)
	# (l'ombra com'è fatto davvero, non quella buona; e niente rosa: vuol dire «lei è qui»)
	bambino.set(&"ombra_vera", true)
	var firma := bambino.get_node_or_null(^"Firma")
	if firma and chi == 1:
		firma.set(&"accesa", 0.0)
	_aggancia_pose()


func _aggancia_pose() -> void:
	for sk: Skeleton3D in corpo.find_children("*", "Skeleton3D", true, false):
		var p := PosaCoro.new()
		sk.add_child(p)
		pose.append(p)


## Le mani verso i due vicini (mondo). [param quanto] 0-1; un lato solo se l'altro vicino non c'è.
func mani(sx: Vector3, dx: Vector3, quanto := 1.0, usa_sx := 1.0, usa_dx := 1.0) -> void:
	for p in pose:
		p.mano_sx = sx
		p.mano_dx = dx
		p.presa = quanto
		p.presa_sx = usa_sx
		p.presa_dx = usa_dx


func metti(cosa: StringName, valore: float) -> void:
	for p in pose:
		p.set(cosa, valore)


func anima(cosa: StringName, valore: float, secondi: float, curva := Tween.TRANS_CUBIC) -> void:
	if pose.is_empty():
		return
	var da: float = pose[0].get(cosa)
	create_tween().tween_method(func(v: float): metti(cosa, v), da, valore, maxf(secondi, 0.01)).set_trans(curva).set_ease(Tween.EASE_OUT)


func guarda(punto: Vector3, secondi := 0.4) -> void:
	for p in pose:
		p.mira = punto
	anima(&"guarda", 1.0, secondi)


func clip(nome: StringName, sfuma := 0.25, velocita := 1.0) -> void:
	if nome == _clip:
		return
	_clip = nome
	for ap: AnimationPlayer in corpo.find_children("*", "AnimationPlayer", true, false):
		if ap.has_animation(nome):
			ap.play(nome, sfuma)
			ap.speed_scale = velocita


## Corre fino a [param dove] (spazio del genitore) e si volta verso [param faccia]. Ritorna i secondi che ci mette.
func corri_a(dove: Vector3, faccia: Vector3, velocita := 2.1) -> float:
	var da := position
	var s := maxf(da.distance_to(dove) / velocita, 0.3)
	var verso := dove - da
	clip(&"corsa", 0.15, 1.0)
	var t := create_tween()
	var giro0 := rotation.y
	var giro1 := atan2(verso.x, verso.z)
	t.tween_method(func(k: float):
		position = da.lerp(dove, k)
		rotation.y = lerp_angle(giro0, giro1, minf(k * 4.0, 1.0)), 0.0, 1.0, s)
	t.tween_callback(func(): clip(&"fermo_vivo", 0.3))
	var fine := faccia - dove
	t.tween_property(self, "rotation:y", giro1 + angle_difference(giro1, atan2(fine.x, fine.z)), 0.3)
	return s + 0.3


func ombra(accesa: bool) -> void:
	for g: GeometryInstance3D in corpo.find_children("*", "GeometryInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if accesa else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
