extends Node
## Chi fa ridisegnare le ombre a ogni fotogramma in una zona ferma: conta i disegni delle ombre a regime, poi una luce per volta, e per
## le luci che si rifanno cerca per dimezzamento l'oggetto (o gli oggetti) che le sporca. Serve il renderer vero.
## Uso: ... tests/run.gd -- res://tests/chi_rifa_le_ombre.gd <scena .tscn o .gd> x,y,z x,y,z(guardato) [costruisci]

var _vp: RID


func _ready() -> void:
	_run.call_deferred()


func _v(s: String) -> Vector3:
	var f := s.split_floats(",")
	return Vector3(f[0], f[1], f[2])


func _ombre(attesa := 5) -> float:
	for i in attesa:
		await RenderingServer.frame_post_draw
	var n := 0
	for i in 2:
		await RenderingServer.frame_post_draw
		n += RenderingServer.viewport_get_render_info(_vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	return n / 2.0


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	Game.pause_on_focus_loss = false
	Grafica.applica_preset("alto")
	for k: String in ["ssao", "ssil", "ssr", "nebbia", "gi"]:
		Grafica.imposta(k, 0)
	_vp = get_viewport().get_viewport_rid()
	var env := WorldEnvironment.new()
	env.environment = (load("res://addons/grafica/sala/ambiente_sala.tres") as Environment).duplicate()
	get_tree().root.add_child(env)
	var z: Node3D = (load(a[1]) as PackedScene).instantiate() if a[1].ends_with(".tscn") else load(a[1]).new()
	get_tree().root.add_child(z)
	if a.size() > 4:
		z.call(StringName(a[4]))
	var cam := Camera3D.new()
	cam.fov = 78.0
	get_tree().root.add_child(cam)
	cam.look_at_from_position(_v(a[2]), _v(a[3]))
	cam.make_current()
	for i in 20:
		await get_tree().process_frame
	print("CHI: a regime %.0f disegni di ombre a fotogramma" % await _ombre(6))
	LuciBianche.imposta(1.0)
	print("CHI: senza le luci bianche al 40%%: %.0f" % await _ombre())
	LuciBianche.imposta(0.4)
	z.process_mode = Node.PROCESS_MODE_DISABLED
	print("CHI: con la zona ferma (niente _process): %.0f" % await _ombre())
	z.process_mode = Node.PROCESS_MODE_INHERIT
	var luci: Array = z.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.is_visible_in_tree() and l.shadow_enabled)
	for l: Light3D in luci:
		l.shadow_enabled = false
	var rifatte := []
	for l: Light3D in luci:
		l.shadow_enabled = true
		var n := await _ombre(4)
		if n > 0.0:
			rifatte.append(l)
			print("CHI: %s si rifà, %.0f disegni" % [z.get_path_to(l), n])
		l.shadow_enabled = false
	print("CHI: %d luci su %d si rifanno" % [rifatte.size(), luci.size()])
	var gia := {}
	for l: Light3D in rifatte.slice(0, 6):
		l.shadow_enabled = true
		var b := l.global_transform * l.get_aabb()
		var tutti: Array = z.find_children("*", "GeometryInstance3D", true, false).filter(func(g: GeometryInstance3D) -> bool:
			return g.is_visible_in_tree() and g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and b.intersects(g.global_transform * g.get_aabb()))
		var modi := {}
		for g: GeometryInstance3D in tutti:
			modi[g] = g.cast_shadow
		for giro in 3:
			var gruppo := tutti.duplicate()
			if await _ombre(4) == 0.0:
				break
			while gruppo.size() > 1:
				var meta := gruppo.slice(0, gruppo.size() / 2)
				for g: GeometryInstance3D in tutti:
					if g in gruppo:
						g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if not g in meta else modi[g]
				# (solo questa metà fa ombra, fra quelli ancora in dubbio: se si rifà ancora il colpevole è qui)
				if await _ombre(4) == 0.0:
					gruppo = gruppo.slice(gruppo.size() / 2)
					for g: GeometryInstance3D in gruppo:
						g.cast_shadow = modi[g]
					for g: GeometryInstance3D in meta:
						g.cast_shadow = modi[g]
				else:
					for g: GeometryInstance3D in gruppo:
						g.cast_shadow = modi[g]
					gruppo = meta
			var c: GeometryInstance3D = gruppo[0] if not gruppo.is_empty() else null
			if c == null:
				break
			print("CHI: %s: sporca %s (%s, materiale %s)" % [l.name, z.get_path_to(c), c.get_class(), _materiale(c)])
			gia[c] = true
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			modi.erase(c)
			tutti.erase(c)
		l.shadow_enabled = false
	for l: Light3D in luci:
		l.shadow_enabled = true
	print("CHI: spente le ombre di quelli trovati: %.0f disegni a fotogramma" % await _ombre(6))
	get_tree().quit()


func _materiale(g: GeometryInstance3D) -> String:
	var m := g.material_override
	if m == null and g is MeshInstance3D and (g as MeshInstance3D).mesh:
		m = (g as MeshInstance3D).get_active_material(0)
	if m is ShaderMaterial and (m as ShaderMaterial).shader:
		return (m as ShaderMaterial).shader.resource_path.get_file()
	return "%s %s" % [m.get_class(), m.resource_name] if m else "?"
