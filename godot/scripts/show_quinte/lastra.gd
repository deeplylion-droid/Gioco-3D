class_name LastraOmbre
extends Node2D
## La lastra della lavagna luminosa: i cartoni ritagliati dai bambini, mossi con le bacchette, e la teglia d'acqua. È un
## disegno 2D di 1680 x 620 punti (100 punti = 1 m di telo) dentro un SubViewport; bianco = luce, nero = cartone, colore =
## gelatina. Il telo ne fa ombre vere ([TeloOmbre.usa_lastra]).
##
## [member modo]: &"vuota" (luce piena), &"spettacolo" (la scaletta, [member t] secondi), &"presi_per_mano" (i sei accanto
## alla tua ombra sul sipario, [member k] 0-1 quanto sono saliti, [member giu] 0-1 quanto hanno abbassato la testa).

const L := 1680.0
const A := 620.0
const N := Color(0.004, 0.004, 0.004)
const CARTA := Color(1.0, 0.93, 0.76)
const GIALLO := Color(1.0, 0.72, 0.18)
const ROSA := Color(1.0, 0.30, 0.50)
const TURCHESE := Color(0.12, 0.85, 0.80)
const ARANCIO := Color(1.0, 0.42, 0.06)
const BLU := Color(0.16, 0.36, 0.80)
## Il pavimento dei cartoni.
const TERRA := 520.0

var modo: StringName = &"vuota":
	set(v):
		modo = v
		queue_redraw()
var t := 0.0
var k := 0.0
var giu := 0.0
## Inclinazione della nave (radianti): l'acqua della teglia sta storta come lei.
var rollio := 0.0
## Quante volte l'omino arancione torna (le morti, al più 4).
var ritorni := 0
## Dove sta l'ombra del giocatore sul telo, in punti.
var x_ombra := 840.0
## L'occhio rosa che si accende nel nero (0-1).
var occhio := 0.0


func _process(_d: float) -> void:
	if modo != &"vuota":
		queue_redraw()


func _draw() -> void:
	match modo:
		&"spettacolo":
			_spettacolo()
		&"presi_per_mano":
			draw_rect(Rect2(0, 0, L, A), Color.WHITE)
			_presi_per_mano()
		_:
			draw_rect(Rect2(0, 0, L, A), Color.WHITE)


# --- Forbici ------------------------------------------------------------------------------------------------------------

## Un contorno ritagliato a mano: punti in più lungo i lati, con un tremito sempre uguale.
func _ritaglia(p: PackedVector2Array, col := N, trema := 1.6, seme := 0.0) -> void:
	var out := PackedVector2Array()
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var n := maxi(1, int(a.distance_to(b) / 26.0))
		for j in n:
			var q := a.lerp(b, float(j) / n)
			var f := seme + i * 1.7 + j * 2.3
			out.append(q + Vector2(sin(f * 3.1), cos(f * 4.7)) * trema)
	if Geometry2D.triangulate_polygon(out).is_empty():
		out = p
	if not Geometry2D.triangulate_polygon(out).is_empty():
		draw_colored_polygon(out, col)


func _ellisse(c: Vector2, r: Vector2, col := N, giro := 0.0, seme := 0.0, n := 22) -> void:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		var w := 1.0 + 0.035 * sin(a * 3.0 + seme) + 0.02 * sin(a * 7.0 + seme * 2.0)
		p.append(c + (Vector2(cos(a) * r.x, sin(a) * r.y) * w).rotated(giro))
	draw_colored_polygon(p, col)


## Un pezzo snodato: da a a b, largo l0 e l1, col fermacampione (un forellino di luce) all'attacco.
func _arto(a: Vector2, b: Vector2, l0: float, l1: float, col := N, snodo := true) -> void:
	var d := (b - a).normalized()
	var o := d.orthogonal()
	draw_colored_polygon(PackedVector2Array([a + o * l0, b + o * l1, b + d * l1 * 0.8, b - o * l1, a - o * l0, a - d * l0 * 0.8]), col)
	if snodo and l0 > 3.0:
		draw_circle(a, maxf(l0 * 0.26, 1.2), CARTA if col == N else N)


# --- I sei, i grandi, l'omino -------------------------------------------------------------------------------------------

## Un bambino di cartone coi piedi in [param c], alto [param h]. Tipi: 0 rosso (berretto), 1 verde (codino), 2 il cubo,
## 3 l'agnellino, 4 viola (due ciuffi), 5 blu (cappuccio). Braccia in gradi (0 = giù, 90 = di lato, 160 = in alto).
func _piccolo(c: Vector2, h: float, tipo: int, sx := 40.0, dx := 40.0, testa := 0.0, passo := 0.0, bacchetta := true) -> void:
	var r := h * 0.19
	if bacchetta:
		draw_line(c + Vector2(0, -h * 0.25), c + Vector2(h * 0.05, A - c.y + 20), N, 3.0, true)
	var bacino := c + Vector2(0, -h * 0.30)
	for s: float in [-1.0, 1.0]:
		var piede := c + Vector2(s * h * 0.075 + sin(passo + (0.0 if s < 0 else PI)) * h * 0.09, 0)
		_arto(bacino + Vector2(s * h * 0.055, 0), piede, h * 0.052, h * 0.045)
		draw_rect(Rect2(piede + Vector2(-h * 0.055, -h * 0.035), Vector2(h * 0.115, h * 0.04)), N)
	_ritaglia(PackedVector2Array([c + Vector2(-h * 0.095, -h * 0.62), c + Vector2(h * 0.095, -h * 0.62),
			c + Vector2(h * 0.165, -h * 0.25), c + Vector2(-h * 0.165, -h * 0.25)]), N, h * 0.008, tipo)
	for s: float in [-1.0, 1.0]:
		var g := deg_to_rad(sx if s < 0 else dx)
		var spalla := c + Vector2(s * h * 0.075, -h * 0.57)
		var mano := spalla + Vector2(s * sin(g), cos(g)) * h * 0.29
		_arto(spalla, mano, h * 0.038, h * 0.030)
		draw_circle(mano, h * 0.040, N)
	var collo := c + Vector2(0, -h * 0.63)
	var ct := collo + Vector2(0, -r * 0.92).rotated(testa)
	match tipo:
		2:
			var q := PackedVector2Array()
			for u: Vector2 in [Vector2(-1.08, -1.05), Vector2(1.08, -1.0), Vector2(1.05, 1.02), Vector2(-1.05, 1.0)]:
				q.append(ct + (u * r * 1.02).rotated(testa))
			_ritaglia(q, N, h * 0.008, 3.0)
			for s: float in [-1.0, 1.0]:
				var o := ct + Vector2(s * r * 0.42, -r * 0.08).rotated(testa)
				draw_rect(Rect2(o - Vector2(r, r) * 0.15, Vector2(r, r) * 0.30), CARTA)
		3:
			for i in 10:
				var a := TAU * i / 10.0
				draw_circle(ct + Vector2(cos(a) * r * 0.92, sin(a) * r * 0.80), r * 0.42, N)
			draw_circle(ct, r * 0.95, N)
			for s: float in [-1.0, 1.0]:
				_ellisse(ct + Vector2(s * r * 1.45, r * 0.25).rotated(testa), Vector2(r * 0.50, r * 0.24), N, s * 0.5 + testa)
				draw_circle(ct + Vector2(s * r * 0.36, 0).rotated(testa), r * 0.13, CARTA)
		_:
			_ellisse(ct, Vector2(r, r * 1.04), N, testa, tipo)
			match tipo:
				0:
					_ritaglia(PackedVector2Array([ct + Vector2(-r * 1.0, -r * 0.35).rotated(testa), ct + Vector2(-r * 0.7, -r * 1.15).rotated(testa),
							ct + Vector2(r * 0.7, -r * 1.15).rotated(testa), ct + Vector2(r * 1.0, -r * 0.45).rotated(testa), ct + Vector2(r * 1.75, -r * 0.30).rotated(testa)]), N, 0.5)
				1:
					_ellisse(ct + Vector2(-r * 1.15, -r * 0.45).rotated(testa), Vector2(r * 0.62, r * 0.28), N, -0.7 + testa)
				4:
					for s: float in [-1.0, 1.0]:
						draw_circle(ct + Vector2(s * r * 0.80, -r * 0.88).rotated(testa), r * 0.42, N)
				5:
					_ritaglia(PackedVector2Array([ct + Vector2(-r * 1.12, r * 0.6).rotated(testa), ct + Vector2(-r * 0.8, -r * 0.8).rotated(testa),
							ct + Vector2(r * 0.15, -r * 1.65).rotated(testa), ct + Vector2(r * 0.95, -r * 0.6).rotated(testa), ct + Vector2(r * 1.12, r * 0.6).rotated(testa)]), N, 0.6)
			for s: float in [-1.0, 1.0]:
				draw_circle(ct + Vector2(s * r * 0.36, r * 0.02).rotated(testa), r * 0.11, CARTA)


const ALTI := [118.0, 104.0, 122.0, 108.0, 128.0, 94.0]


## Un grande: cappello, gonna o cappotto, una mano libera per salutare.
func _grande(c: Vector2, h: float, tipo: int, saluta := 0.0, giro := 0.0) -> void:
	draw_set_transform(c, giro)
	var o := Vector2.ZERO
	draw_line(o + Vector2(0, -h * 0.3), o + Vector2(0, A), N, 3.0, true)
	for s: float in [-1.0, 1.0]:
		_arto(o + Vector2(s * h * 0.05, -h * 0.42), o + Vector2(s * h * 0.07, 0), h * 0.042, h * 0.030)
	var gonna: bool = tipo % 2 == 1
	_ritaglia(PackedVector2Array([Vector2(-h * 0.10, -h * 0.80), Vector2(h * 0.10, -h * 0.80), Vector2(h * 0.075, -h * 0.55),
			Vector2(h * (0.19 if gonna else 0.11), -h * (0.20 if gonna else 0.34)), Vector2(-h * (0.19 if gonna else 0.11), -h * (0.20 if gonna else 0.34)),
			Vector2(-h * 0.075, -h * 0.55)]), N, 1.4, tipo)
	_arto(Vector2(-h * 0.09, -h * 0.77), Vector2(-h * 0.17, -h * 0.50), h * 0.03, h * 0.022)
	var g := lerpf(0.5, 2.75 + 0.35 * sin(t * 9.0), saluta)
	_arto(Vector2(h * 0.09, -h * 0.77), Vector2(h * 0.09, -h * 0.77) + Vector2(sin(g), cos(g)) * h * 0.30, h * 0.03, h * 0.022)
	_ellisse(Vector2(0, -h * 0.90), Vector2(h * 0.075, h * 0.09), N, 0.0, tipo)
	match tipo:
		0:
			draw_rect(Rect2(-h * 0.13, -h * 0.985, h * 0.26, h * 0.022), N)
			draw_rect(Rect2(-h * 0.075, -h * 1.09, h * 0.15, h * 0.12), N)
		1:
			_ellisse(Vector2(0, -h * 0.965), Vector2(h * 0.17, h * 0.03), N)
			_ellisse(Vector2(0, -h * 0.99), Vector2(h * 0.08, h * 0.05), N)
		2:
			_ritaglia(PackedVector2Array([Vector2(-h * 0.09, -h * 0.95), Vector2(-h * 0.07, -h * 1.02), Vector2(h * 0.08, -h * 1.02), Vector2(h * 0.15, -h * 0.94)]), N, 0.8)
		3:
			draw_circle(Vector2(-h * 0.03, -h * 1.0), h * 0.05, N)
	draw_set_transform(Vector2.ZERO)


## L'omino arancione: tu. Giacca, zaino, stivali. Alto come i piccoli: per loro sei uno di loro.
func _omino(c: Vector2, h: float, giro := 0.0, gambe := 0.0) -> void:
	draw_set_transform(c, giro)
	draw_line(Vector2(0, -h * 0.4), Vector2(0, A), N, 3.0, true)
	for s: float in [-1.0, 1.0]:
		_arto(Vector2(s * h * 0.05, -h * 0.42), Vector2(s * h * (0.07 + gambe * 0.10), -h * gambe * 0.08), h * 0.05, h * 0.055)
	draw_rect(Rect2(h * 0.07, -h * 0.82, h * 0.15, h * 0.32), N)
	_ritaglia(PackedVector2Array([Vector2(-h * 0.13, -h * 0.82), Vector2(h * 0.13, -h * 0.82), Vector2(h * 0.14, -h * 0.38), Vector2(-h * 0.14, -h * 0.38)]), ARANCIO, 1.0)
	_arto(Vector2(-h * 0.11, -h * 0.78), Vector2(-h * 0.20, -h * 0.48), h * 0.035, h * 0.028, ARANCIO)
	_ellisse(Vector2(0, -h * 0.92), Vector2(h * 0.085, h * 0.10), N)
	draw_set_transform(Vector2.ZERO)


## La mano piccola che fa le ombre, enorme sulla lastra: guanto della muta, polsino, quattro dita e il pollice.
## [param p]: la punta delle dita; viene dall'alto con [param giro]; [param chiusa] 0-1.
func _mano(p: Vector2, s: float, giro := 0.0, chiusa := 0.0, dita := 4) -> void:
	draw_set_transform(p, giro, Vector2(s, s))
	_ritaglia(PackedVector2Array([Vector2(-46, -118), Vector2(44, -124), Vector2(62, -620), Vector2(-66, -620)]), N, 2.0)
	_ritaglia(PackedVector2Array([Vector2(-54, -170), Vector2(52, -174), Vector2(54, -148), Vector2(-56, -144)]), N, 1.0)
	_ellisse(Vector2(0, -96), Vector2(50, 46), N)
	for i in 4:
		var x := -36.0 + i * 24.0
		var lungo: float = [70.0, 84.0, 80.0, 62.0][i]
		if i >= dita:
			lungo = 24.0
		lungo *= 1.0 - 0.45 * chiusa
		var a := Vector2(x, -84)
		var b := Vector2(x * (1.0 + 0.25 * (1.0 - chiusa)), -84 + lungo)
		_arto(a, b, 12.5, 11.0, N, false)
		draw_circle(b, 11.0, N)
	var pb := Vector2(-78 + 26 * chiusa, -58 + 22 * chiusa)
	_arto(Vector2(-38, -104), pb, 14.0, 12.0, N, false)
	draw_circle(pb, 12.0, N)
	draw_set_transform(Vector2.ZERO)


# --- La nave, l'onda, l'acqua --------------------------------------------------------------------------------------------

func _tondo_di_luce(col: Color, quanto: float) -> void:
	draw_rect(Rect2(0, 0, L, A), Color.BLACK)
	for i in 26:
		var u := i / 25.0
		var c := col * ((0.02 + 0.98 * u * u) * quanto)
		c.a = 1.0
		draw_set_transform(Vector2(840, 300), 0, Vector2(lerpf(1.10, 0.95, u), lerpf(0.56, 0.485, u)))
		draw_circle(Vector2.ZERO, 640, c)
	draw_set_transform(Vector2.ZERO)


func _quota(x: float, onda: float) -> float:
	return sin(x * 0.0125 + t * 1.9) * (7.0 + 34.0 * onda) + sin(x * 0.031 - t * 2.7) * (3.0 + 12.0 * onda) + (x - 840.0) * tan(rollio)


func _acqua(y: float, onda: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 57:
		var x := i * 30.0
		p.append(Vector2(x, y + _quota(x, onda)))
	p.append(Vector2(L, A + 40))
	p.append(Vector2(0, A + 40))
	draw_colored_polygon(p, col)
	for i in 56:
		draw_line(p[i], p[i + 1], Color(1, 1, 1, 0.5), 3.0, true)


## La nave coi due fumaioli; [param piega] apre la cerniera in mezzo; [param accesi] quanti oblò hanno luce.
func _nave(c: Vector2, giro: float, piega: float, accesi: int) -> void:
	var colori := [GIALLO, ROSA, TURCHESE]
	for s: float in [-1.0, 1.0]:
		draw_set_transform(c, giro + s * piega)
		draw_line(Vector2(s * 150, 0), Vector2(s * 160, A), N, 3.0, true)
		var fuori := s * 330.0
		_ritaglia(PackedVector2Array([Vector2(-s * 1.0, -40), Vector2(fuori, -54 if s < 0 else -72), Vector2(fuori - s * 62, 62), Vector2(-s * 1.0, 66)]), N, 1.6, s)
		_ritaglia(PackedVector2Array([Vector2(0, -92), Vector2(s * 215, -92), Vector2(s * 232, -38), Vector2(0, -38)]), N, 1.4, s + 2.0)
		_ritaglia(PackedVector2Array([Vector2(0, -132), Vector2(s * 128, -132), Vector2(s * 140, -88), Vector2(0, -88)]), N, 1.4, s + 4.0)
		_ritaglia(PackedVector2Array([Vector2(s * 34, -206), Vector2(s * 82, -202), Vector2(s * 90, -128), Vector2(s * 30, -128)]), N, 1.4, s + 6.0)
		draw_rect(Rect2(s * 60 - 22, -186, 44, 12), ROSA)
		for i in 6:
			var n := (i if s < 0 else 6 + i)
			var acceso := n < accesi
			var q := Vector2(s * (30 + i * 45), 4)
			draw_circle(q, 12.5, (colori[n % 3] as Color) if acceso else Color(0.02, 0.03, 0.07))
		for i in 4:
			var acceso := (i if s < 0 else 4 + i) * 2 < accesi
			draw_rect(Rect2(s * (26 + i * 48) - 9, -76, 18, 20), GIALLO if acceso else Color(0.02, 0.03, 0.07))
	draw_set_transform(c, giro)
	draw_circle(Vector2(0, 12), 5.0, CARTA)
	draw_set_transform(Vector2.ZERO)


## La cresta: cartone arricciato a ricci, su due bacchette.
func _onda(x: float, y: float, s: float, col: Color) -> void:
	draw_set_transform(Vector2(x, y), 0.0, Vector2(s, s))
	draw_line(Vector2(-150, 200), Vector2(-160, A), N, 4.0, true)
	draw_line(Vector2(120, 200), Vector2(130, A), N, 4.0, true)
	var p := PackedVector2Array([Vector2(-420, 330), Vector2(-330, 150), Vector2(-220, 10), Vector2(-90, -90), Vector2(60, -128),
			Vector2(190, -96), Vector2(262, -20), Vector2(266, 56), Vector2(222, 100), Vector2(168, 92), Vector2(150, 48), Vector2(176, 18),
			Vector2(150, -10), Vector2(92, -8), Vector2(50, 44), Vector2(48, 130), Vector2(96, 230), Vector2(190, 330)])
	_ritaglia(p, col, 3.0, 9.0)
	for i in 9:
		var a := lerpf(-2.5, 0.5, i / 8.0)
		draw_circle(Vector2(78, 12) + Vector2(cos(a) * 196, sin(a) * 146), 25.0 - i * 0.8, col)
	for i in 5:
		draw_arc(Vector2(70, 30), 120.0 + i * 26.0, -2.7, -0.9, 18, CARTA.lerp(BLU, 0.5), 3.0, true)
	draw_set_transform(Vector2.ZERO)


## La bambolina a prua: una campana, un occhio solo (un buco). Ferma.
func _bambolina(c: Vector2, s: float) -> void:
	_ellisse(c + Vector2(0, -30 * s), Vector2(13, 12) * s)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -22) * s, c + Vector2(5, -22) * s, c + Vector2(15, 0) * s, c + Vector2(-15, 0) * s]), N)
	draw_circle(c + Vector2(0, -30) * s, 5.0 * s, ROSA)


# --- La scaletta --------------------------------------------------------------------------------------------------------

static func _su(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


func _spettacolo() -> void:
	var lampo := 1.0
	if (t > 25.0 and t < 25.12) or (t > 25.25 and t < 25.32) or (t > 28.6 and t < 28.75):
		lampo = 0.08
	var blu := _su(31.0, 35.0, t)
	var luce := CARTA.lerp(Color(0.32, 0.50, 1.0), blu * 0.92)
	var viola := _su(50.0, 54.0, t)
	luce = luce.lerp(Color(0.86, 0.46, 0.92), viola * 0.75)
	var forza := _su(0.0, 0.8, t) * (1.0 - _su(88.6, 91.5, t)) * lampo * (0.96 + 0.04 * sin(t * 17.0))
	_tondo_di_luce(luce, forza)
	if t < 8.0:
		_conto()
	if t > 5.0 and t < 36.0:
		_festa()
	if t >= 33.0 and t < 92.0:
		_i_soli()
	if occhio > 0.01:
		for i in 12:
			draw_circle(Vector2(840, 208), lerpf(74.0, 26.0, i / 11.0), Color(1.0, 0.25, 0.5, occhio * 0.16))
		draw_circle(Vector2(840, 208), 25.0, Color(1.0, 0.45, 0.66, occhio))
		draw_circle(Vector2(840, 208), 9.0, Color(0.05, 0.0, 0.02, occhio))


## La mano che mette a fuoco, poi tre dita, due, una.
func _conto() -> void:
	if t < 4.2:
		var via := _su(3.4, 4.2, t)
		_mano(Vector2(760, 330 - 520 * via), 1.55, 0.18 + 0.16 * sin(t * 5.5) * (1.0 - via), 0.4 + 0.2 * sin(t * 5.5))
	else:
		var dita := 3 - int((t - 4.2) / 0.95)
		if dita >= 1:
			_mano(Vector2(900, 150 + 40 * sin(minf(fmod(t - 4.2, 0.95) * 6.0, PI))), 1.25, PI + 0.05, 0.0, dita)
	if t > 5.0:
		pass


func _festa() -> void:
	var sale := _su(5.0, 7.6, t)
	var onda := _su(22.0, 26.0, t) * (1.0 - _su(33.0, 35.5, t))
	var y_acqua := lerpf(700.0, 505.0, sale) - 40.0 * _su(29.0, 33.0, t)
	var arriva := _su(7.6, 9.6, t)
	var x := lerpf(-420.0, 840.0, arriva)
	var piega := 0.62 * _su(28.4, 31.0, t)
	var giu_nave := 330.0 * _su(30.5, 34.5, t)
	var giro := rollio + 0.05 * sin(t * 1.4) + 0.22 * onda * sin(t * 1.9)
	var c := Vector2(x, y_acqua - 62 + _quota(x, onda) * 0.7 + giu_nave)
	if t > 23.0:
		_onda(lerpf(-300.0, 640.0, _su(24.0, 29.0, t)), lerpf(430.0, 170.0, _su(23.0, 28.0, t)) + 420.0 * _su(31.0, 34.0, t), 1.18, Color(0.02, 0.05, 0.16))
	if t < 31.0:
		var ballo := 1.0 - _su(22.5, 24.0, t)
		for i in 4:
			var lato := -1.0 if i < 2 else 1.0
			var q := Transform2D(giro + lato * piega, c) * Vector2([-196, -112, 112, 196][i], -91)
			_grande(q - Vector2(0, absf(sin(t * 5.2 + i)) * 12 * ballo), 104, i, 0.6 if ballo > 0.5 and i == int(t) % 4 else 0.0, giro + lato * piega)
		for i in 6:
			var px := [-296.0, -262.0, 244.0, 270.0, 296.0, -232.0][i] as float
			var q2 := Transform2D(giro + signf(px) * piega, c) * Vector2(px, -56 if px < 0.0 else -64)
			var su := absf(sin(t * 6.4 + i * 1.1)) * 15.0 * ballo
			_piccolo(q2 - Vector2(0, su), ALTI[i] * 0.50, i, 100.0 + 50 * sin(t * 6.4 + i), 100.0 + 50 * sin(t * 6.4 + i + 1.0), 0.0, 0.0, false)
		_bambolina(Transform2D(giro + piega, c) * Vector2(326, -72), 1.0)
	_nave(c, giro, piega, 12 - int(12.0 * _su(28.6, 31.5, t)))
	_acqua(y_acqua, onda, Color(0.05, 0.12, 0.30).lerp(BLU, 0.25))


## Tutto blu: i sei restano, la mano porta via i grandi. Poi lei (vera), i nastri, l'omino, e la mano che non riesce a
## togliere anche lei.
func _i_soli() -> void:
	var entra := _su(33.5, 36.0, t)
	var terra := TERRA + 160.0 * (1.0 - entra)
	_ritaglia(PackedVector2Array([Vector2(90, terra + 14), Vector2(420, terra - 8), Vector2(840, terra - 2), Vector2(1260, terra - 8), Vector2(1590, terra + 14),
			Vector2(1590, A + 40), Vector2(90, A + 40)]), N, 4.0, 5.0)
	var tempi := [36.2, 39.0, 42.0, 46.4]
	for i in 4:
		var x := [470.0, 660.0, 1020.0, 1210.0][i] as float
		var td: float = tempi[i]
		if t > td + 1.5:
			continue
		var su := _su(td + 0.55, td + 1.4, t)
		var y := terra - 700.0 * su
		_grande(Vector2(x, y), 208, i, _su(44.2, 44.8, t) if i == 3 else 0.0, 0.20 * su * sin(t * 9.0))
		if t > td - 0.9:
			var m := lerpf(-60.0, terra - 208.0, _su(td - 0.9, td + 0.3, t)) - 700.0 * su
			_mano(Vector2(x + 6, m + 34), 1.05, 0.06 * sin(t * 3.0), _su(td + 0.2, td + 0.5, t))
	# i sei: fanno un passo e si toccano, poi alzano la testa
	var stretti := _su(47.0, 48.6, t)
	var su_testa := _su(53.4, 54.4, t) * (1.0 - _su(80.0, 81.0, t))
	for i in 6:
		var largo := [545.0, 600.0, 745.0, 900.0, 960.0, 1105.0][i] as float
		var stretto := [612.0, 695.0, 785.0, 890.0, 985.0, 1068.0][i] as float
		var x := lerpf(largo, stretto, stretti)
		var preso := _su(55.4 + i * 2.0, 56.0 + i * 2.0, t)
		var br := lerpf(35.0, 74.0, stretti)
		var tira := 10.0 * preso * absf(sin(t * 1.7 + i))
		_piccolo(Vector2(x, terra - 4 - tira * 0.4), ALTI[i], i, lerpf(br, 150.0, preso if i < 3 else 0.0), lerpf(br, 150.0, preso if i >= 3 else 0.0),
				(-0.30 if i >= 3 else 0.30) * su_testa, 6.0 * _su(47.0, 48.6, t))
		if preso > 0.0:
			_nastro(Vector2(840 + (i - 2.5) * 26.0, 318), Vector2(x + (-1.0 if i < 3 else 1.0) * ALTI[i] * 0.21, terra - 4 - ALTI[i] * 0.83), _su(55.0 + i * 2.0, 56.0 + i * 2.0, t), 9.0)
	# il settimo resta aperto, girato verso la platea: è il tuo
	if t > 68.0:
		var sett := _su(68.2, 71.0, t)
		_nastro(Vector2(840, 330), Vector2(838, 330 + 118 * sett), 1.0, 11.0)
		draw_circle(Vector2(838 + 10 * sin(t * 1.6), 334 + 120 * sett), 13.0 * sett, N)
	# l'omino arancione, tante volte quante sei morto
	if t > 72.0 and t < 80.5:
		var n := clampi(ritorni, 0, 4)
		if n == 0:
			_omino(Vector2(lerpf(1720.0, 1330.0, _su(72.2, 74.5, t)), terra - 6), 116)
		else:
			var dur := 7.6 / n
			var f := fmod(t - 72.4, dur) / dur
			var x := lerpf(1560.0, 1010.0, _su(0.0, 0.45, f)) if f < 0.55 else lerpf(1010.0, 1390.0, _su(0.6, 0.95, f))
			var alto := 120.0 * _su(0.45, 0.6, f) * (1.0 - _su(0.82, 0.96, f))
			_omino(Vector2(x, terra - 6 - alto), 116, 0.25 * alto / 120.0, alto / 120.0)
	# la mano torna: prende un nastro, tira; non si stacca; molla e scappa
	if t > 80.0 and t < 86.6:
		var scappa := _su(85.4, 86.2, t)
		var giu_m := _su(80.4, 82.0, t)
		var strattone := 26.0 * absf(sin((t - 82.4) * 5.0)) * _su(82.4, 82.8, t) * (1.0 - scappa)
		if t > 82.2 and t < 85.4:
			_nastro(Vector2(905, 318), Vector2(1172, 236.0 - strattone), 1.0, 9.0)
		_mano(Vector2(1190, lerpf(-80.0, 262.0, giu_m) - strattone - 640.0 * scappa), 1.05, 0.12, _su(82.0, 82.4, t) * (1.0 - scappa))


## Un nastro di lei che scende da a verso b, lungo [param quanto] (0-1), con una pancia e la punta sottile.
func _nastro(a: Vector2, b: Vector2, quanto: float, largo: float) -> void:
	var su := PackedVector2Array()
	var sotto := PackedVector2Array()
	var pancia := Vector2(0, -46.0 - absf(b.x - a.x) * 0.10)
	for i in 21:
		var u := i / 20.0 * quanto
		var p := a.lerp(b, u) + pancia * sin(u * PI) + Vector2(5.0 * sin(u * 9.0 + t * 1.7), 0)
		var l := largo * (1.0 - 0.72 * i / 20.0) * (0.85 + 0.2 * sin(u * 26.0))
		su.append(p + Vector2(0.35, -1).normalized() * l)
		sotto.append(p - Vector2(0.35, -1).normalized() * l)
	for i in 20:
		draw_colored_polygon(PackedVector2Array([su[i], su[i + 1], sotto[i + 1], sotto[i]]), N)


## Sul sipario: i sei, tre per parte, prendono per mano la tua ombra; poi abbassano la testa.
func _presi_per_mano() -> void:
	var via := 170.0 * (1.0 - _su(0.0, 1.0, k))
	for i in 6:
		var s := -1.0 if i < 3 else 1.0
		var d := 74.0 + 60.0 * (2 - i if i < 3 else i - 3)
		var x := x_ombra + s * d
		var trema := 1.5 * sin(t * 2.0 + i * 1.3)
		_piccolo(Vector2(x, 622 + via + trema), ALTI[i] * 0.98, i, 78.0, 78.0, (0.55 if i % 2 == 0 else -0.55) * giu, 0.0)
