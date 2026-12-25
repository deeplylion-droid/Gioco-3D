class_name FotoNera
extends Node
## La foto nera: la prima cosa che si vede nel gioco. Sta in tasca, in cima al mazzo, e si sviluppa solo con la luce di lei.
## Un numero solo, da 0 a 1, che sale e non scende mai, salvato coi checkpoint. Tre strati: la barca sotto la luna, la gente ai
## lati e le corde, il bambino. Nel finale, per dieci secondi, è una finestra.
##
##   FotoNera.monta(livello)          nel livello: ascolta LuceDiLei e salva (gruppo "persist")
##   FotoNera.oggetto() -> Node3D     la Polaroid da mettere in mano, 8,8 x 10,7 cm, l'immagine verso +Z
##   FotoNera.materiale()             lo stesso materiale per l'album
##   FotoNera.sviluppo() · FotoNera.tetto(0.62) · FotoNera.finestra(0-1, base)

const CARTELLA := "res://assets/racconto/foto/"
const SHADER := preload("res://scripts/racconto/foto_nera.gdshader")
## Fin dove può arrivare in ogni tappa: chi le sta vicino vede prima, ma non oltre.
const TETTI := {&"interni": 0.06, &"sala": 0.14, &"rapide": 0.30, &"fiume": 0.40, &"infermeria": 0.50, &"show": 0.62, &"torre": 0.74, &"tunnel": 0.86, &"finale": 1.0}
## Sopra questa vicinanza la carta prende luce; in quanti secondi, a lei addosso, fa tutta la strada.
## Il grado di colore della zona (LutViva.nome) dice in che tappa siamo, senza chiedere niente alle zone.
const ZONE := {&"interni": &"interni", &"sala_accesa": &"sala", &"tecnici": &"sala", &"fiume": &"fiume", &"infermeria": &"infermeria", &"pozze": &"infermeria",
	&"sala_buio": &"show", &"torre": &"torre", &"tunnel": &"tunnel"}
const SOGLIA := 0.5
const SECONDI_PIENA := 70.0

## Quello che resta quando la partita è finita: quante volte si è arrivati in fondo. Una riga sola, a parte dal salvataggio.
const RICORDO := "user://foto_nera.cfg"

static var accesa := true
## Chi ricomincia dopo averlo finito ha in tasca un'altra foto. Uguale fino all'ultimo.
static var seconda_accesa := true
static var ricordo := RICORDO
static var _seconda := false
static var _valore := 0.0
static var _tetto := 0.14
static var _materiale: ShaderMaterial


static func sviluppo() -> float:
	return _valore


## Cambia tappa. Chi si è sempre nascosto non resta indietro: entrando nella tappa dopo la foto ha almeno il tetto di due tappe prima.
static func tappa(quale: StringName) -> void:
	var i := TETTI.keys().find(quale)
	if i < 0:
		return
	_tetto = maxf(_tetto, TETTI[quale])
	if quale == &"finale":
		_metti(1.0)
	elif i >= 2:
		_metti(maxf(_valore, TETTI.values()[i - 2]))


static func esponi(vicinanza: float, delta: float) -> void:
	if vicinanza > SOGLIA and _valore < _tetto:
		_metti(minf(_tetto, _valore + (vicinanza - SOGLIA) / (1.0 - SOGLIA) * delta / SECONDI_PIENA))


static func _metti(v: float) -> void:
	_valore = clampf(v, 0.0, 1.0)
	if _materiale:
		_materiale.set_shader_parameter(&"sviluppo", _valore)


static func ricomincia() -> void:
	_quale(seconda_accesa and finiti() > 0)
	_valore = 0.0
	_tetto = 0.14
	if _materiale:
		_materiale.set_shader_parameter(&"sviluppo", 0.0)


## Quante volte si è visto il finale.
static func finiti() -> int:
	var c := ConfigFile.new()
	return int(c.get_value("foto", "finiti", 0)) if c.load(ricordo) == OK else 0


## Il finale è arrivato in fondo (lo chiama FinaleCulla).
static func finita() -> void:
	var c := ConfigFile.new()
	c.set_value("foto", "finiti", finiti() + 1)
	c.save(ricordo)


## È la foto della seconda partita?
static func seconda() -> bool:
	return _seconda


static func _quale(altra: bool) -> void:
	_seconda = altra
	if _materiale:
		_materiale.set_shader_parameter(&"allora", load(CARTELLA + _finale()))


static func _finale() -> String:
	return "seconda.jpg" if _seconda else "allora.jpg"


static func materiale() -> ShaderMaterial:
	if _materiale == null:
		_materiale = ShaderMaterial.new()
		_materiale.shader = SHADER
		for c: Array in [[&"allora", _finale()], [&"senza", "senza.jpg"], [&"soglie", "soglie.png"]]:
			if ResourceLoader.exists(CARTELLA + c[1]):
				_materiale.set_shader_parameter(c[0], load(CARTELLA + c[1]))
		_materiale.set_shader_parameter(&"sviluppo", _valore)
	return _materiale


## Apre la finestra: [param quanto] 0-1; [param base] è com'era messa la macchina di allora (asse X destra, Y su, -Z dove guardava).
static func finestra(quanto: float, base := Basis.IDENTITY, cam: Camera3D = null) -> void:
	var m := materiale()
	m.set_shader_parameter(&"finestra", quanto)
	m.set_shader_parameter(&"base_x", base.x)
	m.set_shader_parameter(&"base_y", base.y)
	m.set_shader_parameter(&"base_z", -base.z)
	if cam:
		m.set_shader_parameter(&"tan_mezzo_fov", tan(deg_to_rad(cam.fov * 0.5)))


static func oggetto() -> Node3D:
	var n := Node3D.new()
	n.name = "FotoNera"
	var carta := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.088, 0.107, 0.0009)
	carta.mesh = b
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.66, 0.63, 0.55)
	mc.roughness = 0.55
	carta.material_override = mc
	n.add_child(carta)
	var foto := MeshInstance3D.new()
	foto.name = "Immagine"
	var q := QuadMesh.new()
	q.size = Vector2(0.0788, 0.0788)
	foto.mesh = q
	foto.position = Vector3(0, 0.0088, 0.0006)
	foto.material_override = materiale()
	foto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(foto)
	# dietro, a pastello, una balena
	var d := Contrassegni.segno(&"balena", 0.05)
	d.rotation.y = PI
	d.position = Vector3(0, 0, -0.0007)
	n.add_child(d)
	return n


static func monta(livello: Node) -> FotoNera:
	var f := FotoNera.new()
	f.name = "FotoNera"
	livello.add_child(f)
	return f


func _ready() -> void:
	add_to_group(&"persist")
	if GameState.snapshot.is_empty():
		ricomincia()     # una partita nuova: la foto è nera
	set_process(accesa)


var _guarda := 0.0


func _process(delta: float) -> void:
	_guarda -= delta
	if _guarda <= 0.0:
		_guarda = 1.0
		var z: StringName = ZONE.get(LutViva.attiva.nome if LutViva.attiva else &"", &"")
		if z != &"" and TETTI[z] > _tetto:
			tappa(z)
	esponi(LuceDiLei.vicinanza, delta)


func save_state() -> Dictionary:
	return {"sviluppo": _valore, "tetto": _tetto, "seconda": _seconda}


func load_state(dati: Dictionary) -> void:
	_quale(bool(dati.get("seconda", false)))
	_tetto = maxf(0.14, float(dati.get("tetto", 0.14)))
	_metti(float(dati.get("sviluppo", 0.0)))


## La foto nera per le schermate: un riquadro di carta alto [param alto] pixel (proporzioni di Polaroid), con l'immagine al punto di sviluppo
## di adesso. Dietro ([param retro]) c'è una balena a pastello. Si aggiorna quando lo si crea.
static func riquadro(alto: float, retro := false) -> Control:
	var c := Panel.new()
	c.name = "FotoNera"
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.80, 0.77, 0.69)
	st.set_corner_radius_all(int(alto * 0.022))
	c.add_theme_stylebox_override(&"panel", st)
	c.custom_minimum_size = Vector2(alto * 1024.0 / 1245.0, alto)
	c.size = c.custom_minimum_size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := TextureRect.new()
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if retro:
		var t := AtlasTexture.new()
		t.atlas = Contrassegni.atlante()
		var u := Contrassegni.uv(&"balena")
		t.region = Rect2(u.position * t.atlas.get_size(), u.size * t.atlas.get_size())
		f.texture = t
		f.position = Vector2(c.size.x * 0.28, alto * 0.32)
		f.size = Vector2(c.size.x * 0.44, c.size.x * 0.44)
		f.rotation = 0.06
	else:
		f.texture = load(CARTELLA + "senza.jpg")
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/racconto/foto_nera_2d.gdshader")
		for k: Array in [[&"allora", _finale()], [&"senza", "senza.jpg"], [&"soglie", "soglie.png"]]:
			m.set_shader_parameter(k[0], load(CARTELLA + k[1]))
		m.set_shader_parameter(&"sviluppo", _valore)
		f.material = m
		f.position = Vector2(c.size.x * 0.051, alto * 0.061)
		f.size = Vector2(c.size.x * 0.896, alto * 0.738)
	c.add_child(f)
	return c


## La foto [param n] (da [method oggetto]) è in mano: carta e immagine con la stessa profondità schiacciata delle mani, così le dita dietro
## restano dietro. [param si] falso quando torna un oggetto del mondo.
static func in_mano(n: Node3D, si := true) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var s := m.material_override as ShaderMaterial
		if s:
			s.set_shader_parameter(&"clip_vicino", LanceRig.CLIP_VICINO if si else 1.0)
		elif si:
			m.material_override = LanceRig.materiale_vicino(m.material_override)
