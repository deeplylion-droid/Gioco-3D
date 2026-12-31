class_name CieloSala
extends Node3D
## Fra il pavimento e la cupola non c'era niente: due scivoli nel cielo e cinque palme (docs/visione/reparti/sala.md,
## intervento 2). Il rosso attraversa tutta la sala, dal muro della torre alla vasca d'arrivo, e finisce spezzato; il
## turchese scende sulla fossa. In alto (mai sotto 3,3 m dove si cammina), senza scale. Dopo il blackout ci scorre l'acqua
## di lei: [method luce_nel_rosso] e [method luce_nel_turchese] la fanno passare dentro la plastica.
## Una palma è caduta di traverso sul bordo della piscina; dopo il blackout è di nuovo in piedi (ordine.gd).
## Chi entra non li vede: compaiono dalla piscina in poi, uno alla volta, quando non sono inquadrati (SalaDiPrima).
## Tutto da qui e non nel GLB della sala, che lo usa anche lo spot VHS. Indietro: [member attivo] falso.

const VENE := preload("res://assets/ambiente/sala/sala_vene.glb")
const PALMA := preload("res://assets/ambiente/sala/palma_sala.glb")
const VENA_SHADER := preload("res://assets/shaders/sala/vena.gdshader")
const PALMA_SHADER := preload("res://assets/shaders/sala/palma.gdshader")
const FOGLIE := ["res://assets/fiume_lento/palma_finta_Image_0.jpg", "res://assets/fiume_lento/palma_finta_Image_1.jpg",
		"res://assets/fiume_lento/palma_finta_Image_2.jpg"]
## I punti di tools/blender/sala_vene.py: le due strade, in discesa.
const ROSSO: PackedVector3Array = [Vector3(20.05, 8.62, -8.0), Vector3(15, 8.5, -8.4), Vector3(10, 8.2, -6.4), Vector3(5.6, 7.7, -1.8),
		Vector3(1.6, 7.1, 1.9), Vector3(-3.4, 6.4, 3.3), Vector3(-7.8, 5.5, 2.7), Vector3(-10.9, 4.5, 1.0), Vector3(-12.6, 3.5, -0.4)]
const TURCHESE: PackedVector3Array = [Vector3(-20.05, 8.92, 10.8), Vector3(-18.2, 8.6, 9.6), Vector3(-17.2, 7.9, 6.5), Vector3(-17, 7.1, 2.5),
		Vector3(-17, 6.2, -1.2), Vector3(-16.6, 5.4, -4), Vector3(-15.7, 4.6, -5.6), Vector3(-14.7, 3.9, -6.6)]
const R_ROSSO := 0.86
const R_TURCHESE := 0.62
## x, z, giro (gradi). Fuori dalla strada della spiaggia (z -12,75) e da quella del portone.
const PALME := [[-7.0, -17.2, 20.0], [9.8, -16.6, 140.0], [13.6, 10.0, 250.0], [-7.3, 16.85, 75.0]]
const PALMA_SCALA := 1.2
## La quinta, caduta: dal bordo est, con la chioma dentro la piscina.
const CADUTA := Vector3(10.35, 0.42, -10.6)

@export var attivo := true

var curva_rossa: Curve3D
var curva_turchese: Curve3D
var palma_caduta: MeshInstance3D
var m_rosso: ShaderMaterial
var m_turchese: ShaderMaterial


func _ready() -> void:
	add_to_group(&"cielo_sala")
	if not attivo:
		return
	_vene()
	_palme()


static func curva(punti: PackedVector3Array) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.1
	for i in punti.size():
		var prima := punti[maxi(i - 1, 0)]
		var dopo := punti[mini(i + 1, punti.size() - 1)]
		var t := (dopo - prima) / 6.0
		c.add_point(punti[i], -t, t)
	return c


func _vene() -> void:
	curva_rossa = curva(ROSSO)
	curva_turchese = curva(TURCHESE)
	var v := VENE.instantiate() as Node3D
	v.name = "Vene"
	add_child(v)
	m_rosso = _pelle(v.find_child("sala_vena_rossa", true, false), Color(0.62, 0.045, 0.035), R_ROSSO)
	m_turchese = _pelle(v.find_child("sala_vena_turchese", true, false), Color(0.02, 0.36, 0.37), R_TURCHESE)
	for t: Array in [["sala_vena_rossa", curva_rossa, R_ROSSO, &"rosso"], ["sala_vena_turchese", curva_turchese, R_TURCHESE, &"turchese"]]:
		var c := t[1] as Curve3D
		var punti := PackedVector3Array()
		for i in 13:
			punti.append(c.sample_baked(c.get_baked_length() * i / 12.0))
		SalaDiPrima.nascondi([v.find_child(t[0], true, false), _collisione(c, t[2], t[3])], SalaDiPrima.Tempo.PISCINA, punti, t[2])
	# prima del blackout il rosso non fa ombra: toglieva la luna a chi sta sul bordo della piscina ad aspirare e spruzzare, e la lancia
	# restava una sagoma nera (nella 0.6.1 era a colori). Dopo sì, anche alla luna (lo strato glielo darebbe OmbreFerme, se la facesse già)
	var rosso := v.find_child("sala_vena_rossa", true, false) as MeshInstance3D
	rosso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	SalaDiPrima.aspetta(self, SalaDiPrima.Tempo.BUIO, func() -> void:
		rosso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		Strati.metti(rosso, rosso.layers | OmbreFerme.STRATO_LUNA))


func _pelle(n: Node, tinta: Color, raggio: float) -> ShaderMaterial:
	var mi := n as MeshInstance3D
	var m := ShaderMaterial.new()
	m.shader = VENA_SHADER
	m.set_shader_parameter(&"tinta", tinta)
	m.set_shader_parameter(&"raggio", raggio)
	mi.set_surface_override_material(0, m)
	return m


## Capsule da due metri lungo il tubo: il getto ci batte contro.
func _collisione(c: Curve3D, raggio: float, tubo: StringName) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.set_meta(&"superficie", &"scivolo")   # il getto ci suona da plastica cava, non da piastrella
	corpo.set_meta(&"tubo", tubo)   # chi ci spara può sentirsi rispondere (ArrivaDalloScivolo)
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	var tratti := int(c.get_baked_length() / 2.0)
	for i in tratti:
		var a := c.sample_baked(c.get_baked_length() * i / tratti)
		var b := c.sample_baked(c.get_baked_length() * (i + 1) / tratti)
		var f := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = raggio
		s.height = a.distance_to(b) + 0.1
		f.shape = s
		f.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
		corpo.add_child(f)
	add_child(corpo)
	return corpo


func _palme() -> void:
	var g := PALMA.instantiate()
	var mesh := (g.find_child("palma_sala", true, false) as MeshInstance3D).mesh
	g.free()
	var m := ShaderMaterial.new()
	m.shader = PALMA_SHADER
	m.set_shader_parameter(&"tinta", load(FOGLIE[0]))
	m.set_shader_parameter(&"orm", load(FOGLIE[1]))
	m.set_shader_parameter(&"rilievo", load(FOGLIE[2]))
	for i in PALME.size():
		var p: Array = PALME[i]
		_palma("palma_%d" % i, mesh, m, Transform3D(Basis(Vector3.UP, deg_to_rad(p[2])).scaled(Vector3.ONE * PALMA_SCALA), Vector3(p[0], 0.0, p[1])), true)
	# caduta: il vaso di fianco a terra, il tronco sul bordo, la chioma giù nella piscina
	var b := Basis(Vector3.UP, deg_to_rad(4.0)) * Basis(Vector3.BACK, deg_to_rad(94.0))
	if OrdineSala.gioco:
		palma_caduta = _palma("palma_caduta", mesh, m, Transform3D(b.scaled(Vector3.ONE * PALMA_SCALA), CADUTA), false)
	else:
		# (finché l'ordine è spento sta in piedi: caduta ingombrava la strada della spiaggia; da rivedere nella 0.8.0)
		palma_caduta = _palma("palma_4", mesh, m, Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * PALMA_SCALA), OrdineSala.PALMA_DRITTA), true)


func _palma(nome: String, mesh: Mesh, m: Material, dove: Transform3D, dritta: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	mi.material_override = m
	mi.transform = dove
	mi.extra_cull_margin = 0.6
	add_child(mi)
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	# vaso e tronco; caduta, anche la chioma: sta all'altezza di chi cammina e senza corpo ci si passava in mezzo alle foglie
	for c in [[0.56, 0.6, 0.3], [0.13, 3.2, 1.9]] + ([] if dritta else [[1.0, 1.5, 3.5]]):
		var f := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = c[0]
		s.height = c[1]
		f.shape = s
		f.position.y = c[2]
		corpo.add_child(f)
	mi.add_child(corpo)
	if not dritta:
		mi.set_meta(&"caduta", true)
	SalaDiPrima.nascondi([mi], SalaDiPrima.Tempo.PISCINA)
	return mi


## Lei dentro uno scivolo, a [param metri] dall'attacco al muro; [param quanto] 0 non c'è, 1 c'è. Torna il punto nel mondo.
func luce_nel_rosso(metri: float, quanto: float) -> Vector3:
	m_rosso.set_shader_parameter(&"lei_a", metri)
	m_rosso.set_shader_parameter(&"lei_quanto", quanto)
	return curva_rossa.sample_baked(metri, true)


func luce_nel_turchese(metri: float, quanto: float) -> Vector3:
	m_turchese.set_shader_parameter(&"lei_a", metri)
	m_turchese.set_shader_parameter(&"lei_quanto", quanto)
	return curva_turchese.sample_baked(metri, true)


## L'acqua di lei che scorre sul fondo dei tubi (0-1).
func acqua_negli_scivoli(quanta: float) -> void:
	for m: ShaderMaterial in [m_rosso, m_turchese]:
		m.set_shader_parameter(&"acqua", quanta)
