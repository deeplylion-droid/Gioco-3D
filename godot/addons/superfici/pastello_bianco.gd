class_name PastelloBianco
extends Node3D
## Un disegno a pastello bianco su un muro: non si vede finche' il getto non bagna quel muro; poi asciuga e sparisce.
## Si mette col nodo appoggiato al muro, -Z che guarda DENTRO il muro (Z verso la stanza), al centro del disegno:
##   PastelloBianco.metti(genitore, "mano_per_mano", posizione, normale)
## I bambini si parlano cosi' da trent'anni. Se lo bagni con l'acqua di lei si vede meglio e brilla, ma legge anche lei: quando torni ci
## sono i suoi fili, e il disegno e' cancellato. Non e' mai una chiave e non lo spiega nessuno. Nessun suono.

## La prima volta che un disegno si legge per intero. Per il regista e l'album.
signal scoperto(quale: StringName)
## Lei ha letto questo disegno (bagnato con la sua acqua).
signal letto_da_lei(quale: StringName)

const CARTELLA := "res://addons/superfici/pastello/"
const SHADER := preload("res://addons/superfici/cera.gdshader")
const PX := Vector2i(88, 68)       # 2,5 cm a punto
## Spento: nessun disegno in tutto il gioco.
static var ACCESO := true

@export var disegno := &"mano_per_mano"
@export var quadro := Vector2(2.2, 1.7)
@export var lato := 1.0
@export var asciuga := 40.0

## 0 intero, 2 letto anche da lei (appena non guardi lo cancella), 3 cancellato
var stato := 0
## Il giocatore l'ha letto almeno una volta.
var visto := false
var _hb: WaterHitbox
var _mat: ShaderMaterial
var _img: Image
var _tex: ImageTexture
var _ora := 0.0
var _ultimo := -1.0
var _sporca := false
var _attesa := 0.0
var _cera_px := PackedByteArray()  # i punti della maschera sotto il disegno
var _bagnati := 0
var _mi: MeshInstance3D


static func metti(genitore: Node3D, quale: StringName, pos: Vector3, normale: Vector3, lato_m := 1.0) -> PastelloBianco:
	var p := PastelloBianco.new()
	p.disegno = quale
	p.lato = lato_m
	p.name = "Pastello_" + quale
	p.transform = Transform3D(Basis.looking_at(-normale, Vector3.UP), pos)
	genitore.add_child(p)
	return p


func _ready() -> void:
	if not ACCESO:
		return
	add_to_group(&"persist")
	add_to_group(&"pastello_bianco")
	Superfici.precarica()
	_img = Image.create_empty(PX.x, PX.y, false, Image.FORMAT_RF)
	_tex = ImageTexture.create_from_image(_img)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"disegno", texture(disegno))
	_mat.set_shader_parameter(&"ora_bagnato", _tex)
	for k in [&"rumore", &"colature", &"fili"]:
		_mat.set_shader_parameter(k, Superfici.maschera(k))
	_mat.set_shader_parameter(&"quadro", quadro)
	_mat.set_shader_parameter(&"lato_disegno", lato)
	_mat.set_shader_parameter(&"dura", asciuga)
	var q := QuadMesh.new()
	q.size = quadro
	_mi = MeshInstance3D.new()
	_mi.mesh = q
	_mi.material_override = _mat
	_mi.position.z = 0.006
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_mi.set_meta(&"posa_voluta", "disegno a cera sul muro")
	add_child(_mi)
	_hb = WaterHitbox.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(quadro.x, quadro.y, 0.03)
	cs.shape = b
	_hb.add_child(cs)
	add_child(_hb)
	_hb.water_hit.connect(_colpo)
	_prepara_cera()
	_applica_stato()
	set_process(false)


## Il finale: una parete intera (`largo` x `alto` m, `pos` al centro) con trent'anni di disegni dal pavimento a 1,28 m. Non si bagna col
## getto: `allaga(muri, secondi)` fa scendere il mare su tutte insieme.
static func muro(genitore: Node3D, pos: Vector3, normale: Vector3, largo: float, alto: float) -> MeshInstance3D:
	Superfici.precarica()
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"disegno", texture(&"foglio_finale"))
	for k in [&"rumore", &"colature", &"fili"]:
		mat.set_shader_parameter(k, Superfici.maschera(k))
	mat.set_shader_parameter(&"quadro", Vector2(largo, alto))
	mat.set_shader_parameter(&"ripeti", Vector2(5.12, 1.28))
	var q := QuadMesh.new()
	q.size = Vector2(largo, alto)
	var mi := MeshInstance3D.new()
	mi.name = "MuroPastello"
	mi.mesh = q
	mi.material_override = mat
	mi.transform = Transform3D(Basis.looking_at(-normale, Vector3.UP), pos + normale * 0.006)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	genitore.add_child(mi)
	return mi


## Il mare trova le fessure e scende su tutte le pareti insieme: i disegni compaiono dall'alto in giu'.
static func allaga(muri: Array, secondi := 9.0) -> Tween:
	var t: Tween = (muri[0] as Node).create_tween().set_parallel()
	for m in muri:
		t.tween_property((m as MeshInstance3D).material_override, "shader_parameter/allagato", 1.0, secondi).from(0.0)
	return t


static func texture(quale: StringName) -> Texture2D:
	var im: Image = (load("%s%s.png" % [CARTELLA, quale]) as Image).duplicate()
	im.convert(Image.FORMAT_L8)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


## I punti della maschera dove c'e' cera: per sapere quando il disegno si e' letto davvero.
func _prepara_cera() -> void:
	var im: Image = (load("%s%s.png" % [CARTELLA, disegno]) as Image).duplicate()
	im.convert(Image.FORMAT_L8)
	im.resize(32, 32, Image.INTERPOLATE_BILINEAR)
	_cera_px.resize(PX.x * PX.y)
	for y in PX.y:
		for x in PX.x:
			var u := ((Vector2(x + 0.5, y + 0.5) / Vector2(PX) - Vector2(0.5, 0.5)) * quadro / lato + Vector2(0.5, 0.5)) * 32.0
			if u.x >= 0 and u.y >= 0 and u.x < 32 and u.y < 32 and im.get_pixel(int(u.x), int(u.y)).r > 0.12:
				_cera_px[y * PX.x + x] = 1


func _colpo(_litri: float, punto: Vector3, _dir: Vector3) -> void:
	var viva: bool = WaterMix.frazione(_hb.miscuglio, WaterMix.VIVA) > 0.3
	bagna(punto, viva)


## Bagna attorno a un punto del mondo (raggio 24 cm, piu' le colate). `viva`: e' l'acqua di lei.
func bagna(punto: Vector3, viva := false, raggio := 0.24) -> void:
	if _img == null:
		return
	if not is_processing():       # tutto asciutto: l'orologio riparte, la maschera e' vecchia
		_ora = asciuga + 1.0
		_img.fill(Color(0, 0, 0))
		_bagnati = 0
		for i in _cera_px.size():
			if _cera_px[i] == 2:
				_cera_px[i] = 1
		set_process(true)
	_ultimo = _ora
	if viva and stato < 2:
		stato = 2
		letto_da_lei.emit(disegno)
	if viva:
		_mat.set_shader_parameter(&"sua", 1.0)
	var l := to_local(punto)
	var passo := quadro.x / PX.x
	var c := Vector2(l.x / quadro.x + 0.5, 0.5 - l.y / quadro.y) * Vector2(PX)
	var r := raggio / passo
	var giu := r * 2.6             # le colate scendono piu' del getto
	for y in range(maxi(int(c.y - r), 0), mini(int(c.y + giu) + 1, PX.y)):
		for x in range(maxi(int(c.x - r), 0), mini(int(c.x + r) + 1, PX.x)):
			var d := Vector2(x + 0.5, y + 0.5) - c
			d.y = d.y / 2.6 * (1.0 + 0.8 * absf(sin(x * 2.4))) if d.y > 0.0 else d.y
			var k := 1.0 - smoothstep(0.45, 1.0, d.length() / r)
			if k <= 0.0:
				continue
			var t := _ora - asciuga * (1.0 - k) * 0.9     # il bordo e' come se si fosse bagnato prima: asciuga prima
			if t > _img.get_pixel(x, y).r:
				_img.set_pixel(x, y, Color(t, 0, 0))
				var i := y * PX.x + x
				if k > 0.5 and _cera_px[i] == 1:
					_cera_px[i] = 2
					_bagnati += 1
	_sporca = true
	if not visto and stato < 3 and _parte() > 0.45:
		visto = true
		scoperto.emit(disegno)


## Quanta parte del disegno e' stata bagnata da quando il muro era asciutto (0-1).
func _parte() -> float:
	var tutti := _cera_px.size() - _cera_px.count(0)
	return float(_bagnati) / maxf(tutti, 1.0)


func _process(delta: float) -> void:
	_ora += delta
	_attesa -= delta
	_mat.set_shader_parameter(&"ora", _ora)
	if _sporca and _attesa <= 0.0:
		_tex.update(_img)
		_sporca = false
		_attesa = 0.066
	if _ora - _ultimo > asciuga * 1.1:
		_mat.set_shader_parameter(&"sua", 0.0)
		_mat.set_shader_parameter(&"ora", 1e6)
		set_process(false)
		if stato == 2:
			_passa_lei()


## Muro asciutto e letto con la sua acqua: aspetta che nessuno guardi, poi passa e cancella.
func _passa_lei() -> void:
	while stato == 2 and is_inside_tree():
		await get_tree().create_timer(1.0).timeout
		if not is_inside_tree():
			return
		var cam := get_viewport().get_camera_3d()
		if stato == 2 and not is_processing() and (cam == null or not cam.is_position_in_frustum(global_position)):
			stato = 3
			_applica_stato()


func _applica_stato() -> void:
	_mat.set_shader_parameter(&"cancellato", 1.0 if stato == 3 else 0.0)


func save_state() -> Dictionary:
	return {"stato": stato, "visto": visto}


func load_state(d: Dictionary) -> void:
	stato = int(d.get("stato", 0))
	visto = bool(d.get("visto", false))
	if stato == 2:
		stato = 3                 # sei tornato: lei ci e' gia' passata
	if _mat:
		_applica_stato()
