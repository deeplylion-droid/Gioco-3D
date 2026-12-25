class_name Cerotti
extends Node3D
## I cerotti che lei ti mette, uno per ogni volta che ti ha preso (GameState.morti_totali, al più 8 sul guanto). Si
## appoggiano a una mano: assets/regia/cerotti_guanto.glb ha una striscia per cerotto, nelle coordinate del guanto destro.
##   Cerotti.su_corpo(corpo)     sulla mano destra vera (Corpo della squadra mani): lo fa il Regista da solo. Se cambia
##                               mano_destra.glb si rilancia assets_src/regia/cerotti.py mano
##   Cerotti.su(guanto)          sul guanto della 0.6.1 (Corpo.attivo = false)
##   Cerotti.disegno(k)                        il cerotto k (0-7) da solo, per il riepilogo, la scatola, il disegno finale
## Sull'ottavo c'è il suo occhio: a volte, quando non lo guardi, è chiuso.

const STRISCE := "res://assets/regia/cerotti_guanto.glb"
const STRISCE_MANO := "res://assets/regia/cerotti_mano.glb"
const OSSA_MANO := "res://assets/regia/cerotti_mano.json"
const ATLANTE := "res://assets/regia/cerotti.png"
const QUANTI := 8
const PEZZO := Vector2(512, 204)
const GRUPPO := &"cerotti"

## Vero: non si vede nessun cerotto (il gioco della 0.6.1).
static var spenti := false
static var _materiale: StandardMaterial3D

var _strisce: Array[Node3D] = []
var _chiuso: Node3D
var occhio_chiuso := false


static func quanti() -> int:
	return 0 if spenti else GameState.morti_totali + Regista.cerotti_regalati


## Uno in più senza che ti abbia preso (ColpoSonno): si salva col Regista.
static func regala() -> void:
	Regista.cerotti_regalati += 1
	aggiorna_tutti()


static func su(mano: Node3D, strisce := STRISCE) -> Cerotti:
	var c := Cerotti.new()
	c.name = "Cerotti"
	var m := (load(strisce) as PackedScene).instantiate() as Node3D
	c.add_child(m)
	for i in QUANTI:
		c._strisce.append(m.find_child("cerotto_%d" % (i + 1), true, false) as Node3D)
	c._chiuso = m.find_child("cerotto_8_chiuso", true, false) as Node3D
	var manica := m.find_child("manica", true, false) as Node3D
	if manica:
		manica.visible = false
	for n in m.find_children("cerotto_*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = materiale()
	mano.add_child(c)
	c.add_to_group(GRUPPO)
	c.aggiorna()
	return c


## Le strisce seguono le ossa della mano vera: una pelle nuova, tutta attaccata all'osso scritto in [constant OSSA_MANO].
static func su_corpo(corpo: Corpo) -> Cerotti:
	if corpo.braccia.size() < 2 or corpo.braccia[Corpo.DESTRA].has_node(^"Cerotti"):
		return null
	var braccio := corpo.braccia[Corpo.DESTRA]
	var guanto: MeshInstance3D = null
	for n in braccio.find_children("Guanto*", "MeshInstance3D", true, false):
		guanto = n as MeshInstance3D
	if guanto == null or guanto.skin == null:
		return null
	var posti := {}          # osso -> indice nella pelle del guanto
	for i in guanto.skin.get_bind_count():
		var nome := String(guanto.skin.get_bind_name(i))
		if nome == "":
			nome = braccio.skel.get_bone_name(guanto.skin.get_bind_bone(i))
		posti[nome] = i
	var ossa: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OSSA_MANO))
	var c := Cerotti.new()
	c.name = "Cerotti"
	braccio.add_child(c)
	c._strisce.resize(QUANTI)
	var m := (load(STRISCE_MANO) as PackedScene).instantiate()
	for n in m.find_children("cerotto_*", "MeshInstance3D", true, false):
		var nome := String(n.name)
		var a := (n as MeshInstance3D).mesh.surface_get_arrays(0)
		var quante := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var bones := PackedInt32Array()
		var pesi := PackedFloat32Array()
		bones.resize(quante * 4)
		pesi.resize(quante * 4)
		for i in quante:
			bones[i * 4] = int(posti.get(ossa[nome], 0))
			pesi[i * 4] = 1.0
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = pesi
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mi := MeshInstance3D.new()
		mi.name = nome
		mi.mesh = am
		mi.material_override = LanceRig.materiale_vicino(materiale())
		mi.skin = guanto.skin
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = guanto.custom_aabb
		braccio.skel.add_child(mi)
		mi.skeleton = ^".."
		Strati.metti(mi, 2)
		if nome.ends_with("chiuso"):
			c._chiuso = mi
		else:
			c._strisce[int(nome.get_slice("_", 1)) - 1] = mi
	m.free()
	c.add_to_group(GRUPPO)
	c.aggiorna()
	return c


static func materiale() -> StandardMaterial3D:
	if _materiale == null:
		_materiale = StandardMaterial3D.new()
		_materiale.albedo_texture = load(ATLANTE)
		_materiale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_materiale.alpha_scissor_threshold = 0.5
		_materiale.roughness = 0.62
		_materiale.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _materiale


static func disegno(k: int) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = load(ATLANTE)
	k = posmod(k, QUANTI)
	t.region = Rect2(Vector2(k % 2, k / 2) * PEZZO, PEZZO)
	return t


## Quanti se ne vedono adesso ([param quanti_ora]; di serie quelli della partita).
func aggiorna(quanti_ora := -1) -> void:
	var n := quanti() if quanti_ora < 0 else quanti_ora
	for i in _strisce.size():
		if _strisce[i]:
			_strisce[i].visible = i < n and not (i == 7 and occhio_chiuso)
	if _chiuso:
		_chiuso.visible = n >= 8 and occhio_chiuso


static func aggiorna_tutti() -> void:
	for c in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(GRUPPO):
		(c as Cerotti).aggiorna()
	(Engine.get_main_loop() as SceneTree).call_group(FoglioCerotti.GRUPPO, &"aggiorna")


# L'occhio cambia solo lontano dallo sguardo, ogni tanto.
var _attesa := 40.0


func _process(delta: float) -> void:
	if _chiuso == null or quanti() < 8:
		return
	_attesa -= delta
	if _attesa > 0.0:
		return
	_attesa = 2.0
	if not Vista.vede(self, 0.0, false):
		occhio_chiuso = not occhio_chiuso
		_attesa = randf_range(6.0, 14.0) if occhio_chiuso else randf_range(50.0, 120.0)
		aggiorna()
