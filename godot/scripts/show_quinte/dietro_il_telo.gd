class_name DietroIlTelo
extends Node3D
## Dietro il telo, dopo: la lavagna luminosa che muore, con sopra la teglia d'acqua, e al muro, come in officina, ogni
## cartone col suo contorno a pastello e il suo chiodo. Due contorni non hanno il chiodo: la treccia e il fiocco. Quello della medusa
## non c'è: nessuno l'ha mai ritagliata. Niente rosa: lei se n'è appena andata.
## Sei paia di orme bagnate salgono la scala. Coordinate del teatro.

const LUCE := 2.6
var _luce: OmniLight3D
var _acqua: StandardMaterial3D
var _t := 0.0


func costruisci() -> void:
	var lav := preload("res://assets/show_quinte/lavagna_luminosa.glb").instantiate() as Node3D
	lav.name = "LavagnaLuminosa"
	lav.position = Vector3(-0.25, 0, -7.55)
	lav.rotation.y = PI * 0.12
	add_child(lav)
	var p := PezziShow.new()
	# la teglia da forno coi bordi, sul piano di vetro
	var c := Vector3(-0.25, 1.075, -7.50)
	p.box(Vector3(0.44, 0.008, 0.34), c, PezziShow.ferro(), &"")
	for s: float in [-1.0, 1.0]:
		p.box(Vector3(0.008, 0.045, 0.34), c + Vector3(s * 0.22, 0.02, 0), PezziShow.ferro(), &"")
		p.box(Vector3(0.44, 0.045, 0.008), c + Vector3(0, 0.02, s * 0.17), PezziShow.ferro(), &"")
	# il pannello degli attrezzi e i chiodi
	var pan := Vector3(-4.0, 1.42, TeatroOmbre.Z0 + 0.02)
	p.box(Vector3(5.4, 1.75, 0.03), pan, PezziShow.materiale("pannello", PezziShow.TI + "legno_panca", Color(0.46, 0.38, 0.30), 1.3, 0.9), &"")
	for x: float in [-1.0, 1.0]:
		p.box(Vector3(0.05, 1.75, 0.045), pan + Vector3(x * 2.7, 0, 0.0), PezziShow.assi_nere(), &"")
	for q: Vector2 in [Vector2(0.145, 0.10), Vector2(0.42, 0.08), Vector2(0.60, 0.16), Vector2(0.70, 0.16), Vector2(0.80, 0.16), Vector2(0.90, 0.16),
			Vector2(0.09, 0.60), Vector2(0.175, 0.62), Vector2(0.26, 0.60), Vector2(0.345, 0.62), Vector2(0.43, 0.59), Vector2(0.515, 0.64), Vector2(0.603, 0.62)]:
		var k := pan + Vector3((q.x - 0.5) * 5.2, (0.5 - q.y) * 1.65, 0.02)
		p.tubo(k, k + Vector3(0, 0.008, 0.05), 0.004, PezziShow.ferro(), 6)
	p.chiudi(self, "Officina")
	var f := MeshInstance3D.new()
	f.name = "Contorni"
	var qm := QuadMesh.new()
	qm.size = Vector2(5.2, 1.65)
	f.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = preload("res://assets/show_quinte/texture/contorni.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.95
	f.material_override = m
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.position = pan + Vector3(0, 0, 0.0165)
	add_child(f)
	var g := Node3D.new()
	g.name = "LuceLavagna"
	add_child(g)
	var a := MeshInstance3D.new()
	a.name = "AcquaTeglia"
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.43, 0.33)
	a.mesh = pm
	var am := StandardMaterial3D.new()
	am.resource_name = "lampada_lavagna"
	am.albedo_color = Color(0.10, 0.07, 0.05)
	am.roughness = 0.04
	am.emission_enabled = true
	am.emission = Color(1.0, 0.74, 0.46)
	am.emission_energy_multiplier = 1.6
	_acqua = am
	a.material_override = am
	a.position = c + Vector3(0, 0.028, 0)
	g.add_child(a)
	_luce = OmniLight3D.new()
	_luce.name = "LuceTeglia"
	_luce.light_color = Color(1.0, 0.74, 0.46)
	_luce.light_energy = LUCE
	_luce.omni_range = 5.5
	_luce.omni_attenuation = 1.4
	_luce.shadow_enabled = false
	_luce.position = c + Vector3(0.0, 0.45, 0.15)
	_luce.set_meta(&"risveglio_ignora", true)
	g.add_child(_luce)
	_orme()
	# un invito a guardare (mai un ordine): la teglia ancora accesa. I due contorni senza chiodo non li indica nessuno
	var invito := InvitoSguardo.crea(&"telo_dietro", AABB(Vector3(-3.0, 0, TeatroOmbre.TELO_Z - 1.7), Vector3(6.0, 2.6, 1.5)), null, to_global(c))
	add_child(invito)
	accendi(false)


## Sei paia di orme bagnate, piccole, dal canale su per la scala.
func _orme() -> void:
	var sx := load("res://assets/storia_disegni/impronta_sx.png") as Texture2D
	var dx := load("res://assets/storia_disegni/impronta_dx.png") as Texture2D
	for lato in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.085, 0.16)
		mm.mesh = pm
		var posti: Array[Transform3D] = []
		for b in 6:
			var z := TeatroOmbre.Z0 + 0.22 + b * 0.16
			for i in 15:
				if (i + b) % 2 != lato:
					continue
				var y := (i + 1) * TeatroOmbre.USCITA.y / 15.0 + 0.004
				posti.append(Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.18 * sin(b * 3.1 + i * 1.7)), Vector3(0.6 + (i + 0.5) * 0.28 + 0.02 * sin(b * 5.0 + i), y, z)))
		mm.instance_count = posti.size()
		for i in posti.size():
			mm.set_instance_transform(i, posti[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Orme%d" % lato
		mi.multimesh = mm
		var m := StandardMaterial3D.new()
		m.albedo_texture = sx if lato == 0 else dx
		# (acqua e basta: si vede perché luccica sotto la lampada in cima. Dice da che parte si va)
		m.albedo_color = Color(0.030, 0.034, 0.036, 0.92)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		m.metallic_specular = 0.9
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


## Durante la regola è lei la luce lì dietro: la lavagna si vede a sipario aperto, agli ultimi giri della ventola.
func accendi(si: bool) -> void:
	(get_node(^"LuceLavagna") as Node3D).visible = si
	set_process(si)


func _process(delta: float) -> void:
	_t += delta
	var k := 0.80 + 0.12 * sin(_t * 13.0) + 0.08 * sin(_t * 29.0 + 1.0)
	if sin(_t * 0.9) + sin(_t * 2.3 + 0.7) > 1.45:
		k *= 0.35
	_luce.light_energy = LUCE * k
	_acqua.emission_energy_multiplier = 1.6 * k
