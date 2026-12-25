@tool
class_name LanceRig
extends Node3D
## Lancia dello zaino-pompa in prima persona, con le mani.
## Allinea il modello 3D (GLB) in modo che il tubo punti dritto in avanti (-Z) con la punta
## nell'origine, dove sta il nodo "Muzzle" da cui esce l'acqua. Le mani (guanti) si mettono
## sull'impugnatura e sul tubo. Per cambiare aspetto basta un'altra scena con un altro modello.

## Il modello della lancia.
@export var model_scene: PackedScene:
	set(value):
		model_scene = value
		_rebuild()
## Punta della lancia (uscita dell'acqua) nelle coordinate del modello.
@export var tip_point := Vector3.ZERO:
	set(value):
		tip_point = value
		_rebuild()
## Dove sta la punta rispetto alla camera in prima persona (x a destra, y in alto, -z avanti).
@export var view_offset := Vector3(0.16, -0.22, -0.9)
## Un punto più indietro sullo stesso tubo, sempre nelle coordinate del modello.
@export var tube_point := Vector3(0, 0, 0.3):
	set(value):
		tube_point = value
		_rebuild()

@export_group("Mano destra")
@export var right_hand_scene: PackedScene:
	set(value):
		right_hand_scene = value
		_rebuild()
## Posizione (rispetto alla punta, con +Z verso chi guarda) e rotazione in gradi.
@export var right_hand_position := Vector3(0, -0.1, 0.45):
	set(value):
		right_hand_position = value
		_rebuild()
@export var right_hand_rotation := Vector3.ZERO:
	set(value):
		right_hand_rotation = value
		_rebuild()
## Specchia la mano (per usare la stessa mano a sinistra e a destra).
@export var right_hand_mirror := false:
	set(value):
		right_hand_mirror = value
		_rebuild()

@export_group("Mano sinistra")
@export var left_hand_scene: PackedScene:
	set(value):
		left_hand_scene = value
		_rebuild()
@export var left_hand_position := Vector3(0, 0, 0.2):
	set(value):
		left_hand_position = value
		_rebuild()
@export var left_hand_rotation := Vector3.ZERO:
	set(value):
		left_hand_rotation = value
		_rebuild()
@export var left_hand_mirror := false:
	set(value):
		left_hand_mirror = value
		_rebuild()

## Le mani col materiale del modello della lancia (la sua prima superficie: colore, normali, ruvidezza e metallo da
## texture), con texture uniformi che rifanno il colore e la ruvidezza dei loro materiali. Lo shader e quindi le
## pipeline sono quelli della canna, che è sempre in vista e si compilano con ogni luce del gioco: il guanto sta sotto il
## bordo dello schermo ed entra in vista solo guardando in basso, e col materiale suo compilava lì, a gioco fermo
## (test_riscaldamento_pipeline, casi 2 e 4, 7-8 novembre). La mano vecchia a sinistra, sempre in vista, lo faceva per
## caso per tutte e due.
@export var mani_col_materiale_del_modello := false:
	set(value):
		mani_col_materiale_del_modello = value
		_rebuild()

var _vis: Node3D
var _modello: Node3D
var _mani: Array[Node3D] = []


func _ready() -> void:
	_rebuild()


## Trasformazione che porta il modello nel sistema della lancia (punta nell'origine, avanti = -Z).
func get_alignment() -> Transform3D:
	var d := tip_point - tube_point
	if d.length_squared() < 0.000001:
		return Transform3D(Basis.IDENTITY, -tip_point)
	var r := Basis.looking_at(d.normalized(), Vector3.UP).inverse()
	return Transform3D(r, -(r * tip_point))


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(_vis):
		_vis.free()
	_mani.clear()
	_vis = Node3D.new()
	_vis.name = "Modelli"
	add_child(_vis, false, Node.INTERNAL_MODE_FRONT)
	if model_scene:
		var m := model_scene.instantiate() as Node3D
		m.transform = get_alignment()
		_vis.add_child(m)
		_modello = m
	_add_hand(right_hand_scene, right_hand_position, right_hand_rotation, right_hand_mirror)
	_add_hand(left_hand_scene, left_hand_position, left_hand_rotation, left_hand_mirror)
	_set_layers(_vis)
	_avvicina(_vis)


## Le mani fuse sulla lancia (0.6.1): il corpo nuovo (Corpo) le nasconde e ci mette le sue.
func mostra_mani(si: bool) -> void:
	for m in _mani:
		if is_instance_valid(m):
			m.visible = si


func _add_hand(scene: PackedScene, pos: Vector3, rot_deg: Vector3, mirror: bool) -> void:
	if scene == null:
		return
	var h := scene.instantiate() as Node3D
	var b := Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z)))
	if mirror:
		b = Basis.from_scale(Vector3(-1, 1, 1)) * b
	h.transform = Transform3D(b, pos)
	_vis.add_child(h)
	_mani.append(h)
	if mani_col_materiale_del_modello:
		_materiale_del_modello(h)
	if scene == right_hand_scene and not Engine.is_editor_hint():
		Cerotti.su(h)          # quelli che ti ha messo lei, uno per presa


func _materiale_del_modello(mano: Node3D) -> void:
	var base: StandardMaterial3D = null
	if is_instance_valid(_modello):
		for n in _modello.find_children("*", "MeshInstance3D", true, false):
			var mm := (n as MeshInstance3D).mesh
			if mm and mm.get_surface_count() > 0 and mm.surface_get_material(0) is StandardMaterial3D:
				base = mm.surface_get_material(0) as StandardMaterial3D
				break
	if base == null:
		return
	for n in mano.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for k in mi.mesh.get_surface_count():
			var suo := mi.mesh.surface_get_material(k) as BaseMaterial3D
			var nuovo := base.duplicate() as StandardMaterial3D
			var colore := suo.albedo_color if suo else Color.WHITE
			nuovo.albedo_color = Color.WHITE
			nuovo.albedo_texture = _tinta(colore)
			# canali come nel modello: ruvidezza nel verde, metallo nel blu (fattori a 1: valgono le texture)
			nuovo.roughness = 1.0
			nuovo.metallic = 1.0
			var tex_rm := _tinta(Color(0.0, suo.roughness if suo else 0.6, suo.metallic if suo else 0.0))
			nuovo.roughness_texture = tex_rm
			nuovo.metallic_texture = tex_rm
			nuovo.normal_texture = _tinta(Color(0.5, 0.5, 1.0))
			mi.set_surface_override_material(k, nuovo)


static func _tinta(c: Color) -> ImageTexture:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(c)
	return ImageTexture.create_from_image(img)


## Quanto la lancia e le braccia sono schiacciate verso l'occhio nella profondità: non bucano i muri. Dev'essere lo stesso
## valore per lancia, tubicino e mani (clip_vicino degli shader in shaders/corpo), se no si coprono nell'ordine sbagliato.
const CLIP_VICINO := 0.35


## I materiali della lancia con la profondità schiacciata: una copia sola per materiale, usata anche dal riscaldamento.
## Id dell'originale -> [WeakRef dell'originale, copia]: chi è fatto al momento (un materiale nuovo a ogni ripartenza)
## muore con la sua scena, e la sua copia se ne va alla prima copia nuova. (Tenere gli originali lasciava 16 oggetti in
## memoria a ogni morte.)
static var _vicini := {}


static func materiale_vicino(m: Material) -> Material:
	var b := m as BaseMaterial3D
	if b == null or b.use_z_clip_scale:
		return m
	var id := b.get_instance_id()
	if not _vicini.has(id):
		for vecchio: int in _vicini.keys():
			if (_vicini[vecchio][0] as WeakRef).get_ref() == null:
				_vicini.erase(vecchio)
		var d := b.duplicate() as BaseMaterial3D
		d.use_z_clip_scale = true
		d.z_clip_scale = CLIP_VICINO
		_vicini[id] = [weakref(b), d]
	return _vicini[id][1]


func _avvicina(n: Node) -> void:
	for q in n.find_children("*", "MeshInstance3D", true, false):
		var mi := q as MeshInstance3D
		if mi.mesh == null:
			continue
		for k in mi.mesh.get_surface_count():
			var m := mi.get_active_material(k)
			if m:
				mi.set_surface_override_material(k, materiale_vicino(m))


## Il viewmodel sta sul livello di rendering 2 ("viewmodel") e non fa ombre strane.
func _set_layers(n: Node) -> void:
	var gi := n as GeometryInstance3D
	if gi:
		Strati.metti(gi, 2)
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_set_layers(c)
