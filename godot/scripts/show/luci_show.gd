class_name LuciShow
extends Node3D
## Le luci di scena dello show: il seguipersona (l'unico con le ombre) che insegue lei con un attimo di ritardo, quattro
## fari colorati, la ribalta a conchiglie, il sipario d'acqua, la luce calda dove lei non arriva. La luce sta sul palco e su di lei, non sui
## muri: la sala attorno è quella di prima, blu notte e nera, con le rosse d'emergenza. Le bianche si disegnano al 40% come tutte
## le lampade del gioco. Tutte hanno la meta «risveglio_ignora»: se no, ripartendo da un checkpoint, il blackout le spegne.

const CABINA := Vector3(2.4, 7.3, 23.2)
const RITARDO := 0.35
## L'energia dei due fari sul fondale.
const FONDALE := 14.0

var zona: Node3D
## Chi segue il faro: "lei", "giocatore", "punto".
var segue := "lei"
var punto := Vector3(0, -0.4, 7.4)
## Quanto è acceso (0-1) e quanto è caldo (0 viola appena scaldato, 1 bianco).
var faro := 0.0
var caldo := 1.0
var sala := 0.0
## 1 le luci di scena accese, 0 spente (la spina, la fine).
var corrente := 1.0

var spot: SpotLight3D
var cono: MeshInstance3D
var sipario: MeshInstance3D
var _mira := Vector3(0, 0, 7.4)
var _mat_cono: ShaderMaterial
var _mat_sipario: ShaderMaterial
var _colorati: Array = []
var _lavati: Array = []
var _ribalta: Array[OmniLight3D] = []
var _mat_ribalta: StandardMaterial3D
var _lente: StandardMaterial3D
var _testa: Node3D
## Il palco illuminato che le torna in faccia mentre canta le note.
var riflesso: OmniLight3D
var riflesso_a := 0.0
## La luce del mare dietro le finestre della galleria.
var mare := 0.0
var _mare: Array[OmniLight3D] = []
## Quello che si vede solo da sotto (la galleria): spento quando la camera sta sopra il pelo.
var _sotto: Array[Node3D] = []
var _da_sotto := true
var _riparo: Array[Light3D] = []
var _dopo_spina := false
var _sipario_luce := 1.0


func _ready() -> void:
	_seguipersona()
	_fari()
	_muri_lavati()
	_fai_ribalta()
	_fai_sipario()
	_ripari()
	_nicchie()
	_emergenza()
	_altre()
	PezziVasca.unisci(self, ["FaroColorato", "FaroFila", "Staffa", "Lavamuro", "Conchiglia", "LampadaRibalta", "TuboSipario", "StaffaSipario",
			"OrecchiaSipario", "LampadinaRiparo", "BraccioRiparo", "PiastraRiparo", "BraccioNicchia", "LampadaGalleria", "VetroLampada"])
	for l in find_children("*", "Light3D", true, false):
		(l as Light3D).set_meta(&"risveglio_ignora", true)


var _mat_ferro: StandardMaterial3D
var _mat_accesi := {}


## Un ferro solo per tutti: i pezzi collo stesso materiale alla fine diventano una mesh ([method PezziVasca.unisci]).
func _ferro() -> StandardMaterial3D:
	if _mat_ferro == null:
		_mat_ferro = StandardMaterial3D.new()
		_mat_ferro.albedo_color = Color(0.09, 0.09, 0.10)
		_mat_ferro.metallic = 0.6
		_mat_ferro.roughness = 0.45
	return _mat_ferro


## Il vetro acceso di una lampada, uno per colore.
func _vetro(c: Color, forza: float) -> StandardMaterial3D:
	var chi := "%s %.2f" % [c.to_html(false), forza]
	if not _mat_accesi.has(chi):
		var m := Graybox.lamp_material(c, forza)
		m.resource_name = "lampada_" + c.to_html(false)
		_mat_accesi[chi] = m
	return _mat_accesi[chi]


func _seguipersona() -> void:
	spot = SpotLight3D.new()
	spot.name = "Seguipersona"
	spot.position = CABINA
	spot.spot_range = 48.0
	spot.spot_angle = 6.0
	spot.spot_attenuation = 0.35
	spot.spot_angle_attenuation = 0.4
	spot.light_size = 0.05
	spot.shadow_enabled = true
	spot.shadow_bias = 0.04
	spot.set_meta(&"grafica_priorita_ombra", 0)   # (è la luce della scena: ombra e iride anche al preset basso)
	spot.light_projector = _iride()
	spot.light_volumetric_fog_energy = 0.22
	add_child(spot)
	_testa = Node3D.new()
	_testa.name = "Faro"
	_testa.position = CABINA
	add_child(_testa)
	var ferro := _ferro()
	var c := PezziVasca.cylinder(_testa, 0.24, 0.95, Vector3(0, 0, 0.352), ferro, "Corpo")
	c.rotation_degrees.x = 90
	var o := PezziVasca.cylinder(_testa, 0.29, 0.10, Vector3(0, 0, -0.17), ferro, "Orlo")
	o.rotation_degrees.x = 90
	for m in [c, o]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lente = Graybox.lamp_material(Color(1.0, 0.95, 0.85), 0.0)
	var l := PezziVasca.cylinder(_testa, 0.21, 0.02, Vector3(0, 0, -0.222), _lente, "Lente")
	l.rotation_degrees.x = 90
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cono = _cono(0.22, 3.2, 30.0)
	_mat_cono = cono.material_override
	add_child(cono)


## Un cono aperto lungo −Z, con UV.y lungo il fascio.
func _cono(r0: float, r1: float, lungo: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lati := 40
	var pend := (r1 - r0) / lungo
	for i in lati:
		for k: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var a := TAU * float(i + k[0]) / lati
			var r := r0 if k[1] == 0 else r1
			st.set_normal(Vector3(cos(a), sin(a), pend).normalized())
			st.set_uv(Vector2(float(i + k[0]) / lati, k[1]))
			st.add_vertex(Vector3(cos(a) * r, sin(a) * r, -lungo * k[1]))
	var m := MeshInstance3D.new()
	m.name = "Nebbia_fascio"
	m.mesh = st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://assets/show/fascio_show.gdshader")
	m.material_override = sm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## La sagoma dell'iride: un disco dal bordo sfumato, appena più chiaro al centro, coi segni delle lamelle.
func _iride() -> ImageTexture:
	var n := 256
	var im := Image.create_empty(n, n, true, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var q := (Vector2(x, y) + Vector2(0.5, 0.5)) / n * 2.0 - Vector2.ONE
			var r := q.length()
			var a := atan2(q.y, q.x)
			var orlo := 0.90 + 0.012 * absf(sin(a * 5.0))
			var v := smoothstep(orlo + 0.05, orlo - 0.16, r) * (0.86 + 0.14 * exp(-r * r * 3.0))
			v *= 1.0 + 0.06 * smoothstep(0.55, 0.72, r)
			im.set_pixel(x, y, Color(v, v * 0.985, v * 0.95, 1.0))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


func _fari() -> void:
	# [posizione sul traliccio, mira, colore, energia, angolo]
	# (i due sul palco sono il fondale; i due sull'acqua restano un filo, perché il punto è lei nel faro)
	for f in [[Vector3(-7.5, 8.1, -9.0), Vector3(-5.0, 1.5, -20.8), Color(1.0, 0.12, 0.55), FONDALE, 28.0],
			[Vector3(7.5, 8.1, -9.0), Vector3(5.0, 1.5, -20.8), Color(1.0, 0.50, 0.12), FONDALE, 28.0],
			[Vector3(-8.0, 8.1, 7.0), Vector3(-3.0, -0.4, -3.0), Color(0.34, 0.26, 1.0), 5.0, 24.0],
			[Vector3(8.0, 8.1, 7.0), Vector3(4.0, -0.4, -5.0), Color(1.0, 0.16, 0.42), 4.0, 24.0]]:
		var s := SpotLight3D.new()
		s.name = "FaroDelPalco"
		s.position = f[0]
		s.light_color = f[2]
		s.spot_range = 22.0
		s.spot_angle = f[4]
		s.spot_attenuation = 0.8
		s.shadow_enabled = false
		s.light_volumetric_fog_energy = 1.4
		add_child(s, true)
		s.look_at(to_global(f[1]), Vector3.UP)
		var ferro := _ferro()
		var m := PezziVasca.cylinder(self, 0.16, 0.34, (f[0] as Vector3) + s.basis.z * 0.20, ferro, "FaroColorato")
		m.basis = s.basis * Basis(Vector3.RIGHT, PI * 0.5)
		PezziVasca.tra(self, (f[0] as Vector3) + s.basis.z * 0.20, Vector3(f[0].x, 8.43, f[0].z), 0.022, ferro, "Staffa")
		var c := _cono(0.13, 3.6, 15.0)
		c.transform = s.transform
		(c.material_override as ShaderMaterial).set_shader_parameter("colore", f[2])
		add_child(c, true)
		_colorati.append([s, f[3], c.material_override])


## Due sole luci che lavano i muri dal basso (una viola a ovest, una ambra a est) e il chiarore freddo del lucernario: del muro si vede
## un terzo, il resto è notte.
func _muri_lavati() -> void:
	for w in [[Vector3(-9.15, 0.4, 3.0), Vector3(-10.4, 4.2, 3.0), Color(0.45, 0.16, 1.0), 2.0],
			[Vector3(9.3, 0.4, -5.8), Vector3(10.5, 4.2, -5.8), Color(1.0, 0.46, 0.14), 2.0]]:
		var s := SpotLight3D.new()
		s.position = w[0]
		s.light_color = w[2]
		s.spot_range = 9.0
		s.spot_angle = 34.0
		s.spot_attenuation = 1.3
		s.shadow_enabled = false
		s.light_volumetric_fog_energy = 0.6
		add_child(s)
		s.look_at(to_global(w[1]), Vector3.BACK)
		var c := PezziVasca.box(self, Vector3(0.18, 0.14, 0.30), Vector3((w[0] as Vector3).x, 0.07, (w[0] as Vector3).z), _ferro(), "Lavamuro")
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lavati.append([s, w[3]])
	for q: Vector3 in [Vector3(0, 9.5, 16.0), Vector3(0, 9.5, 0.0)]:
		var o := OmniLight3D.new()
		o.name = "Lucernario"
		o.position = q
		o.light_color = Color(0.46, 0.60, 1.0)
		o.light_energy = 1.3
		o.omni_range = 14.0
		o.omni_attenuation = 1.3
		o.shadow_enabled = false
		o.light_volumetric_fog_energy = 0.3
		add_child(o, true)


## Le rosse d'emergenza della sala, dove c'erano le altre due lavaparete, e in fondo alla nicchia di B: la nave è al buio, e lo spettacolo
## gira con la corrente sua. Stesso modello e stessi numeri di quelle attorno alla vasca grande.
func _emergenza() -> void:
	for q: Array in [["RossaOvest", Vector3(-10.4, 3.1, -11.6), Vector3.RIGHT], ["RossaEst", Vector3(10.5, 3.1, 5.4), Vector3.LEFT],
			["RossaNicchia", Vector3(-15.6, 2.9, -4.3), Vector3.RIGHT]]:
		var l := PezziShow.rossa(self, q[0], q[1], q[2], 5.5, 7.0, 2.2)
		l.light_color = Color(1.0, 0.035, 0.02)


func _fai_ribalta() -> void:
	_mat_ribalta = Graybox.lamp_material(Color(1.0, 0.62, 0.30), 2.0)
	_mat_ribalta.resource_name = "lampada_ribalta"      # (il 40% delle lampade va per nome)
	var guscio := _ferro().duplicate() as StandardMaterial3D
	guscio.albedo_color = Color(0.55, 0.42, 0.24)
	for i in 15:
		var x := -8.4 + i * 1.2
		# (la conchiglia sta sul palco, dietro l'orlo, aperta verso il fondo)
		var g := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.17
		sm.height = 0.17
		sm.is_hemisphere = true
		sm.radial_segments = 14
		sm.rings = 5
		g.mesh = sm
		g.material_override = guscio
		g.position = Vector3(x, StrutturaShow.PALCO + 0.10, -13.13)
		g.rotation_degrees = Vector3(90, 0, 0)
		g.scale = Vector3(1, 1, 0.6)
		g.name = "Conchiglia"
		add_child(g, true)
		var b := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.045
		bm.height = 0.09
		bm.radial_segments = 10
		bm.rings = 5
		b.mesh = bm
		b.material_override = _mat_ribalta
		b.position = Vector3(x, StrutturaShow.PALCO + 0.045, -13.20)
		b.name = "LampadaRibalta"
		add_child(b, true)
	for x: float in [-4.8, 4.8]:
		var o := OmniLight3D.new()
		o.position = Vector3(x, 0.75, -13.8)
		o.light_color = Color(1.0, 0.55, 0.26)
		o.omni_range = 11.0
		o.omni_attenuation = 1.2
		o.shadow_enabled = false
		add_child(o)
		_ribalta.append(o)


func _fai_sipario() -> void:
	sipario = MeshInstance3D.new()
	sipario.name = "Schizzi_sipario"
	var q := QuadMesh.new()
	q.size = Vector2(18.0, 7.5)
	sipario.mesh = q
	sipario.position = Vector3(0, ReteShow.PELO + 3.75, -12.75)
	_mat_sipario = ShaderMaterial.new()
	_mat_sipario.shader = preload("res://assets/show/sipario_acqua.gdshader")
	_mat_sipario.set_shader_parameter("normali", preload("res://addons/acqua/textures/water_normal_a.png"))
	_mat_sipario.set_shader_parameter("misura", q.size)
	sipario.material_override = _mat_sipario
	sipario.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sipario)
	# il tubo forato da cui cade
	var t := PezziVasca.cylinder(self, 0.07, 20.9, Vector3(0.05, ReteShow.PELO + 7.5, -12.75), _ferro(), "TuboSipario")
	t.rotation_degrees.z = 90
	for x: float in [-8.0, 0.0, 8.0]:
		PezziVasca.box(self, Vector3(0.05, 0.05, 0.64), Vector3(x, ReteShow.PELO + 7.5, -13.02), _ferro(), "StaffaSipario")
		# (la trave del boccascena comincia a y 7,2: l'orecchia sale dal capo della staffa fin dentro)
		PezziVasca.box(self, Vector3(0.05, 0.20, 0.05), Vector3(x, 7.175, -13.325), _ferro(), "OrecchiaSipario")


## Le luci calde dove lei non ti tocca: la porta, l'isola, il fondo del palco (giallo: riparo).
func _ripari() -> void:
	# [dove, portata, energia, da dove pende o sporge]
	for r in [[Vector3(0, 5.3, 25.6), 8.0, 2.6, Vector3(0, 5.3, 26.0)], [Vector3(-10.0, 3.6, 18.0), 6.0, 1.2, Vector3(-10.4, 3.6, 18.0)],
			[Vector3(8.0, 2.6, -20.2), 5.0, 1.4, Vector3(8.0, 0.30, -20.2)]]:
		var o := OmniLight3D.new()
		o.position = r[0]
		o.light_color = Color(1.0, 0.66, 0.30)
		o.omni_range = r[1]
		o.light_energy = r[2]
		o.shadow_enabled = false
		add_child(o)
		_riparo.append(o)
		PezziVasca.sfera(self, 0.07, r[0], _vetro(Color(1.0, 0.70, 0.35), 3.0), "LampadinaRiparo")
		var via: Vector3 = ((r[3] as Vector3) - r[0]).normalized()
		PezziVasca.tra(self, r[0] + via * 0.055, r[3], 0.022, _ferro(), "BraccioRiparo")
		PezziVasca.tra(self, (r[3] as Vector3) - via * 0.03, r[3], 0.08, _ferro(), "PiastraRiparo")


## Il faro che si accende da solo sulla prima fila quando si è alzata (dal traliccio, come gli altri): facce chiare sull'acqua.
var _fila: SpotLight3D


func _nicchie() -> void:
	# una gabbietta viola in fondo alla nicchia di A (in quella di B c'è una rossa)
	for q: Array in [[Vector3(-15.32, 2.7, 12.4), Color(0.50, 0.30, 1.0)]]:
		var o := OmniLight3D.new()
		o.position = q[0]
		o.light_color = q[1]
		o.light_energy = 1.1
		o.omni_range = 6.0
		o.shadow_enabled = false
		add_child(o)
		PezziVasca.sfera(self, 0.07, q[0], _vetro(q[1], 2.0), "LampadinaNicchia")
		PezziVasca.tra(self, q[0] + Vector3(-0.055, 0, 0), Vector3(-15.6, 2.7, q[0].z), 0.022, _ferro(), "BraccioNicchia")
	_fila = SpotLight3D.new()
	_fila.name = "FaroFila"
	_fila.position = Vector3(1.2, 8.1, 6.8)
	_fila.light_color = Color(1.0, 0.86, 0.66)
	_fila.spot_range = 14.0
	_fila.spot_angle = 26.0
	_fila.spot_attenuation = 0.6
	_fila.light_energy = 0.0
	_fila.visible = false
	_fila.shadow_enabled = false
	add_child(_fila)
	_fila.look_at(to_global(Vector3(1.2, 0.5, 13.75)), Vector3.UP)
	var m := PezziVasca.cylinder(self, 0.16, 0.34, _fila.position + _fila.basis.z * 0.20, _ferro(), "FaroFila")
	m.basis = _fila.basis * Basis(Vector3.RIGHT, PI * 0.5)
	PezziVasca.tra(self, _fila.position + _fila.basis.z * 0.20, Vector3(1.2, 8.43, 6.97), 0.022, _ferro(), "Staffa")


func _altre() -> void:
	riflesso = OmniLight3D.new()
	riflesso.name = "RiflessoPalco"
	riflesso.position = Vector3(0.9, 1.7, -18.4)
	riflesso.light_color = Color(1.0, 0.86, 0.74)
	riflesso.omni_range = 5.0
	riflesso.light_energy = 0.0
	riflesso.shadow_enabled = false
	add_child(riflesso)
	# nella vasca, davanti a ogni finestra: il verde dell'acqua che si legge dalla galleria
	for f in StrutturaShow.FINESTRE:
		var o := OmniLight3D.new()
		o.position = Vector3(6.2, -2.6, f)
		o.light_color = Color(0.22, 0.75, 0.62)
		o.omni_range = 7.0
		o.light_energy = 0.0
		o.shadow_enabled = false
		add_child(o)
		_mare.append(o)
	# le lampade stagne della galleria, basse e calde, fra una finestra e l'altra
	for z: float in [-16.6, -7.3, -2.4, 2.6, 7.6]:
		var q := Vector3(StrutturaShow.GX1 - 0.049, -1.35, z)
		PezziVasca.box(self, Vector3(0.10, 0.14, 0.26), q, _ferro(), "LampadaGalleria")
		var v := PezziVasca.box(self, Vector3(0.04, 0.08, 0.20), q - Vector3(0.06, 0, 0), _vetro(Color(1.0, 0.62, 0.3), 2.2), "VetroLampada")
		v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := OmniLight3D.new()
		l.position = q - Vector3(0.35, 0, 0)
		l.light_color = Color(1.0, 0.6, 0.3)
		l.light_energy = 0.7
		l.omni_range = 4.0
		l.shadow_enabled = false
		add_child(l)
		_sotto.append(l)
	for l in find_children("*", "Light3D", true, false):
		if l != spot:
			(l as Light3D).distance_fade_enabled = true
			(l as Light3D).distance_fade_begin = 38.0
			(l as Light3D).distance_fade_length = 8.0


## Le luci della galleria e il nido si accendono solo per chi sta sotto (e quelle della sala solo per chi sta sopra).
func _chi_sta_sotto() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_tieni_lo_specchio(to_local(cam.global_position))
	var sotto := to_local(cam.global_position).y < -0.55
	if sotto == _da_sotto:
		return
	_da_sotto = sotto
	for n in _sotto:
		n.visible = sotto
	for c in _lavati:
		c[0].visible = not sotto
	# dalla galleria non si vedono la platea, il palco e lo specchio di sopra
	if zona and zona.pronta:
		zona.pubblico.visible = not sotto
		zona.campane.visible = not sotto
		for k in zona.casse:
			zona.casse[k].visible = not sotto and (k != "A" or zona.rete.casse_vive["A"])
		var specchio: Node = zona.acque["Vasca"].get(&"_planar")
		if specchio:
			specchio.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if sotto else SubViewport.UPDATE_ALWAYS
	if zona and zona.arredo and zona.arredo.nido:
		for n in zona.arredo.nido:
			n.visible = sotto


## Lo specchio vero dell'acqua ridisegna la sala un'altra volta. Serve a chi la guarda da lontano, dalla tribuna e dal bordo; dall'isola in poi
## bastano i riflessi dello schermo, come nelle altre acque del gioco. E dentro lo specchio niente ombre rifatte e niente seconda nebbia.
var _specchio: Node
var _specchio_acceso := true


func _tieni_lo_specchio(occhi: Vector3) -> void:
	if zona == null or not zona.pronta:
		return
	var a := zona.acque["Vasca"] as WaterBody
	var serve := occhi.z > (6.0 if _specchio_acceso else 8.0)
	if serve != _specchio_acceso:
		_specchio_acceso = serve
		a.planar_reflection_on_high = serve
		if a._quality == 2:
			a._set_planar(serve)
			a.material.set_shader_parameter(&"reflection_mode", 2 if serve else 1)
	var s: Node = a.get(&"_planar")
	if s and s != _specchio:
		_specchio = s
		s.viewport.positional_shadow_atlas_size = 0
		s.camera.environment.volumetric_fog_enabled = false


# --- Comandi ----------------------------------------------------------------------------------------------------------

func riparti(t: StringName) -> void:
	var inizio := t == &"tribuna"
	corrente = 0.0 if inizio and zona.spettacolo else 1.0
	faro = 0.0 if inizio and zona.spettacolo else 1.0
	caldo = 1.0
	segue = "lei"
	_mat_sipario.set_shader_parameter("apertura", 0.0 if t in [&"tribuna", &"bordo"] else 1.0)
	sipario.visible = t in [&"tribuna", &"bordo"]
	riflesso_a = 0.0
	mare = 0.0
	_mira = punto
	_scrivi()


func apri_sipario() -> void:
	var tw := create_tween()
	tw.tween_method(func(k: float): _mat_sipario.set_shader_parameter("apertura", k), 0.0, 1.0, 3.2).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): sipario.visible = false)


func accendi_faro(secondi := 1.6) -> void:
	caldo = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "faro", 1.0, 0.25)
	tw.tween_property(self, "caldo", 1.0, secondi)


func corrente_a(v: float, secondi := 0.05) -> void:
	create_tween().tween_property(self, "corrente", v, secondi)


func riaccendi() -> void:
	segue = "lei"
	faro = 1.0
	corrente_a(1.0, 0.6)


func _process(delta: float) -> void:
	_chi_sta_sotto()
	var dove := punto
	if zona and zona.pronta:
		if segue == "lei":
			if zona.lei.modo == LeiShow.Modo.VIA or zona.rete.fase == ReteShow.Fase.ATTACCO:
				dove = to_local(zona.luce_di_lei())
			else:
				var k: float = 2.15 if zona.lei.modo == LeiShow.Modo.SU else 0.2
				dove = zona.lei._pos + Vector3.UP * k
				if zona.lei.modo == LeiShow.Modo.SU:
					dove.y = zona.lei._orlo + 0.9
				dove.y = maxf(dove.y, ReteShow.PELO + 0.1)
		elif segue == "giocatore" and GameState.player:
			dove = to_local(GameState.player.global_position) + Vector3.UP * 0.9
	_mira = _mira.lerp(dove, 1.0 - exp(-delta / RITARDO))
	_scrivi()


func _scrivi() -> void:
	var da := CABINA
	var d := da.distance_to(_mira)
	spot.look_at(to_global(_mira), Vector3.UP)
	_testa.basis = spot.basis
	# il cerchio resta largo uguale (raggio 2,3 m) vicino e lontano
	var raggio := 2.35 if segue != "giocatore" else 1.7
	spot.spot_angle = rad_to_deg(atan(raggio / maxf(d, 1.0)))
	var tinta := Color(0.55, 0.35, 1.0).lerp(Color(1.0, 0.93, 0.80), caldo)
	var on := faro
	spot.light_color = tinta
	spot.light_energy = 4.8 * on * lerpf(0.35, 1.0, caldo)
	spot.visible = on > 0.01
	cono.visible = on > 0.01
	cono.transform = Transform3D(spot.basis * Basis.from_scale(Vector3(raggio / 3.2, raggio / 3.2, d / 30.0)), da)
	_mat_cono.set_shader_parameter("colore", tinta)
	_mat_cono.set_shader_parameter("forza", 0.024 * on)      # (l'aria nel fascio scende col faro: 40%)
	_lente.emission = tinta
	_lente.emission_energy_multiplier = 14.0 * on
	for c in _colorati:
		c[0].light_energy = c[1] * corrente
		c[0].visible = corrente > 0.01
		(c[2] as ShaderMaterial).set_shader_parameter("forza", 0.026 * corrente * clampf(float(c[1]) / FONDALE, 0.0, 1.0))
	for c in _lavati:
		c[0].light_energy = 6.0 * c[1] * lerpf(0.25, 1.0, corrente)
	for o in _ribalta:
		o.light_energy = 2.6 * corrente
		o.visible = corrente > 0.01
	var fila: bool = zona != null and zona.pubblico != null and zona.pubblico.in_piedi
	_fila.visible = fila and corrente > 0.01
	_fila.light_energy = 14.0 * corrente if fila else 0.0
	riflesso.light_energy = move_toward(riflesso.light_energy, 1.5 * riflesso_a, 0.03)
	riflesso.visible = riflesso.light_energy > 0.01
	for o in _mare:
		o.light_energy = move_toward(o.light_energy, 2.6 * mare, 0.02)
		o.visible = o.light_energy > 0.01
	_mat_ribalta.emission_energy_multiplier = 2.4 * corrente
	_mat_sipario.set_shader_parameter("forza_luce", 0.05 + 0.70 * corrente)
