extends "res://tests/scatti_veri.gd"
## Banco: da dove viene il blu sullo zoccolo degli spogliatoi. La stessa vista togliendo una cosa per volta.

var _zona: Node3D


func _process(delta: float) -> void:
	super._process(delta)
	RenderingServer.viewport_set_active(get_tree().root.get_viewport_rid(), RenderingServer.render_loop_enabled)


func _ferma_le_luci(zona: Node) -> void:
	super._ferma_le_luci(zona)
	_zona = zona as Node3D
	for x in zona.find_children("*", "LuceEmergenza", true, false):
		if int(x.get(&"modalita")) == 1:
			x.set(&"modalita", 0)
			x.set(&"energia", float(x.get(&"energia")) * 0.425)


func _vai(v: Array) -> void:
	super._vai(v)
	if _zona == null:
		return
	# (le viste sono tutte uguali: a ogni giro cambia una cosa sola, e si rimette quella di prima)
	var giro := int(get_meta(&"giro", 0))
	set_meta(&"giro", giro + 1)
	for n: String in ["ObloMare", "LuceDallaPorta", "GI_Corridoio", "GI_Spogliatoi", "LuceConchiglia"]:
		(_zona.find_child(n, true, false) as Node3D).visible = true
	var fari := _zona.get_node(^"ObloMare").find_children("*", "SpotLight3D", true, false)
	for l: SpotLight3D in fari:
		l.visible = true
		l.light_volumetric_fog_energy = 5.0
		l.light_specular = 0.5
	var che: String = ["tutto", "ObloMare", "nebbia", "oblo2", "oblo1", "riflesso", "GI_Spogliatoi", "GI_Corridoio", "LuceDallaPorta", "LuceConchiglia"][mini(giro, 9)]
	match che:
		"nebbia":
			for l: SpotLight3D in fari:
				l.light_volumetric_fog_energy = 0.0
		"oblo1", "oblo2":
			(fari[int(che.right(1)) - 1] as Node3D).visible = false
		"riflesso":
			for l: SpotLight3D in fari:
				l.light_specular = 0.0
		"tutto":
			pass
		_:
			(_zona.find_child(che, true, false) as Node3D).visible = false
	for l: SpotLight3D in fari:
		print("BLU: %s, %s: energia %.2f ombra %s fin %.1f sfuma da %.1f in %.1f, rimbalzo %.2f, nebbia %.1f" % [che, l.name, l.light_energy, l.shadow_enabled, l.distance_fade_shadow, l.distance_fade_begin, l.distance_fade_length, l.light_indirect_energy, l.light_volumetric_fog_energy])
