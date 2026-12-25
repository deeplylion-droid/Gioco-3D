class_name SegnoJoypad
extends Control
## I quattro segni dei joypad PlayStation (croce, cerchio, quadrato, triangolo), a pastello come gli altri tasti. Sono forme e
## non lettere, quindi non passano dal carattere. Color crema: il rosa del quadrato sarebbe di lei.

## Il nome che dà Tasti -> la forma.
const FORME: Array[String] = ["Croce", "Cerchio", "Quadrato", "Triangolo"]

var forma := ""
var colore := TreMani.CREMA


## Il segno per [param nome], o null se quel tasto si scrive.
static func per(nome: String, largo: float, tinta := TreMani.CREMA) -> SegnoJoypad:
	if not FORME.has(nome):
		return null
	var s := SegnoJoypad.new()
	s.forma = nome
	s.colore = tinta
	s.custom_minimum_size = Vector2(largo, largo)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	var tratti: Array[PackedVector2Array] = []
	match forma:
		"Croce":
			tratti = [PackedVector2Array([Vector2(-0.72, -0.70), Vector2(0.70, 0.72)]), PackedVector2Array([Vector2(0.72, -0.72), Vector2(-0.70, 0.70)])]
		"Cerchio":
			var p := PackedVector2Array()
			for i in 25:
				p.append(Vector2(0.78, 0).rotated(TAU * i / 24.0 + 0.3))
			tratti = [p]
		"Quadrato":
			tratti = [PackedVector2Array([Vector2(-0.68, -0.68), Vector2(0.68, -0.66), Vector2(0.67, 0.68), Vector2(-0.68, 0.67), Vector2(-0.68, -0.70)])]
		"Triangolo":
			tratti = [PackedVector2Array([Vector2(0, -0.80), Vector2(0.80, 0.58), Vector2(-0.80, 0.58), Vector2(0.02, -0.82)])]
	for t in tratti:
		for passata in 3:
			# (l'ombra scura, poi due passate storte di cera)
			var q := PackedVector2Array()
			for i in t.size():
				q.append(c + t[i] * r + (Vector2(sin(i * 2.1), cos(i * 1.7)) * 0.5 if passata == 2 else Vector2.ZERO))
			draw_polyline(q, [Color(0, 0, 0, 0.8), colore, Color(colore, 0.55)][passata], maxf(r * [0.44, 0.24, 0.14][passata], 1.5), true)
