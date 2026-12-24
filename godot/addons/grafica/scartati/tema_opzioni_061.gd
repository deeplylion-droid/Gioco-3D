extends RefCounted
## Il tema neutro delle opzioni fino alla 0.6.1 (ora TreMani.tema()). Per rimetterlo: MenuOpzioni._crea_tema ritorna
## load("res://addons/grafica/scartati/tema_opzioni_061.gd").crea().

const ACCENTO := Color(0.55, 0.78, 0.86)


static func crea() -> Theme:
	var th := Theme.new()
	th.default_font_size = 17
	var p := StyleBoxFlat.new()
	p.bg_color = Color(0.07, 0.075, 0.085, 0.96)
	p.set_corner_radius_all(8)
	p.set_content_margin_all(22)
	p.border_color = Color(1, 1, 1, 0.06)
	p.set_border_width_all(1)
	th.set_stylebox("panel", "PanelContainer", p)
	var tabp := StyleBoxFlat.new()
	tabp.bg_color = Color(0.1, 0.105, 0.12)
	tabp.set_corner_radius_all(6)
	tabp.set_content_margin_all(16)
	th.set_stylebox("panel", "TabContainer", tabp)
	for stato in ["normal", "hover", "pressed", "focus", "disabled"]:
		var b := StyleBoxFlat.new()
		b.bg_color = Color(0.15, 0.16, 0.18) if stato != "hover" else Color(0.2, 0.22, 0.25)
		if stato == "pressed":
			b.bg_color = ACCENTO.darkened(0.55)
		if stato == "focus":
			b.bg_color = Color(0, 0, 0, 0)
			b.border_color = ACCENTO
			b.set_border_width_all(1)
		b.set_corner_radius_all(5)
		b.content_margin_left = 12
		b.content_margin_right = 12
		b.content_margin_top = 6
		b.content_margin_bottom = 6
		for tipo in ["Button", "OptionButton"]:
			th.set_stylebox(stato, tipo, b)
	var sel := StyleBoxFlat.new()
	sel.bg_color = Color(0.1, 0.105, 0.12)
	sel.border_color = ACCENTO
	sel.border_width_bottom = 2
	sel.set_content_margin_all(10)
	th.set_stylebox("tab_selected", "TabContainer", sel)
	var nosel := StyleBoxFlat.new()
	nosel.bg_color = Color(0, 0, 0, 0)
	nosel.set_content_margin_all(10)
	th.set_stylebox("tab_unselected", "TabContainer", nosel)
	th.set_stylebox("tab_hovered", "TabContainer", nosel)
	th.set_color("font_selected_color", "TabContainer", Color.WHITE)
	th.set_color("font_unselected_color", "TabContainer", Color(0.62, 0.65, 0.68))
	th.set_color("font_color", "Label", Color(0.86, 0.88, 0.9))
	var area := StyleBoxFlat.new()
	area.bg_color = ACCENTO
	area.content_margin_top = 3
	area.content_margin_bottom = 3
	area.set_corner_radius_all(3)
	th.set_stylebox("grabber_area", "HSlider", area)
	th.set_stylebox("grabber_area_highlight", "HSlider", area)
	var bin := StyleBoxFlat.new()
	bin.bg_color = Color(0.22, 0.23, 0.26)
	bin.content_margin_top = 3
	bin.content_margin_bottom = 3
	bin.set_corner_radius_all(3)
	th.set_stylebox("slider", "HSlider", bin)
	return th
