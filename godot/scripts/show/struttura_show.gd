class_name StrutturaShow
extends Node3D
## I muri, le vasche, il palco, la tribuna e la galleria della vasca dello show, fatti da codice con le quote della
## pianta (docs/visione/reparti/show_vasca.md, 2.1): una mesh per materiale e per parte, e le collisioni a scatola
## insieme alla grafica, così non possono divergere. Coordinate locali: isola al centro, y 0 = bordo.

const VX := 9.0            ## mezza vasca grande, x
const VZ := 13.0           ## mezza vasca grande, z
const FONDO := -6.0
const PELO := -0.40
const OVEST := -10.4       ## faccia del muro ovest
const EST := 10.5
const NORD := -21.5
const SUD := 26.0
const ALTO := 11.5
const PALCO := 0.30
const FILE := 6
const FILA_P := 1.35
const FILA_H := 0.4333
const TRIBUNA_Z := 17.4
## La galleria sott'acqua.
const GX0 := 9.6
const GX1 := 12.0
const GY0 := -3.2
const GY1 := -0.95
const GZ1 := 9.0
const FINESTRE: Array[float] = [-9.8, -4.9, 0.0, 5.1]
const FIN_L := 2.6
const FIN_Y0 := -2.9
const FIN_Y1 := -1.15
## La botola sul palco (x0, x1, z0, z1): sotto c'è la scala per la galleria.
const BOTOLA := [3.6, 6.8, -20.05, -18.75]

var corpo: StaticBody3D
var _st := {}              ## "parte|materiale" -> SurfaceTool
var _mat := {}


func costruisci() -> void:
	_materiali()
	corpo = StaticBody3D.new()
	corpo.name = "Collisioni"
	corpo.collision_layer = Layers.WORLD
	corpo.collision_mask = 0
	add_child(corpo)
	_vasca()
	_bacini()
	_isola()
	_palco()
	_tribuna()
	_muri()
	_galleria()
	for k: String in _st:
		var pezzi := k.split("|")
		var st: SurfaceTool = _st[k]
		st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.name = "Struttura_%s_%s" % [pezzi[0], pezzi[1]]
		mi.mesh = st.commit()
		mi.material_override = _mat[pezzi[1]]
		# (quello che sta sotto il pelo non entra nella camera del riflesso, se no copre lo specchio)
		if pezzi[0] in ["vasca", "bacini", "galleria"]:
			Strati.metti(mi, WaterBody.POOL_INTERIOR_LAYER)
		add_child(mi)
	_st.clear()


func materiale(nome: String) -> Material:
	return _mat[nome]


func _materiali() -> void:
	# I muri, la tribuna e il palco hanno le texture della sala di prima e un'acqua sola che ci cola e ci ristagna (shaders/scena/bagnato): si
	# vedono da metà schermo, e la pelle della nave costava troppo. Dentro la vasca restano le sue mattonelle, coi giochi di luce dell'acqua.
	if Superfici.NUOVE:
		_mat["piastrelle"] = Superfici.materiale("show_piastrelle", "show")
		var sala := "res://assets/ambiente/sala/sala_architettura_"
		_mat["scuro"] = PezziShow.bagnato("show_scuro", sala + "cemento", Color(0.43, 0.46, 0.57), 3.6, 0.3, 0.85, 0.9)
		_mat["cemento"] = PezziShow.bagnato("show_cemento", sala + "cemento", Color(0.64, 0.66, 0.76), 2.4, 0.66, 0.9, 0.7)
		var ferro := PezziShow.bagnato("show_metallo", sala + "metallo", Color(0.55, 0.57, 0.62), 1.6, 0.4, 0.8, 0.4)
		ferro.set_shader_parameter(&"rilievo", load(sala + "metallo_verniciato_nrm.jpg"))      # (il colore ha un nome suo)
		ferro.set_shader_parameter(&"ruvido", load(sala + "metallo_verniciato_orm.jpg"))
		_mat["metallo"] = ferro
		_mat["assi"] = PezziShow.bagnato("show_assi", "res://assets/show/assi", Color(0.85, 0.76, 0.67), 2.2, 0.62, 0.9, 0.0)
		_mat["pavimento"] = PezziShow.bagnato("show_pavimento", "res://addons/acqua/textures/superfici/piastrelle_pavimento", Color(0.66, 0.70, 0.76), 1.67, 0.68, 0.9, 0.3)
		return
	var sup := "res://addons/acqua/textures/superfici/"
	var sala := "res://assets/ambiente/sala/sala_architettura_"
	_mat["piastrelle"] = _bagnato(sup + "piastrelle_vasca_albedo.jpg", sup + "piastrelle_vasca_normal.jpg", sup + "piastrelle_vasca_orh.jpg",
			0.8333, Color(0.42, 0.58, 0.62), 0.15, 0.0)
	_mat["pavimento"] = _bagnato(sup + "piastrelle_pavimento_albedo.jpg", sup + "piastrelle_pavimento_normal.jpg", sup + "piastrelle_pavimento_orh.jpg",
			0.6, Color(0.62, 0.64, 0.66), 0.55, 0.45)
	_mat["cemento"] = _bagnato(sala + "cemento_col.jpg", sala + "cemento_nrm.jpg", sala + "cemento_orm.jpg", 0.33, Color(0.5, 0.53, 0.58), 0.15, 0.0, true)
	_mat["scuro"] = _bagnato(sala + "cemento_col.jpg", sala + "cemento_nrm.jpg", sala + "cemento_orm.jpg", 0.25, Color(0.2, 0.23, 0.29), 0.1, 0.0, true)
	_mat["metallo"] = _bagnato(sala + "metallo_col.jpg", sala + "metallo_verniciato_nrm.jpg", sala + "metallo_verniciato_orm.jpg", 0.5, Color(0.42, 0.46, 0.5), 0.1, 0.0, true)
	_mat["assi"] = _bagnato("res://assets/show/assi_col.jpg", "res://assets/show/assi_nrm.jpg", "res://assets/show/assi_orm.jpg", 0.45,
			Color(0.62, 0.5, 0.42), 0.5, 0.3, true)


func _bagnato(col: String, nrm: String, orm: String, scala: float, tinta: Color, bagnato: float, pozze: float, orm_mode := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://addons/acqua/shaders/wet_surface.gdshader")
	for p in [["albedo_tex", col], ["normal_tex", nrm], ["orh_tex", orm]]:
		if ResourceLoader.exists(p[1]):
			m.set_shader_parameter(p[0], load(p[1]))
	m.set_shader_parameter("uv_scale", scala)
	m.set_shader_parameter("albedo_tint", tinta)
	m.set_shader_parameter("base_wetness", bagnato)
	m.set_shader_parameter("puddle_amount", pozze)
	m.set_shader_parameter("orm_mode", orm_mode)
	m.set_shader_parameter("roughness_scale", 0.85)
	return m


# --- Mattoni ---------------------------------------------------------------------------------------------------------

## Una scatola da [param a] a [param b], con la collisione se [param solido].
func scatola(parte: String, mat: String, a: Vector3, b: Vector3, solido := true) -> void:
	var lo := a.min(b)
	var hi := a.max(b)
	var c := (lo + hi) * 0.5
	var m := (hi - lo) * 0.5
	var st := _tool(parte, mat)
	for asse in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[asse] = s
			var u := Vector3.ZERO
			u[(asse + 1) % 3] = 1.0
			var v := n.cross(u)
			var q := [c + (n - u - v) * m, c + (n + u - v) * m, c + (n + u + v) * m, c + (n - u + v) * m]
			var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
			for i in [0, 2, 1, 0, 3, 2]:
				st.set_normal(n)
				st.set_uv(uv[i])
				st.add_vertex(q[i])
	if solido:
		forma_scatola(c, m * 2.0, mat, parte)


## Un corpo per ogni suolo: i passi suonano di quello che c'è sotto (metadati «passo» e «bagnato»), e la galleria ha la sua
## acustica.
var _corpi := {}


func corpo_di(mat: String, parte := "") -> StaticBody3D:
	var sotto := parte == "galleria"
	var passo: StringName = {"assi": &"legno", "metallo": &"metallo", "grata": &"grata"}.get(mat, &"")
	var bagnato := mat in ["pavimento", "piastrelle"]
	if passo == &"" and not bagnato and not sotto:
		return corpo
	var k := "%s%s%s" % [passo, "_bagnato" if bagnato else "", "_galleria" if sotto else ""]
	if not _corpi.has(k):
		var c := StaticBody3D.new()
		c.name = "Collisioni_" + k
		c.collision_layer = Layers.WORLD
		c.collision_mask = 0
		if passo != &"":
			c.set_meta(&"passo", passo)
		if bagnato:
			c.set_meta(&"bagnato", true)
		if sotto:
			c.set_meta(&"acustica", &"show_galleria")
		add_child(c)
		_corpi[k] = c
	return _corpi[k]


func forma_scatola(c: Vector3, misura: Vector3, mat := "", parte := "") -> void:
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = misura
	cs.shape = s
	cs.position = c
	corpo_di(mat, parte).add_child(cs)


## Un cilindro dritto (isola, tralicci), con la collisione se [param solido].
func cilindro(parte: String, mat: String, base: Vector3, r: float, h: float, solido := true, lati := 40) -> void:
	var st := _tool(parte, mat)
	for i in lati:
		var a0 := TAU * i / lati
		var a1 := TAU * (i + 1) / lati
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var su := Vector3.UP * h
		var q := [base + d0 * r, base + d1 * r, base + d1 * r + su, base + d0 * r + su]
		var nn := [d0, d1, d1, d0]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(nn[k])
			st.set_uv(Vector2(float(i + (1 if k == 1 or k == 2 else 0)) / lati, 1.0 if k >= 2 else 0.0))
			st.add_vertex(q[k])
		for t in [[base + su, d0, d1, Vector3.UP]]:
			for p in [t[0], t[0] + t[1] * r, t[0] + t[2] * r]:
				st.set_normal(t[3])
				st.set_uv(Vector2.ZERO)
				st.add_vertex(p)
	if solido:
		var cs := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = r
		s.height = h
		cs.shape = s
		cs.position = base + Vector3.UP * h * 0.5
		corpo.add_child(cs)


func _tool(parte: String, mat: String) -> SurfaceTool:
	var k := parte + "|" + mat
	if not _st.has(k):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[k] = st
	return _st[k]


# --- Le parti --------------------------------------------------------------------------------------------------------

func _vasca() -> void:
	var p := "piastrelle"
	# fondo
	scatola("vasca", p, Vector3(-VX, FONDO - 0.4, -VZ), Vector3(VX, FONDO, VZ))
	# sud: pieno, più basso dove sbocca il canale di A (x −8,1…−5,9, soglia a −3: un gommone non ci passa)
	scatola("vasca", p, Vector3(-5.9, FONDO, VZ), Vector3(EST, 0.0, VZ + 0.5))
	scatola("vasca", p, Vector3(-VX - 0.5, FONDO, VZ), Vector3(-8.1, 0.0, VZ + 0.5))
	scatola("vasca", p, Vector3(-8.1, FONDO, VZ), Vector3(-5.9, -3.0, VZ + 0.5))
	# ovest: pieno con la bocca della grata (z −7,3…−4,7, soglia a −3); il bordo sopra è la banchina ovest
	scatola("vasca", p, Vector3(-VX - 0.5, FONDO, -4.7), Vector3(-VX, 0.0, VZ))
	scatola("vasca", p, Vector3(-VX - 0.5, FONDO, -VZ), Vector3(-VX, 0.0, -7.3))
	scatola("vasca", p, Vector3(-VX - 0.5, FONDO, -7.3), Vector3(-VX, -3.0, -4.7))
	# est: le quattro finestre della galleria
	var z := -VZ
	for f in FINESTRE:
		scatola("vasca", p, Vector3(VX, FONDO, z), Vector3(GX0, 0.0, f - FIN_L * 0.5))
		scatola("vasca", p, Vector3(VX, FONDO, f - FIN_L * 0.5), Vector3(GX0, FIN_Y0, f + FIN_L * 0.5))
		scatola("vasca", p, Vector3(VX, FIN_Y1, f - FIN_L * 0.5), Vector3(GX0, 0.0, f + FIN_L * 0.5))
		z = f + FIN_L * 0.5
	scatola("vasca", p, Vector3(VX, FONDO, z), Vector3(GX0, 0.0, VZ))
	# nord: sotto il palco si passa (x ±3, da −4 a −1,4)
	scatola("vasca", p, Vector3(-VX - 0.5, FONDO, -VZ - 0.5), Vector3(-3.0, 0.0, -VZ))
	scatola("vasca", p, Vector3(3.0, FONDO, -VZ - 0.5), Vector3(GX0, 0.0, -VZ))
	scatola("vasca", p, Vector3(-3.0, FONDO, -VZ - 0.5), Vector3(3.0, -4.0, -VZ))
	scatola("vasca", p, Vector3(-3.0, -1.4, -VZ - 0.5), Vector3(3.0, 0.0, -VZ))


func _bacini() -> void:
	var p := "piastrelle"
	# A: canale sotto il grigliato (z 13,9…16,1) e bacino (z 8…13,9)
	scatola("bacini", p, Vector3(-15.2, -3.4, 8.0), Vector3(-10.6, -3.0, 13.9))
	scatola("bacini", p, Vector3(-15.2, -3.4, 13.9), Vector3(-5.9, -3.0, 16.1))
	scatola("bacini", p, Vector3(-8.1, -3.4, 13.5), Vector3(-5.9, -3.0, 13.9))
	scatola("bacini", p, Vector3(-15.6, -3.4, 7.6), Vector3(-15.2, 0.0, 16.6))
	scatola("bacini", p, Vector3(-15.6, -3.4, 7.6), Vector3(-9.5, 0.0, 8.0))
	scatola("bacini", p, Vector3(-10.6, -3.4, 8.0), Vector3(-9.5, 0.0, 13.0))
	scatola("bacini", p, Vector3(-10.6, -3.4, 13.0), Vector3(-8.1, 0.0, 13.9))
	scatola("bacini", p, Vector3(-15.6, -3.4, 16.1), Vector3(-5.9, 0.0, 16.6))
	scatola("bacini", p, Vector3(-5.9, -3.4, 13.5), Vector3(-4.4, 0.0, 16.6))
	# B: dietro la grata
	scatola("bacini", p, Vector3(-15.2, -3.4, -8.4), Vector3(-10.4, -3.0, -3.6))
	scatola("bacini", p, Vector3(-10.4, -3.4, -7.3), Vector3(-9.5, -3.0, -4.7))
	scatola("bacini", p, Vector3(-15.6, -3.4, -8.8), Vector3(-15.2, 0.0, -3.2))
	scatola("bacini", p, Vector3(-15.6, -3.4, -8.8), Vector3(-10.4, 0.0, -8.4))
	scatola("bacini", p, Vector3(-15.6, -3.4, -3.6), Vector3(-10.4, 0.0, -3.2))
	scatola("bacini", p, Vector3(-10.4, -3.4, -8.8), Vector3(-9.5, 0.0, -7.3))
	scatola("bacini", p, Vector3(-10.4, -3.4, -4.7), Vector3(-9.5, 0.0, -3.2))
	# il pozzo del palco e il passaggio sotto il proscenio
	scatola("bacini", p, Vector3(-3.4, -4.4, -18.0), Vector3(3.4, -4.0, -13.5))
	scatola("bacini", p, Vector3(-3.4, -4.4, -18.0), Vector3(-3.0, 0.0, -13.5))
	scatola("bacini", p, Vector3(3.0, -4.4, -18.0), Vector3(3.4, 0.0, -13.5))
	scatola("bacini", p, Vector3(-3.4, -4.4, -18.0), Vector3(3.4, 0.0, -17.6))
	# il bordo d'acciaio della vasca (sud ed est), dove si parte a saltare
	scatola("tribuna", "metallo", Vector3(-4.8, 0.0, 12.94), Vector3(VX, 0.03, 13.35), false)


func _isola() -> void:
	# gradoni: l'anello basso è 3 cm sopra il pelo (lei ci appoggia i gomiti)
	cilindro("vasca", "piastrelle", Vector3(0, FONDO, 0), 2.0, -0.42 - FONDO)
	cilindro("isola", "piastrelle", Vector3(0, -0.42, 0), 2.0, 0.05)
	cilindro("isola", "piastrelle", Vector3(0, -0.37, 0), 1.72, 0.24)
	cilindro("isola", "piastrelle", Vector3(0, -0.13, 0), 1.42, 0.23)
	cilindro("isola", "metallo", Vector3(0, 0.10, 0), 1.1, 0.23)


func _palco() -> void:
	var a := "assi"
	var y0 := PALCO - 0.16
	# il tavolato intorno al pozzo e alla botola
	var b := BOTOLA
	scatola("palco", a, Vector3(OVEST, y0, -15.0), Vector3(EST, PALCO, -13.0))
	scatola("palco", a, Vector3(OVEST, y0, -17.6), Vector3(-3.0, PALCO, -15.0))
	scatola("palco", a, Vector3(3.0, y0, -17.6), Vector3(EST, PALCO, -15.0))
	scatola("palco", a, Vector3(OVEST, y0, b[3]), Vector3(EST, PALCO, -17.6))
	scatola("palco", a, Vector3(OVEST, y0, b[2]), Vector3(b[0], PALCO, b[3]))
	scatola("palco", a, Vector3(b[1], y0, b[2]), Vector3(EST, PALCO, b[3]))
	scatola("palco", a, Vector3(OVEST, y0, NORD), Vector3(EST, PALCO, b[2]))
	# la fronte del palco, sopra il bordo della vasca
	scatola("palco", "scuro", Vector3(OVEST, -0.02, -13.12), Vector3(EST, y0, -13.0))
	# il boccascena
	scatola("palco", "scuro", Vector3(OVEST, PALCO, -13.9), Vector3(-9.0, 8.0, -13.3))
	scatola("palco", "scuro", Vector3(9.0, PALCO, -13.9), Vector3(EST, 8.0, -13.3))
	scatola("palco", "scuro", Vector3(OVEST, 7.2, -13.9), Vector3(EST, ALTO, -13.3))


func _tribuna() -> void:
	# il bordo dove si arriva, poi sei file col corridoio al centro (due scalini per fila)
	scatola("tribuna", "pavimento", Vector3(-4.4, -0.35, 13.5), Vector3(EST, 0.0, TRIBUNA_Z))
	scatola("tribuna", "pavimento", Vector3(-15.6, -0.35, 16.6), Vector3(-4.4, 0.0, TRIBUNA_Z))
	for i in FILE:
		var z := TRIBUNA_Z + i * FILA_P
		var y := FILA_H * (i + 1)
		var fondo := SUD if i == FILE - 1 else z + FILA_P
		for lato: float in [-1.0, 1.0]:
			scatola("tribuna", "cemento", Vector3(lato * 0.7, 0.0, z), Vector3(lato * (EST if lato > 0.0 else 10.4), y, fondo))
		scatola("tribuna", "cemento", Vector3(-0.7, 0.0, z), Vector3(0.7, y - FILA_H * 0.5, z + FILA_P * 0.5))
		scatola("tribuna", "cemento", Vector3(-0.7, 0.0, z + FILA_P * 0.5), Vector3(0.7, y, fondo))


func _muri() -> void:
	var s := "scuro"
	var e := 0.4
	# nord, est, sud (con la porta in cima alla tribuna, x ±0,6, alta 2,3) e soffitto
	scatola("muri", s, Vector3(OVEST - e, -0.35, NORD - e), Vector3(EST + e, ALTO, NORD))
	scatola("muri", s, Vector3(EST, 0.0, NORD), Vector3(EST + e, ALTO, SUD))
	scatola("muri", s, Vector3(OVEST - e, 0.0, SUD), Vector3(-0.6, ALTO, SUD + e))
	scatola("muri", s, Vector3(0.6, 0.0, SUD), Vector3(EST + e, ALTO, SUD + e))
	scatola("muri", s, Vector3(-0.6, 4.9, SUD), Vector3(0.6, ALTO, SUD + e))
	scatola("muri", s, Vector3(-0.6, 0.0, SUD), Vector3(0.6, 2.6, SUD + e))
	scatola("muri", s, Vector3(-16.0, ALTO, NORD - e), Vector3(EST + e, ALTO + 0.3, SUD + e))
	# ovest, con le due nicchie: A (z 7,6…17,4, alta 5) e B (z −8,8…−3,2, alta 4,5)
	scatola("muri", s, Vector3(OVEST - e, 0.0, NORD), Vector3(OVEST, ALTO, -8.8))
	scatola("muri", s, Vector3(OVEST - e, 0.0, -3.2), Vector3(OVEST, ALTO, 7.6))
	scatola("muri", s, Vector3(OVEST - e, 0.0, TRIBUNA_Z), Vector3(OVEST, ALTO, SUD))
	scatola("muri", s, Vector3(OVEST - e, 4.5, -8.8), Vector3(OVEST, ALTO, -3.2))
	scatola("muri", s, Vector3(OVEST - e, 5.0, 7.6), Vector3(OVEST, ALTO, TRIBUNA_Z))
	for n in [[-8.8, -3.2, 4.5], [7.6, TRIBUNA_Z, 5.0]]:
		scatola("muri", s, Vector3(-16.0, 0.0, n[0] - e), Vector3(-15.6, n[2], n[1] + e))
		scatola("muri", s, Vector3(-16.0, 0.0, n[0] - e), Vector3(OVEST, n[2], n[0]))
		scatola("muri", s, Vector3(-16.0, 0.0, n[1]), Vector3(OVEST, n[2], n[1] + e))
		scatola("muri", s, Vector3(-16.0, n[2], n[0] - e), Vector3(OVEST, n[2] + 0.3, n[1] + e))
	# le banchine strette fra la vasca e i muri (non ci si arriva)
	scatola("muri", "pavimento", Vector3(OVEST, -0.35, -3.2), Vector3(-9.5, 0.0, 7.6))
	scatola("muri", "pavimento", Vector3(OVEST, -0.35, -13.5), Vector3(-9.5, 0.0, -8.8))
	scatola("muri", "pavimento", Vector3(GX0, -0.35, -13.5), Vector3(EST, 0.0, 13.5))
	# lesene e zoccolo: la parete non è mai un piano solo
	for z in [-10.6, -1.2, 3.0, 6.8, 18.5, 22.0]:
		scatola("muri", "cemento", Vector3(OVEST, 0.0, z - 0.25), Vector3(OVEST + 0.22, ALTO, z + 0.25))
	for z in [-10.6, -5.8, -1.0, 3.8, 8.6, 13.4, 18.2, 23.0]:
		scatola("muri", "cemento", Vector3(EST - 0.22, 0.0, z - 0.25), Vector3(EST, ALTO, z + 0.25))
	# i tralicci dei fari a 8,4 m, con le travi del soffitto
	for z in [-9.0, -1.0, 7.0, 15.0]:
		scatola("tralicci", "metallo", Vector3(OVEST, 8.40, z - 0.05), Vector3(EST, 8.46, z + 0.05), false)
		scatola("tralicci", "metallo", Vector3(OVEST, 8.90, z - 0.05), Vector3(EST, 8.96, z + 0.05), false)
		for k in 21:
			var x := OVEST + 0.05 + k * (EST - OVEST - 0.1) / 20.0
			scatola("tralicci", "metallo", Vector3(x - 0.02, 8.44, z - 0.02), Vector3(x + 0.02, 8.92, z + 0.02), false)
		scatola("tralicci", "scuro", Vector3(OVEST, 10.9, z - 0.2), Vector3(EST, ALTO, z + 0.2), false)
		for x in [-6.0, 0.0, 6.0]:
			scatola("tralicci", "metallo", Vector3(x - 0.025, 8.94, z - 0.025), Vector3(x + 0.025, 10.92, z + 0.025), false)


func _galleria() -> void:
	var s := "cemento"
	var z0: float = BOTOLA[2] - 0.2
	# la scala dalla botola: scende verso est (14 alzate) fino alla galleria
	var x0: float = BOTOLA[0]
	var n := 14
	var fine := 8.6            # (più ripida della galleria: sotto l'orlo della botola ci si passa in piedi)
	var passo := (fine - x0) / n
	scatola("galleria", "pavimento", Vector3(fine, GY0 - 0.3, BOTOLA[2]), Vector3(GX0, GY0, BOTOLA[3]))
	for i in n:
		var y := PALCO - (PALCO - GY0) * float(i + 1) / n
		scatola("galleria", s, Vector3(x0 + i * passo, GY0 - 0.3, BOTOLA[2]), Vector3(x0 + (i + 1) * passo, y, BOTOLA[3]))
	scatola("galleria", s, Vector3(x0 - 0.3, GY0 - 0.3, z0), Vector3(x0, PALCO - 0.16, BOTOLA[3] + 0.2))
	scatola("galleria", s, Vector3(x0, GY0 - 0.3, z0), Vector3(GX1 + 0.3, PALCO - 0.16, BOTOLA[2]))
	scatola("galleria", s, Vector3(x0, GY0 - 0.3, BOTOLA[3]), Vector3(GX0, PALCO - 0.16, BOTOLA[3] + 0.2))
	# il corridoio
	scatola("galleria", "pavimento", Vector3(GX0, GY0 - 0.3, BOTOLA[2]), Vector3(GX1, GY0, GZ1))
	scatola("galleria", s, Vector3(GX1, GY0 - 0.3, BOTOLA[2]), Vector3(GX1 + 0.3, 0.0, GZ1))
	scatola("galleria", s, Vector3(GX0, GY1, BOTOLA[3]), Vector3(GX1, GY1 + 0.3, GZ1))
	scatola("galleria", s, Vector3(GX0, PALCO - 0.5, BOTOLA[2]), Vector3(GX1, PALCO - 0.16, BOTOLA[3]))
	scatola("galleria", s, Vector3(GX0 - 0.3, GY0 - 0.3, BOTOLA[3]), Vector3(GX0, GY1 + 0.3, -VZ))
	for i in 7:
		var z := -17.0 + i * 4.0
		scatola("galleria", "metallo", Vector3(GX0, GY1 - 0.1, z - 0.06), Vector3(GX1, GY1, z + 0.06), false)
