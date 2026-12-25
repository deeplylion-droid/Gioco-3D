extends SceneTree
func _initialize():
	var re := RegEx.new()
	re.compile("rendering/|threading|memory|debug/shader")
	for p in ProjectSettings.get_property_list():
		if re.search(p.name):
			print(p.name, " = ", ProjectSettings.get_setting(p.name))
	quit()
