class_name Cerotti
extends Node3D
## I cerotti che lei ti mette, uno per ogni volta che ti ha preso (GameState.morti_totali, al più 8 sul guanto). Si
## appoggiano a una mano: assets/regia/cerotti_guanto.glb ha una striscia per cerotto, nelle coordinate del guanto destro.
##   Cerotti.su(mano)                          sulla mano (il nodo con le coordinate del guanto): si aggiornano da soli
##   Cerotti.su(mano, "res://...altro.glb")    un'altra mano: le strisce si rifanno con assets_src/regia/cerotti.py
##   Cerotti.disegno(k)                        il cerotto k (0-7) da solo, per il riepilogo, la scatola, il disegno finale
## Sull'ottavo c'è il suo occhio: a volte, quando non lo guardi, è chiuso.

const STRISCE := "res://assets/regia/cerotti_guanto.glb"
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
	return 0 if spenti else GameState.morti_totali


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
