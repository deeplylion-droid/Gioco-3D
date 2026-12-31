class_name GommoneRapide
extends AnimatableBody3D
## Un gommone delle rapide su cui si sale: sei posti da bambino. Il fondo è di gomma gialla tesa: da sotto si accende di rosa con
## dentro l'ombra della sua mano ([member mano_sotto], [member dito]). Origine sotto il fondo.

const RAGGIO := 1.44
const PESCA := 0.20

var fondo: ShaderMaterial
## Quanto si vede la mano sotto la gomma (0-1), dove sta il bozzo del dito (x, z locali) e quanto spinge (0-1).
var mano_sotto := 0.0
var dito := Vector3.ZERO


func costruisci(guscio: GuscioRapide, colore: Color) -> void:
	collision_layer = Layers.WORLD
	collision_mask = 0
	sync_to_physics = false
	set_meta(&"superficie", &"gomma")
	var v := guscio.gommone(Vector3.ZERO, colore)
	v.reparent(self, false)
	for m in v.get_children():
		if m is MeshInstance3D and (m as MeshInstance3D).mesh is CylinderMesh:
			m.free()
			break
	# (si muove sempre, dondola: se facesse ombra, a ogni fotogramma si rifarebbero le ombre di tutta la roccia. Sull'acqua non se ne vede)
	for m in v.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fondo = ShaderMaterial.new()
	fondo.shader = load("res://assets/rapide/shader/gomma_tesa.gdshader")
	var g := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(2.2, 2.2)
	p.subdivide_width = 44
	p.subdivide_depth = 44
	g.mesh = p
	g.material_override = fondo
	g.position.y = 0.17
	g.name = "Fondo"
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	var c := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 1.1
	cs.height = 0.16
	c.shape = cs
	c.position.y = 0.09
	add_child(c)
	for i in 14:
		var a := TAU * i / 14.0
		var b := CollisionShape3D.new()
		var bs := CapsuleShape3D.new()
		bs.radius = 0.27
		bs.height = 1.05
		b.shape = bs
		b.transform = Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(cos(a) * 1.15, 0.56, sin(a) * 1.15))
		add_child(b)


func _process(_d: float) -> void:
	if fondo:
		fondo.set_shader_parameter(&"mano", mano_sotto)
		fondo.set_shader_parameter(&"dito", dito)


## Vero se [param p] (mondo) sta dentro il gommone.
func a_bordo(p: Vector3) -> bool:
	var q := to_local(p)
	return Vector2(q.x, q.z).length() < 1.3 and q.y > -0.1 and q.y < 1.4
