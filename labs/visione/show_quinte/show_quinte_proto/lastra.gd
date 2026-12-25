extends Node2D
# la lastra della lavagna luminosa: 1680x620 = 16,8x6,2 m (100 px = 1 m), y in giu'
var modo := "mani"      # "mani": quadro 4; "cartoni": i sei cartoni accanto alla tua ombra (sfondo bianco)
func _omino(c: Vector2, h: float, tipo: int) -> void:
	var n := Color.BLACK
	var t := h * 0.2
	match tipo:
		1: draw_rect(Rect2(c + Vector2(-t * 1.15, -h), Vector2(t * 2.3, t * 2.1)), n)
		2:
			for i in 9:
				var a := TAU * i / 9.0
				draw_circle(c + Vector2(cos(a) * t * 0.95, -h + t + sin(a) * t * 0.8), t * 0.5, n)
			draw_circle(c + Vector2(0, -h + t), t, n)
			draw_circle(c + Vector2(-t * 1.6, -h + t * 1.3), t * 0.42, n)
			draw_circle(c + Vector2(t * 1.6, -h + t * 1.3), t * 0.42, n)
		_: draw_circle(c + Vector2(0, -h + t), t, n)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-h * .1, -h * .62), c + Vector2(h * .1, -h * .62), c + Vector2(h * .17, -h * .22), c + Vector2(-h * .17, -h * .22)]), n)
	draw_line(c + Vector2(-h * .08, -h * .25), c + Vector2(-h * .1, 0), n, h * .09)
	draw_line(c + Vector2(h * .08, -h * .25), c + Vector2(h * .1, 0), n, h * .09)
	draw_line(c + Vector2(-h * .08, -h * .56), c + Vector2(-h * .30, -h * .66), n, h * .07)
	draw_line(c + Vector2(h * .08, -h * .56), c + Vector2(h * .30, -h * .66), n, h * .07)
	# la bacchetta
	draw_line(c + Vector2(0, -h * .2), c + Vector2(6, 90), n, 3.0)
func _draw() -> void:
	if modo == "vuoto":
		draw_rect(Rect2(0, 0, 1680, 620), Color.WHITE); return
	if modo == "cartoni":
		draw_rect(Rect2(0, 0, 1680, 620), Color.WHITE)
		var xx := [672.0, 716.0, 762.0, 918.0, 966.0, 1008.0]
		var hh := [100.0, 92.0, 108.0, 98.0, 112.0, 88.0]
		var tt := [0, 0, 1, 2, 0, 0]
		for i in 6: _omino(Vector2(xx[i], 622), hh[i], tt[i])
		return
	draw_rect(Rect2(0, 0, 1680, 620), Color.BLACK)
	for i in 30:
		var k := i / 29.0
		var col := Color(1.0, 0.86, 0.62).lerp(Color(1, 0.95, 0.80), k) * (0.03 + 0.97 * k * k)
		col.a = 1.0
		draw_set_transform(Vector2(840, 310), 0, Vector2(lerpf(1.0, 0.86, k), lerpf(0.52, 0.45, k)))
		draw_circle(Vector2.ZERO, 610, col)
	draw_set_transform(Vector2.ZERO)
	var y := 545.0
	draw_colored_polygon(PackedVector2Array([Vector2(330, y - 24), Vector2(1350, y + 12), Vector2(1350, 620), Vector2(330, 620)]), Color.BLACK)
	var xs := [440.0, 575.0, 700.0, 980.0, 1110.0, 1245.0]
	var hs := [118.0, 104.0, 126.0, 112.0, 130.0, 98.0]
	var ti := [0, 1, 2, 0, 0, 0]
	for i in 6:
		_omino(Vector2(xs[i], y - 22 + (xs[i] - 330) / 1020.0 * 36.0), hs[i], ti[i])
