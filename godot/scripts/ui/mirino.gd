class_name Mirino
extends Control
## Il mirino a quattro segni, distinti per forma: punto; anello (si usa, lo disegna l'HUD); goccia (da qui si aspira);
## corona (si colpisce con l'acqua) che si chiude col progresso del bersaglio. Tratto a pastello, due passate storte.
## Va in mezzo allo schermo; dice all'HUD se nascondere il puntino con [member occupa].

enum Segno { PUNTO, GOCCIA, CORONA }

## Vero se disegna qualcosa lui (il puntino dell'HUD si toglie).
var occupa := false
var segno := Segno.PUNTO
## Quanto è piena la corona, da 0 a 1.
var k := 0.0
var player: Player

const LATO := 64.0
const BIANCO := Color(1.0, 0.97, 0.9, 0.9)
const OMBRA := Color(0.0, 0.0, 0.0, 0.45)
var _t := 0.0
var _fatto_da := 10.0
var _forza := 0.0
var _bersaglio: WaterHitbox


func _ready() -> void:
	name = "Mirino"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -LATO * 0.5
	offset_top = -LATO * 0.5
	offset_right = LATO * 0.5
	offset_bottom = LATO * 0.5


## Che cosa si può fare con la lancia su quello che si guarda.
func _guarda() -> int:
	var z := player.water_pack if player and is_instance_valid(player) else null
	if z == null or not z.equipped or not player.input_enabled:
		_bersaglio = null
		return Segno.PUNTO
	var b := z.mira_cosa as WaterHitbox if is_instance_valid(z.mira_cosa) else null
	if b and b.attivo:
		_bersaglio = b
		return Segno.CORONA
	_bersaglio = null
	if z.is_sucking or z.tank_amount < z.tank_capacity - 0.5 and z.find_suction_source() != null:
		return Segno.GOCCIA
	return Segno.PUNTO


func _process(delta: float) -> void:
	_t -= delta
	_fatto_da += delta
	if _t <= 0.0:
		_t = 0.08
		var s := _guarda()
		if s != segno:
			segno = s as Segno
			_forza = 0.0
	if segno == Segno.CORONA and is_instance_valid(_bersaglio):
		var ora := _bersaglio.avanzamento()
		if ora >= 1.0 and k < 1.0:
			_fatto_da = 0.0
		k = ora
	else:
		k = 0.0
	_forza = move_toward(_forza, 1.0, delta / 0.1)
	occupa = segno != Segno.PUNTO
	visible = occupa
	if visible:
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	if segno == Segno.GOCCIA:
		var p := PackedVector2Array()
		for i in 25:
			var a := TAU * i / 24.0
			# (una goccia: tonda sotto, a punta sopra)
			var r := 9.0
			var q := Vector2(sin(a) * r * pow(absf(cos(a * 0.5)), 0.9), -cos(a) * r * 1.25)
			p.append(c + Vector2(sin(a) * r * pow(sin(a * 0.5) if a <= PI else sin((TAU - a) * 0.5), 1.4), q.y) * lerpf(1.3, 1.0, _forza))
		_tratto(p, 2.0, 1)
	elif segno == Segno.CORONA:
		var r := lerpf(20.0, 15.0, _forza) - 2.0 * k
		if _fatto_da < 0.25:
			r += 7.0 * (1.0 - _fatto_da / 0.25)
		# quattro archi staccati: si vede anche a zero; il pieno li chiude in senso orario
		for i in 4:
			_tratto(_arco(c, r, TAU * i / 4.0 + 0.22, TAU * (i + 1) / 4.0 - 0.22), 1.6, i, 0.55)
		if k > 0.0:
			_tratto(_arco(c, r, 0.0, TAU * k), 3.4, 9)
		draw_circle(c, 1.6, BIANCO)


static func _arco(c: Vector2, r: float, da: float, a: float) -> PackedVector2Array:
	var n := maxi(3, int((a - da) / 0.16))
	var p := PackedVector2Array()
	for i in n + 1:
		var x := lerpf(da, a, float(i) / n) - PI * 0.5
		p.append(c + Vector2(cos(x), sin(x)) * r)
	return p


## Il pastello: un'ombra morbida e due passate che non combaciano.
func _tratto(p: PackedVector2Array, largo: float, seme: int, forte := 1.0) -> void:
	if p.size() < 2:
		return
	var o := OMBRA
	o.a *= _forza * forte
	draw_polyline(p, o, largo + 2.5, true)
	for passata in 2:
		var q := PackedVector2Array()
		for i in p.size():
			q.append(p[i] + Vector2(sin(i * 1.7 + seme + passata * 2.3), cos(i * 2.1 + seme * 1.3 + passata)) * 0.45)
		var b := BIANCO
		b.a *= _forza * forte * (0.95 if passata == 0 else 0.5)
		draw_polyline(q, b, largo * (1.0 if passata == 0 else 0.6), true)
