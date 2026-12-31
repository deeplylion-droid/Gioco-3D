class_name CampioniTorre
extends RefCounted
## I materiali che la torre e l'inseguimento creano da codice (lampade, gabbie, gocce, fondo del pozzo, l'oblò, i cartelloni rovinati, il
## Serpentone), un campione per tipo, più l'acqua torbida. Godot fa uno shader per tipo di materiale e lo condivide, ma la prima volta lo crea
## sul thread principale: con il gruppo di shader avanzato acceso (nel gioco lo è sempre, vedi Grafica._attiva_shader_avanzati) costa 100-150 ms
## sulla CPU della CI, troppo per un passo della costruzione a pezzi. La sala principale li crea entrando (a schermo nero) e li tiene finché
## c'è: i passi ritrovano gli shader pronti.
## Stanno qui e non in SalaTorre perché la sala e il riscaldamento li vogliono prima di aprirsi: nominando la torre si compilava tutta,
## 9.000 righe, per una trentina di materiali.

const ACQUA := "res://assets/materials/sala/acqua_torbida.tres"
const ROSA := Color(1.0, 0.32, 0.62)
const SERPENTONE: Array[String] = ["vetroresina", "tenda", "giunto", "scarico", "acrilico", "mare_notte", "muro_pioggia", "fiancata", "alone_fondo",
	"vetro_lanterna", "pioggia_vuoto", "schermo_foto"]

static var _tex_griglia: ImageTexture


## Chi li chiama deve tenere l'array (gli shader vivono finché c'è un materiale).
static func materiali(crea := true) -> Array[Material]:
	var out: Array[Material] = [emissivo(Color.WHITE, 1.0), metallo_scuro(), gabbia(), gocce(), fondo_pozzo(), load(ACQUA) as Material]
	# (l'oblò con lei sul muro est: piastra, vasca, ottone, vetro e veli d'acqua)
	for m in ObloLei.materiali():
		out.append(m as Material)
	# (e lei dietro l'oblò, che nasce in tre passi della costruzione: i suoi materiali bagnati, la campana, l'occhio)
	for m in LeiOblo.materiali_campione():
		out.append(m)
	# (i cartelloni rovinati, SalaTorre.CARTELLONI_ROVINATI)
	out.append(PosterRovinati.campione_torre())
	# (gli stendardi dei bambini nella sala delle condotte: stoffa a ritaglio, dai due lati)
	out.append(StendardiInseguimento.campione())
	# (il disegno D4 nelle condotte: carta, pastelli, cera)
	out.append_array(DisegnoBambino.materiali_campione())
	# (il Serpentone, l'anello sul mare, la lanterna e la pioggia della torre: a metà corsa non si compila niente)
	for n in SERPENTONE:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/serpentone/%s.gdshader" % n)
		m.set_shader_parameter(&"rumore", load("res://assets/ambiente/serpentone/rumore.jpg"))
		out.append(m)
	out.append(ferro_lanterna())
	if crea:
		for m in out:
			m.get_rid()   # lo shader si crea adesso, non al primo uso
	return out


static func emissivo(colore: Color, energia: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.emission_enabled = true
	m.emission = colore
	m.emission_energy_multiplier = energia
	return m


static func metallo_scuro() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.32, 0.31, 0.29)
	m.metallic = 0.7
	m.roughness = 0.45
	return m


static func gabbia() -> StandardMaterial3D:
	var mg := metallo_scuro()
	mg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mg.albedo_texture = _griglia()
	mg.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mg


static func gocce() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.7, 0.8, 0.85, 0.6)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	return m


static func fondo_pozzo() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = ROSA
	m.emission_enabled = true
	m.emission = ROSA
	m.emission_energy_multiplier = 3.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


## Il ferro della lanterna senza la sua foto ([method TempestaTorre.ferro]).
static func ferro_lanterna() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.085, 0.08, 0.075)
	m.metallic = 0.5
	m.roughness = 0.6
	m.uv1_triplanar = true
	return m


static func _griglia() -> ImageTexture:
	if _tex_griglia == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for i in 32:
			for j in 32:
				if i % 8 < 2 or j % 16 < 2:
					img.set_pixel(i, j, Color(1, 1, 1, 1))
		_tex_griglia = ImageTexture.create_from_image(img)
	return _tex_griglia
