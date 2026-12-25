class_name PrologoFoto
extends Node3D
## La prima immagine del gioco: nel nero, la tua mano sinistra, nuda, con una Polaroid nera fra le dita. L'inquadratura è
## [PrimaInquadratura] di racconto, la stessa con cui il gioco finisce: qui si aggiungono la mano vera e le palpebre.
## La guida RisveglioSqualo, prima che parta il suo tempo; [method avanza] risponde vero quando è finita.
## Ritorno: PrologoFoto.acceso = false (si comincia dal corridoio).

static var acceso := true

const DURATA := 3.85
const ROSA := Color(1.0, 0.76, 0.84)
## Il polso nello spazio della camera: la mano sale da sotto a sinistra, la foto poggia sulle dita, che la tengono da dietro.
static var POLSO := Vector3(-0.127, -0.160, -0.352)
static var DITA := Vector3(0.60, 0.78, -0.20)
static var DORSO := Vector3(-0.60, 0.50, -0.60)

var quadro: PrimaInquadratura
var t := 0.0
var _p: Player
var _fatti := {}


func prepara(p: Player) -> void:
	_p = p
	top_level = true
	global_transform = Transform3D(Basis.IDENTITY, p.global_position + Vector3(0.0, -40.0, 0.0))
	# il nero intorno: una sfera sola, vista da dentro
	var nero := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.6
	s.height = 3.2
	s.radial_segments = 16
	s.rings = 8
	nero.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color.BLACK
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	m.disable_fog = true
	nero.material_override = m
	nero.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nero)
	quadro = PrimaInquadratura.nuova()
	add_child(quadro)
	# la carta alla stessa profondità schiacciata della mano: se no le dita di dietro passano davanti
	for mi: MeshInstance3D in quadro.foto.find_children("*", "MeshInstance3D", true, false):
		if mi.name == &"Immagine":
			var lucida := StandardMaterial3D.new()
			lucida.albedo_color = Color(0.006, 0.006, 0.008)
			lucida.roughness = 0.12
			mi.material_override = LanceRig.materiale_vicino(lucida)
		elif mi.material_override:
			mi.material_override = LanceRig.materiale_vicino(mi.material_override)
	RegiaCamera.scena(&"prologo_foto", quadro.camera(), PrimaInquadratura.CAMPO)
	Lente.palpebre(1.0, 0.0)
	var c := Corpo.di(p)
	if c:
		c.lancia(Corpo.Lancia.APPESA)
		var g := c.mano(Corpo.SINISTRA)
		g.vai(Transform3D(Corpo.base_mano(DITA, DORSO), POLSO), &"foglio", 0.0, true)
		g.braccio.posa_subito(&"foglio")
		c.mano(Corpo.DESTRA).a_casa_subito()
		c.segno_vai(0.5, 0.0)


func avanza(delta: float) -> bool:
	t += delta
	RegiaCamera.scena(&"prologo_foto", quadro.camera(), PrimaInquadratura.CAMPO)
	_una(&"apre", 0.25, func():
		Lente.palpebre(0.0, 1.1)
		quadro.lumino(ROSA, 0.75, 1.5))
	_una(&"chiude", 3.3, func():
		Lente.palpebre(1.0, 0.45)
		quadro.lumino(ROSA, 0.0, 0.6))
	return t >= DURATA


func _una(chiave: StringName, quando: float, fai: Callable) -> void:
	if t >= quando and not _fatti.has(chiave):
		_fatti[chiave] = true
		fai.call()


func fine() -> void:
	RegiaCamera.lascia(&"prologo_foto", 0.0)
	queue_free()
