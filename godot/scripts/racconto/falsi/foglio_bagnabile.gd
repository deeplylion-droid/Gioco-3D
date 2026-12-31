class_name FoglioBagnabile
extends Node3D
## Un foglio dei disegni falsi: si bagna col getto, e l'acqua dice la verità. Il vero è di cera e resta com'è; il falso è fatto con la
## bava e cola; quello con [member sotto] si scolla e scopre il foglio vero. Origine al centro del foglio, sul muro, faccia verso +Z.
## Quale è falso non lo dice nessuno: né un suono, né il mirino.

## È venuta fuori la verità (il falso è colato, o quello sopra si è scollato).
signal svelato
## Litri che cadono a terra da qui, in questo colpo: lei va dove gocciola (DisegniFalsi).
signal gocciola(litri: float, punto: Vector3)

const CARTELLA := "res://assets/racconto/falsi_"
const SHADER := preload("res://scripts/racconto/falsi/foglio_bagnato.gdshader")
const A3 := Vector2(0.297, 0.42)
## Mezzo secondo di getto pieno.
const LITRI := 1.6
const PROVA := 2.4

## j1_vero, j1_falso... (assets_src/scarabocchi/racconto.py, FOGLI).
@export var disegno := &"j1_vero"
## Fatto con la bava: se lo bagni cola.
@export var falso := false
## Il foglio che c'è sotto (j3): questo si scolla. Vuoto: niente.
@export var sotto := &""
## Un foglio fra i due (j3): lo stesso falso venuto male, coi colori fuori dai bordi. Si vede per [constant PROVA] secondi, poi cade da solo.
@export var in_mezzo := &""
## Quanto è grande rispetto a un A3 (quello di J1 è più grande, in luce).
@export var grande := 1.0
@export var storto := 0.0
@export var altezza := 1.15

var fatto := false
var via := false
var _mat: ShaderMaterial
var _mezzo: ShaderMaterial
var _sopra: MeshInstance3D
var _hb: WaterHitbox
var _asciuga := 0.0
var _presi := 0.0


func _ready() -> void:
	add_to_group(&"persist")
	var m := A3 * grande
	if sotto != &"":
		_foglio(sotto, m, 0.0008, 1)
	if in_mezzo != &"":
		_mezzo = _foglio(in_mezzo, m, 0.0016, 16).material_override
		_mezzo.set_shader_parameter(&"caduta", altezza - m.y * 0.45 - 0.02)
	_sopra = _foglio(disegno, m, 0.0026 if sotto != &"" else 0.0008, 16)
	_mat = _sopra.material_override
	_nastri(m)
	_hb = WaterHitbox.new()
	_hb.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(m.x + 0.10, m.y + 0.10, 0.10)
	f.shape = b
	f.position.z = 0.04
	_hb.add_child(f)
	_hb.water_hit.connect(_bagna)
	add_child(_hb)
	rotation.z = deg_to_rad(storto)
	set_process(false)


func _foglio(quale: StringName, m: Vector2, z: float, parti: int) -> MeshInstance3D:
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z
	q.size = m
	q.subdivide_width = parti - 1
	q.subdivide_depth = parti * 3 / 2 - 1 if parti > 1 else 0
	var mi := MeshInstance3D.new()
	mi.name = "Foglio" if quale == disegno else "Sotto"
	mi.mesh = q
	mi.position.z = z
	var s := ShaderMaterial.new()
	s.shader = SHADER
	s.set_shader_parameter(&"carta", load(CARTELLA + "carta.png"))
	s.set_shader_parameter(&"inchiostro", load(CARTELLA + String(quale) + ".png"))
	s.set_shader_parameter(&"misura", m)
	s.set_shader_parameter(&"caduta", altezza - m.y * 0.45)
	mi.material_override = s
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.5 if sotto != &"" else 0.0
	add_child(mi)
	return mi


func _nastri(m: Vector2) -> void:
	var mn := StandardMaterial3D.new()
	mn.albedo_color = DisegnoBambino.COLORE_NASTRO
	mn.roughness = 0.85
	var i := 0
	for sx: float in [-1.0, 1.0]:
		for sy: float in [1.0, -1.0]:
			var n := MeshInstance3D.new()
			n.name = "Nastro%d" % i
			var b := BoxMesh.new()
			b.size = DisegnoBambino.NASTRO
			n.mesh = b
			n.material_override = mn
			n.position = Vector3(sx * (m.x * 0.5 - 0.004), sy * (m.y * 0.5 - 0.004), 0.0034 if sotto != &"" else 0.0014)
			n.rotation.z = deg_to_rad(38.0 + 9.0 * i) * sx * sy
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
			i += 1


func _bagna(litri: float, punto: Vector3, _verso: Vector3) -> void:
	if via:
		return
	gocciola.emit(litri, punto)
	_asciuga = 1.0
	_mat.set_shader_parameter(&"bagnato", 1.0)
	set_process(true)
	_presi += litri
	if _presi >= LITRI and not fatto and (falso or sotto != &""):
		_svela(false)


func _svela(subito: bool) -> void:
	fatto = true
	var cosa := &"stacco" if sotto != &"" else &"cola"
	if subito:
		_mat.set_shader_parameter(cosa, 1.0)
		if _mezzo:
			_mezzo.set_shader_parameter(&"stacco", 1.0)
		if sotto != &"":
			_nastri_via()
	else:
		var t := create_tween()
		t.tween_method(func(v: float): _mat.set_shader_parameter(cosa, v), 0.0, 1.0, 1.5 if sotto != &"" else 3.2).set_trans(Tween.TRANS_SINE if sotto != &"" else Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if sotto != &"" else Tween.EASE_OUT)
		if sotto != &"":
			_nastri_via()
		if _mezzo:
			_mezzo.set_shader_parameter(&"bagnato", 1.0)
			t.tween_interval(PROVA)
			t.tween_method(func(v: float): _mezzo.set_shader_parameter(&"stacco", v), 0.0, 1.0, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		svelato.emit()


## Si scolla da destra: quei due nastri vengono via col foglio, gli altri due restano sul muro.
func _nastri_via() -> void:
	for n: String in ["Nastro2", "Nastro3"]:
		(get_node(n) as Node3D).visible = false


## Il foglio non c'è più, e nemmeno i nastri: chi torna crede di essere in un posto nuovo (solo mentre nessuno guarda, lo decide DisegniFalsi).
func togli() -> void:
	via = true
	_sopra.visible = false
	for i in 4:
		(get_node("Nastro%d" % i) as Node3D).visible = false
	_hb.collision_layer = 0


## Lo stesso foglio, ma qualcuno ci ha aggiunto lei: [param quanto] 1 lontana, 2 alle spalle, 3 sopra di te.
func aggiungi_lei(quanto: int) -> void:
	_lei = clampi(quanto, 0, 3)
	if _lei > 0:
		_mat.set_shader_parameter(&"aggiunta", load(CARTELLA + "lei_%d.png" % _lei))
	_mat.set_shader_parameter(&"apparsa", 1.0 if _lei > 0 else 0.0)

var _lei := 0


func _process(delta: float) -> void:
	_asciuga = maxf(0.0, _asciuga - delta / 25.0)
	_mat.set_shader_parameter(&"bagnato", smoothstep(0.0, 0.6, _asciuga))
	if _asciuga <= 0.0:
		set_process(false)


func save_state() -> Dictionary:
	return {"fatto": fatto, "via": via, "lei": _lei}


func load_state(d: Dictionary) -> void:
	if d.get("fatto", false) and not fatto:
		_svela(true)
	aggiungi_lei(int(d.get("lei", 0)))
	if d.get("via", false):
		togli()
